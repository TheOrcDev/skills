#!/usr/bin/env python3
"""Tests for scripts/gpu_lock.sh and scripts/heavy.sh (Linux, needs flock(1)).

Run: python3 -m unittest discover -s tests -v   (from the skill directory)
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent / "scripts"
LOCK = str(HERE / "gpu_lock.sh")
HEAVY = str(HERE / "heavy.sh")

# A job: writes "<name> start <t>", sleeps, writes "<name> end <t>".
JOB = (
    "import sys, time\n"
    "log, name, secs = sys.argv[1], sys.argv[2], float(sys.argv[3])\n"
    "open(log, 'a').write(f'{name} start {time.monotonic()}\\n')\n"
    "time.sleep(secs)\n"
    "open(log, 'a').write(f'{name} end {time.monotonic()}\\n')\n"
)


@unittest.skipUnless(shutil.which("flock") and Path("/proc/self").exists(), "Linux with flock(1) only")
class GpuLockTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = Path(tempfile.mkdtemp(prefix="gpulock-test."))
        self.log = self.tmp / "log.txt"
        self.env = {k: v for k, v in os.environ.items()
                    if k not in ("GPU_LOCK_HELD", "GPU_RENDER_HELD", "HEAVY_LOCK_HELD")}
        self.env["GPU_LOCK_PATH"] = str(self.tmp / "gpu.lock")

    def tearDown(self) -> None:
        shutil.rmtree(self.tmp, ignore_errors=True)

    def start(self, mode: str, name: str, secs: float) -> subprocess.Popen:
        cmd = [LOCK, f"--{mode}", "--", sys.executable, "-c", JOB, str(self.log), name, str(secs)]
        if mode == "heavy":
            cmd = [HEAVY, sys.executable, "-c", JOB, str(self.log), name, str(secs)]
        p = subprocess.Popen(cmd, env=self.env, stderr=subprocess.DEVNULL)
        time.sleep(0.4)  # let it take its ticket before the next one arrives
        return p

    def spans(self) -> dict[str, tuple[float, float]]:
        out: dict[str, list[float]] = {}
        for line in self.log.read_text().splitlines():
            name, what, t = line.split()
            out.setdefault(name, [0.0, 0.0])[0 if what == "start" else 1] = float(t)
        return {k: (v[0], v[1]) for k, v in out.items()}

    @staticmethod
    def overlap(a: tuple[float, float], b: tuple[float, float]) -> bool:
        return a[0] < b[1] and b[0] < a[1]

    def wait_all(self, *procs: subprocess.Popen) -> None:
        for p in procs:
            self.assertEqual(p.wait(timeout=30), 0)

    def test_shared_jobs_run_together(self) -> None:
        a = self.start("heavy", "a", 1.5)
        b = self.start("heavy", "b", 1.5)
        self.wait_all(a, b)
        s = self.spans()
        self.assertTrue(self.overlap(s["a"], s["b"]))

    def test_exclusive_waits_for_shared_and_later_shared_waits_for_it(self) -> None:
        a = self.start("heavy", "a", 1.5)
        x = self.start("exclusive", "x", 1.0)
        b = self.start("heavy", "b", 0.5)   # arrived after x: must not jump the queue
        self.wait_all(a, x, b)
        s = self.spans()
        self.assertGreaterEqual(s["x"][0], s["a"][1])
        self.assertGreaterEqual(s["b"][0], s["x"][1])

    def test_first_come_first_served(self) -> None:
        x1 = self.start("exclusive", "x1", 1.0)
        a = self.start("heavy", "a", 0.5)      # queued before x2
        x2 = self.start("exclusive", "x2", 0.5)
        self.wait_all(x1, a, x2)
        s = self.spans()
        self.assertLess(s["a"][0], s["x2"][0])

    def test_gpu_jobs_take_turns_beside_shared(self) -> None:
        h = self.start("heavy", "h", 2.0)
        g1 = self.start("gpu", "g1", 0.8)
        g2 = self.start("gpu", "g2", 0.8)
        self.wait_all(h, g1, g2)
        s = self.spans()
        self.assertFalse(self.overlap(s["g1"], s["g2"]))
        self.assertTrue(self.overlap(s["h"], s["g1"]))

    def test_exclusive_inside_heavy_refuses(self) -> None:
        rc = subprocess.run([HEAVY, LOCK, "--exclusive", "--", "true"], env=self.env,
                            stderr=subprocess.DEVNULL, timeout=20).returncode
        self.assertEqual(rc, 2)

    def test_daemon_left_behind_does_not_hold_the_lock(self) -> None:
        # The job starts a 20 s background process and exits at once.
        rc = subprocess.run([HEAVY, "sh", "-c", "sleep 20 >/dev/null 2>&1 &"], env=self.env, timeout=20).returncode
        self.assertEqual(rc, 0)
        t0 = time.monotonic()
        rc = subprocess.run([LOCK, "--exclusive", "--", "true"], env=self.env, timeout=20).returncode
        self.assertEqual(rc, 0)
        self.assertLess(time.monotonic() - t0, 5.0)

    def test_dead_ticket_is_reaped(self) -> None:
        queue = Path(self.env["GPU_LOCK_PATH"] + ".queue")
        queue.mkdir(parents=True)
        (queue / f"{1:012d}.999999.12345.exclusive").touch()   # no such process
        (queue / ".seq").write_text("1\n")
        rc = subprocess.run([LOCK, "--exclusive", "--", "true"], env=self.env, timeout=20).returncode
        self.assertEqual(rc, 0)

    def test_exit_code_is_the_jobs(self) -> None:
        rc = subprocess.run([LOCK, "--shared", "--", "sh", "-c", "exit 7"], env=self.env, timeout=20).returncode
        self.assertEqual(rc, 7)


if __name__ == "__main__":
    unittest.main()

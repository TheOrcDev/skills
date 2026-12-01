import { loadFont } from "@remotion/google-fonts/Inter";
import { measureText } from "@remotion/layout-utils";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";

import { LiquidGL } from "./LiquidGL";
import { H, HANDOFF_LEN, ramp, easeInOut, easeOut, S, TILE_HALF_FINAL_PX, W } from "./timeline";

const { fontFamily } = loadFont("normal", { weights: ["600"], subsets: ["latin"] });

// Lockup geometry. The 2D icon is the official PNG; its tile spans 818 of 1024 px (x 103-920).
const TILE_PX = TILE_HALF_FINAL_PX * 2; // tile height on screen at handoff
const IMG = (1024 * TILE_HALF_FINAL_PX) / 409; // full PNG size so its tile matches the 3D tile
const WORD = "Videorc";
const FONT_SIZE = 104;
const TRACK = -0.02 * FONT_SIZE;
const GAP = 34;

export const Reveal: React.FC = () => {
  const f = useCurrentFrame();
  const wordW = measureText({ text: WORD, fontFamily, fontSize: FONT_SIZE, fontWeight: "600", letterSpacing: `${TRACK}px` }).width;
  const groupW = TILE_PX + GAP + wordW;
  const tileLeftFinal = W / 2 - groupW / 2;
  const iconCxFinal = tileLeftFinal + TILE_PX / 2;

  // handoff: the 3D tile fades to the flat official PNG at the exact same size and place
  const hand = ramp(f, S.handoff, S.handoff + HANDOFF_LEN);
  // then the icon eases left, and the word arrives letter by letter once the icon has cleared it
  const slide = ramp(f, S.word, S.word + 28, easeInOut);
  const iconCx = W / 2 + (iconCxFinal - W / 2) * slide;
  const iconCy = H / 2;
  // the PNG's tile centre is at (511.5, 510.5) in its 1024 px frame
  const sc = IMG / 1024;
  const imgLeft = iconCx - 511.5 * sc;
  const imgTop = iconCy - 510.5 * sc;

  const wordLeft = tileLeftFinal + TILE_PX + GAP;
  const letters = WORD.split("");

  return (
    <AbsoluteFill style={{ backgroundColor: "#000" }}>
      {f < S.handoff + HANDOFF_LEN ? <LiquidGL /> : null}
      {f >= S.handoff ? (
        <Img
          src={staticFile("videorc-logo-1024.png")}
          style={{ position: "absolute", left: imgLeft, top: imgTop, width: IMG, height: IMG, opacity: hand }}
        />
      ) : null}
      {f >= S.word ? (
        <div
          style={{
            position: "absolute",
            left: wordLeft,
            top: H / 2,
            transform: "translateY(-50%)",
            fontFamily,
            fontWeight: 600,
            fontSize: FONT_SIZE,
            letterSpacing: TRACK,
            lineHeight: 1,
            color: "#fff",
            whiteSpace: "pre",
            display: "flex",
          }}
        >
          {letters.map((ch, i) => {
            const a = S.word + 20 + i * 3;
            const o = ramp(f, a, a + 8, easeOut);
            return (
              <span key={i} style={{ opacity: o, transform: `translateX(${(1 - o) * -10}px)`, display: "inline-block" }}>
                {ch}
              </span>
            );
          })}
        </div>
      ) : null}
    </AbsoluteFill>
  );
};

// Init script for a browser check (Playwright: page.addInitScript({ path })).
// Records every WebGL program link with a timestamp. A link during play is a
// hitch the player sees: on one web build the first lamp lit took 925 ms.
// After the run: read window.__glLinks and fail on any entry inside the
// measured window (between your start and end markers).
(() => {
  const links = [];
  window.__glLinks = links;
  for (const Ctx of [window.WebGL2RenderingContext, window.WebGLRenderingContext]) {
    if (!Ctx || !Ctx.prototype || Ctx.prototype.__linkProbe) continue;
    const original = Ctx.prototype.linkProgram;
    Ctx.prototype.linkProgram = function (program) {
      const t0 = performance.now();
      const result = original.call(this, program);
      links.push({ t: t0, ms: performance.now() - t0 });
      return result;
    };
    Ctx.prototype.__linkProbe = true;
  }
})();

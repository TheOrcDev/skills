import { useEffect, useLayoutEffect, useRef, useState } from "react";
import { continueRender, delayRender, getInputProps, staticFile, useCurrentFrame } from "remotion";

import { FRAG, VERT } from "./shader";
import { H, uniforms, W } from "./timeline";

// Supersampling: the canvas backing store is SS x the frame; the browser downsamples it.
const SS = Number((getInputProps() as { ss?: number }).ss ?? 2);
const STRIPS = 6; // draw in horizontal strips so no single GPU job runs long

type GLState = { gl: WebGL2RenderingContext; prog: WebGLProgram; loc: Map<string, WebGLUniformLocation | null> };

function compile(gl: WebGL2RenderingContext, type: number, src: string) {
  const s = gl.createShader(type)!;
  gl.shaderSource(s, src);
  gl.compileShader(s);
  if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error("shader: " + gl.getShaderInfoLog(s));
  return s;
}

export const LiquidGL: React.FC<{ opacity?: number }> = ({ opacity = 1 }) => {
  const frame = useCurrentFrame();
  const canvas = useRef<HTMLCanvasElement>(null);
  const st = useRef<GLState | null>(null);
  const [ready, setReady] = useState(false);
  const [handle] = useState(() => delayRender("gl init + icon texture"));

  useEffect(() => {
    const c = canvas.current!;
    const gl = c.getContext("webgl2", { preserveDrawingBuffer: true, antialias: false, alpha: false, premultipliedAlpha: false })!;
    if (!gl) throw new Error("no webgl2");
    const prog = gl.createProgram()!;
    gl.attachShader(prog, compile(gl, gl.VERTEX_SHADER, VERT));
    gl.attachShader(prog, compile(gl, gl.FRAGMENT_SHADER, FRAG));
    gl.linkProgram(prog);
    if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) throw new Error("link: " + gl.getProgramInfoLog(prog));
    gl.useProgram(prog);
    const buf = gl.createBuffer();
    gl.bindBuffer(gl.ARRAY_BUFFER, buf);
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    const aPos = gl.getAttribLocation(prog, "aPos");
    gl.enableVertexAttribArray(aPos);
    gl.vertexAttribPointer(aPos, 2, gl.FLOAT, false, 0, 0);
    const loc = new Map<string, WebGLUniformLocation | null>();
    st.current = { gl, prog, loc };

    const img = new Image();
    img.onload = () => {
      const tex = gl.createTexture();
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, tex);
      gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false);
      gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false);
      gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, gl.RGBA, gl.UNSIGNED_BYTE, img);
      gl.generateMipmap(gl.TEXTURE_2D);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
      gl.uniform1i(gl.getUniformLocation(prog, "uIcon"), 0);
      setReady(true);
      continueRender(handle);
    };
    img.onerror = () => {
      throw new Error("icon failed to load");
    };
    img.src = staticFile("videorc-logo-1024.png");
  }, [handle]);

  useLayoutEffect(() => {
    if (!ready || !st.current) return;
    const { gl, prog, loc } = st.current;
    const u = (name: string) => {
      if (!loc.has(name)) loc.set(name, gl.getUniformLocation(prog, name));
      return loc.get(name)!;
    };
    const U = uniforms(frame);
    const w = W * SS, h = H * SS;
    gl.viewport(0, 0, w, h);
    gl.uniform2f(u("uRes"), w, h);
    for (const [k, v] of Object.entries(U)) {
      if (k === "uTileRot") gl.uniformMatrix3fv(u(k), false, v as number[]);
      else if (k === "uBlob" || k === "uTail") gl.uniform4fv(u(`${k}[0]`), v as number[]);
      else if (Array.isArray(v)) gl.uniform3fv(u(k), v as number[]);
      else gl.uniform1f(u(k), v as number);
    }
    gl.enable(gl.SCISSOR_TEST);
    const sh = Math.ceil(h / STRIPS);
    for (let i = 0; i < STRIPS; i++) {
      gl.scissor(0, i * sh, w, sh);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      gl.flush();
    }
    gl.finish();
  }, [frame, ready]);

  return (
    <canvas
      ref={canvas}
      height={H * SS}
      width={W * SS}
      style={{ position: "absolute", inset: 0, width: W, height: H, opacity }}
    />
  );
};

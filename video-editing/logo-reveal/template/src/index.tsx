import { Composition, registerRoot } from "remotion";

import { Reveal } from "./Reveal";
import { FPS, H, TOTAL, W } from "./timeline";

const Root = () => <Composition component={Reveal} durationInFrames={TOTAL} fps={FPS} height={H} id="Reveal" width={W} />;

registerRoot(Root);

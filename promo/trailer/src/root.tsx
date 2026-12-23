import React from "react";
import { Composition } from "remotion";
import { AlexorTeaser } from "./trailer";

export const RemotionRoot: React.FC = () => (
  <Composition id="AlexorTeaser" component={AlexorTeaser}
    durationInFrames={900} fps={30} width={1080} height={1920} />
);

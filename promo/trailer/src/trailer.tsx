import React from "react";
import { AbsoluteFill, interpolate, Sequence, useCurrentFrame } from "remotion";

const cyan = "#58d8ff";
const white = "#f4f7fb";
const scenes = [
  { from: 0, duration: 120, kicker: "A NEW ROAD EXPERIENCE", title: "THE ROAD\nIS CALLING", sub: "ALEXOR TRUCK SIMULATOR" },
  { from: 120, duration: 150, kicker: "BUILT FOR THE JOURNEY", title: "DRIVE.\nEXPLORE.\nDELIVER.", sub: "A TRUCK SIMULATOR PROJECT IN DEVELOPMENT" },
  { from: 270, duration: 150, kicker: "BEHIND THE WHEEL", title: "YOUR CAB.\nYOUR ROUTE.", sub: "EXTERIOR • INTERIOR • CINEMATIC CAMERAS" },
  { from: 420, duration: 150, kicker: "THE FIRST MILES", title: "WASHINGTON\nOREGON\nCALIFORNIA", sub: "REGIONAL MAP PROTOTYPE — NOT A FULL US MAP" },
  { from: 570, duration: 150, kicker: "BUILD YOUR CAREER", title: "DRIVER PROFILES\nCOMPANY\nBASIC GPS", sub: "EARLY SYSTEMS — IN DEVELOPMENT" },
  { from: 720, duration: 180, kicker: "THE JOURNEY STARTS HERE", title: "ALEXOR\nTRUCK SIMULATOR", sub: "IN DEVELOPMENT • ANDROID TARGET" }
];

const Road: React.FC = () => {
  const frame = useCurrentFrame();
  return <AbsoluteFill style={{ overflow: "hidden", background: "linear-gradient(180deg,#111d2d 0%,#070b12 60%,#020408 100%)" }}>
    <div style={{ position: "absolute", inset: "0 0 42%", background: "radial-gradient(ellipse at 50% 75%,rgba(53,155,201,.32),transparent 55%)" }} />
    <div style={{ position: "absolute", left: "50%", bottom: "-8%", width: "120%", height: "58%", transform: "translateX(-50%) perspective(500px) rotateX(58deg)", transformOrigin: "bottom", background: "linear-gradient(180deg,#1b2b3c,#070b12)", borderTop: "3px solid rgba(88,216,255,.45)" }} />
    {Array.from({ length: 9 }).map((_, i) => <div key={i} style={{ position: "absolute", left: "49.3%", bottom: (-5 + i * 6) + "%", width: (4 + i * 1.2) + "px", height: (24 + i * 11) + "px", background: "rgba(230,246,255,.75)", transform: "translateX(-50%)", opacity: 0.55, boxShadow: "0 0 18px rgba(88,216,255,.6)" }} />)}
    <div style={{ position: "absolute", left: "12%", bottom: (18 + (frame % 110) / 9) + "%", width: 10, height: 90, background: "linear-gradient(#17293b,#05080d)", transform: "skewY(-10deg)" }} />
    <div style={{ position: "absolute", right: "12%", bottom: (22 + (frame % 130) / 10) + "%", width: 12, height: 110, background: "linear-gradient(#17293b,#05080d)", transform: "skewY(10deg)" }} />
  </AbsoluteFill>;
};

const Truck: React.FC = () => <svg viewBox="0 0 700 430" width="82%" style={{ filter: "drop-shadow(0 0 28px rgba(88,216,255,.22))" }}>
  <path d="M105 265 L105 175 Q105 145 135 145 L370 145 L420 205 L555 215 Q590 220 600 255 L600 310 L105 310 Z" fill="#101d2a" stroke={cyan} strokeWidth="5" />
  <path d="M380 155 L410 210 L520 215 L490 155 Z" fill="#172c40" stroke="#8ee7ff" strokeWidth="3" />
  <path d="M120 180 L350 180 L350 290 L120 290 Z" fill="#0a121c" stroke="#35566e" strokeWidth="3" />
  <path d="M430 225 L560 230" stroke={cyan} strokeWidth="5" />
  <circle cx="205" cy="310" r="48" fill="#030609" stroke="#7d9bad" strokeWidth="9" />
  <circle cx="500" cy="310" r="48" fill="#030609" stroke="#7d9bad" strokeWidth="9" />
</svg>;

const Scene: React.FC<{ scene: typeof scenes[number] }> = ({ scene }) => {
  const frame = useCurrentFrame();
  const opacity = interpolate(frame, [0, 12, scene.duration - 12, scene.duration], [0, 1, 1, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const lift = interpolate(frame, [0, 24], [50, 0], { extrapolateLeft: "clamp", extrapolateRight: "clamp" });
  const showTruck = scene.from === 120;
  return <AbsoluteFill style={{ opacity, color: white, fontFamily: "Arial, Helvetica, sans-serif", justifyContent: "flex-end", padding: "0 78px 190px" }}>
    <Road />
    <AbsoluteFill style={{ justifyContent: "center", alignItems: "center", paddingBottom: 260 }}>
      {showTruck ? <Truck /> : <div style={{ width: "72%", height: 3, background: "linear-gradient(90deg,transparent," + cyan + ",transparent)", boxShadow: "0 0 30px " + cyan }} />}
    </AbsoluteFill>
    <div style={{ position: "relative", transform: "translateY(" + lift + "px)" }}>
      <div style={{ color: cyan, fontSize: 26, letterSpacing: 8, fontWeight: 700, marginBottom: 28 }}>{scene.kicker}</div>
      <div style={{ fontSize: scene.from === 720 ? 94 : 86, lineHeight: 1.02, fontWeight: 900, letterSpacing: -2, whiteSpace: "pre-line", textShadow: "0 8px 36px rgba(0,0,0,.65)" }}>{scene.title}</div>
      <div style={{ marginTop: 34, color: "#b9cbd8", fontSize: 25, lineHeight: 1.35, letterSpacing: 2, fontWeight: 600 }}>{scene.sub}</div>
    </div>
    <div style={{ position: "absolute", top: 80, left: 78, color: "rgba(255,255,255,.55)", fontSize: 20, letterSpacing: 5 }}>ALEXOR / PREVIEW</div>
    <div style={{ position: "absolute", top: 80, right: 78, color: cyan, fontSize: 20, letterSpacing: 3 }}>IN DEVELOPMENT</div>
  </AbsoluteFill>;
};

export const AlexorTeaser: React.FC = () => {
  const frame = useCurrentFrame();
  const active = scenes.find((s) => frame >= s.from && frame < s.from + s.duration) || scenes[scenes.length - 1];
  return <AbsoluteFill style={{ backgroundColor: "#070b12" }}>
    <Sequence from={active.from} durationInFrames={active.duration}>
      <Scene scene={active} />
    </Sequence>
  </AbsoluteFill>;
};

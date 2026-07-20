#!/usr/bin/env node
const path = require("node:path");
const sharp = require("sharp");

const input = path.resolve(process.argv[2] || path.join(__dirname, "..", "assets", "paimon-starlight-background.png"));
const output = path.resolve(process.argv[3] || path.join(__dirname, "..", "assets", "paimon-starlight-hero.webp"));
const width = 1890;
const height = 832;
const frameCount = 24;

function overlaySvg(frame) {
  const phase = (frame / frameCount) * Math.PI * 2;
  const glow = 0.12 + (Math.sin(phase) + 1) * 0.07;
  const stars = [
    { x: 748, baseY: 110, r: 9, speed: 0.7, color: "#ffd7a5" },
    { x: 838, baseY: 55, r: 7, speed: 1.0, color: "#d9e8ff" },
    { x: 1088, baseY: 82, r: 8, speed: 0.8, color: "#fff1b8" },
    { x: 1172, baseY: 150, r: 6, speed: 1.15, color: "#cbdcff" },
  ].map((star, index) => {
    const drift = Math.sin(phase + index * 1.4) * 8;
    const y = star.baseY + Math.cos(phase * star.speed + index) * 12;
    const scale = 0.82 + (Math.sin(phase + index) + 1) * 0.12;
    return `<g transform="translate(${star.x + drift} ${y}) rotate(${frame * 5 + index * 19}) scale(${scale})">
      <path d="M0-${star.r} L${star.r * 0.27}-${star.r * 0.27} L${star.r} 0 L${star.r * 0.27} ${star.r * 0.27} L0 ${star.r} L-${star.r * 0.27} ${star.r * 0.27} L-${star.r} 0 L-${star.r * 0.27}-${star.r * 0.27} Z" fill="${star.color}" stroke="#ffffff" stroke-opacity=".8" stroke-width="1"/>
    </g>`;
  }).join("");
  return Buffer.from(`<svg width="${width}" height="${height}" viewBox="0 0 1264 553" xmlns="http://www.w3.org/2000/svg">
    <defs>
      <radialGradient id="halo"><stop stop-color="#ffe1b7" stop-opacity="${glow}"/><stop offset="1" stop-color="#b9ccff" stop-opacity="0"/></radialGradient>
      <radialGradient id="desk"><stop stop-color="#dce7ff" stop-opacity="${glow * 0.8}"/><stop offset="1" stop-color="#ffffff" stop-opacity="0"/></radialGradient>
    </defs>
    <ellipse cx="936" cy="182" rx="126" ry="88" fill="url(#halo)"/>
    <ellipse cx="1008" cy="464" rx="210" ry="66" fill="url(#desk)"/>
    ${stars}
    <g transform="translate(720 205) scale(${1 + Math.sin(phase) * 0.07})">
      <path d="M0-11L3-3L11 0L3 3L0 11L-3 3L-11 0L-3-3Z" fill="#fff0bd" opacity="${0.52 + glow}"/>
    </g>
  </svg>`);
}

(async () => {
  const metadata = await sharp(input).metadata();
  const frames = [];
  for (let frame = 0; frame < frameCount; frame += 1) {
    const phase = (frame / frameCount) * Math.PI * 2;
    const zoom = 1.018 + Math.sin(phase) * 0.009;
    const cropWidth = Math.round(metadata.width / zoom);
    const cropHeight = Math.round(metadata.height / zoom);
    const maxLeft = metadata.width - cropWidth;
    const maxTop = metadata.height - cropHeight;
    const left = Math.max(0, Math.min(maxLeft, Math.round(maxLeft * (0.5 + Math.sin(phase) * 0.22))));
    const top = Math.max(0, Math.min(maxTop, Math.round(maxTop * (0.5 + Math.cos(phase) * 0.18))));
    const raw = await sharp(input)
      .extract({ left, top, width: cropWidth, height: cropHeight })
      .resize(width, height, { fit: "fill" })
      .composite([{ input: overlaySvg(frame), blend: "over" }])
      .ensureAlpha()
      .raw()
      .toBuffer();
    frames.push(raw);
  }
  await sharp(Buffer.concat(frames), {
    raw: { width, height: height * frameCount, channels: 4, pageHeight: height },
  })
    .webp({ loop: 0, delay: Array(frameCount).fill(42), quality: 92, alphaQuality: 100, effort: 4 })
    .toFile(output);
  const result = await sharp(output, { animated: true }).metadata();
  console.log(JSON.stringify({ output, width: result.width, pageHeight: result.pageHeight, pages: result.pages, loop: result.loop, delay: result.delay }));
})().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});

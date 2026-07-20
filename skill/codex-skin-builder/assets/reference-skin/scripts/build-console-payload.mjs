import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "..");
const outputPath = path.resolve(process.argv[2] || path.join(root, "paimon-no-restart-payload.js"));
const animated = process.argv.includes("--animated");

const [css, template, still, hero, cutout] = await Promise.all([
  fs.readFile(path.join(root, "assets", "paimon-starlight-skin.css"), "utf8"),
  fs.readFile(path.join(root, "assets", "renderer-inject.js"), "utf8"),
  fs.readFile(path.join(root, "assets", "paimon-starlight-background.png")),
  animated ? fs.readFile(path.join(root, "assets", "paimon-starlight-hero.webp")) : Promise.resolve(null),
  fs.readFile(path.join(root, "assets", "paimon-popout-cropped.png")),
]);

const stillDataUrl = `data:image/png;base64,${still.toString("base64")}`;
const cutoutDataUrl = `data:image/png;base64,${cutout.toString("base64")}`;
let payload = template.replace("__PAIMON_STARLIGHT_CSS_JSON__", JSON.stringify(css));
if (animated) {
  const artDataUrl = `data:image/webp;base64,${hero.toString("base64")}`;
  payload = payload
  .replace("__PAIMON_STARLIGHT_ART_JSON__", JSON.stringify(artDataUrl))
  .replace("__PAIMON_STARLIGHT_STILL_JSON__", JSON.stringify(stillDataUrl))
  .replace("__PAIMON_STARLIGHT_CUTOUT_JSON__", JSON.stringify(cutoutDataUrl));
} else {
  payload = payload
    .replace("__PAIMON_STARLIGHT_ART_JSON__", "__PAIMON_SHARED_ART__")
    .replace("__PAIMON_STARLIGHT_STILL_JSON__", "__PAIMON_SHARED_ART__");
  payload = `(() => { const __PAIMON_SHARED_ART__ = ${JSON.stringify(stillDataUrl)}; return ${payload}; })()`;
}

await fs.mkdir(path.dirname(outputPath), { recursive: true });
await fs.writeFile(
  outputPath,
  `/* Codex Paimon Starlight no-restart console payload. Generated locally. */\n${payload};\n`,
  "utf8",
);
console.log(JSON.stringify({
  output: outputPath,
  mode: animated ? "animated" : "static",
  bytes: Buffer.byteLength(payload, "utf8"),
}));

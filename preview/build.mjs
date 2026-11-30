import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, "..");

const required = [
  "preview/index.html",
  "preview/server.mjs",
  "scripts/world/horror_director.gd",
  "scripts/world/station.gd",
  "scripts/ui/hud.gd",
  "scripts/player/player.gd",
  "scripts/world/creature_rig.gd",
  "scripts/world/night_tasks.gd",
  "scripts/autoload/game.gd",
  "scripts/ui/thermometer_ui.gd",
  "scripts/ui/wind_panel_ui.gd",
  "scripts/ui/snow_stake_ui.gd",
  "scripts/ui/barograph_ui.gd",
  "scripts/ui/closeup3d.gd",
  "scripts/ui/km_book.gd",
  "scripts/loc/strings.gd",
];

const missing = required.filter((rel) => !fs.existsSync(path.join(ROOT, rel)));
if (missing.length > 0) {
  console.error("Build verification failed. Missing files:", missing);
  process.exit(1);
}

console.log(`Build OK: verified ${required.length} preview and Godot 4 patch files.`);

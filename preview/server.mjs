import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, "..");
const PORT = Number(process.env.PORT || 3000);

const MODIFIED_FILES = [
  {
    path: "scripts/prologue_city/prologue_city.gd",
    role: "Фикс мыши (_input + call_deferred + MOUSE_FILTER_IGNORE) и фатального build_human; Часть I с интро-титром; светлый предновогодний каб. 415; навигация и ёлки/гирлянды; скримеры в лифте, холле и ночном Свердловске",
  },
  {
    path: "scripts/prologue_city/prologue_dossier_ui.gd",
    role: "Строгие типы Godot 4.7, MOUSE_FILTER_IGNORE на фоне/лейблах, тактильный звук бумаги/штампа и доработанный ч/б снимок «Зенита»",
  },
  {
    path: "scripts/main.gd",
    role: "Сброс фокуса MainMenu + отложенный захват мыши при старте PrologueCity (с сохранением --autotest fast)",
  },
  {
    path: "scripts/loc/strings.gd",
    role: "Единая связка Часть I (Свердловск) → Часть II (Дорога на перевал, без слова «ПРОЛОГ») + все новые RU/EN ключи",
  },
];

const ALLOWED_SET = new Set(MODIFIED_FILES.map((f) => f.path));

const server = http.createServer((req, res) => {
  const url = new URL(req.url || "/", `http://${req.headers.host || "localhost"}`);

  if (url.pathname === "/api/files") {
    const payload = MODIFIED_FILES.map((entry) => {
      const abs = path.join(ROOT, entry.path);
      const stat = fs.existsSync(abs) ? fs.statSync(abs) : null;
      const lines = stat ? fs.readFileSync(abs, "utf8").split(/\r?\n/).length : 0;
      return {
        ...entry,
        exists: Boolean(stat),
        bytes: stat ? stat.size : 0,
        lines,
      };
    });
    res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
    res.end(JSON.stringify({ files: payload }));
    return;
  }

  if (url.pathname === "/api/file") {
    const rel = url.searchParams.get("path") || "";
    if (!ALLOWED_SET.has(rel)) {
      res.writeHead(404, { "Content-Type": "application/json; charset=utf-8" });
      res.end(JSON.stringify({ error: "File not found" }));
      return;
    }
    const abs = path.join(ROOT, rel);
    const content = fs.readFileSync(abs, "utf8");
    res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
    res.end(content);
    return;
  }

  if (url.pathname === "/" || url.pathname === "/index.html") {
    const html = fs.readFileSync(path.join(__dirname, "index.html"), "utf8");
    res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
    res.end(html);
    return;
  }

  res.writeHead(404, { "Content-Type": "text/plain; charset=utf-8" });
  res.end("Not found");
});

server.listen(PORT, "0.0.0.0", () => {
  console.log(`Kedr-7 Yard & Patch Preview running at http://0.0.0.0:${PORT}`);
});

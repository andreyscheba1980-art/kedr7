import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, "..");
const PORT = Number(process.env.PORT || 3000);

const MODIFIED_FILES = [
  {
    path: "scripts/world/horror_director.gd",
    role: "[НОВЫЙ] 8 жёстких 3D-хоррор механик без спойлер-субтитров + 0.14с аудио-вакуум + темп с Ночи 1",
  },
  {
    path: "scripts/world/station.gd",
    role: "Подключение HorrorDirector, set_house_switch(), slam_living_door(), дрёма на койке, половица-предатель, сход снега и 13-й сигнал",
  },
  {
    path: "scripts/ui/hud.gd",
    role: "3D-совместимый trigger_jumpscare_flash(with_face), запотевание оптики _warm_fog, CRT-рамка экранов, телеметрия смены и живые часы дрёмы",
  },
  {
    path: "scripts/player/player.gd",
    role: "Строб фонаря, jolt_look_toward(), крен при стрейфе, дыхание покоя, отдача при [E] и запотевание при входе в тепло",
  },
  {
    path: "scripts/world/creature_rig.gd",
    role: "Кросс-фейд 0.14с (0.0 для lunge), дыхание груди скелета, отшатывание глаз от луча фонаря и весомый процедурный шаг",
  },
  {
    path: "scripts/world/night_tasks.gd",
    role: "Позднее дежурство после сводки 02:00 (Ночи 2–6) с мягким закрытием в 04:55 и идемпотентным Radio.add_dynamic()",
  },
  {
    path: "scripts/autoload/game.gd",
    role: "all_reports_sent(), ускорение тихого времени после сводок (1.35×/1.12×), next_scripted_event_min() и advance_doze_minute()",
  },
  {
    path: "scripts/ui/thermometer_ui.gd",
    role: "Фикс перекрытия кнопок с КМ-1, латунный счётчик СВОДКА X/4 и быстрый срез [Q] с ловушками +36.6°C и -38.8°C",
  },
  {
    path: "scripts/ui/wind_panel_ui.gd",
    role: "Быстрый срез [Q] с пульта М-63М-1 прямо в КМ-1 с сохранением аномалий ветра",
  },
  {
    path: "scripts/ui/snow_stake_ui.gd",
    role: "Быстрый срез [Q] со снегомерной рейки в КМ-1 (требует свет и протирку инея)",
  },
  {
    path: "scripts/ui/barograph_ui.gd",
    role: "Быстрый срез [Q] с барографа М-22 (учитывает завод пружины, свет и залипание пера)",
  },
  {
    path: "scripts/ui/closeup3d.gd",
    role: "Ускоренная и широкая протирка инея/снега на стекле приборов + is_clear_enough()",
  },
  {
    path: "scripts/ui/km_book.gd",
    role: "Тактильная анимация записи карандашом animate_fill() в книжку КМ-1",
  },
  {
    path: "scripts/loc/strings.gd",
    role: "11 чистых UI-ключей (RU/EN) для [Q], счётчика сводки, дрёмы и экранов (без спойлеров хоррора)",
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

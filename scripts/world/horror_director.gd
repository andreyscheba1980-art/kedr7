class_name HorrorDirector
extends Node
## Режиссёр тьмы, гнетущего аудио-давления и жёстких 3D-скримеров внутри станции «Кедр-7».
## Реализует 8 взаимосвязанных хоррор-механик (в стиле Visage / Madison / Outlast / Phasmophobia):
##  1. «Тёмная изба и фигура при включении света» — вырубленный свет, смех в темноте, манекен в 1.5 м при вспышке.
##  2. «Движущийся манекен в тулупе» — стоит замерший; отворачиваешься → приближается → удар за спиной.
##  3. «Мигающий коридор (3 вспышки)» — стробоскоп лампочки в коридоре + силуэт сближается и бросается в камеру.
##  4. «Смех в дверном проёме и захлопывание двери» — силуэт в проёме жилой, смех, удар и грохот двери.
##  5. «Скрежет в стекло и лицо прямо за окном» — 3 царапающих удара → подходишь → тварь вплотную за стеклом.
##  6. «Ловушка в сарае ДЭС-8 + Чердак» — дверь сарая захлопывается, фигура спиной разворачивает голову на 180°; глаза на чердаке.
##  7. «Аудио-давление 24/7» — тяжёлый суб-дрон, 0.25–0.8 с мёртвого вакуума перед ударом, шаги прямо над головой по чердаку.
##  8. «Нервный сбой фонаря (50/50 паранойя)» — случайные строб-провалы луча «Жучка» в темноте (половина — без монстра!).

const SFX_SHRIEK_1 := "res://assets/audio/shriek.ogg"
const SFX_SHRIEK_2 := "res://assets/audio/shriek_v2.ogg"
const SFX_SHRIEK_3 := "res://assets/audio/shriek_v3.ogg"
const SFX_SHRIEK_4 := "res://assets/audio/shriek_v4.ogg"
const SFX_SCREAM := "res://assets/audio/scream.ogg"
const SFX_SUB_DROP := "res://assets/audio/sub_drop.ogg"
const SFX_GORE_HIT := "res://assets/audio/gore_hit.ogg"
const SFX_ICE_HIT := "res://assets/audio/ice_hit.ogg"
const SFX_DOOR := "res://assets/audio/door.ogg"
const SFX_KNOCK := "res://assets/audio/door_knock.ogg"
const SFX_CLANK := "res://assets/audio/clank.ogg"
const SFX_WHISPER := "res://assets/audio/whisper.ogg"
const SFX_WHISPER_MANY_1 := "res://assets/sfx/whisper_many.ogg"
const SFX_WHISPER_MANY_2 := "res://assets/sfx/whisper_many_v2.ogg"
const SFX_BREATH_1 := "res://assets/sfx/breath_close.ogg"
const SFX_BREATH_2 := "res://assets/sfx/breath_close_v2.ogg"
const SFX_BAREFOOT_1 := "res://assets/sfx/barefoot_wood.ogg"
const SFX_BAREFOOT_2 := "res://assets/sfx/barefoot_wood_v2.ogg"
const SFX_CREAK_1 := "res://assets/sfx/cc0/floor_creak_1.ogg"
const SFX_CLAW_1 := "res://assets/sfx/cc0/claw_scrape_1.wav"
const SFX_CLAW_2 := "res://assets/sfx/cc0/claw_scrape_2.wav"
const SFX_CLAW_3 := "res://assets/sfx/cc0/claw_scrape_3.wav"
const SFX_BULB_BUZZ := "res://assets/sfx/cc0/bulb_buzz_loop.ogg"
const SFX_ELEC_BUZZ := "res://assets/sfx/cc0/elec_buzz_loop.ogg"
const SFX_DOOR_RATTLE := "res://assets/sfx/cc0/door_rattle.ogg"
const SFX_ROOF_STEP_1 := "res://assets/sfx/roof_steps.ogg"
const SFX_ROOF_STEP_2 := "res://assets/sfx/roof_steps_v2.ogg"
const SFX_ROOF_STEP_3 := "res://assets/sfx/roof_steps_v3.ogg"
const SFX_DREAD_DRONE := "res://assets/sfx/underfloor_hum.ogg"
const SFX_LAUGH_VOICES := [
	"res://assets/audio/yrka_voice_1.ogg",
	"res://assets/audio/yrka_voice_2.ogg",
	"res://assets/audio/yrka_voice_3.ogg",
	"res://assets/audio/yrka_voice_4.ogg",
]

var station: Station = null

## Общее состояние и анти-спам
var _busy := false
var _global_scare_cd := 32.0

## 1. Тёмная изба + фигура при включении света
var _dark_cabin_done := false
var _dark_cabin_armed := false
var _dark_cabin_entered := false
var _dark_cabin_fig: CreatureRig = null
var _outside_acc := 0.0

## 2. Движущийся манекен в тулупе (Weeping Angel)
var _mannequin_done := false
var _mannequin_cd := 95.0
var _mannequin_fig: CreatureRig = null
var _mannequin_stage := 0   # 0=нет, 1=далеко (видели), 2=ближе (видели), 3=прямо за спиной
var _mannequin_seen := false
var _mannequin_away_t := 0.0
var _mannequin_life := 0.0

## 3. Мигающий коридор (3 вспышки)
var _corridor_done := false
var _corridor_cd := 75.0

## 4. Смех в дверном проёме + захлопывание двери
var _doorway_done := false
var _doorway_cd := 58.0

## 5. Скрежет в стекло + лицо прямо за окном
var _window_done := false
var _window_cd := 48.0
var _window_armed := false
var _window_spot: Dictionary = {}
var _window_arm_life := 0.0

## 6. Ловушка в сарае ДЭС-8 и чердак
var _shack_done := false
var _shack_dwell := 0.0
var _attic_done := false
var _attic_dwell := 0.0

## 7. Аудио-давление 24/7: суб-дрон + тяжёлые шаги по чердаку над головой
var _drone_player: AudioStreamPlayer = null
var _attic_steps_cd := 44.0

## 8. Нервный сбой фонаря (50/50 паранойя)
var _strobe_paranoia_cd := 52.0

## Временные узлы для гарантированной зачистки
var _temp_nodes: Array[Node] = []


func _ready() -> void:
	if OS.get_name() == "headless":
		set_process(false)
		return
	_setup_dread_drone()
	_randomize_initial_timers()


func _exit_tree() -> void:
	_cleanup_temp_nodes()
	if _mannequin_fig != null and is_instance_valid(_mannequin_fig):
		_mannequin_fig.queue_free()
	if _dark_cabin_fig != null and is_instance_valid(_dark_cabin_fig):
		_dark_cabin_fig.queue_free()


func _randomize_initial_timers() -> void:
	var n := maxi(Game.night, 1)
	var pace := clampf(1.08 - float(n) * 0.11, 0.55, 1.0)
	_global_scare_cd = Game.rng.randf_range(16.0, 26.0) * pace
	_doorway_cd = Game.rng.randf_range(34.0, 54.0) * pace
	_window_cd = Game.rng.randf_range(26.0, 44.0) * pace
	_corridor_cd = Game.rng.randf_range(44.0, 74.0) * pace
	_mannequin_cd = Game.rng.randf_range(56.0, 96.0) * pace
	_attic_steps_cd = Game.rng.randf_range(18.0, 32.0) * pace
	_strobe_paranoia_cd = Game.rng.randf_range(28.0, 58.0) * pace


func _setup_dread_drone() -> void:
	var st := AudioDirector.cached_stream(SFX_DREAD_DRONE)
	if st == null:
		return
	_drone_player = AudioStreamPlayer.new()
	_drone_player.stream = st
	_drone_player.volume_db = -50.0
	_drone_player.pitch_scale = 0.78
	_drone_player.finished.connect(func() -> void:
		if is_inside_tree() and _drone_player != null and _drone_player.volume_db > -46.0:
			_drone_player.play())
	add_child(_drone_player)


func _can_scare() -> bool:
	if station == null or Game.player == null or Game.dead or Game.shift_over:
		return false
	if not Game.is_night() or Game.is_prologue():
		return false
	if Game.player.mode != Player.Mode.WALK:
		return false
	if Game.hud != null and Game.hud.modal() != null:
		return false
	if station.get("_dozing") == true:
		return false
	return true


func _process(delta: float) -> void:
	if station == null or Game.player == null or Game.dead or Game.shift_over or not Game.is_night() or Game.is_prologue():
		_fade_drone(delta, -52.0)
		return

	_tick_audio_pressure(delta)
	_tick_paranoia_flashlight(delta)
	_tick_dark_cabin_trap(delta)
	_tick_mannequin(delta)
	_tick_window_scare(delta)
	_tick_shack_and_attic_scares(delta)

	if _global_scare_cd > 0.0:
		_global_scare_cd = maxf(_global_scare_cd - delta, 0.0)
	if _busy or not _can_scare() or Director.in_calm_window():
		return

	# 3. Мигающий коридор (Ночь 2+, при входе в освещённый коридор)
	if not _corridor_done and Game.night >= 2 and _global_scare_cd <= 0.0:
		_corridor_cd -= delta
		if _corridor_cd <= 0.0 and Game.zone == &"corridor" and station.lights_lit() and Director.tension >= 30.0:
			_corridor_done = true
			_run_strobe_corridor()
			return

	# 4. Смех в дверном проёме и захлопывание двери жилой (Ночь 1+)
	if not _doorway_done and _global_scare_cd <= 0.0:
		_doorway_cd -= delta
		if _doorway_cd <= 0.0 and Game.zone in [&"room", &"radio_room", &"corridor"] and station.living_door_open:
			var dist_door := Game.player.global_position.distance_to(Vector3(3.5, 0.0, 3.12))
			if dist_door > 1.8 and dist_door < 7.8:
				_doorway_done = true
				_run_doorway_laugh()
				return


# =============================================================================
# 1. «ТЁМНАЯ ИЗБА + СМЕХ + МАНЕКЕН ПРИ ВКЛЮЧЕНИИ СВЕТА»
# =============================================================================

func _tick_dark_cabin_trap(delta: float) -> void:
	if _dark_cabin_done:
		return
	var p := Game.player

	# Фаза А: игрок на улице не меньше 8 с → в избе тихо гаснет свет (рубильник кто-то дёрнул)
	if not _dark_cabin_armed:
		if Game.is_outside():
			_outside_acc += delta
			if _outside_acc >= 8.0 and not Game.house_switch_off and Game.power_on and not _busy:
				_dark_cabin_armed = true
				if station.has_method(&"set_house_switch"):
					station.call(&"set_house_switch", true, true)
		else:
			_outside_acc = maxf(_outside_acc - delta * 0.5, 0.0)
		return

	# Фаза Б: игрок заходит в обесточенный дом → ставим фигуру прямо перед ним и пускаем жуткий смех в темноте
	if not _dark_cabin_entered:
		if Game.zone in [&"vestibule", &"corridor", &"room", &"radio_room"] and p.mode == Player.Mode.WALK:
			_dark_cabin_entered = true
			_spawn_dark_cabin_figure()
		return

	# Фаза В: если игрок посветил фонарём прямо на фигуру в темноте (не доходя до рубильника) — тоже срабатывает!
	if _dark_cabin_fig != null and is_instance_valid(_dark_cabin_fig) and not _busy:
		var head := _dark_cabin_fig.global_position + Vector3(0.0, 1.55, 0.0)
		var dist := p.global_position.distance_to(_dark_cabin_fig.global_position)
		if p.flashlight_on() and Game.flash_charge > 2.0 and dist < 4.8 and p.is_looking_at(head, 26.0):
			_detonate_dark_cabin_scare(false)
		elif dist < 1.35:
			_detonate_dark_cabin_scare(false)
		elif Game.is_outside() and dist > 7.0:
			# Игрок сбежал обратно на улицу — аккуратно снимаем фигуру, чтобы не висела
			_clear_dark_cabin_fig()
			_dark_cabin_entered = false


func _spawn_dark_cabin_figure() -> void:
	_clear_dark_cabin_fig()
	# Ставим манекен в тулупе (двойник Семёнова) в 2.1 м от входного рубильника в проходе сеней/коридора
	var fig := Creatures.make_double(&"semenov")
	station.add_child(fig)
	var pos := Vector3(12.15, 0.05, 3.15)
	fig.global_position = pos
	fig.look_at(Vector3(14.3, 0.05, 2.5), Vector3.UP)
	fig.twitch = 0.0
	fig.stepped_mode = false
	fig.set_rest(&"Head", Vector3(0.14, 0.0, 0.44))   # неестественно свёрнутая набок голова
	fig.set_eye_glow(0.0)
	_dark_cabin_fig = fig

	# Жуткий искажённый смех + шёпот в темноте прямо перед игроком (без спойлерных субтитров)
	var laugh_path: String = SFX_LAUGH_VOICES[Game.rng.randi() % SFX_LAUGH_VOICES.size()]
	var lp := Game.audio.play_3d(laugh_path, pos + Vector3(-1.4, 1.55, 0.0), -0.5, 11.0)
	if lp != null:
		lp.pitch_scale = 1.24
	Game.audio.play_3d(SFX_WHISPER_MANY_1, pos + Vector3(-0.8, 1.45, 0.2), -2.0, 9.0)


## Вызывается из station.gd в момент щелчка настенного рубильника ПВ2-16.
func on_house_switch_toggled(is_off: bool) -> void:
	if not is_off and _dark_cabin_armed and _dark_cabin_entered and not _dark_cabin_done and _dark_cabin_fig != null and is_instance_valid(_dark_cabin_fig):
		_detonate_dark_cabin_scare(true)


func _detonate_dark_cabin_scare(from_switch: bool) -> void:
	if _dark_cabin_done:
		return
	_dark_cabin_done = true
	_dark_cabin_armed = false
	_busy = true
	var p := Game.player
	var fig := _dark_cabin_fig

	if fig != null and is_instance_valid(fig) and p != null:
		# Переставляем фигуру ровно в 1.55 м перед глазами игрока для максимального удара
		var fwd := -p.camera.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.LEFT
		var target_p := p.global_position + fwd * 1.55
		target_p.y = 0.05
		if station.is_pos_inside_house(target_p):
			fig.global_position = target_p
		fig.look_at(Vector3(p.global_position.x, fig.global_position.y, p.global_position.z), Vector3.UP)
		fig.twitch = 1.4
		fig.set_rest(&"Head", Vector3(-0.12, 0.0, -0.35))
		fig.set_eye_glow(4.2)

		# Мгновенная вспышка света прямо на лицо манекена (чтобы в 100% случаев был идеально виден!)
		var flash_l := Geo.omni(station, fig.global_position + Vector3(0.0, 1.55, 0.0) - fwd * 0.65, 5.5, 4.2, Color(1.0, 0.94, 0.84))
		_temp_nodes.append(flash_l)

		# Резкий 0.14 с мёртвый вакуум -> оглушительный двойной удар звука + рывок камеры
		if Game.audio != null:
			Game.audio.trigger_vacuum(1.1)
		await get_tree().create_timer(0.14, false).timeout
		if not is_inside_tree():
			return

		Game.audio.play_2d(SFX_SHRIEK_2, 4.0)
		Game.audio.play_2d(SFX_SUB_DROP, 3.0)
		Game.audio.play_2d(SFX_GORE_HIT, 1.5)
		if p != null and p.has_method(&"jolt_look_toward"):
			p.call(&"jolt_look_toward", fig.global_position + Vector3(0.0, 1.52, 0.0), 0.62)
		if Game.hud != null and Game.hud.has_method(&"trigger_jumpscare_flash"):
			# Сначала 0.24 с чистый 3D-манекен в рывке FOV и красной рамке, затем короткий строб лица
			Game.hud.call(&"trigger_jumpscare_flash", 1.0, 0.24, false)

		# Судорожные 12 FPS рывки головы и корпуса фигуры прямо на игрока
		var start_p := fig.global_position
		var lunge_p := start_p - fwd * 0.35
		for i in range(4):
			if not is_instance_valid(fig):
				break
			fig.global_position = start_p.lerp(lunge_p, float(i + 1) / 4.0)
			fig.rotation.z = deg_to_rad(14.0 if i % 2 == 0 else -14.0)
			await get_tree().create_timer(0.085, false).timeout

		if is_instance_valid(flash_l):
			flash_l.queue_free()

	# Свет резко гаснет на 0.28 с с электрическим треском → возвращается → комната ПУСТА!
	if is_inside_tree():
		if Game.hud != null and Game.hud.has_method(&"trigger_jumpscare_flash"):
			Game.hud.call(&"trigger_jumpscare_flash", 0.9, 0.18, true)
		Game.audio.play_2d(SFX_CLANK, 1.0)
		Game.audio.play_2d(SFX_ELEC_BUZZ, -3.0, 0.55)
		station.set_lit(false)
		_clear_dark_cabin_fig()
		await get_tree().create_timer(0.28, false).timeout
		if is_inside_tree():
			station.set_lit(true)
			if not from_switch and Game.house_switch_off and station.has_method(&"set_house_switch"):
				# Оставляем свет как был (игрок сам посветил фонарём), но подкидываем строб фонаря
				if Game.player != null and Game.player.has_method(&"trigger_flashlight_strobe"):
					Game.player.call(&"trigger_flashlight_strobe", 1.1)
			Director.force_relax(42.0, 32.0, "манекен при включении света")
	_global_scare_cd = 52.0
	_busy = false


func _clear_dark_cabin_fig() -> void:
	if _dark_cabin_fig != null and is_instance_valid(_dark_cabin_fig):
		_dark_cabin_fig.queue_free()
	_dark_cabin_fig = null


# =============================================================================
# 2. «ДВИЖУЩИЙСЯ МАНЕКЕН В ТУЛУПЕ» (WEEPING ANGEL)
# =============================================================================

func _tick_mannequin(delta: float) -> void:
	if _mannequin_done or Game.night < 2:
		return
	var p := Game.player

	# Если манекен ещё не появился — ждём подходящего момента внутри дома
	if _mannequin_stage == 0:
		if _busy or _global_scare_cd > 0.0 or not _can_scare() or Director.in_calm_window():
			return
		if not Game.is_home():
			return
		_mannequin_cd -= delta
		if _mannequin_cd <= 0.0 and Director.tension >= 26.0:
			_spawn_mannequin_stage1()
		return

	if _mannequin_fig == null or not is_instance_valid(_mannequin_fig):
		_mannequin_stage = 0
		return

	_mannequin_life += delta
	if _mannequin_life > 55.0 or Game.is_outside():
		_mannequin_fig.queue_free()
		_mannequin_fig = null
		_mannequin_stage = 0
		_mannequin_done = true
		return

	var head := _mannequin_fig.global_position + Vector3(0.0, 1.52, 0.0)
	var dist := p.global_position.distance_to(_mannequin_fig.global_position)
	var looking := p.is_looking_at(head, 36.0) and p.has_line_of_sight(head)
	var looking_away := not p.is_looking_at(head, 68.0)

	if _mannequin_stage == 1:
		if looking and not _mannequin_seen and dist < 8.5:
			_mannequin_seen = true
			Game.audio.play_2d(SFX_SUB_DROP, -5.5)
		elif _mannequin_seen and looking_away:
			_mannequin_away_t += delta
			if _mannequin_away_t >= 1.15:
				_advance_mannequin_stage2()
	elif _mannequin_stage == 2:
		if looking and not _mannequin_seen and dist < 7.5:
			_mannequin_seen = true
			Game.audio.play_2d(SFX_SUB_DROP, -2.0)
			Game.player.shake(0.025, 0.22)
		elif _mannequin_seen and looking_away:
			_mannequin_away_t += delta
			if _mannequin_away_t >= 1.0:
				_advance_mannequin_stage3()
	elif _mannequin_stage == 3:
		# Стоит прямо за спиной — как только игрок разворачивается (или через 4.5 с) → СКРИМЕР!
		if p.is_looking_at(head, 44.0) or _mannequin_away_t >= 4.5:
			_detonate_mannequin_scare()
		else:
			_mannequin_away_t += delta


func _spawn_mannequin_stage1() -> void:
	var spots: Array[Vector3] = [
		Vector3(8.8, 0.05, 4.4),    # дальний угол коридора
		Vector3(12.5, 0.05, 4.7),   # угол сеней у вешалки
		Vector3(4.3, 0.05, 3.1),    # у порога жилой комнаты
		Vector3(6.8, 0.05, -0.5),   # радиорубка у стены
	]
	var p := Game.player
	var best := Vector3.ZERO
	var best_d := 0.0
	for s in spots:
		var d := p.global_position.distance_to(s)
		if d > 3.6 and d < 10.0 and not p.is_looking_at(s + Vector3(0.0, 1.4, 0.0), 65.0):
			if d > best_d:
				best_d = d
				best = s
	if best == Vector3.ZERO:
		_mannequin_cd = 15.0
		return
	var fig := Creatures.make_double(&"semenov")
	station.add_child(fig)
	fig.global_position = best
	fig.look_at(Vector3(p.global_position.x, 0.05, p.global_position.z), Vector3.UP)
	fig.twitch = 0.0
	fig.stepped_mode = false
	fig.set_rest(&"Head", Vector3(0.08, 0.0, 0.36))
	fig.set_eye_glow(0.35)
	_mannequin_fig = fig
	_mannequin_stage = 1
	_mannequin_seen = false
	_mannequin_away_t = 0.0
	_mannequin_life = 0.0


func _advance_mannequin_stage2() -> void:
	var p := Game.player
	var from := _mannequin_fig.global_position
	var dir := (p.global_position - from)
	dir.y = 0.0
	if dir.length_squared() < 0.04:
		_advance_mannequin_stage3()
		return
	var next_p := from + dir.normalized() * minf(dir.length() - 2.2, 2.8)
	next_p.y = 0.05
	if not station.is_pos_inside_house(next_p):
		next_p = from.lerp(Vector3(p.global_position.x, 0.05, p.global_position.z), 0.55)
	_mannequin_fig.global_position = next_p
	_mannequin_fig.look_at(Vector3(p.global_position.x, 0.05, p.global_position.z), Vector3.UP)
	_mannequin_fig.set_rest(&"Head", Vector3(0.24, 0.0, -0.45))
	_mannequin_fig.set_rest(&"ArmL", Vector3(-0.7, 0.0, -0.15))
	_mannequin_fig.set_rest(&"ArmR", Vector3(-0.65, 0.0, 0.15))
	_mannequin_fig.set_eye_glow(1.2)
	Game.audio.play_3d(SFX_BAREFOOT_1, next_p + Vector3(0.0, 0.2, 0.0), 0.5, 9.0)
	Game.audio.play_3d(SFX_CREAK_1, next_p, -1.0, 9.0)
	_mannequin_stage = 2
	_mannequin_seen = false
	_mannequin_away_t = 0.0


func _advance_mannequin_stage3() -> void:
	var p := Game.player
	var back := p.camera.global_basis.z
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 0.01 else Vector3.BACK
	var behind := p.global_position + back * 1.2
	behind.y = 0.05
	if not station.is_pos_inside_house(behind):
		behind = p.global_position - back * 1.4
		behind.y = 0.05
	_mannequin_fig.global_position = behind
	_mannequin_fig.look_at(Vector3(p.global_position.x, 0.05, p.global_position.z), Vector3.UP)
	_mannequin_fig.set_rest(&"Head", Vector3(-0.18, 0.0, 0.52))
	_mannequin_fig.set_rest(&"ArmL", Vector3(-1.15, 0.0, -0.1))
	_mannequin_fig.set_rest(&"ArmR", Vector3(-1.15, 0.0, 0.1))
	_mannequin_fig.set_eye_glow(3.6)
	Game.audio.play_3d(SFX_BREATH_1, behind + Vector3(0.0, 1.55, 0.0), 3.0, 6.0)
	var lp := Game.audio.play_3d(SFX_LAUGH_VOICES[2], behind + Vector3(0.0, 1.55, 0.0), 1.0, 6.0)
	if lp != null:
		lp.pitch_scale = 1.32
	_mannequin_stage = 3
	_mannequin_away_t = 0.0


func _detonate_mannequin_scare() -> void:
	_mannequin_stage = 0
	_mannequin_done = true
	_busy = true
	var fig := _mannequin_fig
	_mannequin_fig = null

	if Game.audio != null:
		Game.audio.trigger_vacuum(1.0)
	await get_tree().create_timer(0.14, false).timeout
	if not is_inside_tree():
		if fig != null and is_instance_valid(fig):
			fig.queue_free()
		return

	Game.audio.play_2d(SFX_SCREAM, 3.8)
	Game.audio.play_2d(SFX_SHRIEK_1, 2.5)
	Game.audio.play_2d(SFX_SUB_DROP, 3.0)
	if fig != null and is_instance_valid(fig):
		fig.twitch = 1.6
		fig.set_rest(&"Head", Vector3.ZERO)
		if Game.player != null and Game.player.has_method(&"jolt_look_toward"):
			Game.player.call(&"jolt_look_toward", fig.global_position + Vector3(0.0, 1.55, 0.0), 0.58)
	if Game.hud != null and Game.hud.has_method(&"trigger_jumpscare_flash"):
		Game.hud.call(&"trigger_jumpscare_flash", 1.0, 0.36, true)

	await station.flicker(0.42)
	if fig != null and is_instance_valid(fig):
		fig.queue_free()
	if is_inside_tree():
		Director.force_relax(48.0, 34.0, "манекен за спиной")
	_global_scare_cd = 56.0
	_busy = false


# =============================================================================
# 3. «МИГАЮЩИЙ КОРИДОР И РЫВОК ИЗ ТЕМНОТЫ (3 ВСПЫШКИ)»
# =============================================================================

func _run_strobe_corridor() -> void:
	_busy = true
	var p := Game.player
	if p == null:
		_busy = false
		return

	# Определяем направление вдоль коридора перед игроком
	var fwd := -p.camera.global_basis.z
	fwd.y = 0.0
	var dir_x := 1.0 if fwd.x >= 0.0 else -1.0
	var far_x := clampf(p.global_position.x + dir_x * 4.8, 4.1, 11.1)
	var near_x := clampf(p.global_position.x + dir_x * 1.9, 4.1, 11.1)
	var cor_z := clampf(p.global_position.z, 3.0, 5.4)

	Game.audio.play_3d(SFX_BULB_BUZZ, Vector3(7.5, 2.4, 4.4), 1.5, 10.0, 2.35)

	# Вспышка 1: темно -> свет (коридор ПУСТ, но нервно мигает лампа)
	station.set_lit(false)
	await get_tree().create_timer(0.24, false).timeout
	if not is_inside_tree() or Game.dead:
		station.set_lit(true)
		_busy = false
		return
	station.set_lit(true)
	Game.audio.play_2d(SFX_CLANK, -6.0)
	await get_tree().create_timer(0.36, false).timeout
	if not is_inside_tree() or Game.dead:
		_busy = false
		return

	# Вспышка 2: темно -> свет → в дальнем конце коридора стоит высокий силуэт!
	station.set_lit(false)
	var fig := Creatures.make_silhouette()
	station.add_child(fig)
	_temp_nodes.append(fig)
	fig.global_position = Vector3(far_x, 0.05, cor_z)
	fig.look_at(Vector3(p.global_position.x, 0.05, p.global_position.z), Vector3.UP)
	fig.set_eye_glow(2.6)
	await get_tree().create_timer(0.26, false).timeout
	if not is_inside_tree() or Game.dead:
		if is_instance_valid(fig):
			fig.queue_free()
		station.set_lit(true)
		_busy = false
		return
	station.set_lit(true)
	Game.audio.play_2d(SFX_SUB_DROP, 1.5)
	Game.player.shake(0.025, 0.2)
	await get_tree().create_timer(0.38, false).timeout
	if not is_inside_tree() or Game.dead:
		if is_instance_valid(fig):
			fig.queue_free()
		_busy = false
		return

	# Вспышка 3: темно (вакуум 0.16 с!) -> свет → силуэт в 1.9 м и БРОСАЕТСЯ в камеру!
	station.set_lit(false)
	if Game.audio != null:
		Game.audio.trigger_vacuum(0.8)
	if is_instance_valid(fig):
		fig.global_position = Vector3(near_x, 0.05, cor_z)
		fig.look_at(Vector3(p.global_position.x, 0.05, p.global_position.z), Vector3.UP)
		fig.set_eye_glow(4.5)
	await get_tree().create_timer(0.20, false).timeout
	if not is_inside_tree() or Game.dead:
		if is_instance_valid(fig):
			fig.queue_free()
		station.set_lit(true)
		_busy = false
		return

	station.set_lit(true)
	Game.audio.play_2d(SFX_SHRIEK_3, 4.0)
	Game.audio.play_2d(SFX_SCREAM, 2.5)
	Game.audio.play_2d(SFX_SUB_DROP, 3.0)
	if Game.player != null and Game.player.has_method(&"jolt_look_toward") and is_instance_valid(fig):
		Game.player.call(&"jolt_look_toward", fig.global_position + Vector3(0.0, 1.55, 0.0), 0.55)
	if Game.hud != null and Game.hud.has_method(&"trigger_jumpscare_flash"):
		Game.hud.call(&"trigger_jumpscare_flash", 0.96, 0.34, true)

	# Рывок 12 FPS на игрока
	if is_instance_valid(fig) and Game.player != null:
		var s_p := fig.global_position
		var e_p := s_p.lerp(Vector3(Game.player.global_position.x, 0.05, Game.player.global_position.z), 0.52)
		for i in range(4):
			if not is_instance_valid(fig):
				break
			fig.global_position = s_p.lerp(e_p, float(i + 1) / 4.0)
			fig.rotation.z = deg_to_rad(-16.0 if i % 2 == 0 else 16.0)
			await get_tree().create_timer(0.075, false).timeout

	# Финальный хлопок темноты -> пустой коридор
	station.set_lit(false)
	if is_instance_valid(fig):
		fig.queue_free()
	await get_tree().create_timer(0.32, false).timeout
	if is_inside_tree():
		station.set_lit(true)
		Director.force_relax(50.0, 35.0, "мигающий коридор")
	_global_scare_cd = 58.0
	_busy = false


# =============================================================================
# 4. «СМЕХ В ДВЕРНОМ ПРОЁМЕ И ЗАХЛОПЫВАНИЕ ДВЕРИ»
# =============================================================================

func _run_doorway_laugh() -> void:
	_busy = true
	var door_pos := Vector3(3.45, 0.05, 3.12)
	var fig := Creatures.make_silhouette()
	station.add_child(fig)
	_temp_nodes.append(fig)
	fig.global_position = Vector3(3.15, 0.05, 3.12)
	if Game.player != null:
		fig.look_at(Vector3(Game.player.global_position.x, 0.05, Game.player.global_position.z), Vector3.UP)
	fig.set_rest(&"Head", Vector3(0.05, 0.0, 0.42))
	fig.set_eye_glow(3.4)

	# Лампы дрогнули + близкий нервный смех прямо из проёма жилой
	station.flicker(0.35)
	var lp := Game.audio.play_3d(SFX_LAUGH_VOICES[1], door_pos + Vector3(0.0, 1.55, 0.0), 1.5, 10.0)
	if lp != null:
		lp.pitch_scale = 1.28
	Game.audio.play_3d(SFX_WHISPER_MANY_2, door_pos + Vector3(0.0, 1.5, 0.0), -1.0, 9.0)

	# Ждём, пока игрок повернётся к дверному проёму (или 3.2 с)
	var wt := 0.0
	while wt < 3.2 and is_inside_tree() and Game.player != null:
		if Game.player.is_looking_at(door_pos + Vector3(0.0, 1.45, 0.0), 34.0):
			break
		await get_tree().process_frame
		wt += get_process_delta_time()

	if not is_inside_tree() or Game.dead:
		if is_instance_valid(fig):
			fig.queue_free()
		_busy = false
		return

	# Рывок силуэта вбок + оглушительный грохот захлопывающейся двери прямо перед носом!
	Game.audio.play_2d(SFX_SHRIEK_4, 2.5)
	Game.audio.play_2d(SFX_SUB_DROP, 2.5)
	Game.audio.play_3d(SFX_GORE_HIT, door_pos + Vector3(0.0, 1.2, 0.0), 3.0, 12.0)
	if Game.hud != null and Game.hud.has_method(&"trigger_jumpscare_flash"):
		Game.hud.call(&"trigger_jumpscare_flash", 0.78, 0.22, false)
	if is_instance_valid(fig):
		var tw := create_tween()
		tw.tween_property(fig, "global_position", Vector3(2.2, 0.05, 4.2), 0.16)
	if station.has_method(&"slam_living_door"):
		station.call(&"slam_living_door")
	await get_tree().create_timer(0.20, false).timeout
	if is_instance_valid(fig):
		fig.queue_free()
	if is_inside_tree():
		Director.force_relax(38.0, 28.0, "смех в дверном проёме")
	_global_scare_cd = 48.0
	_busy = false


# =============================================================================
# 5. «СКРЕЖЕТ В СТЕКЛО И ЛИЦО ПРЯМО ЗА ОКНОМ»
# =============================================================================

func _tick_window_scare(delta: float) -> void:
	if _window_done:
		return
	var p := Game.player

	if not _window_armed:
		if _busy or _global_scare_cd > 0.0 or not _can_scare() or Director.in_calm_window():
			return
		if not Game.zone in [&"room", &"radio_room"]:
			return
		_window_cd -= delta
		if _window_cd <= 0.0 and not station.window_spots.is_empty():
			_arm_nearest_window()
		return

	_window_arm_life += delta
	if _window_arm_life > 38.0 or Game.is_outside():
		_window_armed = false
		_window_done = true
		return

	var glass: Vector3 = _window_spot.get("glass", Vector3.ZERO)
	if glass == Vector3.ZERO:
		_window_armed = false
		return

	var dist := p.global_position.distance_to(Vector3(glass.x, p.global_position.y, glass.z))
	if dist < 2.35 and p.is_looking_at(glass, 40.0) and not _busy:
		_detonate_window_scare()


func _arm_nearest_window() -> void:
	var p := Game.player
	var best: Dictionary = {}
	var best_d := 99.0
	for ws: Dictionary in station.window_spots:
		var g: Vector3 = ws.get("glass", Vector3.ZERO)
		var d := p.global_position.distance_to(Vector3(g.x, p.global_position.y, g.z))
		if d > 2.2 and d < 8.5 and d < best_d:
			best_d = d
			best = ws
	if best.is_empty():
		_window_cd = 15.0
		return

	_window_armed = true
	_window_spot = best
	_window_arm_life = 0.0
	var glass: Vector3 = best["glass"]
	_play_window_scratches(glass)


func _play_window_scratches(glass: Vector3) -> void:
	Game.audio.play_3d(SFX_CLAW_1, glass, 2.5, 11.0)
	await get_tree().create_timer(0.38, false).timeout
	if not is_inside_tree() or not _window_armed:
		return
	Game.audio.play_3d(SFX_CLAW_2, glass, 3.0, 11.0)
	await get_tree().create_timer(0.45, false).timeout
	if not is_inside_tree() or not _window_armed:
		return
	Game.audio.play_3d(SFX_CLAW_3, glass, 3.5, 11.0)
	Game.audio.play_3d(SFX_KNOCK, glass, 1.0, 11.0)


func _detonate_window_scare() -> void:
	_window_armed = false
	_window_done = true
	_busy = true
	var glass: Vector3 = _window_spot["glass"]
	var inward: Vector3 = _window_spot["inward"]

	# Резкий 0.14 с мёртвый вакуум перед ударом в стекло
	if Game.audio != null:
		Game.audio.trigger_vacuum(1.1)
	await get_tree().create_timer(0.14, false).timeout
	if not is_inside_tree() or Game.dead:
		_busy = false
		return

	# Тварь вплотную с внешней стороны стекла + холодная вспышка снаружи, чтобы силуэт пробил иней!
	var rig := Creatures.make_yrka()
	station.add_child(rig)
	_temp_nodes.append(rig)
	var out_pos := glass - inward * 0.34
	out_pos.y = glass.y - 1.46
	rig.global_position = out_pos
	rig.look_at(Vector3(glass.x + inward.x * 2.0, out_pos.y, glass.z + inward.z * 2.0), Vector3.UP)
	rig.twitch = 1.6
	rig.set_eye_glow(4.6)

	var cold_flash := Geo.omni(station, glass - inward * 0.65 + Vector3(0.0, 0.1, 0.0), 4.0, 5.5, Color(0.75, 0.88, 1.0))
	_temp_nodes.append(cold_flash)

	Game.audio.play_2d(SFX_SHRIEK_1, 4.0)
	Game.audio.play_3d(SFX_ICE_HIT, glass, 4.0, 10.0)
	Game.audio.play_2d(SFX_SUB_DROP, 3.0)
	if Game.player != null and Game.player.has_method(&"jolt_look_toward"):
		Game.player.call(&"jolt_look_toward", glass, 0.45)
	if Game.hud != null and Game.hud.has_method(&"trigger_jumpscare_flash"):
		Game.hud.call(&"trigger_jumpscare_flash", 0.94, 0.26, false)

	# 0.62 с вплотную за стеклом с судорогами -> резко уходит вниз под подоконник!
	for i in range(6):
		if not is_instance_valid(rig):
			break
		rig.rotation.z = deg_to_rad(14.0 if i % 2 == 0 else -14.0)
		await get_tree().create_timer(0.095, false).timeout

	if is_instance_valid(rig):
		var drop_tw := create_tween()
		drop_tw.tween_property(rig, "global_position:y", out_pos.y - 1.35, 0.14)
		await drop_tw.finished
		if is_instance_valid(rig):
			rig.queue_free()
	if is_instance_valid(cold_flash):
		cold_flash.queue_free()
	if is_inside_tree():
		Director.force_relax(44.0, 30.0, "лицо за окном")
	_global_scare_cd = 52.0
	_busy = false


# =============================================================================
# 6. «ЛОВУШКА В ТЁМНОМ САРАЕ ДЭС-8 + ГЛАЗА НА ЧЕРДАКЕ»
# =============================================================================

func _tick_shack_and_attic_scares(delta: float) -> void:
	if _busy or not _can_scare() or Game.night < 2:
		return

	# 6A. Ловушка в будке дизель-генератора (gen_shack)
	if not _shack_done:
		if Game.zone == &"gen_shack":
			_shack_dwell += delta
			if _shack_dwell >= 1.5:
				_shack_done = true
				_run_shack_trap()
				return
		else:
			_shack_dwell = 0.0

	# 6B. Силуэт и горящие глаза в балках чердака (attic)
	if not _attic_done:
		if Game.zone == &"attic":
			_attic_dwell += delta
			if _attic_dwell >= 1.1:
				_attic_done = true
				_run_attic_scare()
				return
		else:
			_attic_dwell = 0.0


func _run_shack_trap() -> void:
	_busy = true
	var shack_c := Vector3(14.5, 0.05, -13.5)
	var door_pos := shack_c + Vector3(0.0, 1.0, 1.34)

	# Дверь сарая с грохотом захлопывается за спиной + строб фонаря!
	if station.shack_door_open:
		station.set_shack_door_open(false)
	Game.audio.play_3d(SFX_DOOR, door_pos, 3.0, 10.0)
	Game.audio.play_3d(SFX_DOOR_RATTLE, door_pos, 2.0, 10.0)
	if Game.player != null:
		Game.player.shake(0.04, 0.3)
		if Game.player.has_method(&"trigger_flashlight_strobe"):
			Game.player.call(&"trigger_flashlight_strobe", 1.8)

	# Внутри сарая прямо перед закрытой дверью стоит фигура СПИНОЙ к игроку и покачивается
	var fig := Creatures.make_silhouette()
	station.add_child(fig)
	_temp_nodes.append(fig)
	var fig_pos := shack_c + Vector3(0.0, 0.05, 0.78)
	fig.global_position = fig_pos
	fig.look_at(Vector3(shack_c.x, 0.05, shack_c.z + 3.0), Vector3.UP)   # лицом к двери, спиной к игроку
	fig.twitch = 0.25
	fig.set_eye_glow(0.0)
	Game.audio.play_3d(SFX_BREATH_2, fig_pos + Vector3(0.0, 1.5, 0.0), 2.5, 6.0)

	# Ждём, пока игрок обернётся к двери (до 4.5 с)
	var wt := 0.0
	while wt < 4.5 and is_inside_tree() and Game.player != null and Game.zone == &"gen_shack":
		if Game.player.is_looking_at(fig_pos + Vector3(0.0, 1.45, 0.0), 38.0):
			break
		await get_tree().process_frame
		wt += get_process_delta_time()

	if not is_inside_tree() or Game.dead:
		if is_instance_valid(fig):
			fig.queue_free()
		_busy = false
		return

	# Голова фигуры резко сворачивается на 180° назад, вспыхивают глаза -> удар -> дверь распахивается в метель!
	if is_instance_valid(fig):
		fig.set_rest(&"Head", Vector3(0.0, PI, 0.32))
		fig.set_eye_glow(4.5)
	if Game.audio != null:
		Game.audio.trigger_vacuum(1.0)
	await get_tree().create_timer(0.14, false).timeout
	if not is_inside_tree():
		return

	Game.audio.play_2d(SFX_SCREAM, 3.8)
	Game.audio.play_2d(SFX_SUB_DROP, 3.0)
	if Game.hud != null and Game.hud.has_method(&"trigger_jumpscare_flash"):
		Game.hud.call(&"trigger_jumpscare_flash", 0.96, 0.34, true)
	await get_tree().create_timer(0.32, false).timeout

	if is_instance_valid(fig):
		fig.queue_free()
	if is_inside_tree():
		station.set_shack_door_open(true)
		Game.audio.play_3d(SFX_DOOR, door_pos, 2.0, 10.0)
		Director.force_relax(50.0, 35.0, "ловушка в сарае ДЭС-8")
	_global_scare_cd = 56.0
	_busy = false


func _run_attic_scare() -> void:
	_busy = true
	var start_p := Vector3(10.8, 2.95, 2.6)
	var end_p := Vector3(11.2, 2.95, 5.4)
	var fig := Creatures.make_silhouette()
	station.add_child(fig)
	_temp_nodes.append(fig)
	fig.global_position = start_p
	if Game.player != null:
		fig.look_at(Vector3(Game.player.global_position.x, 2.95, Game.player.global_position.z), Vector3.UP)
	fig.set_eye_glow(4.2)

	Game.audio.play_3d(SFX_WHISPER, start_p + Vector3(0.0, 1.3, 0.0), 2.5, 12.0)
	Game.audio.play_2d(SFX_SUB_DROP, 1.0)
	if Game.player != null and Game.player.has_method(&"trigger_flashlight_strobe"):
		Game.player.call(&"trigger_flashlight_strobe", 1.2)

	await get_tree().create_timer(0.55, false).timeout
	Game.audio.play_3d(SFX_BAREFOOT_2, start_p, 2.5, 12.0)
	# Стремительный рывок в сторону в 12 FPS за балки
	for i in range(5):
		if not is_instance_valid(fig) or not is_inside_tree():
			break
		fig.global_position = start_p.lerp(end_p, float(i + 1) / 5.0)
		await get_tree().create_timer(0.08, false).timeout
	if is_instance_valid(fig):
		fig.queue_free()
	_global_scare_cd = 36.0
	_busy = false


# =============================================================================
# 7. «АУДИО-ДАВЛЕНИЕ 24/7» (СУБ-ДРОН + ТЯЖЁЛЫЕ ШАГИ ПО ЧЕРДАКУ НАД ГОЛОВОЙ)
# =============================================================================

func _tick_audio_pressure(delta: float) -> void:
	# Тяжёлый низкий суб-дрон (нарастает в темноте, при высокой тревоге или близкой Ырке)
	var dread := 0.0
	if Director != null and Director.tension > 34.0:
		dread = maxf(dread, clampf((Director.tension - 34.0) / 52.0, 0.0, 1.0))
	if Game.is_home() and not station.lights_lit():
		dread = maxf(dread, 0.72)
	if Game.yrka != null and is_instance_valid(Game.yrka) and Game.yrka.enabled and Game.yrka.threat >= 32.0:
		dread = maxf(dread, clampf((Game.yrka.threat - 30.0) / 50.0, 0.45, 1.0))
	if _dark_cabin_armed and _dark_cabin_entered:
		dread = 1.0

	var target_db := lerpf(-48.0, -10.5, dread) if dread > 0.05 else -54.0
	_fade_drone(delta, target_db)

	# Тяжёлые шаги по чердаку прямо над головой дежурного
	if Game.is_home() and Game.zone != &"attic" and not _busy and not Director.in_calm_window():
		_attic_steps_cd -= delta
		if _attic_steps_cd <= 0.0 and (Director.tension >= 10.0 or not station.lights_lit()):
			_attic_steps_cd = Game.rng.randf_range(58.0, 110.0)
			_play_attic_overhead_steps()


func _fade_drone(delta: float, target_db: float) -> void:
	if _drone_player == null or not is_instance_valid(_drone_player):
		return
	if target_db > -46.0 and not _drone_player.playing:
		_drone_player.play()
	_drone_player.volume_db = lerpf(_drone_player.volume_db, target_db, minf(delta * 1.8, 1.0))
	if _drone_player.volume_db <= -49.0 and target_db <= -49.0 and _drone_player.playing:
		_drone_player.stop()


func _play_attic_overhead_steps() -> void:
	if Game.player == null:
		return
	var p := Game.player.global_position
	var start_x := clampf(p.x - 2.6, -1.5, 11.5)
	var end_x := clampf(p.x, -1.0, 12.0)
	var z_row := clampf(p.z, 0.8, 5.4)
	var step_sfx := [SFX_ROOF_STEP_1, SFX_ROOF_STEP_2, SFX_ROOF_STEP_3]
	# 5 медленных тяжёлых шагов подходят прямо над потолком и замирают ровно над головой игрока
	for i in range(5):
		if not is_inside_tree() or Game.dead or not Game.is_home():
			return
		var sx := lerpf(start_x, end_x, float(i) / 4.0)
		var pos := Vector3(sx, 3.18, z_row)
		Game.audio.play_3d(step_sfx[i % step_sfx.size()], pos, -3.5 + float(i) * 0.9, 12.0)
		await get_tree().create_timer(0.68, false).timeout
	if is_inside_tree() and Game.is_home():
		Game.audio.play_3d(SFX_CREAK_1, Vector3(end_x, 3.12, z_row), -1.0, 10.0)


# =============================================================================
# 8. «НЕРВНЫЙ СБОЙ ФОНАРЯ В ТЕМНОТЕ (50/50 ПАРАНОЙЯ)»
# =============================================================================

func _tick_paranoia_flashlight(delta: float) -> void:
	var p := Game.player
	if p == null or not p.flashlight_on() or Game.flash_charge <= 5.0:
		return
	var in_dark := Game.is_outside() or not station.lights_lit() or Game.zone in [&"attic", &"gen_shack", &"storage"]
	if not in_dark:
		return
	_strobe_paranoia_cd -= delta
	if _strobe_paranoia_cd <= 0.0:
		_strobe_paranoia_cd = Game.rng.randf_range(46.0, 96.0)
		if Director.tension >= 24.0 or not station.lights_lit():
			if p.has_method(&"trigger_flashlight_strobe"):
				p.call(&"trigger_flashlight_strobe", Game.rng.randf_range(0.9, 1.7))
			# В половине случаев рядом ничего нет (чистая паранойя!), в другой — шёпот сбоку в темноте
			if Game.rng.randf() < 0.50:
				var side := p.camera.global_basis.x * (1.0 if Game.rng.randf() < 0.5 else -1.0)
				Game.audio.play_3d(SFX_WHISPER, p.global_position + side * 3.2 + Vector3(0.0, 1.5, 0.0), -5.0, 8.0)


func _cleanup_temp_nodes() -> void:
	for n in _temp_nodes:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_temp_nodes.clear()

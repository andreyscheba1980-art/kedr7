class_name PrologueCity
extends Node
## Городской пролог «13 ноября 1983 · Свердловск, вечер перед выездом».
## Акт 1: Офис УГМС (415) → коридор, курилка, архив, приёмная Зои.
## Акт 2: Закрытая вербовка у Ветрова (420) — газета, ч/б фото с «Зенита», диалог, подписка.
## Акт 3: Пустое здание, сбой лифта, звонок на вахте + силуэт в стекле.
## Акт 4: Ночной Свердловск (живые уличные сценки, мысли, телефон-автомат, тень в арке) → Общежитие №4 → выезд.

signal finished

const SNOW := "res://assets/audio/step_snow_1.ogg"
const WOOD := ["res://assets/audio/step_wood_1.ogg", "res://assets/audio/step_wood_2.ogg", "res://assets/audio/step_wood_3.ogg"]
const RING := "res://assets/audio/buzzer_loop.ogg"
const DOOR_SFX := "res://assets/audio/door.ogg"
const CLANK_SFX := "res://assets/audio/clank.ogg"
const SUB_DROP := "res://assets/audio/sub_drop.ogg"
const RADIO_NOISE := "res://assets/audio/radio_anomaly.ogg"
const WHISPER := "res://assets/audio/whisper_loop.ogg"
const POST_SHADER := "res://assets/shaders/ps1_post.gdshader"
const HOME := Vector3(0.0, 0.0, 800.0)

var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _body: CharacterBody3D
var _env: Environment
var _snow: CPUParticles3D
var _wind: AudioStreamPlayer
var _amb_hum: AudioStreamPlayer

var mode := &"walk"   ## walk | doc | choice | locked
var _stage := &"office_415"
var _yaw := 0.0
var _pitch := 0.0
var _step_t := 0.0
var _esc_armed := 0.0
var _flags := {}
var _spots: Array[Dictionary] = []
var _active_spot: Dictionary = {}

var _lobby: Dictionary
var _f4: Dictionary
var _cab: Dictionary
var _wing: Dictionary

# Особые ноды для скримеров и атмосферы
var _office_lamp: OmniLight3D
var _office_desk_lamp: OmniLight3D
var _hall_lamps: Array[OmniLight3D] = []
var _lift_lamp: OmniLight3D
var _lobby_ghost: Node3D
var _lobby_flash: OmniLight3D
var _lobby_phone_ringing := false
var _ring_t := 0.0
var _booth_lamp: OmniLight3D
var _alley_lamps: Array[OmniLight3D] = []
var _alley_ghost: Node3D
var _street_triggers: Dictionary = {}

# HUD
var _hud: CanvasLayer
var _prompt: Label
var _sub: Label
var _sub_t := 0.0
var _goal: Label
var _fade: ColorRect
var _choice_box: PanelContainer
var _choice_labels: Array[Label] = []
var _choice_cb: Callable
var _choice_opts: Array = []
var _doc_ui: Control


func _ready() -> void:
	name = "PrologueCity"
	_build_view()
	_build_hud()
	_world = Node3D.new()
	_vp.add_child(_world)
	_build_env()

	EpBuild.city(_world)
	_lobby = EpBuild.lobby(_world)
	_f4 = EpBuild.floor4(_world)
	_cab = EpBuild.lift_cabin(_world)
	_wing = EpBuild.wing(_world)
	_build_dorm_home()
	_build_street_extras()
	_dress_interior()
	_dress_street()
	_build_walker()

	_wind = _loop("res://assets/audio/wind_loop.ogg", -22.0)
	_amb_hum = _loop("res://assets/audio/hum_loop.ogg", -28.0)

	var spawn415: Vector3 = _f4[&"415"]["center"] + Vector3(-1.0, 0.05, -0.8)
	_enter_walk(spawn415, deg_to_rad(-25.0))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_fade.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 2.0)
	_set_goal(&"pc.goal.sign_summary")
	_say(&"pc.intro", 7.0)


func _build_view() -> void:
	var container := SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = Settings.render_shrink()
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var post := ShaderMaterial.new()
	post.shader = load(POST_SHADER)
	container.material = post
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	holder.add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp = SubViewport.new()
	_vp.audio_listener_enable_3d = true
	_vp.msaa_3d = Settings.msaa()
	container.add_child(_vp)


func _build_env() -> void:
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.025, 0.032, 0.055)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.18, 0.22, 0.30)
	_env.ambient_light_energy = 0.42
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.04, 0.05, 0.08)
	_env.fog_density = 0.024
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = Settings.quality >= 1
	_env.glow_intensity = 0.45
	_env.glow_hdr_threshold = 0.85
	we.environment = _env
	_world.add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.38, 0.44, 0.62)
	moon.light_energy = 0.16
	moon.rotation = Vector3(deg_to_rad(-42), deg_to_rad(25), 0)
	_world.add_child(moon)

	_snow = CPUParticles3D.new()
	_snow.amount = 260
	_snow.lifetime = 3.2
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(14.0, 2.0, 14.0)
	_snow.direction = Vector3(0.25, -1.0, 0.15)
	_snow.spread = 18.0
	_snow.initial_velocity_min = 2.6
	_snow.initial_velocity_max = 4.4
	_snow.gravity = Vector3(0, -1.5, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.88, 0.90, 0.96, 0.65)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = sm
	_snow.mesh = q
	_world.add_child(_snow)


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.55)
	dot.size = Vector2(4, 4)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.position -= Vector2(2, 2)
	_hud.add_child(dot)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_fade)

	_prompt = _label(20, Color(0.95, 0.92, 0.85))
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -420
	_prompt.offset_right = 420
	_prompt.offset_top = 34
	_prompt.offset_bottom = 68
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_sub = _label(22, Color(0.96, 0.93, 0.85))
	_sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -560
	_sub.offset_right = 560
	_sub.offset_top = -195
	_sub.offset_bottom = -65
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_goal = _label(17, Color(0.92, 0.78, 0.45))
	_goal.position = Vector2(28, 24)

	_choice_box = UiKit.panel(Color(0.03, 0.04, 0.04, 0.88))
	_choice_box.visible = false
	_choice_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_choice_box.offset_left = -430
	_choice_box.offset_right = 430
	_choice_box.offset_top = -310
	_choice_box.offset_bottom = -170
	_hud.add_child(_choice_box)


func _label(sz: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", c)
	l.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override(&"shadow_offset_x", 2)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	_hud.add_child(l)
	return l


func _say(key: StringName, dur := 5.5, args: Array = []) -> void:
	_sub.text = Loc.t(key, args) if not args.is_empty() else Loc.t(key)
	_sub_t = dur


func _set_goal(key: StringName) -> void:
	_goal.text = Loc.t(key)


func _loop(path: String, vol: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.stream = AudioDirector.cached_stream(path)
	if a.stream is AudioStreamOggVorbis:
		(a.stream as AudioStreamOggVorbis).loop = true
	a.volume_db = vol
	add_child(a)
	a.play()
	return a


func _sfx(path: String, vol := 0.0, pitch := 1.0) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = AudioDirector.cached_stream(path)
	a.volume_db = vol
	a.pitch_scale = pitch
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


func _blink(then: Callable, dur := 0.7) -> void:
	mode = &"locked"
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, dur * 0.5)
	tw.tween_callback(then)
	tw.tween_property(_fade, "color:a", 0.0, dur * 0.5)
	tw.tween_callback(func() -> void:
		if mode == &"locked":
			mode = &"walk")


func _build_walker() -> void:
	_body = CharacterBody3D.new()
	_body.collision_mask = Geo.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	_body.add_child(cs)
	_world.add_child(_body)
	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = Settings.fov
	_body.add_child(_cam)
	_cam.position = Vector3(0, 1.62, 0)


func _enter_walk(at: Vector3, yaw: float) -> void:
	_body.global_position = at
	_yaw = yaw
	_pitch = 0.0
	_body.rotation.y = _yaw
	_cam.rotation = Vector3.ZERO
	mode = &"walk"


func _spot(pos: Vector3, radius: float, text: Variant, on_use: Callable) -> Dictionary:
	var d := {"pos": pos, "r": radius, "text": text, "use": on_use, "enabled": true}
	_spots.append(d)
	return d


func _person(pos: Vector3, yaw: float, coat: Color, hair: Color, sit := false, talk_key: StringName = &"") -> Node3D:
	var o := {"coat": coat, "skin": Color(0.76, 0.60, 0.50), "hair": hair, "sit": sit, "hat": &"none"}
	var rig := CreatureRig.new()
	rig.build_human(o)
	rig.position = pos
	rig.rotation.y = yaw
	_world.add_child(rig)
	if not sit:
		Geo.collider(_world, Vector3(0.5, 1.7, 0.5), pos + Vector3(0, 0.85, 0))
	if talk_key != &"":
		var name_key := StringName(String(talk_key) + ".name")
		var spot := {"idx": 0}
		_spot(pos + Vector3(0, 1.2, 0), 2.3, func() -> String:
			return Loc.t(&"ep.p.talk", [Loc.t(name_key)]), func() -> void:
			var count := 0
			while Loc.has_key(StringName("%s.%d" % [talk_key, count + 1])):
				count += 1
			if count <= 0:
				return
			var idx: int = int(spot["idx"]) % count
			spot["idx"] = idx + 1
			rig.talk = 4.2
			_say(StringName("%s.%d" % [talk_key, idx + 1]), 6.0))
	return rig


func _desk(at: Vector3, yaw := 0.0, lamp := false) -> OmniLight3D:
	var wood := EpBuild.surf(3, Color(0.40, 0.25, 0.14), Color(0.28, 0.17, 0.09))
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	_world.add_child(root)
	Geo.block(root, Vector3(1.5, 0.06, 0.78), Vector3(0, 0.75, 0), wood, true)
	for sx: float in [-0.65, 0.65]:
		for sz: float in [-0.30, 0.30]:
			Geo.block(root, Vector3(0.07, 0.72, 0.07), Vector3(sx, 0.36, sz), wood, false)
	var l: OmniLight3D = null
	if lamp:
		Geo.cylinder(root, 0.08, 0.04, Vector3(-0.45, 0.80, -0.15), EpBuild.mat(Color(0.18, 0.2, 0.19)), false)
		Geo.cylinder(root, 0.02, 0.28, Vector3(-0.45, 0.94, -0.15), EpBuild.mat(Color(0.25, 0.25, 0.22)), false)
		Geo.cylinder(root, 0.14, 0.12, Vector3(-0.45, 1.08, -0.15), EpBuild.glow_mat(Color(0.35, 0.72, 0.38), 1.4), false)
		l = Geo.omni(root, Vector3(-0.45, 1.15, -0.15), 5.5, 1.35, Color(0.95, 0.86, 0.56))
		l.shadow_enabled = false
	return l


func _dress_interior() -> void:
	# 1. Кабинет 415 — рабочее место Виктора Мальцева
	var r415: Dictionary = _f4[&"415"]
	var c415: Vector3 = r415["center"]
	_desk(c415 + Vector3(0.0, 0.0, 0.8), 0.0, true)
	var doc_paper := Geo.block(_world, Vector3(0.34, 0.015, 0.25), c415 + Vector3(0.12, 0.79, 0.8), EpBuild.mat(Color(0.88, 0.84, 0.75)), false)
	doc_paper.name = "SummaryPaper"
	_person(c415 + Vector3(-1.7, 0.0, 0.3), deg_to_rad(55.0), Color(0.26, 0.28, 0.32), Color(0.35, 0.25, 0.16), false, &"pc.npc.kostya")

	var sign_spot: Dictionary = {}
	sign_spot = _spot(c415 + Vector3(0.12, 0.9, 0.8), 2.1, "pc.p.sign_summary", func() -> void:
		if _flags.get("summary_signed", false):
			return
		_flags["summary_signed"] = true
		sign_spot["enabled"] = false
		_sfx(CLANK_SFX, -10.0, 1.4)
		_say(&"pc.summary_done", 6.0)
		_set_goal(&"pc.goal.go_420"))

	# 2. Коридор 4-го этажа: курилка у окна, Нина Павловна в 418, Зоя у приёмной 420
	_person(EpBuild.FLOOR4 + Vector3(-7.0, 0.0, -0.7), deg_to_rad(-30.0), Color(0.28, 0.30, 0.28), Color(0.22, 0.18, 0.14), false, &"pc.npc.smokers")
	_person(EpBuild.FLOOR4 + Vector3(-5.9, 0.0, -0.5), deg_to_rad(135.0), Color(0.24, 0.26, 0.30), Color(0.40, 0.35, 0.28), false, &"pc.npc.smokers")

	var r418: Dictionary = _f4[&"418"]
	_desk(r418["center"] + Vector3(0.0, 0.0, -0.8), PI, true)
	_person(r418["center"] + Vector3(0.0, 0.0, -1.6), 0.0, Color(0.38, 0.30, 0.32), Color(0.65, 0.63, 0.62), true, &"pc.npc.nina")
	_spot(r418["center"] + Vector3(0.4, 0.9, -0.8), 2.2, "pc.p.read_archive", func() -> void:
		_open_text_doc([Loc.t(&"pc.archive.1"), Loc.t(&"pc.archive.2")]))

	# Приёмная перед 420 — Зоя за столом
	_desk(EpBuild.FLOOR4 + Vector3(3.2, 0.0, 0.85), PI, true)
	_person(EpBuild.FLOOR4 + Vector3(3.2, 0.0, 1.15), PI, Color(0.44, 0.32, 0.34), Color(0.36, 0.22, 0.14), true, &"pc.npc.zoya")

	# 3. Кабинет 420 — Полковник Ветров, папка дела на столе
	var r420: Dictionary = _f4[&"420"]
	var c420: Vector3 = r420["center"]
	_office_desk_lamp = _desk(c420 + Vector3(0.0, 0.0, 1.0), 0.0, true)
	_office_lamp = Geo.omni(_world, c420 + Vector3(0.0, 2.8, 0.0), 6.0, 0.55, Color(0.95, 0.88, 0.72))
	_office_lamp.shadow_enabled = false
	Geo.block(_world, Vector3(0.38, 0.03, 0.28), c420 + Vector3(0.05, 0.79, 0.95), EpBuild.mat(Color(0.36, 0.27, 0.18)), false)
	_person(c420 + Vector3(0.0, 0.0, 1.8), PI, Color(0.16, 0.18, 0.15), Color(0.55, 0.55, 0.56), true, &"")

	var folder_spot: Dictionary = {}
	folder_spot = _spot(c420 + Vector3(0.05, 0.9, 0.95), 2.5, "pc.p.open_dossier", func() -> void:
		if not _flags.get("summary_signed", false):
			_say(&"pc.need_summary_first", 4.5)
			return
		if _flags.get("dossier_signed", false):
			return
		folder_spot["enabled"] = false
		_open_vetrov_dossier())

	# 4. Лифт на 4-м и 1-м этаже
	_spot(_f4["lift"], 2.3, "pc.p.lift_down", func() -> void:
		if not _flags.get("dossier_signed", false):
			_say(&"pc.need_vetrov_first", 4.5)
			return
		_sfx(DOOR_SFX, -6.0, 1.3)
		_blink(func() -> void:
			_enter_walk(_cab["spawn"], PI)
			(_cab["indicator"] as Label3D).text = "4"
			_ride_down_elevator(), 0.7))

	# 5. Холл 1-го этажа — телефон в будке постового + призрак в стекле + выход наружу
	_lobby_flash = Geo.omni(_world, EpBuild.LOBBY + Vector3(0.0, 2.2, 11.2), 10.0, 0.0, Color(0.85, 0.90, 1.0))
	_lobby_flash.shadow_enabled = false
	var g := CreatureRig.new()
	g.build_human({"coat": Color(0.08, 0.09, 0.09), "skin": Color(0.55, 0.58, 0.62), "hair": Color(0.08, 0.08, 0.08), "sit": false, "hat": &"ushanka"})
	g.position = EpBuild.LOBBY + Vector3(0.4, 0.0, 10.4)
	g.rotation.y = PI
	g.visible = false
	_world.add_child(g)
	_lobby_ghost = g

	var phone_spot: Dictionary = {}
	phone_spot = _spot(_lobby["guard"], 2.4, func() -> String:
		return Loc.t(&"pc.p.answer_phone") if _lobby_phone_ringing else "", func() -> void:
		if not _lobby_phone_ringing:
			return
		_lobby_phone_ringing = false
		phone_spot["enabled"] = false
		_trigger_lobby_scare())

	_spot(_lobby["spawn"] + Vector3(0.0, 1.2, 3.2), 2.5, "pc.p.exit_building", func() -> void:
		if _lobby_phone_ringing:
			_say(&"pc.phone_still_ringing", 3.5)
			return
		_sfx(DOOR_SFX, -4.0)
		_blink(func() -> void:
			_enter_walk(EpBuild.KGB_DOOR + Vector3(-2.5, 0.05, 0.0), deg_to_rad(90.0))
			_stage = &"street"
			_set_goal(&"pc.goal.walk_home")
			_say(&"pc.street.start", 6.5)))


func _open_vetrov_dossier() -> void:
	mode = &"doc"
	_sub.text = ""
	var ui := PrologueDossierUI.new()
	_doc_ui = ui
	_hud.add_child(ui)
	ui.signed.connect(func() -> void:
		_doc_ui = null
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_after_dossier_signed())


func _after_dossier_signed() -> void:
	mode = &"choice"
	_say(&"pc.vetrov.ask", 14.0)
	_ask_choice([&"pc.vetrov.opt1", &"pc.vetrov.opt2", &"pc.vetrov.opt3"], func(pick: int) -> void:
		var reply := &"pc.vetrov.rep1" if pick == 0 else (&"pc.vetrov.rep2" if pick == 1 else &"pc.vetrov.rep3")
		_say(reply, 7.5)
		_flags["dossier_signed"] = true
		_stage = &"leave_building"
		_set_goal(&"pc.goal.go_down")
		mode = &"walk"
		# Первый тихий сбой: мигает лампа + щелчок телефона
		if _office_desk_lamp != null:
			var tw := create_tween()
			tw.tween_interval(1.6)
			tw.tween_callback(func() -> void: _sfx(RADIO_NOISE, -12.0, 0.9))
			tw.tween_property(_office_desk_lamp, "light_energy", 0.05, 0.08)
			tw.tween_property(_office_desk_lamp, "light_energy", 1.35, 0.14)
		# Приглушаем свет в коридоре — рабочий день кончился
		if _office_lamp != null:
			_office_lamp.light_energy = 0.22)


func _ask_choice(keys: Array, on_pick: Callable) -> void:
	_choice_opts = keys
	_choice_cb = on_pick
	for c in _choice_box.get_children():
		c.queue_free()
	_choice_labels.clear()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_choice_box.add_child(col)
	for i in keys.size():
		var l := UiKit.label("[%d] %s" % [i + 1, Loc.t(keys[i])], 16)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override(&"font_color", Color(0.95, 0.85, 0.55) if i == 0 else Color(0.86, 0.84, 0.78))
		col.add_child(l)
		_choice_labels.append(l)
	_choice_box.visible = true


func _pick_choice(idx: int) -> void:
	if mode != &"choice" or idx < 0 or idx >= _choice_opts.size():
		return
	_choice_box.visible = false
	var cb := _choice_cb
	_choice_cb = Callable()
	if cb.is_valid():
		cb.call(idx)


func _open_text_doc(pages: Array) -> void:
	mode = &"doc"
	var packed := PackedStringArray()
	for p in pages:
		packed.append(String(p))
	var dv := DocView.sheet(packed, true)
	_doc_ui = dv
	_hud.add_child(dv)
	dv.closed.connect(func() -> void:
		if _doc_ui != null and is_instance_valid(_doc_ui):
			_doc_ui.queue_free()
		_doc_ui = null
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		mode = &"walk")


func _ride_down_elevator() -> void:
	mode = &"locked"
	_sfx(CLANK_SFX, -6.0, 0.85)
	_say(&"pc.lift.moving", 3.0)
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_callback(func() -> void:
		_sfx(RADIO_NOISE, -6.0, 0.8)
		_say(&"pc.lift.whisper", 3.2)
		if _cab.has("lamp"):
			(_cab["lamp"] as OmniLight3D).light_energy = 0.03)
	tw.tween_interval(1.4)
	tw.tween_callback(func() -> void:
		if _cab.has("lamp"):
			(_cab["lamp"] as OmniLight3D).light_energy = 1.2
		(_cab["indicator"] as Label3D).text = "1"
		_sfx(CLANK_SFX, -4.0, 1.1)
		_blink(func() -> void:
			_enter_walk(_lobby["lift"] + Vector3(0, 0.05, 1.8), 0.0)
			(_lobby["gate"] as StaticBody3D).collision_layer = 0
			(_lobby["pole"] as Node3D).rotation.z = deg_to_rad(-80.0)
			_lobby_phone_ringing = true
			_set_goal(&"pc.goal.answer_lobby_phone")
			_say(&"pc.lobby.ringing", 5.0), 0.7))


func _trigger_lobby_scare() -> void:
	mode = &"locked"
	_say(&"pc.lobby.own_voice", 4.5)
	_sfx(SUB_DROP, -2.0, 0.95)
	_sfx(WHISPER, -6.0, 1.0)
	if _lobby_ghost != null:
		_lobby_ghost.visible = true
	if _lobby_flash != null:
		_lobby_flash.light_energy = 3.2
	var tw := create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(func() -> void:
		if _lobby_ghost != null:
			_lobby_ghost.visible = false
		if _lobby_flash != null:
			_lobby_flash.light_energy = 0.0
		_say(&"pc.lobby.after_scare", 5.5)
		_set_goal(&"pc.goal.go_outside")
		mode = &"walk")


func _build_street_extras() -> void:
	# Телефонная будка у остановки (z = -170)
	var bx := -(EpBuild.ROAD_HALF + 2.6)
	var bz := -170.0
	var frame_m := EpBuild.mat(Color(0.58, 0.16, 0.14))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.65, 0.72, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for sx: float in [-0.48, 0.48]:
		for sz: float in [-0.48, 0.48]:
			Geo.block(_world, Vector3(0.06, 2.2, 0.06), Vector3(bx + sx, 1.1, bz + sz), frame_m, true)
	Geo.block(_world, Vector3(1.06, 0.12, 1.06), Vector3(bx, 2.24, bz), frame_m, false)
	Geo.block(_world, Vector3(0.92, 1.9, 0.03), Vector3(bx, 1.1, bz - 0.48), glass, false)
	_booth_lamp = Geo.omni(_world, Vector3(bx, 2.05, bz), 5.0, 1.1, Color(1.0, 0.82, 0.55))
	_booth_lamp.shadow_enabled = false

	# Фонари в тёмном переулке/участке (z = -85..-60) для скримера #3
	for z_off: float in [-86.0, -64.0]:
		var lx := -(EpBuild.ROAD_HALF + 1.0)
		var l := Geo.omni(_world, Vector3(lx + 1.8, 6.2, z_off), 14.0, 1.4, Color(1.0, 0.62, 0.28))
		l.shadow_enabled = false
		_alley_lamps.append(l)

	var ag := CreatureRig.new()
	ag.build_human({"coat": Color(0.05, 0.05, 0.06), "skin": Color(0.4, 0.42, 0.45), "hair": Color(0.05, 0.05, 0.05), "sit": false, "hat": &"none"})
	ag.position = Vector3(-(EpBuild.ROAD_HALF + 3.2), 0.0, -72.0)
	ag.rotation.y = deg_to_rad(85.0)
	ag.visible = false
	_world.add_child(ag)
	_alley_ghost = ag

	# Дверь и крыльцо общежития в конце проспекта (z = 8.0)
	var hx := -(EpBuild.ROAD_HALF + 5.5)
	var hz := 8.0
	var brick := EpBuild.surf(0, Color(0.45, 0.42, 0.39))
	Geo.block(_world, Vector3(8.0, 9.0, 8.0), Vector3(hx - 3.5, 4.5, hz), brick, true)
	Geo.block(_world, Vector3(1.5, 2.4, 0.14), Vector3(hx + 0.52, 1.2, hz), EpBuild.mat(Color(0.24, 0.15, 0.10)), false)
	var dl := Geo.omni(_world, Vector3(hx + 1.2, 2.7, hz), 6.0, 1.3, Color(1.0, 0.78, 0.45))
	dl.shadow_enabled = false
	_spot(Vector3(hx + 1.3, 1.2, hz), 2.4, "pc.p.enter_home", func() -> void:
		_sfx(DOOR_SFX, -4.0)
		_blink(func() -> void:
			_enter_walk(HOME + Vector3(0.0, 0.05, 2.0), 0.0)
			_stage = &"home"
			_set_goal(&"pc.goal.pack_home")
			_say(&"pc.home.enter", 5.5)))


func _dress_street() -> void:
	# 1. Двое мужиков у «Москвича»/«Волги» на z = -150 (вечерняя возня с мотором)
	_person(Vector3(-(EpBuild.ROAD_HALF - 0.2), 0.0, -148.5), deg_to_rad(-110.0), Color(0.22, 0.24, 0.20), Color(0.25, 0.2, 0.15), false, &"pc.npc.car_men")
	_person(Vector3(-(EpBuild.ROAD_HALF - 0.5), 0.0, -151.8), deg_to_rad(-40.0), Color(0.32, 0.28, 0.24), Color(0.18, 0.15, 0.12), false, &"pc.npc.car_men")

	# 2. Телефон-автомат на z = -170
	var booth_spot: Dictionary = {}
	booth_spot = _spot(Vector3(-(EpBuild.ROAD_HALF + 2.6), 1.1, -170.0), 2.3, "pc.p.payphone", func() -> void:
		if _flags.get("payphone_done", false):
			return
		_flags["payphone_done"] = true
		booth_spot["enabled"] = false
		_sfx(RADIO_NOISE, -5.0, 0.85)
		_sfx(SUB_DROP, -4.0, 1.1)
		_say(&"pc.street.payphone_voice", 5.5)
		if _booth_lamp != null:
			_booth_lamp.light_energy = 0.0)

	# 3. Бабушки у остановки z = -120
	_person(Vector3(-(EpBuild.ROAD_HALF + 2.8), 0.0, -119.2), deg_to_rad(70.0), Color(0.36, 0.30, 0.28), Color(0.75, 0.74, 0.72), true, &"pc.npc.babushki")
	_person(Vector3(-(EpBuild.ROAD_HALF + 2.8), 0.0, -120.7), deg_to_rad(100.0), Color(0.28, 0.34, 0.38), Color(0.68, 0.68, 0.70), true, &"pc.npc.babushki")

	# 4. Мужик с собакой у z = -92
	_person(Vector3(-(EpBuild.ROAD_HALF + 2.2), 0.0, -92.0), deg_to_rad(15.0), Color(0.25, 0.22, 0.20), Color(0.2, 0.16, 0.12), false, &"pc.npc.dog_man")

	# 5. Работяга у киоска на z = -34
	_person(Vector3(-(EpBuild.ROAD_HALF + 2.4), 0.0, -34.0), deg_to_rad(85.0), Color(0.30, 0.32, 0.28), Color(0.45, 0.35, 0.25), false, &"pc.npc.drunk")


func _build_dorm_home() -> void:
	var c := HOME
	var wall_m := EpBuild.surf(0, Color(0.64, 0.60, 0.52))
	var floor_m := EpBuild.surf(3, Color(0.42, 0.28, 0.16), Color(0.28, 0.18, 0.10))
	Geo.block(_world, Vector3(6.0, 0.2, 6.0), c + Vector3(0, -0.1, 0), floor_m, true)
	Geo.block(_world, Vector3(6.0, 0.2, 6.0), c + Vector3(0, 2.9, 0), wall_m, true)
	EpBuild.wall(_world, Vector3(6.0, 2.8, 0.2), c + Vector3(0, 1.4, -3.0), wall_m)
	EpBuild.wall(_world, Vector3(6.0, 2.8, 0.2), c + Vector3(0, 1.4, 3.0), wall_m)
	EpBuild.wall(_world, Vector3(0.2, 2.8, 6.0), c + Vector3(-3.0, 1.4, 0), wall_m)
	EpBuild.wall(_world, Vector3(0.2, 2.8, 6.0), c + Vector3(3.0, 1.4, 0), wall_m)

	# Дверь в спальню (тихо спят жена и дочка)
	Geo.block(_world, Vector3(0.95, 2.1, 0.08), c + Vector3(-1.4, 1.05, -2.85), EpBuild.mat(Color(0.48, 0.36, 0.24)), false)
	_desk(c + Vector3(1.1, 0.0, -1.6), 0.0, true)

	# Семейное фото, записка Лены и рюкзак на стуле
	Geo.block(_world, Vector3(0.20, 0.15, 0.03), c + Vector3(0.85, 0.85, -1.7), EpBuild.mat(Color(0.82, 0.80, 0.75)), false)
	Geo.block(_world, Vector3(0.25, 0.015, 0.20), c + Vector3(1.25, 0.79, -1.6), EpBuild.mat(Color(0.92, 0.90, 0.82)), false)
	Geo.block(_world, Vector3(0.42, 0.55, 0.30), c + Vector3(-1.8, 0.45, 0.2), EpBuild.mat(Color(0.26, 0.32, 0.22)), true)

	_spot(c + Vector3(0.85, 0.9, -1.7), 1.9, "pc.p.home_photo", func() -> void:
		_say(&"pc.home.photo_thought", 5.5))

	_spot(c + Vector3(1.25, 0.9, -1.6), 1.9, "pc.p.home_note", func() -> void:
		_flags["home_note_read"] = true
		_open_text_doc([Loc.t(&"pc.home.lena_note")]))

	_spot(c + Vector3(-1.8, 0.7, 0.2), 2.1, "pc.p.pack_bag", func() -> void:
		if not _flags.get("home_note_read", false):
			_say(&"pc.home.read_note_first", 4.0)
			return
		_finish_to_crawler())


func _finish_to_crawler() -> void:
	mode = &"locked"
	_sfx(CLANK_SFX, -6.0, 0.9)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 1.8)
	tw.tween_callback(func() -> void:
		_say(&"pc.outro_transition", 3.5))
	tw.tween_interval(2.6)
	tw.tween_callback(_finish)


func _finish() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and mode == &"walk":
		var sens := 0.0022 * Settings.mouse_sens
		var ys := -1.0 if Settings.invert_y else 1.0
		_yaw -= event.relative.x * sens
		_pitch = clampf(_pitch - event.relative.y * sens * ys, -1.3, 1.3)
		return

	if mode == &"choice":
		if event is InputEventKey and event.pressed:
			var kc := (event as InputEventKey).keycode
			if kc == KEY_1:
				_pick_choice(0)
			elif kc == KEY_2:
				_pick_choice(1)
			elif kc == KEY_3:
				_pick_choice(2)
		return

	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		if mode == &"doc":
			return
		if _esc_armed > 0.0:
			_finish()
		else:
			_esc_armed = 3.0
			_say(&"pc.skip_hint", 3.0)
		return

	if mode == &"walk" and event.is_action_pressed(&"interact"):
		if not _active_spot.is_empty() and _active_spot.get("enabled", true):
			(_active_spot["use"] as Callable).call()


func _process(delta: float) -> void:
	_sub_t -= delta
	if _sub_t <= 0.0:
		_sub.text = ""
	_esc_armed = maxf(_esc_armed - delta, 0.0)

	if _snow != null and _cam != null:
		_snow.global_position = _cam.global_position + Vector3(0, 6.0, 0)
		_snow.visible = _cam.global_position.z < 100.0
	_env.fog_density = 0.024 if _cam.global_position.z < 100.0 else 0.002
	if _wind != null:
		_wind.volume_db = -22.0 if _cam.global_position.z < 100.0 else -65.0
	if _amb_hum != null:
		_amb_hum.volume_db = -60.0 if _cam.global_position.z < 100.0 else -28.0

	if _lobby_phone_ringing:
		_ring_t += delta
		if fmod(_ring_t, 2.8) < delta:
			_sfx(RING, -7.0, 1.3)

	if mode == &"walk":
		_walk(delta)
		_check_street_events()
	_update_prompt()


func _walk(delta: float) -> void:
	_body.rotation.y = _yaw
	_cam.rotation.x = _pitch
	var inp := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var dir := (_body.global_transform.basis * Vector3(inp.x, 0, inp.y))
	dir.y = 0.0
	var spd := 3.6 if Input.is_action_pressed(&"sprint") else 2.5
	if dir.length_squared() > 0.001:
		dir = dir.normalized()
		_body.velocity = dir * spd
		_step_t -= delta * (spd / 2.5)
		if _step_t <= 0.0:
			_step_t = 0.45
			var sfx_path: String = SNOW if _body.global_position.z < 100.0 else WOOD[randi() % WOOD.size()]
			_sfx(sfx_path, -13.0, randf_range(0.92, 1.08))
	else:
		_body.velocity = Vector3.ZERO
	_body.move_and_slide()
	_body.global_position.y = 0.05


func _check_street_events() -> void:
	if _stage != &"street":
		return
	var z := _body.global_position.z
	if z > -225.0 and not _street_triggers.has("t1"):
		_street_triggers["t1"] = true
		_say(&"pc.street.thought1", 5.5)
	elif z > -186.0 and not _street_triggers.has("t_ring"):
		_street_triggers["t_ring"] = true
		_sfx(RING, -6.0, 1.25)
		_say(&"pc.street.payphone_ring", 4.5)
	elif z > -108.0 and not _street_triggers.has("t2"):
		_street_triggers["t2"] = true
		_say(&"pc.street.thought2", 5.5)
	elif z > -82.0 and not _street_triggers.has("t_alley"):
		_street_triggers["t_alley"] = true
		_trigger_alley_scare()
	elif z > -20.0 and not _street_triggers.has("t3"):
		_street_triggers["t3"] = true
		_say(&"pc.street.thought3", 5.5)


func _trigger_alley_scare() -> void:
	for l in _alley_lamps:
		l.light_energy = 0.0
	_sfx(CLANK_SFX, -6.0, 0.7)
	_sfx(SUB_DROP, -4.0, 1.0)
	if _alley_ghost != null:
		_alley_ghost.visible = true
	_say(&"pc.street.alley_scare", 4.5)
	var tw := create_tween()
	tw.tween_interval(1.3)
	tw.tween_callback(func() -> void:
		if _alley_ghost != null:
			_alley_ghost.visible = false)


func _update_prompt() -> void:
	_active_spot = {}
	_prompt.text = ""
	if mode != &"walk":
		return
	var best := 1e9
	var cp := _cam.global_position
	for s: Dictionary in _spots:
		if not s.get("enabled", true):
			continue
		var d := cp.distance_to(s["pos"])
		if d < float(s["r"]) and d < best:
			best = d
			_active_spot = s
	if not _active_spot.is_empty():
		var tv: Variant = _active_spot["text"]
		_prompt.text = tv.call() if tv is Callable else Loc.t(tv)

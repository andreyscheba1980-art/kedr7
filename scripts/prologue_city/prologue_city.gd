class_name PrologueCity
extends Node
## Часть I: «13 ноября 1983 · Свердловск, вечер перед выездом».
## Акт 1: Освещённый кабинет 415 (сводка, синоптическая карта, телетайп, настольная ёлочка, Костя) → коридор, курилка, архив 418, приёмная Зои.
## Акт 2: Закрытая вербовка у Ветрова (420) — газета, ч/б фото с «Зенита», диалог, подписка.
## Акт 3: Опустевший 4-й этаж, сбой лифта с красным аварийным светом, звонок на вахте + ёлка в холле + силуэт за стеклом.
## Акт 4: Ночной предновогодний Свердловск (гирлянды, живые бытовые сценки, шаги в такт за спиной, пёс у арки, телефон-автомат, тень в подворотне, киоск «Союзпечать») → Общежитие №4 → Часть II (вездеход).

signal finished
signal aborted

const SNOW_STEPS: Array[String] = [
	"res://assets/audio/step_snow_1.ogg",
	"res://assets/audio/step_snow_2.ogg",
	"res://assets/audio/step_snow_3.ogg",
	"res://assets/audio/step_snow_4.ogg",
]
const WOOD_STEPS: Array[String] = [
	"res://assets/audio/step_wood_1.ogg",
	"res://assets/audio/step_wood_2.ogg",
	"res://assets/audio/step_wood_3.ogg",
]
const RING := "res://assets/audio/buzzer_loop.ogg"
const DOOR_SFX := "res://assets/audio/door.ogg"
const DOOR_HANDLE := "res://assets/sfx/door_handle.ogg"
const CLANK_SFX := "res://assets/audio/clank.ogg"
const SUB_DROP := "res://assets/audio/sub_drop.ogg"
const RADIO_NOISE := "res://assets/audio/radio_anomaly.ogg"
const WHISPER := "res://assets/audio/whisper.ogg"
const WHISPER_MANY := "res://assets/sfx/whisper_many.ogg"
const BREATH_CLOSE := "res://assets/sfx/breath_close.ogg"
const SHRIEK := "res://assets/audio/shriek.ogg"
const DOG_BARK := "res://assets/sfx/dog_bark.ogg"
const DOG_GROWL := "res://assets/sfx/dog_growl.ogg"
const ENGINE_FAIL := "res://assets/sfx/buran_fail.ogg"
const MORSE_FAR := "res://assets/sfx/radio_morse_far.ogg"
const PAPER_PICK := "res://assets/sfx/paper_pick.wav"
const CLOCK_TICK := "res://assets/audio/clock_tick.ogg"
const WIND_LOOP := "res://assets/audio/wind_loop.ogg"
const HUM_LOOP := "res://assets/audio/hum_loop.ogg"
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

var mode: StringName = &"locked"   ## walk | doc | choice | locked
var _stage: StringName = &"office_415"
var _yaw: float = 0.0
var _pitch: float = 0.0
var _step_t: float = 0.0
var _time_acc: float = 0.0
var _cam_jolt: float = 0.0
var _flags: Dictionary = {}
var _spots: Array[Dictionary] = []
var _active_spot: Dictionary = {}
var _npcs: Array[Dictionary] = []   ## {"node": Node3D, "rig": CreatureRig, "base_yaw": float, "sit": bool}

var _lobby: Dictionary = {}
var _f4: Dictionary = {}
var _cab: Dictionary = {}
var _wing: Dictionary = {}

# Освещение, декорации и скримеры
var _office415_lamp: OmniLight3D
var _office_lamp: OmniLight3D
var _office_desk_lamp: OmniLight3D
var _hall_lamps: Array[OmniLight3D] = []
var _way_lamps: Dictionary = {}            ## StringName -> OmniLight3D (подсветка текущей двери)
var _flicker_lamp: OmniLight3D
var _lift_lamp: OmniLight3D
var _lift_red_lamp: OmniLight3D
var _lobby_ghost: Node3D
var _lobby_flash: OmniLight3D
var _lobby_phone_ringing: bool = false
var _ring_t: float = 0.0
var _booth_lamp: OmniLight3D
var _alley_lamps: Array[OmniLight3D] = []
var _alley_ghost: Node3D
var _smokers_nodes: Array[Node3D] = []
var _street_triggers: Dictionary = {}
var _morse_t: float = 4.5
var _car_crank_t: float = 2.0
var _home_tick_t: float = 0.0
var _stalk_was_moving: bool = false
var _stalk_echo_cd: float = 0.0

# Новогодние гирлянды (живое мерцание и покраснение в холле)
var _ny_bulbs: Array[Dictionary] = []      ## {"mat": StandardMaterial3D, "col": Color, "phase": float, "lobby": bool}
var _lobby_tree_red: bool = false
var _lobby_tree_light: OmniLight3D

# HUD
var _hud: CanvasLayer
var _dot: ColorRect
var _prompt: Label
var _sub: Label
var _sub_t: float = 0.0
var _goal: Label
var _fade: ColorRect
var _scare_flash: ColorRect
var _intro_box: VBoxContainer
var _intro_part: Label
var _intro_place: Label
var _intro_task: Label
var _choice_box: PanelContainer
var _choice_labels: Array[Label] = []
var _choice_cb: Callable
var _choice_opts: Array = []
var _doc_ui: Control


func _ready() -> void:
	name = "PrologueCity"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_view()
	_build_hud()
	_world = Node3D.new()
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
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

	_wind = _loop(WIND_LOOP, -65.0)
	_amb_hum = _loop(HUM_LOOP, -26.0)

	# Старт в кабинете 415: стоим у двери и смотрим прямо на освещённый стол со сводкой,
	# настольную ёлочку в банке, Костю у окна и ночной снежный Свердловск за стеклом.
	var r415: Dictionary = _f4[&"415"]
	var c415: Vector3 = r415["center"]
	var spawn415: Vector3 = c415 + Vector3(0.45, 0.05, -1.65)
	_enter_walk(spawn415, deg_to_rad(168.0))
	_pitch = deg_to_rad(-4.0)
	_cam.rotation.x = _pitch
	mode = &"locked"

	_highlight_way(&"415")
	_set_goal(&"pc.goal.sign_summary")
	request_mouse_capture.call_deferred()
	_play_opening_card()


func request_mouse_capture() -> void:
	if not is_inside_tree():
		return
	if mode == &"doc":
		return
	if get_viewport() != null:
		get_viewport().gui_release_focus()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and mode == &"walk":
		request_mouse_capture.call_deferred()


func _play_opening_card() -> void:
	_fade.color = Color(0.0, 0.0, 0.0, 1.0)
	_intro_part.text = Loc.t(&"pc.card.part")
	_intro_place.text = Loc.t(&"pc.card.place")
	_intro_task.text = Loc.t(&"pc.card.task")
	_intro_box.modulate.a = 0.0
	_intro_box.visible = true
	_goal.modulate.a = 0.0

	var tw := create_tween()
	tw.tween_property(_intro_box, "modulate:a", 1.0, 0.55)
	tw.tween_interval(1.35)
	tw.parallel().tween_property(_fade, "color:a", 0.0, 1.6)
	tw.tween_property(_intro_box, "modulate:a", 0.0, 0.7)
	tw.parallel().tween_property(_goal, "modulate:a", 1.0, 0.6)
	tw.tween_callback(func() -> void:
		_intro_box.visible = false
		if mode == &"locked":
			mode = &"walk"
		request_mouse_capture.call_deferred()
		_say(&"pc.intro", 6.5))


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
	_env.background_color = Color(0.02, 0.03, 0.055)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.24, 0.26, 0.34)
	_env.ambient_light_energy = 0.14
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.06, 0.075, 0.12)
	_env.fog_density = 0.004
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.glow_enabled = Settings.quality >= 1
	_env.glow_intensity = 0.45
	_env.glow_hdr_threshold = 0.92
	we.environment = _env
	_world.add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.42, 0.52, 0.78)
	moon.light_energy = 0.24
	moon.rotation = Vector3(deg_to_rad(-42.0), deg_to_rad(25.0), 0.0)
	_world.add_child(moon)

	_snow = CPUParticles3D.new()
	_snow.amount = 340
	_snow.lifetime = 3.6
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(14.0, 2.2, 14.0)
	_snow.direction = Vector3(0.28, -1.0, 0.16)
	_snow.spread = 24.0
	_snow.initial_velocity_min = 2.0
	_snow.initial_velocity_max = 3.8
	_snow.gravity = Vector3(0.0, -1.1, 0.0)
	_snow.tangential_accel_min = -0.35
	_snow.tangential_accel_max = 0.35
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.92, 0.95, 1.0, 0.82)
	sm.albedo_texture = load("res://assets/textures/city/snowflake_soft.png") as Texture2D
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.proximity_fade_enabled = true
	sm.proximity_fade_distance = 0.6
	sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	sm.distance_fade_min_distance = 1.4
	sm.distance_fade_max_distance = 18.0
	q.material = sm
	_snow.mesh = q
	_world.add_child(_snow)


var _pause_layer: CanvasLayer
var _pause_dim: ColorRect
var _pause_box: PanelContainer
var _pause_settings: SettingsPanel
var _skip_dialog: ConfirmationDialog
var _pause_prev_mode: StringName = &"walk"

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)

	_dot = ColorRect.new()
	_dot.color = Color(1.0, 0.96, 0.88, 0.62)
	_dot.size = Vector2(4.0, 4.0)
	_dot.set_anchors_preset(Control.PRESET_CENTER)
	_dot.position -= Vector2(2.0, 2.0)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_dot)

	_scare_flash = ColorRect.new()
	_scare_flash.color = Color(0.85, 0.12, 0.08, 0.0)
	_scare_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scare_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_scare_flash)

	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_fade)

	_intro_box = VBoxContainer.new()
	_intro_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_intro_box.offset_left = -460.0
	_intro_box.offset_right = 460.0
	_intro_box.offset_top = -95.0
	_intro_box.offset_bottom = 95.0
	_intro_box.add_theme_constant_override(&"separation", 10)
	_intro_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_box.visible = false
	_hud.add_child(_intro_box)

	_intro_part = _hud_label(17, Color(0.95, 0.76, 0.40), _intro_box)
	_intro_part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_place = _hud_label(30, Color(0.97, 0.95, 0.88), _intro_box)
	_intro_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_task = _hud_label(18, Color(0.84, 0.84, 0.78), _intro_box)
	_intro_task.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_prompt = _label(20, Color(0.97, 0.94, 0.86))
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -420.0
	_prompt.offset_right = 420.0
	_prompt.offset_top = 34.0
	_prompt.offset_bottom = 68.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_sub = _label(22, Color(0.96, 0.93, 0.85))
	_sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -560.0
	_sub.offset_right = 560.0
	_sub.offset_top = -195.0
	_sub.offset_bottom = -65.0
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_goal = _label(17, Color(0.95, 0.80, 0.45))
	_goal.position = Vector2(28.0, 24.0)

	_choice_box = UiKit.panel(Color(0.03, 0.04, 0.04, 0.90))
	_choice_box.visible = false
	_choice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choice_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_choice_box.offset_left = -430.0
	_choice_box.offset_right = 430.0
	_choice_box.offset_top = -310.0
	_choice_box.offset_bottom = -170.0
	_hud.add_child(_choice_box)

	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 30
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_layer)

	_pause_dim = ColorRect.new()
	_pause_dim.color = Color(0.015, 0.022, 0.025, 0.80)
	_pause_dim.visible = false
	_pause_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(_pause_dim)

	_pause_box = UiKit.panel(Color(0.03, 0.04, 0.04, 0.96))
	_pause_box.visible = false
	_pause_box.set_anchors_preset(Control.PRESET_CENTER)
	_pause_box.offset_left = -230.0
	_pause_box.offset_right = 230.0
	_pause_box.offset_top = -165.0
	_pause_box.offset_bottom = 165.0
	_pause_layer.add_child(_pause_box)
	var pcol := VBoxContainer.new()
	pcol.add_theme_constant_override(&"separation", 10)
	_pause_box.add_child(pcol)
	var ptitle := UiKit.label(Loc.t(&"pause.title"), 22)
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.add_theme_color_override(&"font_color", Color(0.95, 0.80, 0.45))
	pcol.add_child(ptitle)
	pcol.add_child(UiKit.button(Loc.t(&"pause.resume"), _toggle_pause))
	pcol.add_child(UiKit.button(Loc.t(&"menu.settings"), _open_pause_settings))
	if Settings.prologue_completed:
		pcol.add_child(UiKit.button(Loc.t(&"pc.pause.skip"), _ask_skip_prologue))
	pcol.add_child(UiKit.button(Loc.t(&"pause.menu"), func() -> void:
		_close_pause_state()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		aborted.emit()))

	_skip_dialog = ConfirmationDialog.new()
	_skip_dialog.title = Loc.t(&"pause.title")
	_skip_dialog.dialog_text = Loc.t(&"pc.pause.skip_confirm")
	_skip_dialog.ok_button_text = Loc.t(&"pc.pause.yes")
	_skip_dialog.cancel_button_text = Loc.t(&"pc.pause.no")
	_skip_dialog.confirmed.connect(func() -> void:
		_close_pause_state()
		_finish())
	_pause_layer.add_child(_skip_dialog)


func _hud_label(sz: int, c: Color, parent: Node) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", c)
	l.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
	l.add_theme_constant_override(&"shadow_offset_x", 2)
	l.add_theme_constant_override(&"shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _label(sz: int, c: Color) -> Label:
	return _hud_label(sz, c, _hud)


func _say(key: StringName, dur: float = 5.5, args: Array = []) -> void:
	_sub.text = Loc.t(key, args) if not args.is_empty() else Loc.t(key)
	_sub_t = dur


func _set_goal(key: StringName) -> void:
	_goal.text = Loc.t(key)


func _loop(path: String, vol: float) -> AudioStreamPlayer:
	var st: AudioStream = AudioDirector.cached_stream(path)
	var a := AudioStreamPlayer.new()
	if st != null:
		a.stream = st
		if a.stream is AudioStreamOggVorbis:
			(a.stream as AudioStreamOggVorbis).loop = true
	a.volume_db = vol
	a.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(a)
	if st != null:
		a.play()
	return a


func _sfx(path: String, vol: float = 0.0, pitch: float = 1.0) -> void:
	var st: AudioStream = AudioDirector.cached_stream(path)
	if st == null:
		return
	var a := AudioStreamPlayer.new()
	a.stream = st
	a.volume_db = vol
	a.pitch_scale = pitch
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


func _flash_scare(col: Color, alpha: float, dur: float, jolt: float = 0.04) -> void:
	_cam_jolt = maxf(_cam_jolt, jolt)
	if _scare_flash == null:
		return
	_scare_flash.color = Color(col.r, col.g, col.b, alpha)
	var tw := create_tween()
	tw.tween_property(_scare_flash, "color:a", 0.0, dur)


func _blink(then: Callable, dur: float = 0.7) -> void:
	mode = &"locked"
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, dur * 0.5)
	tw.tween_callback(then)
	tw.tween_property(_fade, "color:a", 0.0, dur * 0.5)
	tw.tween_callback(func() -> void:
		if mode == &"locked":
			mode = &"walk"
			request_mouse_capture.call_deferred())


func _build_walker() -> void:
	_body = CharacterBody3D.new()
	_body.collision_mask = Geo.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	_body.add_child(cs)
	_world.add_child(_body)
	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = Settings.fov
	_body.add_child(_cam)
	_cam.position = Vector3(0.0, 1.62, 0.0)


func _enter_walk(at: Vector3, yaw: float) -> void:
	_body.global_position = at
	_yaw = yaw
	_pitch = 0.0
	_body.rotation.y = _yaw
	_cam.rotation = Vector3.ZERO
	mode = &"walk"


func _spot(pos: Vector3, radius: float, text: Variant, on_use: Callable) -> Dictionary:
	var d: Dictionary = {"pos": pos, "r": radius, "text": text, "use": on_use, "enabled": true}
	_spots.append(d)
	return d


func _spawn_glb(path: String, pos: Vector3, yaw: float = 0.0, scale_v: Vector3 = Vector3.ONE) -> Node3D:
	var sc := load(path) as PackedScene
	if sc == null:
		return null
	var inst := sc.instantiate() as Node3D
	inst.position = pos
	inst.rotation.y = yaw
	inst.scale = scale_v
	_world.add_child(inst)
	return inst


func _make_npc_node(o: Dictionary) -> Dictionary:
	var sit: bool = bool(o.get("sit", false))
	var style: StringName = StringName(o.get("style", &""))
	var path: String = "res://assets/models/city/npc_clerk_man.glb"
	if style == &"officer":
		path = "res://assets/models/city/npc_officer.glb"
	elif sit:
		path = "res://assets/models/city/npc_secretary.glb"
	var inst: Node3D = _spawn_glb(path, Vector3.ZERO, 0.0)
	if inst != null:
		inst.get_parent().remove_child(inst)
		return {"node": inst, "rig": null}
	var fig: Node3D = EpLife.figure(o)
	return {"node": fig, "rig": null}


func _person(pos: Vector3, yaw: float, coat: Color, hair: Color, sit: bool = false, talk_key: StringName = &"", extra: Dictionary = {}) -> Node3D:
	var o: Dictionary = {
		"coat": coat,
		"skin": Color(0.76, 0.60, 0.50),
		"hair": hair,
		"sit": sit,
		"hat": &"none",
	}
	for k: Variant in extra:
		o[k] = extra[k]
	var built: Dictionary = _make_npc_node(o)
	var node: Node3D = built["node"]
	var rig: CreatureRig = built["rig"]
	node.position = pos
	node.rotation.y = yaw
	_world.add_child(node)
	if not sit:
		Geo.collider(_world, Vector3(0.5, 1.7, 0.5), pos + Vector3(0.0, 0.85, 0.0))
	_npcs.append({"node": node, "rig": rig, "base_yaw": yaw, "sit": sit})
	if talk_key != &"":
		var name_key := StringName(String(talk_key) + ".name")
		var spot: Dictionary = {"idx": 0}
		_spot(pos + Vector3(0.0, 1.25, 0.0), 2.35, func() -> String:
			return Loc.t(&"ep.p.talk", [Loc.t(name_key)]), func() -> void:
			var count: int = 0
			while Loc.has_key(StringName("%s.%d" % [talk_key, count + 1])):
				count += 1
			if count <= 0:
				return
			var idx: int = int(spot["idx"]) % count
			spot["idx"] = idx + 1
			if rig != null:
				rig.talk = 4.2
			_say(StringName("%s.%d" % [talk_key, idx + 1]), 6.2))
	return node


func _make_ghost(pos: Vector3, yaw: float) -> Node3D:
	var g: CreatureRig = Creatures.make_silhouette()
	var node: Node3D = g if g != null else EpLife.figure({
		"coat": Color(0.05, 0.05, 0.06),
		"skin": Color(0.52, 0.55, 0.60),
		"hair": Color(0.05, 0.05, 0.05),
		"hat": &"none",
		"long": true,
	})
	node.position = pos
	node.rotation.y = yaw
	node.visible = false
	_world.add_child(node)
	return node


func _desk(at: Vector3, yaw: float = 0.0, lamp: bool = false, lamp_energy: float = 1.5, lamp_color: Color = Color(1.0, 0.84, 0.52), cast_shadow: bool = false) -> OmniLight3D:
	var wood: Material = EpBuild.surf(3, Color(0.42, 0.26, 0.14), Color(0.28, 0.17, 0.09))
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	_world.add_child(root)
	Geo.block(root, Vector3(1.55, 0.06, 0.80), Vector3(0.0, 0.75, 0.0), wood, true)
	# Тумба справа с тремя ящиками и латунными ручками
	Geo.block(root, Vector3(0.46, 0.70, 0.72), Vector3(0.50, 0.36, 0.0), wood, false)
	var brass: Material = EpBuild.mat(Color(0.78, 0.64, 0.28), 0.28, "tex_metal")
	for k: int in range(3):
		Geo.block(root, Vector3(0.12, 0.02, 0.03), Vector3(0.50, 0.18 + float(k) * 0.22, -0.37), brass, false)
	for sx: float in [-0.68, 0.68]:
		for sz: float in [-0.32, 0.32]:
			Geo.block(root, Vector3(0.07, 0.72, 0.07), Vector3(sx, 0.36, sz), wood, false)
	var l: OmniLight3D = null
	if lamp:
		_spawn_glb("res://assets/models/city/desk_lamp.glb", at + Vector3(-0.48, 0.78, -0.14).rotated(Vector3.UP, yaw), yaw)
		if cast_shadow:
			var spot := SpotLight3D.new()
			spot.position = Vector3(-0.44, 1.24, -0.10)
			spot.rotation_degrees = Vector3(-68.0, -18.0, 0.0)
			spot.light_color = lamp_color
			spot.light_energy = lamp_energy * 1.55
			spot.spot_range = 4.6
			spot.spot_angle = 58.0
			spot.spot_attenuation = 1.2
			spot.shadow_enabled = true
			root.add_child(spot)
			l = Geo.omni(root, Vector3(-0.48, 1.16, -0.14), 3.4, lamp_energy * 0.45, lamp_color)
		else:
			l = Geo.omni(root, Vector3(-0.48, 1.18, -0.14), 5.6, lamp_energy, lamp_color)
		l.shadow_enabled = false
	return l


## Советская гирлянда (перетяжка или вдоль окна/коридора) с анимированными цветными огоньками.
func _add_garland(a: Vector3, b: Vector3, count: int, sag: float = 0.25, is_lobby: bool = false, radius: float = 0.032) -> void:
	var wire_m: Material = EpBuild.mat(Color(0.07, 0.07, 0.08), 0.7)
	var colors: Array[Color] = [
		Color(1.0, 0.22, 0.16),
		Color(1.0, 0.78, 0.20),
		Color(0.24, 0.88, 0.36),
		Color(0.28, 0.66, 1.0),
	]
	var prev: Vector3 = a
	for i: int in range(1, count + 1):
		var u: float = float(i) / float(count)
		var p: Vector3 = a.lerp(b, u) - Vector3(0.0, sin(u * PI) * sag, 0.0)
		var seg: Vector3 = p - prev
		if seg.length() > 0.02:
			var mid: Vector3 = (prev + p) * 0.5
			var wire := Geo.block(_world, Vector3(0.014, 0.014, seg.length()), mid, wire_m, false)
			wire.look_at(p, Vector3.UP)
		if i < count:
			var col: Color = colors[i % colors.size()]
			var bm := StandardMaterial3D.new()
			bm.albedo_color = col
			bm.emission_enabled = true
			bm.emission = col
			bm.emission_energy_multiplier = 2.1
			var mi := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = radius
			sp.height = radius * 2.0
			sp.radial_segments = 6
			sp.rings = 4
			mi.mesh = sp
			mi.material_override = bm
			mi.position = p - Vector3(0.0, radius * 1.1, 0.0)
			_world.add_child(mi)
			_ny_bulbs.append({"mat": bm, "col": col, "phase": float(i) * 0.9, "lobby": is_lobby})
		prev = p


## Маленькая советская новогодняя ёлочка в 3-литровой банке с игрушками, звездой и мандаринами (как на станции «Кедр-7»!).
func _add_desk_ny_tree(at: Vector3, with_tangerines: bool = true) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.88, 0.85, 0.32)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.12
	Geo.cylinder(_world, 0.068, 0.16, at + Vector3(0.0, 0.08, 0.0), glass, false)
	Geo.cylinder(_world, 0.018, 0.36, at + Vector3(0.0, 0.24, 0.0), EpBuild.mat(Color(0.28, 0.17, 0.10)), false)
	var pine: Material = EpBuild.mat(Color(0.11, 0.34, 0.16), 0.85, "tex_cloth")
	var tiers: Array = [
		[0.24, 0.14, 0.13],
		[0.34, 0.11, 0.12],
		[0.43, 0.075, 0.11],
	]
	for t: Variant in tiers:
		var arr: Array = t
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.01
		cm.bottom_radius = float(arr[1])
		cm.height = float(arr[2])
		cm.radial_segments = 7
		mi.mesh = cm
		mi.material_override = pine
		mi.position = at + Vector3(0.0, float(arr[0]), 0.0)
		_world.add_child(mi)
	# Красная кремлёвская звёздочка на верхушке
	Geo.block(_world, Vector3(0.045, 0.045, 0.015), at + Vector3(0.0, 0.50, 0.0), EpBuild.glow_mat(Color(1.0, 0.16, 0.12), 2.4), false)
	# Мигающие микро-огоньки и шарики
	var cols: Array[Color] = [Color(1.0, 0.2, 0.16), Color(1.0, 0.82, 0.22), Color(0.25, 0.85, 0.98), Color(0.3, 0.92, 0.36)]
	for k: int in range(6):
		var ang: float = float(k) * TAU / 6.0 + 0.3
		var rad: float = 0.105 if k < 3 else 0.068
		var yy: float = 0.24 if k < 3 else 0.36
		var col: Color = cols[k % cols.size()]
		var bm := StandardMaterial3D.new()
		bm.albedo_color = col
		bm.emission_enabled = true
		bm.emission = col
		bm.emission_energy_multiplier = 2.0
		var b := MeshInstance3D.new()
		var bs := SphereMesh.new()
		bs.radius = 0.016
		bs.height = 0.032
		bs.radial_segments = 6
		bs.rings = 4
		b.mesh = bs
		b.material_override = bm
		b.position = at + Vector3(cos(ang) * rad, yy, sin(ang) * rad)
		_world.add_child(b)
		_ny_bulbs.append({"mat": bm, "col": col, "phase": float(k) * 1.15, "lobby": false})
	if with_tangerines:
		var tang_m: Material = EpBuild.mat(Color(0.95, 0.44, 0.08), 0.55, "none")
		for off: Vector3 in [Vector3(0.13, 0.026, 0.04), Vector3(0.18, 0.024, -0.02)]:
			var tm := MeshInstance3D.new()
			var ts := SphereMesh.new()
			ts.radius = 0.026
			ts.height = 0.048
			ts.radial_segments = 7
			ts.rings = 5
			tm.mesh = ts
			tm.material_override = tang_m
			tm.position = at + off
			_world.add_child(tm)


## Большая нарядная ёлка (в холле 1-го этажа и на площади у остановки).
func _add_big_ny_tree(at: Vector3, scale_mult: float, is_lobby: bool) -> OmniLight3D:
	var sp: Node3D = Props.faceted_spruce(scale_mult, 1983 if is_lobby else 1984)
	sp.position = at
	_world.add_child(sp)
	var h_top: float = 3.6 * scale_mult
	# Красная звезда на верхушке
	var star_m: Material = EpBuild.glow_mat(Color(1.0, 0.14, 0.10), 2.8)
	Geo.block(_world, Vector3(0.24, 0.24, 0.07), at + Vector3(0.0, h_top, 0.0), star_m, false)
	Geo.block(_world, Vector3(0.07, 0.24, 0.24), at + Vector3(0.0, h_top, 0.0), star_m, false)
	# Спиральная гирлянда вокруг ели
	var cols: Array[Color] = [Color(1.0, 0.20, 0.16), Color(1.0, 0.80, 0.20), Color(0.24, 0.88, 0.36), Color(0.26, 0.64, 1.0)]
	var total: int = 18
	for i: int in range(total):
		var u: float = float(i) / float(total - 1)
		var ang: float = u * TAU * 3.0
		var rad: float = lerpf(1.05 * scale_mult, 0.16 * scale_mult, u)
		var yy: float = lerpf(0.75 * scale_mult, h_top - 0.35 * scale_mult, u)
		var col: Color = cols[i % cols.size()]
		var bm := StandardMaterial3D.new()
		bm.albedo_color = col
		bm.emission_enabled = true
		bm.emission = col
		bm.emission_energy_multiplier = 2.3
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.048 * maxf(scale_mult, 0.8)
		sm.height = sm.radius * 2.0
		sm.radial_segments = 6
		sm.rings = 4
		mi.mesh = sm
		mi.material_override = bm
		mi.position = at + Vector3(cos(ang) * rad, yy, sin(ang) * rad)
		_world.add_child(mi)
		_ny_bulbs.append({"mat": bm, "col": col, "phase": float(i) * 0.7, "lobby": is_lobby})
	var tl: OmniLight3D = Geo.omni(_world, at + Vector3(0.0, h_top * 0.55, 0.0), 8.5 * scale_mult, 1.15, Color(1.0, 0.84, 0.52))
	tl.shadow_enabled = false
	return tl


func _add_cabinet(at: Vector3, yaw: float, height: float = 2.05) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	_world.add_child(root)
	var wood: Material = EpBuild.surf(3, Color(0.36, 0.23, 0.13), Color(0.24, 0.15, 0.08))
	Geo.block(root, Vector3(1.10, height, 0.44), Vector3(0.0, height * 0.5, 0.0), wood, true)
	var shelf_cols: Array[Color] = [
		Color(0.55, 0.20, 0.16),
		Color(0.76, 0.68, 0.50),
		Color(0.24, 0.38, 0.48),
		Color(0.42, 0.34, 0.24),
	]
	for row: int in range(3):
		var sy: float = 0.65 + float(row) * 0.46
		for b: int in range(6):
			var col: Color = shelf_cols[(row * 5 + b) % shelf_cols.size()]
			Geo.block(root, Vector3(0.11, 0.32, 0.28), Vector3(-0.38 + float(b) * 0.15, sy, -0.10), EpBuild.mat(col, 0.85, "none"), false)


func _add_door_sign(pos: Vector3, yaw: float, text: String, way_id: StringName, warm_col: Color = Color(1.0, 0.86, 0.56)) -> void:
	var plaque := Geo.block(_world, Vector3(0.68, 0.22, 0.03), pos, EpBuild.mat(Color(0.14, 0.12, 0.10), 0.4), false)
	plaque.rotation.y = yaw
	var forward := Vector3(sin(yaw), 0.0, cos(yaw))
	EpBuild.label3d(_world, text, pos + forward * 0.022, yaw, 0.0017, Color(0.96, 0.88, 0.62))
	var wl: OmniLight3D = Geo.omni(_world, pos + forward * 0.35 + Vector3(0.0, 0.22, 0.0), 4.2, 0.45, warm_col)
	wl.shadow_enabled = false
	_way_lamps[way_id] = wl


func _highlight_way(target_id: StringName) -> void:
	for k: Variant in _way_lamps:
		var id: StringName = k
		var l: OmniLight3D = _way_lamps[id]
		if l != null:
			l.light_energy = 1.25 if id == target_id else 0.32


func _dress_room_415(c415: Vector3, r415: Dictionary) -> void:
	var zout: float = float(r415["zout"])
	var rx0: float = float(r415["x0"])
	var rx1: float = float(r415["x1"])

	# Два потолочных плафона ЛДЦ-40: левый перегорел, правый даёт тусклый тёплый верхний свет (ключевой свет — от настольной лампы)
	for sx: float in [-1.15, 1.15]:
		var tube_mat: Material = EpBuild.mat(Color(0.28, 0.30, 0.29), 0.5) if sx < 0.0 else EpBuild.glow_mat(Color(1.0, 0.94, 0.80), 1.35)
		Geo.block(_world, Vector3(1.25, 0.06, 0.24), c415 + Vector3(sx, 3.14, 0.15), tube_mat, false)
		Geo.block(_world, Vector3(1.30, 0.04, 0.28), c415 + Vector3(sx, 3.17, 0.15), EpBuild.mat(Color(0.62, 0.62, 0.60), 0.4), false)
	_office415_lamp = Geo.omni(_world, c415 + Vector3(0.95, 2.85, 0.25), 7.5, 0.68, Color(1.0, 0.90, 0.72))
	_office415_lamp.shadow_enabled = false

	# Рабочий стол Виктора Мальцева (прямо перед игроком) + контрастная тёплая лампа с тенью (2700K)
	var desk_pos: Vector3 = c415 + Vector3(0.0, 0.0, 0.75)
	_desk(desk_pos, 0.0, true, 1.95, Color(1.0, 0.80, 0.46), true)

	# Вечерняя сводка + планшет + карандаши на столе
	Geo.block(_world, Vector3(0.38, 0.012, 0.29), desk_pos + Vector3(0.10, 0.785, -0.02), EpBuild.mat(Color(0.32, 0.22, 0.13)), false)
	var doc_paper := Geo.block(_world, Vector3(0.34, 0.016, 0.25), desk_pos + Vector3(0.10, 0.795, -0.02), EpBuild.mat(Color(0.92, 0.89, 0.80), 0.85, "none"), false)
	doc_paper.name = "SummaryPaper"
	Geo.cylinder(_world, 0.008, 0.18, desk_pos + Vector3(0.31, 0.79, 0.02), EpBuild.mat(Color(0.82, 0.18, 0.14), 0.5, "none"), false).rotation = Vector3(0.0, 0.35, PI * 0.5)

	# Термос + эмалированная кружка с лёгким паром
	Geo.cylinder(_world, 0.048, 0.27, desk_pos + Vector3(0.56, 0.915, 0.16), EpBuild.mat(Color(0.20, 0.42, 0.34), 0.35, "tex_metal"), false)
	Geo.cylinder(_world, 0.046, 0.055, desk_pos + Vector3(0.56, 1.06, 0.16), EpBuild.mat(Color(0.75, 0.76, 0.78), 0.25, "tex_metal"), false)
	Geo.cylinder(_world, 0.042, 0.095, desk_pos + Vector3(0.42, 0.825, 0.18), EpBuild.mat(Color(0.86, 0.84, 0.78), 0.35, "none"), false)
	var steam := CPUParticles3D.new()
	steam.position = desk_pos + Vector3(0.42, 0.89, 0.18)
	steam.amount = 10
	steam.lifetime = 1.4
	steam.direction = Vector3(0.0, 1.0, 0.0)
	steam.spread = 14.0
	steam.initial_velocity_min = 0.08
	steam.initial_velocity_max = 0.16
	steam.gravity = Vector3(0.0, 0.04, 0.0)
	var sq := QuadMesh.new()
	sq.size = Vector2(0.045, 0.045)
	var ssm := StandardMaterial3D.new()
	ssm.albedo_color = Color(0.95, 0.95, 0.92, 0.22)
	ssm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ssm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ssm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sq.material = ssm
	steam.mesh = sq
	_world.add_child(steam)

	# Дисковый телефон на углу стола
	var ph: Node3D = EpBuild.phone()
	ph.position = desk_pos + Vector3(-0.52, 0.78, 0.16)
	ph.rotation.y = deg_to_rad(28.0)
	_world.add_child(ph)

	# Стул за столом (реальная 3D-модель)
	_spawn_glb("res://assets/models/city/office_chair.glb", desk_pos + Vector3(0.0, 0.0, 0.65), PI)

	# Левая стена: текстурированная синоптическая карта Урала + шкаф + телетайп
	var wx_left: float = rx0 + 0.14
	Geo.block(_world, Vector3(0.05, 1.42, 2.35), Vector3(wx_left, 1.72, c415.z + 0.35), EpBuild.mat(Color(0.28, 0.18, 0.10)), false)
	var map_mat := StandardMaterial3D.new()
	map_mat.albedo_texture = load("res://assets/textures/city/synoptic_map.png") as Texture2D
	map_mat.roughness = 0.88
	var map_quad := MeshInstance3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(2.22, 1.30)
	map_quad.mesh = mq
	map_quad.material_override = map_mat
	map_quad.position = Vector3(wx_left + 0.032, 1.72, c415.z + 0.35)
	map_quad.rotation.y = PI * 0.5
	_world.add_child(map_quad)

	_add_cabinet(Vector3(rx0 + 0.34, 0.0, c415.z - 1.55), PI * 0.5)
	# Тумба с работающим телетайпом / приёмником Р-250
	var tt_pos := Vector3(rx0 + 0.42, 0.0, zout - 0.85)
	Geo.block(_world, Vector3(0.56, 0.74, 0.76), tt_pos + Vector3(0.0, 0.37, 0.0), EpBuild.surf(3, Color(0.32, 0.22, 0.14), Color(0.22, 0.14, 0.08)), true)
	Geo.block(_world, Vector3(0.46, 0.34, 0.56), tt_pos + Vector3(0.02, 0.91, 0.0), EpBuild.mat(Color(0.24, 0.27, 0.25), 0.45, "tex_metal"), false)
	Geo.block(_world, Vector3(0.02, 0.16, 0.34), tt_pos + Vector3(0.26, 0.95, 0.0), EpBuild.glow_mat(Color(0.94, 0.86, 0.56), 0.7), false)
	Geo.cylinder(_world, 0.022, 0.02, tt_pos + Vector3(0.26, 0.84, 0.18), EpBuild.glow_mat(Color(0.22, 0.95, 0.35), 2.4), false).rotation.z = PI * 0.5
	Geo.block(_world, Vector3(0.08, 0.02, 0.32), tt_pos + Vector3(0.04, 1.12, 0.0), EpBuild.mat(Color(0.92, 0.90, 0.84), 0.9, "none"), false)

	# Правая стена: вешалка с пальто и шапкой, шкаф, календарь 1983 и столик дежурного
	var rack: Node3D = EpBuild.coat_rack()
	rack.position = Vector3(rx1 - 0.52, 0.0, c415.z - 1.65)
	_world.add_child(rack)
	var ct: Node3D = EpBuild.coat()
	ct.position = rack.position
	_world.add_child(ct)
	var ht: Node3D = EpBuild.hat()
	ht.position = rack.position
	_world.add_child(ht)
	_add_cabinet(Vector3(rx1 - 0.34, 0.0, c415.z + 0.75), -PI * 0.5)
	Geo.block(_world, Vector3(0.02, 0.48, 0.34), Vector3(rx1 - 0.14, 1.85, c415.z - 0.55), EpBuild.mat(Color(0.92, 0.88, 0.80), 0.8, "none"), false)
	EpBuild.label3d(_world, "1983\nНОЯБРЬ\n13", Vector3(rx1 - 0.16, 1.86, c415.z - 0.55), -PI * 0.5, 0.0016, Color(0.75, 0.14, 0.12))

	# Окно кабинета 415: складчатые шторы (curtain.glb), холодный 7500K ноябрьский свет и мягкий снег за стеклом
	for sx: float in [-1.02, 1.02]:
		_spawn_glb("res://assets/models/city/curtain.glb", Vector3(c415.x + sx, 2.68, zout - 0.16), 0.0)
	var win_fill: OmniLight3D = Geo.omni(_world, Vector3(c415.x, 1.95, zout - 0.55), 5.2, 0.62, Color(0.38, 0.56, 0.95))
	win_fill.shadow_enabled = false

	# Снег и ночные огни Свердловска прямо за стеклом кабинета 415 (видны со старта!)
	var win_snow := CPUParticles3D.new()
	win_snow.position = Vector3(c415.x, 2.45, zout - 0.15)
	win_snow.amount = 52
	win_snow.lifetime = 2.4
	win_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	win_snow.emission_box_extents = Vector3(0.78, 0.15, 0.04)
	win_snow.direction = Vector3(0.22, -1.0, 0.0)
	win_snow.spread = 18.0
	win_snow.initial_velocity_min = 0.5
	win_snow.initial_velocity_max = 1.0
	win_snow.gravity = Vector3(0.0, -0.18, 0.0)
	win_snow.tangential_accel_min = -0.22
	win_snow.tangential_accel_max = 0.22
	var wq := QuadMesh.new()
	wq.size = Vector2(0.065, 0.065)
	var wsm := StandardMaterial3D.new()
	wsm.albedo_color = Color(0.92, 0.95, 1.0, 0.85)
	wsm.albedo_texture = load("res://assets/textures/city/snowflake_soft.png") as Texture2D
	wsm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wsm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	wsm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wq.material = wsm
	win_snow.mesh = wq
	_world.add_child(win_snow)

	# Костя у окна/карты (смотрит в сторону Виктора и стола)
	_person(c415 + Vector3(-1.45, 0.0, 1.15), deg_to_rad(-38.0), Color(0.24, 0.28, 0.34), Color(0.35, 0.25, 0.16), false, &"pc.npc.kostya", {"style": &"clerk", "seed": 11})

	# Точки взаимодействия в кабинете 415
	var sign_spot: Dictionary = {}
	sign_spot = _spot(desk_pos + Vector3(0.10, 0.90, -0.02), 2.15, "pc.p.sign_summary", func() -> void:
		if bool(_flags.get("summary_signed", false)):
			return
		_flags["summary_signed"] = true
		sign_spot["enabled"] = false
		_sfx(PAPER_PICK, -6.0, 1.05)
		_sfx(CLANK_SFX, -11.0, 1.45)
		_say(&"pc.summary_done", 6.2)
		_set_goal(&"pc.goal.go_420")
		_highlight_way(&"420"))

	_spot(desk_pos + Vector3(-0.18, 0.98, 0.22), 1.85, "pc.p.ny_tree", func() -> void:
		_say(&"pc.ny_tree_thought", 5.8))

	_spot(Vector3(wx_left + 0.35, 1.55, c415.z + 0.35), 2.05, "pc.p.map_board", func() -> void:
		_say(&"pc.map_thought", 5.8))

	_spot(tt_pos + Vector3(0.35, 0.95, 0.0), 1.95, "pc.p.teletype", func() -> void:
		_sfx(MORSE_FAR, -10.0, 1.0)
		_say(&"pc.teletype_thought", 5.8))


func _dress_interior() -> void:
	# 1. Кабинет 415 — обжитой, светлый, с предновогодним уютом
	var r415: Dictionary = _f4[&"415"]
	var c415: Vector3 = r415["center"]
	_dress_room_415(c415, r415)

	# 2. Коридор 4-го этажа: понятная световая навигация и живые люди
	var zn: float = EpBuild.FLOOR4.z + EpBuild.CORR_HALF
	var zs: float = EpBuild.FLOOR4.z - EpBuild.CORR_HALF
	_add_door_sign(Vector3(-3.0, 2.42, zn - 0.14), PI, "415 · ПРОГНОЗЫ", &"415")
	_add_door_sign(Vector3(2.0, 2.42, zs + 0.14), 0.0, "418 · АРХИВ УГМС", &"418", Color(0.85, 0.92, 1.0))
	_add_door_sign(Vector3(8.0, 2.42, zn - 0.14), PI, "420 · ВЕТРОВ В.И.", &"420", Color(1.0, 0.80, 0.44))
	_add_door_sign(Vector3(15.72, 2.48, EpBuild.FLOOR4.z), -PI * 0.5, "ЛИФТ ↓", &"lift", Color(1.0, 0.72, 0.36))

	# Лампы коридора с чередованием света и полутени + маяк света из приоткрытой 420-й
	var hall_xs: Array[float] = [-8.0, -1.0, 6.0, 12.8]
	var hall_energies: Array[float] = [0.28, 0.52, 0.22, 0.48]
	for idx: int in range(hall_xs.size()):
		var hx: float = hall_xs[idx]
		var hl: OmniLight3D = Geo.omni(_world, EpBuild.FLOOR4 + Vector3(hx, 2.90, 0.0), 7.0, hall_energies[idx], Color(1.0, 0.88, 0.66))
		hl.shadow_enabled = false
		_hall_lamps.append(hl)
	_flicker_lamp = _hall_lamps[2]
	var door420_spill: OmniLight3D = Geo.omni(_world, EpBuild.FLOOR4 + Vector3(8.0, 0.55, 0.95), 4.2, 0.62, Color(0.76, 0.92, 0.82))
	door420_spill.shadow_enabled = false

	# Курилка у западного окна
	var s1: Node3D = _person(EpBuild.FLOOR4 + Vector3(-7.4, 0.0, -0.55), deg_to_rad(-115.0), Color(0.28, 0.30, 0.28), Color(0.22, 0.18, 0.14), false, &"pc.npc.smokers", {"arm": &"smoke", "seed": 21})
	var s2: Node3D = _person(EpBuild.FLOOR4 + Vector3(-6.2, 0.0, -0.45), deg_to_rad(105.0), Color(0.24, 0.26, 0.30), Color(0.40, 0.35, 0.28), false, &"pc.npc.smokers", {"seed": 22})
	_smokers_nodes.append(s1)
	_smokers_nodes.append(s2)

	# Архив 418 — Нина Павловна, шкафы со сводками и настольная лампа
	var r418: Dictionary = _f4[&"418"]
	var c418: Vector3 = r418["center"]
	_desk(c418 + Vector3(0.0, 0.0, -0.75), PI, true, 1.55)
	_add_cabinet(Vector3(float(r418["x0"]) + 0.35, 0.0, c418.z - 0.8), PI * 0.5)
	_add_cabinet(Vector3(float(r418["x1"]) - 0.35, 0.0, c418.z - 0.8), -PI * 0.5)
	Geo.block(_world, Vector3(0.36, 0.03, 0.26), c418 + Vector3(0.38, 0.79, -0.75), EpBuild.mat(Color(0.42, 0.28, 0.18)), false)
	_spawn_glb("res://assets/models/city/office_chair.glb", c418 + Vector3(0.0, 0.0, -1.55), 0.0)
	_person(c418 + Vector3(0.0, 0.0, -1.55), 0.0, Color(0.38, 0.30, 0.32), Color(0.65, 0.63, 0.62), true, &"pc.npc.nina", {"style": &"clerk", "glasses": true, "seed": 31})
	_spot(c418 + Vector3(0.38, 0.90, -0.75), 2.25, "pc.p.read_archive", func() -> void:
		_open_text_doc([Loc.t(&"pc.archive.1"), Loc.t(&"pc.archive.2")]))

	# Приёмная перед 420 — Зоя на реальном кресле за столом с машинкой «Ятрань» (перед стеной коридора)
	var zoya_desk: Vector3 = EpBuild.FLOOR4 + Vector3(4.2, 0.0, 0.52)
	_desk(zoya_desk, PI, true, 1.30)
	_spawn_glb("res://assets/models/city/typewriter.glb", zoya_desk + Vector3(0.08, 0.78, 0.14), 0.0)
	_spawn_glb("res://assets/models/city/office_chair.glb", zoya_desk + Vector3(0.0, 0.0, 0.54), PI)
	_person(zoya_desk + Vector3(0.0, 0.0, 0.52), PI, Color(0.44, 0.32, 0.34), Color(0.36, 0.22, 0.14), true, &"pc.npc.zoya", {"style": &"clerk", "arm": &"type", "seed": 41})

	# 3. Кабинет 420 — Полковник Ветров стоит у окна в полутени, холодно-зелёная лампа на столе и папка №83-М
	var r420: Dictionary = _f4[&"420"]
	var c420: Vector3 = r420["center"]
	_office_desk_lamp = _desk(c420 + Vector3(0.0, 0.0, 0.95), 0.0, true, 1.75, Color(0.74, 0.92, 0.82), true)
	_office_lamp = Geo.omni(_world, c420 + Vector3(0.0, 2.85, 0.0), 6.5, 0.18, Color(0.72, 0.84, 0.78))
	_office_lamp.shadow_enabled = false
	_add_cabinet(Vector3(float(r420["x0"]) + 0.38, 0.0, c420.z + 1.0), PI * 0.5)
	_spawn_glb("res://assets/models/city/office_chair.glb", c420 + Vector3(0.0, 0.0, 1.62), PI)
	Geo.block(_world, Vector3(0.65, 1.45, 0.55), Vector3(float(r420["x1"]) - 0.45, 0.725, c420.z + 1.15), EpBuild.mat(Color(0.20, 0.23, 0.22), 0.4, "tex_metal"), true)
	# Папка дела №83-М и телефон на столе Ветрова
	Geo.block(_world, Vector3(0.40, 0.032, 0.30), c420 + Vector3(0.05, 0.79, 0.90), EpBuild.mat(Color(0.38, 0.26, 0.16)), false)
	Geo.block(_world, Vector3(0.18, 0.008, 0.04), c420 + Vector3(0.05, 0.81, 0.90), EpBuild.mat(Color(0.75, 0.14, 0.12), 0.6, "none"), false)
	var vph: Node3D = EpBuild.phone()
	vph.position = c420 + Vector3(0.54, 0.78, 1.05)
	_world.add_child(vph)
	_person(c420 + Vector3(1.15, 0.0, 1.85), deg_to_rad(-145.0), Color(0.16, 0.18, 0.15), Color(0.58, 0.58, 0.60), false, &"", {"style": &"officer", "seed": 51})

	var folder_spot: Dictionary = {}
	folder_spot = _spot(c420 + Vector3(0.05, 0.90, 0.90), 2.5, "pc.p.open_dossier", func() -> void:
		if not bool(_flags.get("summary_signed", false)):
			_say(&"pc.need_summary_first", 4.5)
			return
		if bool(_flags.get("dossier_signed", false)):
			return
		folder_spot["enabled"] = false
		_open_vetrov_dossier())

	# 4. Лифт: управляемая лампа + аварийный красный свет в кабине
	_lift_lamp = Geo.omni(_world, EpBuild.LIFT + Vector3(0.0, 2.25, 0.0), 4.0, 1.15, Color(1.0, 0.92, 0.72))
	_lift_lamp.shadow_enabled = false
	_lift_red_lamp = Geo.omni(_world, EpBuild.LIFT + Vector3(0.0, 2.18, -0.65), 3.6, 0.0, Color(1.0, 0.14, 0.10))
	_lift_red_lamp.shadow_enabled = false

	var lift_pos: Vector3 = _f4["lift"]
	_spot(lift_pos, 2.4, "pc.p.lift_down", func() -> void:
		if not bool(_flags.get("dossier_signed", false)):
			_say(&"pc.need_vetrov_first", 4.5)
			return
		_sfx(DOOR_SFX, -6.0, 1.28)
		_blink(func() -> void:
			var cab_spawn: Vector3 = _cab["spawn"]
			_enter_walk(cab_spawn, 0.0)
			(_cab["indicator"] as Label3D).text = "4"
			_ride_down_elevator(), 0.7))

	# 5. Холл 1-го этажа: мраморные колонны, будка постового, силуэт за стеклом тамбура
	var lobby_ph: Node3D = EpBuild.phone()
	lobby_ph.position = EpBuild.LOBBY + Vector3(-1.85, 1.06, 5.25)
	_world.add_child(lobby_ph)

	_lobby_flash = Geo.omni(_world, EpBuild.LOBBY + Vector3(0.0, 2.2, 10.6), 12.0, 0.0, Color(0.86, 0.92, 1.0))
	_lobby_flash.shadow_enabled = false
	_lobby_ghost = _make_ghost(EpBuild.LOBBY + Vector3(0.30, 0.0, 10.5), 0.0)

	var guard_pos: Vector3 = _lobby["guard"]
	var phone_spot: Dictionary = {}
	phone_spot = _spot(guard_pos, 2.5, func() -> String:
		return Loc.t(&"pc.p.answer_phone") if _lobby_phone_ringing else "", func() -> void:
		if not _lobby_phone_ringing:
			return
		_lobby_phone_ringing = false
		phone_spot["enabled"] = false
		_trigger_lobby_scare())

	var exit_door: Vector3 = EpBuild.LOBBY + Vector3(0.0, 1.2, 10.2)
	_add_door_sign(EpBuild.LOBBY + Vector3(0.0, 2.85, 8.2), PI, "ВЫХОД НА ПРОСПЕКТ", &"exit", Color(0.80, 0.92, 1.0))
	_spot(exit_door, 2.1, "pc.p.exit_building", func() -> void:
		if _lobby_phone_ringing:
			_say(&"pc.phone_still_ringing", 3.5)
			return
		_sfx(DOOR_SFX, -4.0)
		_blink(func() -> void:
			_enter_walk(EpBuild.KGB_DOOR + Vector3(-2.6, 0.05, 0.0), deg_to_rad(145.0))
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
		request_mouse_capture.call_deferred()
		_after_dossier_signed())


func _after_dossier_signed() -> void:
	mode = &"choice"
	_say(&"pc.vetrov.ask", 14.0)
	_ask_choice([&"pc.vetrov.opt1", &"pc.vetrov.opt2", &"pc.vetrov.opt3"], func(pick: int) -> void:
		var reply: StringName = &"pc.vetrov.rep1" if pick == 0 else (&"pc.vetrov.rep2" if pick == 1 else &"pc.vetrov.rep3")
		_say(reply, 7.5)
		_flags["dossier_signed"] = true
		_stage = &"leave_building"
		_set_goal(&"pc.goal.go_down")
		_highlight_way(&"lift")
		mode = &"walk"
		request_mouse_capture.call_deferred()

		# Первый тихий сбой: мигает зелёная лампа Ветрова + треск радиоэфира
		if _office_desk_lamp != null:
			var tw := create_tween()
			tw.tween_interval(1.3)
			tw.tween_callback(func() -> void:
				_sfx(RADIO_NOISE, -11.0, 0.88)
				_flash_scare(Color(0.95, 0.92, 0.80), 0.14, 0.18, 0.015))
			tw.tween_property(_office_desk_lamp, "light_energy", 0.04, 0.06)
			tw.tween_property(_office_desk_lamp, "light_energy", 1.75, 0.10)
			tw.tween_property(_office_desk_lamp, "light_energy", 0.18, 0.05)
			tw.tween_property(_office_desk_lamp, "light_energy", 1.55, 0.14)

		# Рабочий день кончился: приглушаем коридор, убираем курильщиков — этаж пустеет
		if _office_lamp != null:
			_office_lamp.light_energy = 0.24
		for hl: OmniLight3D in _hall_lamps:
			hl.light_energy = 0.22
		for sn: Node3D in _smokers_nodes:
			if is_instance_valid(sn):
				sn.visible = false)


func _ask_choice(keys: Array, on_pick: Callable) -> void:
	_choice_opts = keys
	_choice_cb = on_pick
	for c: Node in _choice_box.get_children():
		c.queue_free()
	_choice_labels.clear()
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choice_box.add_child(col)
	for i: int in range(keys.size()):
		var k: StringName = keys[i]
		var l: Label = UiKit.label("[%d] %s" % [i + 1, Loc.t(k)], 16)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override(&"font_color", Color(0.96, 0.86, 0.54) if i == 0 else Color(0.86, 0.84, 0.78))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
		_choice_labels.append(l)
	_choice_box.visible = true


func _pick_choice(idx: int) -> void:
	if mode != &"choice" or idx < 0 or idx >= _choice_opts.size():
		return
	_choice_box.visible = false
	var cb: Callable = _choice_cb
	_choice_cb = Callable()
	if cb.is_valid():
		cb.call(idx)


func _open_text_doc(pages: Array) -> void:
	mode = &"doc"
	var packed := PackedStringArray()
	for p: Variant in pages:
		packed.append(String(p))
	var dv := DocView.sheet(packed, true)
	_doc_ui = dv
	_hud.add_child(dv)
	dv.closed.connect(func() -> void:
		if _doc_ui != null and is_instance_valid(_doc_ui):
			_doc_ui.queue_free()
		_doc_ui = null
		mode = &"walk"
		request_mouse_capture.call_deferred())


func _ride_down_elevator() -> void:
	mode = &"locked"
	_sfx(CLANK_SFX, -5.0, 0.82)
	_say(&"pc.lift.moving", 3.0)
	var tw := create_tween()
	tw.tween_interval(1.35)
	tw.tween_callback(func() -> void:
		_sfx(CLANK_SFX, -3.5, 0.62)
		_sfx(RADIO_NOISE, -6.0, 0.82)
		_sfx(WHISPER, -8.0, 0.92)
		_flash_scare(Color(0.85, 0.14, 0.10), 0.22, 0.35, 0.045)
		_say(&"pc.lift.whisper", 3.3)
		if _lift_lamp != null:
			_lift_lamp.light_energy = 0.02
		if _lift_red_lamp != null:
			_lift_red_lamp.light_energy = 1.65
		(_cab["indicator"] as Label3D).text = "3")
	tw.tween_interval(1.65)
	tw.tween_callback(func() -> void:
		if _lift_lamp != null:
			_lift_lamp.light_energy = 1.20
		if _lift_red_lamp != null:
			_lift_red_lamp.light_energy = 0.0
		(_cab["indicator"] as Label3D).text = "1"
		_sfx(CLANK_SFX, -4.0, 1.12)
		_blink(func() -> void:
			var l_lift: Vector3 = _lobby["lift"]
			_enter_walk(l_lift + Vector3(0.0, 0.05, 1.8), PI)
			(_lobby["gate"] as StaticBody3D).collision_layer = 0
			(_lobby["pole"] as Node3D).rotation.z = deg_to_rad(-80.0)
			_lobby_phone_ringing = true
			_highlight_way(&"exit")
			_set_goal(&"pc.goal.answer_lobby_phone")
			_say(&"pc.lobby.ringing", 5.5), 0.7))


func _trigger_lobby_scare() -> void:
	mode = &"locked"
	_sfx(DOOR_HANDLE, -8.0, 1.1)
	# Короткая 0.14с вакуумная пауза перед ударом
	var tw := create_tween()
	tw.tween_interval(0.14)
	tw.tween_callback(func() -> void:
		_say(&"pc.lobby.own_voice", 4.6)
		_sfx(SUB_DROP, -1.5, 0.92)
		_sfx(WHISPER, -4.5, 0.95)
		_sfx(BREATH_CLOSE, -6.0, 0.92)
		_flash_scare(Color(0.95, 0.18, 0.14), 0.30, 0.45, 0.055)
		# Праздничная ёлка в холле мгновенно замирает зловеще-красным (как garland_red на станции!)
		_lobby_tree_red = true
		if _lobby_tree_light != null:
			_lobby_tree_light.light_color = Color(1.0, 0.12, 0.10)
			_lobby_tree_light.light_energy = 1.6
		if _lobby_ghost != null:
			_lobby_ghost.visible = true
		if _lobby_flash != null:
			_lobby_flash.light_energy = 3.8)
	tw.tween_interval(0.65)
	tw.tween_callback(func() -> void:
		if _lobby_flash != null:
			_lobby_flash.light_energy = 0.0)
	tw.tween_interval(0.14)
	tw.tween_callback(func() -> void:
		if _lobby_flash != null:
			_lobby_flash.light_energy = 2.6)
	tw.tween_interval(0.18)
	tw.tween_callback(func() -> void:
		if _lobby_ghost != null:
			_lobby_ghost.visible = false
		if _lobby_flash != null:
			_lobby_flash.light_energy = 0.0
		_say(&"pc.lobby.after_scare", 5.5)
		_set_goal(&"pc.goal.go_outside")
		mode = &"walk"
		request_mouse_capture.call_deferred())


func _build_street_dog(at: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	_world.add_child(root)
	var fur: Material = EpBuild.mat(Color(0.32, 0.25, 0.18), 0.9, "tex_cloth")
	var dark: Material = EpBuild.mat(Color(0.12, 0.10, 0.09), 0.8, "none")
	Geo.block(root, Vector3(0.24, 0.24, 0.56), Vector3(0.0, 0.38, 0.0), fur, false)
	Geo.block(root, Vector3(0.19, 0.19, 0.22), Vector3(0.0, 0.50, -0.32), fur, false)
	Geo.block(root, Vector3(0.10, 0.10, 0.14), Vector3(0.0, 0.47, -0.45), dark, false)
	for sx: float in [-0.07, 0.07]:
		Geo.block(root, Vector3(0.04, 0.09, 0.04), Vector3(sx, 0.62, -0.28), dark, false)
		for sz: float in [-0.20, 0.20]:
			Geo.block(root, Vector3(0.06, 0.28, 0.06), Vector3(sx, 0.14, sz), fur, false)
	var tail := Geo.block(root, Vector3(0.05, 0.22, 0.05), Vector3(0.0, 0.48, 0.30), fur, false)
	tail.rotation.x = deg_to_rad(32.0)
	return root


func _build_street_extras() -> void:
	# 1. Советская таксофонная будка (z = -240)
	var bx: float = -(EpBuild.ROAD_HALF + 2.6)
	var bz: float = -240.0
	_spawn_glb("res://assets/models/city/payphone_booth.glb", Vector3(bx, 0.0, bz), PI * 0.5)
	Geo.collider(_world, Vector3(1.06, 2.25, 1.06), Vector3(bx, 1.12, bz))
	EpBuild.label3d(_world, "ТЕЛЕФОН", Vector3(bx + 0.55, 2.12, bz), PI * 0.5, 0.0022, Color(0.96, 0.94, 0.88))
	_booth_lamp = Geo.omni(_world, Vector3(bx, 2.05, bz), 6.0, 1.35, Color(1.0, 0.84, 0.55))
	_booth_lamp.shadow_enabled = false

	# 4. Фонари и тёмная подворотня (z = -168..-148) для скримера #3
	for z_off: float in [-168.0, -148.0]:
		var lx: float = -(EpBuild.ROAD_HALF + 1.0)
		var l: OmniLight3D = Geo.omni(_world, Vector3(lx + 1.8, 6.2, z_off), 15.0, 1.5, Color(1.0, 0.62, 0.28))
		l.shadow_enabled = false
		_alley_lamps.append(l)
	_alley_ghost = _make_ghost(Vector3(-(EpBuild.ROAD_HALF + 3.4), 0.0, -156.0), deg_to_rad(-90.0))

	# 5. Киоск «СОЮЗПЕЧАТЬ» (z = -134)
	var kx: float = -(EpBuild.ROAD_HALF + 4.3)
	var kz: float = -134.0
	_spawn_glb("res://assets/models/city/kiosk.glb", Vector3(kx, 0.0, kz), 0.0)
	Geo.collider(_world, Vector3(2.2, 2.5, 3.0), Vector3(kx, 1.25, kz))
	EpBuild.label3d(_world, "СОЮЗПЕЧАТЬ", Vector3(kx + 1.12, 2.28, kz), PI * 0.5, 0.0032, Color(0.98, 0.90, 0.65))
	var kl: OmniLight3D = Geo.omni(_world, Vector3(kx + 1.8, 2.0, kz), 7.0, 1.25, Color(1.0, 0.84, 0.52))
	kl.shadow_enabled = false
	_spot(Vector3(kx + 1.5, 1.3, kz), 2.3, "pc.p.kiosk", func() -> void:
		_say(&"pc.kiosk_thought", 6.2))

	# 6. Лёгкий пар из-под переднего капота «Волги» у мужиков (z = -220.0)
	var car_steam := CPUParticles3D.new()
	car_steam.position = Vector3(-(EpBuild.ROAD_HALF - 1.4), 1.05, -220.0)
	car_steam.amount = 14
	car_steam.lifetime = 1.6
	car_steam.direction = Vector3(0.05, 1.0, 0.0)
	car_steam.spread = 20.0
	car_steam.initial_velocity_min = 0.18
	car_steam.initial_velocity_max = 0.40
	car_steam.gravity = Vector3(0.0, 0.08, 0.0)
	var csq := QuadMesh.new()
	csq.size = Vector2(0.14, 0.14)
	var csm := StandardMaterial3D.new()
	csm.albedo_color = Color(0.88, 0.90, 0.94, 0.14)
	csm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	csm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	csm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	csq.material = csm
	car_steam.mesh = csq
	_world.add_child(car_steam)

	# 7. Дверь и крыльцо Общежития №4 (z = -114.0 — сжатая, плотная улица ~148 м)
	var hx: float = -(EpBuild.ROAD_HALF + 5.5)
	var hz: float = -114.0
	var brick: Material = EpBuild.surf(0, Color(0.45, 0.42, 0.39))
	Geo.block(_world, Vector3(8.0, 9.0, 8.0), Vector3(hx - 3.5, 4.5, hz), brick, true)
	Geo.block(_world, Vector3(1.5, 2.4, 0.14), Vector3(hx + 0.52, 1.2, hz), EpBuild.mat(Color(0.24, 0.15, 0.10)), false)
	EpBuild.label3d(_world, "ОБЩЕЖИТИЕ №4\nул. Строителей", Vector3(hx + 0.58, 2.62, hz), PI * 0.5, 0.0024, Color(0.96, 0.90, 0.72))
	var dl: OmniLight3D = Geo.omni(_world, Vector3(hx + 1.4, 2.8, hz), 7.5, 1.55, Color(1.0, 0.78, 0.45))
	dl.shadow_enabled = false
	_spot(Vector3(hx + 1.3, 1.2, hz), 2.6, "pc.p.enter_home", func() -> void:
		_sfx(DOOR_SFX, -4.0)
		_blink(func() -> void:
			_enter_walk(HOME + Vector3(0.0, 0.05, 2.0), 0.0)
			_stage = &"home"
			_set_goal(&"pc.goal.pack_home")
			_say(&"pc.home.enter", 6.0)))


func _dress_street() -> void:
	# 1. Двое мужиков у «Волги» на z = -222 (вечерняя возня с мотором и зимним бензином)
	_person(Vector3(-(EpBuild.ROAD_HALF - 0.1), 0.0, -220.6), deg_to_rad(145.0), Color(0.22, 0.24, 0.20), Color(0.25, 0.20, 0.15), false, &"pc.npc.car_men", {"style": &"clerk", "hat": &"ushanka", "seed": 61})
	_person(Vector3(-(EpBuild.ROAD_HALF - 0.3), 0.0, -223.9), deg_to_rad(35.0), Color(0.32, 0.28, 0.24), Color(0.18, 0.15, 0.12), false, &"pc.npc.car_men", {"style": &"clerk", "hat": &"ushanka", "seed": 62})

	# 2. Телефон-автомат на z = -240
	var booth_spot: Dictionary = {}
	booth_spot = _spot(Vector3(-(EpBuild.ROAD_HALF + 2.6), 1.15, -240.0), 2.45, "pc.p.payphone", func() -> void:
		if bool(_flags.get("payphone_done", false)):
			return
		_flags["payphone_done"] = true
		booth_spot["enabled"] = false
		_sfx(RADIO_NOISE, -4.5, 0.85)
		_sfx(BREATH_CLOSE, -5.0, 0.92)
		_sfx(SUB_DROP, -3.5, 1.05)
		_flash_scare(Color(0.82, 0.18, 0.14), 0.20, 0.35, 0.04)
		_say(&"pc.street.payphone_voice", 5.8)
		if _booth_lamp != null:
			_booth_lamp.light_energy = 0.0)

	# 3. Бабушки у остановки z = -202
	_person(Vector3(-(EpBuild.ROAD_HALF + 2.8), 0.0, -201.2), deg_to_rad(-75.0), Color(0.36, 0.30, 0.28), Color(0.75, 0.74, 0.72), true, &"pc.npc.babushki", {"style": &"clerk", "long": true, "seed": 71})
	_person(Vector3(-(EpBuild.ROAD_HALF + 2.8), 0.0, -202.7), deg_to_rad(-105.0), Color(0.28, 0.34, 0.38), Color(0.68, 0.68, 0.70), true, &"pc.npc.babushki", {"style": &"clerk", "long": true, "seed": 72})

	# 4. Прохожий с псом Полканом у тёмной подворотни z = -182
	_person(Vector3(-(EpBuild.ROAD_HALF + 2.2), 0.0, -182.0), deg_to_rad(80.0), Color(0.25, 0.22, 0.20), Color(0.20, 0.16, 0.12), false, &"pc.npc.dog_man", {"style": &"clerk", "hat": &"ushanka", "seed": 81})
	_build_street_dog(Vector3(-(EpBuild.ROAD_HALF + 2.85), 0.0, -181.4), deg_to_rad(85.0))

	# 5. Работяга у тёплого киоска «Союзпечать» на z = -134
	_person(Vector3(-(EpBuild.ROAD_HALF + 2.3), 0.0, -133.2), deg_to_rad(-85.0), Color(0.30, 0.32, 0.28), Color(0.45, 0.35, 0.25), false, &"pc.npc.drunk", {"style": &"clerk", "arm": &"smoke", "hat": &"ushanka", "seed": 91})


func _build_dorm_home() -> void:
	var c: Vector3 = HOME
	var wall_m: Material = EpBuild.surf(0, Color(0.66, 0.61, 0.53))
	var floor_m: Material = EpBuild.surf(3, Color(0.44, 0.29, 0.16), Color(0.28, 0.18, 0.10))
	Geo.block(_world, Vector3(6.0, 0.2, 6.0), c + Vector3(0.0, -0.1, 0.0), floor_m, true)
	Geo.block(_world, Vector3(6.0, 0.2, 6.0), c + Vector3(0.0, 2.9, 0.0), wall_m, true)
	EpBuild.wall(_world, Vector3(6.0, 2.8, 0.2), c + Vector3(0.0, 1.4, -3.0), wall_m)
	EpBuild.wall(_world, Vector3(6.0, 2.8, 0.2), c + Vector3(0.0, 1.4, 3.0), wall_m)
	EpBuild.wall(_world, Vector3(0.2, 2.8, 6.0), c + Vector3(-3.0, 1.4, 0.0), wall_m)
	EpBuild.wall(_world, Vector3(0.2, 2.8, 6.0), c + Vector3(3.0, 1.4, 0.0), wall_m)

	var home_top: OmniLight3D = Geo.omni(_world, c + Vector3(0.0, 2.55, 0.0), 7.0, 0.72, Color(1.0, 0.86, 0.60))
	home_top.shadow_enabled = false

	# Дверь в спальню (тихо спят Лена и Надька) + бумажная снежинка от дочки
	Geo.block(_world, Vector3(0.95, 2.1, 0.08), c + Vector3(-1.4, 1.05, -2.85), EpBuild.mat(Color(0.48, 0.36, 0.24)), false)
	Geo.block(_world, Vector3(0.16, 0.16, 0.02), c + Vector3(-1.4, 1.45, -2.80), EpBuild.mat(Color(0.96, 0.96, 0.98), 0.8, "none"), false).rotation.z = deg_to_rad(45.0)
	_desk(c + Vector3(1.1, 0.0, -1.6), 0.0, true, 1.65)
	_add_garland(c + Vector3(-2.6, 2.45, -2.85), c + Vector3(2.6, 2.45, -2.85), 10, 0.28, false, 0.028)

	# Еловая ветка в банке + мандарины (прямая перекличка с избой «Кедр-7»!)
	_add_desk_ny_tree(c + Vector3(1.62, 0.78, -1.72), true)

	# Семейное фото, записка Лены и походный рюкзак на стуле
	Geo.block(_world, Vector3(0.20, 0.15, 0.03), c + Vector3(0.85, 0.85, -1.72), EpBuild.mat(Color(0.82, 0.80, 0.75)), false)
	Geo.block(_world, Vector3(0.25, 0.015, 0.20), c + Vector3(1.25, 0.79, -1.60), EpBuild.mat(Color(0.94, 0.92, 0.84), 0.85, "none"), false)
	Geo.block(_world, Vector3(0.48, 0.44, 0.48), c + Vector3(-1.8, 0.22, 0.2), EpBuild.mat(Color(0.40, 0.26, 0.15)), true)
	Geo.block(_world, Vector3(0.44, 0.56, 0.32), c + Vector3(-1.8, 0.72, 0.2), EpBuild.mat(Color(0.24, 0.32, 0.20)), true)
	Geo.cylinder(_world, 0.045, 0.22, c + Vector3(-1.62, 0.98, 0.22), EpBuild.mat(Color(0.75, 0.76, 0.78), 0.25, "tex_metal"), false)

	_spot(c + Vector3(0.85, 0.90, -1.72), 1.95, "pc.p.home_photo", func() -> void:
		_say(&"pc.home.photo_thought", 5.8))

	_spot(c + Vector3(1.62, 0.96, -1.72), 1.95, "pc.home.ny_branch", func() -> void:
		_say(&"pc.home.ny_thought", 6.0))

	_spot(c + Vector3(1.25, 0.90, -1.60), 1.95, "pc.p.home_note", func() -> void:
		_flags["home_note_read"] = true
		_open_text_doc([Loc.t(&"pc.home.lena_note")]))

	_spot(c + Vector3(-1.8, 0.75, 0.2), 2.15, "pc.p.pack_bag", func() -> void:
		if not bool(_flags.get("home_note_read", false)):
			_say(&"pc.home.read_note_first", 4.0)
			return
		_finish_to_crawler())


func _finish_to_crawler() -> void:
	mode = &"locked"
	_sfx(CLANK_SFX, -6.0, 0.9)
	_intro_part.text = ""
	_intro_place.text = Loc.t(&"pc.outro_transition")
	_intro_task.text = ""
	_intro_box.modulate.a = 0.0
	_intro_box.visible = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 1.6)
	tw.tween_property(_intro_box, "modulate:a", 1.0, 0.65)
	tw.tween_interval(2.0)
	tw.tween_callback(_finish)


func _finish() -> void:
	_close_pause_state()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finished.emit()


func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false
	if AudioMix != null and AudioMix.filter != null:
		AudioMix.filter.cutoff_hz = 18000.0


func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	# Обрабатываем обзор мышью и возврат захвата по ЛКМ в _input(), чтобы ни SubViewportContainer, ни HUD не перехватывали события.
	if mode == &"walk":
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				request_mouse_capture()
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm := event as InputEventMouseMotion
			var sens: float = 0.0022 * Settings.mouse_sens
			var ys: float = -1.0 if Settings.invert_y else 1.0
			_yaw -= mm.relative.x * sens
			_pitch = clampf(_pitch - mm.relative.y * sens * ys, -1.32, 1.32)
			return


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
			if _skip_dialog != null and _skip_dialog.visible:
				_skip_dialog.hide()
			elif _pause_settings != null and is_instance_valid(_pause_settings):
				_pause_settings.queue_free()
				_pause_settings = null
				_pause_box.visible = true
			else:
				_toggle_pause()
			get_viewport().set_input_as_handled()
		return

	if mode == &"choice":
		if event is InputEventKey and (event as InputEventKey).pressed:
			var kc: Key = (event as InputEventKey).keycode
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
		_toggle_pause()
		return

	if mode == &"walk" and event.is_action_pressed(&"interact"):
		if not _active_spot.is_empty() and bool(_active_spot.get("enabled", true)):
			(_active_spot["use"] as Callable).call()


func _open_pause_settings() -> void:
	if _pause_settings != null and is_instance_valid(_pause_settings):
		return
	_pause_box.visible = false
	_pause_settings = SettingsPanel.new()
	_pause_settings.set_anchors_preset(Control.PRESET_CENTER)
	_pause_settings.offset_left = -420.0
	_pause_settings.offset_right = 420.0
	_pause_settings.offset_top = -320.0
	_pause_settings.offset_bottom = 320.0
	_pause_layer.add_child(_pause_settings)
	_pause_settings.closed.connect(func() -> void:
		if _pause_settings != null and is_instance_valid(_pause_settings):
			_pause_settings.queue_free()
		_pause_settings = null
		if _pause_box != null:
			_pause_box.visible = true)


func _ask_skip_prologue() -> void:
	if _skip_dialog == null or not Settings.prologue_completed:
		return
	_skip_dialog.popup_centered()
	_skip_dialog.get_cancel_button().grab_focus.call_deferred()


func _close_pause_state() -> void:
	if _skip_dialog != null and _skip_dialog.visible:
		_skip_dialog.hide()
	if _pause_settings != null and is_instance_valid(_pause_settings):
		_pause_settings.queue_free()
		_pause_settings = null
	if _pause_box != null:
		_pause_box.visible = false
	if _pause_dim != null:
		_pause_dim.visible = false
	if get_tree() != null:
		get_tree().paused = false
	if AudioMix != null and AudioMix.filter != null:
		AudioMix.filter.cutoff_hz = 18000.0


func _toggle_pause() -> void:
	if _pause_box == null:
		return
	if get_tree().paused:
		_close_pause_state()
		mode = _pause_prev_mode
		request_mouse_capture.call_deferred()
	else:
		_pause_prev_mode = mode
		mode = &"locked"
		_pause_dim.visible = true
		_pause_box.visible = true
		get_tree().paused = true
		if AudioMix != null and AudioMix.filter != null:
			AudioMix.filter.cutoff_hz = 450.0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_time_acc += delta
	_sub_t -= delta
	if _sub_t <= 0.0:
		_sub.text = ""
	_cam_jolt = maxf(_cam_jolt - delta * 0.22, 0.0)
	_stalk_echo_cd = maxf(_stalk_echo_cd - delta, 0.0)

	var outdoors: bool = _cam != null and _cam.global_position.z < 100.0
	if _snow != null and _cam != null:
		_snow.global_position = _cam.global_position + Vector3(0.0, 6.0, 0.0)
		_snow.visible = outdoors
	_env.fog_density = 0.028 if outdoors else 0.004
	_env.ambient_light_color = Color(0.18, 0.22, 0.34) if outdoors else Color(0.24, 0.26, 0.34)
	_env.ambient_light_energy = 0.22 if outdoors else 0.16
	if _wind != null:
		_wind.volume_db = -21.0 if outdoors else -65.0
	if _amb_hum != null:
		_amb_hum.volume_db = -60.0 if outdoors else -26.0

	# Мерцание новогодних гирлянд + покраснение ёлки в холле после звонка
	for b: Dictionary in _ny_bulbs:
		var bm: StandardMaterial3D = b["mat"]
		var is_lb: bool = bool(b["lobby"])
		if is_lb and _lobby_tree_red:
			bm.albedo_color = Color(1.0, 0.08, 0.06)
			bm.emission = Color(1.0, 0.08, 0.06)
			bm.emission_energy_multiplier = 2.6
		else:
			var ph: float = float(b["phase"])
			var pulse: float = 0.65 + 0.35 * sin(_time_acc * 2.4 + ph)
			bm.emission_energy_multiplier = 1.6 + pulse * 1.1

	# Нервное мигание лампы в пустом коридоре после подписания дела у Ветрова
	if _stage == &"leave_building" and _flicker_lamp != null:
		var fl: float = sin(_time_acc * 27.0) * sin(_time_acc * 11.3)
		_flicker_lamp.light_energy = 0.03 if fl > 0.68 else 0.26

	# Живые фоновые микро-звуки локаций
	if _stage == &"office_415" and _cam != null and _cam.global_position.z > 590.0 and _cam.global_position.z < 610.0:
		_morse_t -= delta
		if _morse_t <= 0.0:
			_morse_t = randf_range(7.5, 13.0)
			_sfx(MORSE_FAR, -22.0, randf_range(0.95, 1.05))
	elif _stage == &"street" and _body != null:
		if absf(_body.global_position.z + 150.0) < 16.0:
			_car_crank_t -= delta
			if _car_crank_t <= 0.0:
				_car_crank_t = randf_range(5.5, 8.5)
				_sfx(ENGINE_FAIL, -18.0, randf_range(0.9, 1.05))
	elif _stage == &"home":
		_home_tick_t -= delta
		if _home_tick_t <= 0.0:
			_home_tick_t = 1.0
			_sfx(CLOCK_TICK, -24.0, 1.0)

	if _lobby_phone_ringing:
		_ring_t += delta
		if fmod(_ring_t, 2.8) < delta:
			_sfx(RING, -7.0, 1.3)

	# Стоящие NPC плавно поворачиваются к Виктору, когда он подходит рядом
	if _body != null:
		var pp: Vector3 = _body.global_position
		for entry: Dictionary in _npcs:
			if bool(entry["sit"]):
				continue
			var n: Node3D = entry["node"]
			if n == null or not is_instance_valid(n) or not n.visible:
				continue
			var to: Vector3 = pp - n.global_position
			to.y = 0.0
			var dist: float = to.length()
			var target_yaw: float = atan2(-to.x, -to.z) if dist < 3.6 and dist > 0.2 else float(entry["base_yaw"])
			n.rotation.y = lerp_angle(n.rotation.y, target_yaw, minf(delta * 4.5, 1.0))

	if mode == &"walk":
		_walk(delta)
		_check_street_events()
	elif _cam != null:
		_cam.rotation.z = randf_range(-_cam_jolt, _cam_jolt)
	_update_prompt()


func _walk(delta: float) -> void:
	_body.rotation.y = _yaw
	_cam.rotation.x = _pitch
	_cam.rotation.z = randf_range(-_cam_jolt, _cam_jolt)
	var inp: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var dir: Vector3 = _body.global_transform.basis * Vector3(inp.x, 0.0, inp.y)
	dir.y = 0.0
	var spd: float = 3.7 if Input.is_action_pressed(&"sprint") else 2.55
	var moving: bool = dir.length_squared() > 0.001
	var in_stalk_zone: bool = _stage == &"street" and _body.global_position.z > -115.0 and _body.global_position.z < -81.0

	if moving:
		dir = dir.normalized()
		_body.velocity = dir * spd
		_step_t -= delta * (spd / 2.55)
		if _step_t <= 0.0:
			_step_t = 0.44
			var outdoors: bool = _body.global_position.z < 100.0
			var sfx_path: String = SNOW_STEPS[randi() % SNOW_STEPS.size()] if outdoors else WOOD_STEPS[randi() % WOOD_STEPS.size()]
			_sfx(sfx_path, -13.0, randf_range(0.92, 1.08))
			# Хоррор-эффект: на тёмном участке улицы кто-то шагает по снегу прямо за спиной в такт!
			if in_stalk_zone and _stalk_echo_cd <= 0.0:
				_stalk_echo_cd = 0.40
				get_tree().create_timer(0.22).timeout.connect(func() -> void:
					if is_inside_tree() and _stage == &"street":
						_sfx(SNOW_STEPS[2], -11.5, randf_range(0.82, 0.90)))
	else:
		_body.velocity = Vector3.ZERO
		# Когда останавливаешься — раздаётся один лишний шаг за спиной и замирает
		if _stalk_was_moving and in_stalk_zone and _stalk_echo_cd <= 0.0:
			_stalk_echo_cd = 1.6
			get_tree().create_timer(0.28).timeout.connect(func() -> void:
				if is_inside_tree() and _stage == &"street":
					_sfx(SNOW_STEPS[3], -9.5, 0.84))
	_stalk_was_moving = moving

	_body.move_and_slide()
	_body.global_position.y = 0.05


func _check_street_events() -> void:
	if _stage != &"street":
		return
	var z: float = _body.global_position.z
	if z > -250.0 and not _street_triggers.has("t_ny"):
		_street_triggers["t_ny"] = true
		_say(&"pc.street.ny_thought", 6.0)
	elif z > -244.0 and not _street_triggers.has("t_ring"):
		_street_triggers["t_ring"] = true
		_sfx(RING, -6.0, 1.25)
		_say(&"pc.street.payphone_ring", 4.8)
	elif z > -226.0 and not _street_triggers.has("t1"):
		_street_triggers["t1"] = true
		_say(&"pc.street.thought1", 5.8)
	elif z > -194.0 and not _street_triggers.has("t_steps"):
		_street_triggers["t_steps"] = true
		_say(&"pc.street.steps_behind", 5.5)
	elif z > -186.0 and not _street_triggers.has("t_dog"):
		_street_triggers["t_dog"] = true
		_sfx(DOG_BARK, -8.0, 1.0)
		get_tree().create_timer(0.65).timeout.connect(func() -> void:
			if is_inside_tree() and _stage == &"street":
				_sfx(DOG_GROWL, -9.0, 0.95))
		_say(&"pc.street.dog_bark", 4.8)
	elif z > -162.0 and not _street_triggers.has("t_alley"):
		_street_triggers["t_alley"] = true
		_trigger_alley_scare()
	elif z > -142.0 and not _street_triggers.has("t2"):
		_street_triggers["t2"] = true
		_say(&"pc.street.thought2", 5.5)
	elif z > -122.0 and not _street_triggers.has("t3"):
		_street_triggers["t3"] = true
		_say(&"pc.street.thought3", 5.5)


func _trigger_alley_scare() -> void:
	# Фонари гаснут каскадом, силуэт замирает в подворотне на вспышку — и исчезает
	_sfx(CLANK_SFX, -5.0, 0.68)
	if _alley_lamps.size() > 0:
		_alley_lamps[0].light_energy = 0.0
	var tw := create_tween()
	tw.tween_interval(0.18)
	tw.tween_callback(func() -> void:
		if _alley_lamps.size() > 1:
			_alley_lamps[1].light_energy = 0.0
		_sfx(SUB_DROP, -2.5, 0.95)
		_sfx(BREATH_CLOSE, -6.0, 0.88)
		_sfx(SHRIEK, -14.0, 0.82)
		_flash_scare(Color(0.88, 0.92, 1.0), 0.18, 0.24, 0.05)
		if _alley_ghost != null:
			_alley_ghost.visible = true
		_say(&"pc.street.alley_scare", 5.2))
	tw.tween_interval(0.95)
	tw.tween_callback(func() -> void:
		if _alley_lamps.size() > 1:
			_alley_lamps[1].light_energy = 1.9)
	tw.tween_interval(0.14)
	tw.tween_callback(func() -> void:
		if _alley_lamps.size() > 1:
			_alley_lamps[1].light_energy = 0.0
		if _alley_ghost != null:
			_alley_ghost.visible = false)


func _update_prompt() -> void:
	_active_spot = {}
	_prompt.text = ""
	if mode != &"walk":
		return
	var best: float = 1e9
	var cp: Vector3 = _cam.global_position
	for s: Dictionary in _spots:
		if not bool(s.get("enabled", true)):
			continue
		var spos: Vector3 = s["pos"]
		var d: float = cp.distance_to(spos)
		if d < float(s["r"]) and d < best:
			best = d
			_active_spot = s
	if not _active_spot.is_empty():
		var tv: Variant = _active_spot["text"]
		_prompt.text = String((tv as Callable).call()) if tv is Callable else Loc.t(StringName(String(tv)))

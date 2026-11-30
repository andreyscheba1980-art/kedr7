class_name PrologueDossierUI
extends Control
## Закрытая папка Ветрова: газетная вырезка 1982 г., ч/б снимок с «Зенита» и подписка о неразглашении.

signal signed

const PAGE_SFX := "res://assets/sfx/page_turn.wav"
const STAMP_SFX := "res://assets/audio/clank.ogg"

var _page := 0
var _is_signed := false
var _pages_box: Control
var _tab_btns: Array[Button] = []
var _stamp_lbl: Label
var _sign_btn: Button
var _close_btn: Button
var _hint_lbl: Label
var _photo_canvas: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.018, 0.84)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var folder := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.27, 0.21, 0.14)
	fsb.border_color = Color(0.14, 0.10, 0.06)
	fsb.set_border_width_all(3)
	fsb.set_content_margin_all(20)
	folder.add_theme_stylebox_override(&"panel", fsb)
	UiKit.place(self, folder, 0.5, 0.5, 0.5, 0.5, -470, -330, 470, 330)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 12)
	folder.add_child(root_col)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	root_col.add_child(top_bar)

	var hdr := UiKit.label(Loc.t(&"pc.doc.folder_hdr"), 16)
	hdr.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65))
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(hdr)

	for i in 3:
		var idx := i
		var tb := UiKit.button(Loc.t(StringName("pc.doc.tab%d" % (i + 1))), func() -> void: _show_page(idx))
		top_bar.add_child(tb)
		_tab_btns.append(tb)

	var sheet := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.88, 0.84, 0.75)
	psb.border_color = Color(0.45, 0.40, 0.32)
	psb.set_border_width_all(1)
	psb.set_content_margin_all(24)
	sheet.add_theme_stylebox_override(&"panel", psb)
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_col.add_child(sheet)

	_pages_box = Control.new()
	_pages_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(_pages_box)

	var bot := HBoxContainer.new()
	bot.add_theme_constant_override("separation", 12)
	root_col.add_child(bot)

	_hint_lbl = UiKit.label(Loc.t(&"pc.doc.hint"), 14)
	_hint_lbl.add_theme_color_override("font_color", Color(0.85, 0.80, 0.68))
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot.add_child(_hint_lbl)

	_sign_btn = UiKit.button(Loc.t(&"pc.doc.sign_btn"), _do_sign)
	_sign_btn.visible = false
	bot.add_child(_sign_btn)

	_close_btn = UiKit.button(Loc.t(&"pc.doc.next_btn"), _next_or_close)
	bot.add_child(_close_btn)

	_show_page(0)


func _show_page(idx: int) -> void:
	_page = clampi(idx, 0, 2)
	for c in _pages_box.get_children():
		c.queue_free()
	_photo_canvas = null
	_stamp_lbl = null

	for i in _tab_btns.size():
		_tab_btns[i].modulate = Color(1.0, 0.85, 0.45) if i == _page else Color(0.75, 0.72, 0.66)

	var a := AudioStreamPlayer.new()
	a.stream = AudioDirector.cached_stream(PAGE_SFX)
	a.volume_db = -8.0
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)

	if _page == 0:
		_build_newspaper_page()
		_sign_btn.visible = false
		_close_btn.text = Loc.t(&"pc.doc.next_btn")
	elif _page == 1:
		_build_photo_page()
		_sign_btn.visible = false
		_close_btn.text = Loc.t(&"pc.doc.next_btn")
	else:
		_build_undertaking_page()
		_sign_btn.visible = not _is_signed
		_close_btn.visible = _is_signed
		_close_btn.text = Loc.t(&"pc.doc.done_btn")


func _build_newspaper_page() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 10)
	_pages_box.add_child(col)

	var mast := Label.new()
	mast.text = Loc.t(&"pc.doc.news_mast")
	mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mast.add_theme_font_size_override(&"font_size", 22)
	mast.add_theme_color_override(&"font_color", Color(0.10, 0.10, 0.10))
	col.add_child(mast)

	var rule := ColorRect.new()
	rule.color = Color(0.15, 0.15, 0.15)
	rule.custom_minimum_size = Vector2(0, 2)
	col.add_child(rule)

	var sub := Label.new()
	sub.text = Loc.t(&"pc.doc.news_sub")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override(&"font_size", 13)
	sub.add_theme_color_override(&"font_color", Color(0.28, 0.25, 0.22))
	col.add_child(sub)

	var head := Label.new()
	head.text = Loc.t(&"pc.doc.news_head")
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_font_size_override(&"font_size", 20)
	head.add_theme_color_override(&"font_color", Color(0.08, 0.08, 0.08))
	col.add_child(head)

	var body := Label.new()
	body.text = Loc.t(&"pc.doc.news_body")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override(&"font_size", 16)
	body.add_theme_color_override(&"font_color", Color(0.14, 0.13, 0.12))
	col.add_child(body)

	var stamp := Label.new()
	stamp.text = Loc.t(&"pc.doc.news_censor")
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stamp.add_theme_font_size_override(&"font_size", 16)
	stamp.add_theme_color_override(&"font_color", Color(0.68, 0.12, 0.10))
	col.add_child(stamp)


func _build_photo_page() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 12)
	_pages_box.add_child(col)

	var title := Label.new()
	title.text = Loc.t(&"pc.doc.photo_title")
	title.add_theme_font_size_override(&"font_size", 16)
	title.add_theme_color_override(&"font_color", Color(0.12, 0.11, 0.10))
	col.add_child(title)

	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.94, 0.91)
	sb.border_color = Color(0.25, 0.24, 0.22)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(12)
	frame.add_theme_stylebox_override(&"panel", sb)
	frame.custom_minimum_size = Vector2(0, 290)
	col.add_child(frame)

	_photo_canvas = Control.new()
	_photo_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_photo_canvas.draw.connect(_draw_zenit_photo)
	frame.add_child(_photo_canvas)

	var cap := Label.new()
	cap.text = Loc.t(&"pc.doc.photo_caption")
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.add_theme_font_size_override(&"font_size", 15)
	cap.add_theme_color_override(&"font_color", Color(0.15, 0.13, 0.12))
	col.add_child(cap)


func _draw_zenit_photo() -> void:
	if _photo_canvas == null:
		return
	var r := _photo_canvas.get_rect()
	var w := r.size.x
	var h := r.size.y
	# Ночное зернистое небо и склон
	_photo_canvas.draw_rect(Rect2(0, 0, w, h * 0.58), Color(0.11, 0.12, 0.13))
	_photo_canvas.draw_rect(Rect2(0, h * 0.58, w, h * 0.42), Color(0.68, 0.70, 0.69))
	# Дальний ельник (зубцы)
	var rng := RandomNumberGenerator.new()
	rng.seed = 198211
	for i in range(42):
		var tx := (float(i) / 41.0) * w
		var th := rng.randf_range(24.0, 56.0)
		var pts := PackedVector2Array([
			Vector2(tx - 10.0, h * 0.59),
			Vector2(tx, h * 0.59 - th),
			Vector2(tx + 10.0, h * 0.59),
		])
		_photo_canvas.draw_colored_polygon(pts, Color(0.08, 0.09, 0.09))
	# Силуэт метеостанции справа от центра
	var hx := w * 0.44
	var hy := h * 0.58
	_photo_canvas.draw_rect(Rect2(hx, hy - 58.0, 108.0, 62.0), Color(0.16, 0.17, 0.17))
	var roof := PackedVector2Array([
		Vector2(hx - 8.0, hy - 58.0),
		Vector2(hx + 54.0, hy - 96.0),
		Vector2(hx + 116.0, hy - 58.0),
	])
	_photo_canvas.draw_colored_polygon(roof, Color(0.12, 0.12, 0.13))
	# Освещённое окно (пустое)
	_photo_canvas.draw_rect(Rect2(hx + 22.0, hy - 40.0, 22.0, 24.0), Color(0.82, 0.82, 0.79))
	# Мачта сбоку
	_photo_canvas.draw_line(Vector2(hx + 148.0, hy), Vector2(hx + 148.0, hy - 135.0), Color(0.12, 0.12, 0.13), 2.5)
	# Фигура у кромки леса слева — слишком высокая и без шапки
	var fx := w * 0.18
	var fy := h * 0.63
	_photo_canvas.draw_rect(Rect2(fx - 5.0, fy - 58.0, 10.0, 58.0), Color(0.05, 0.05, 0.05))
	_photo_canvas.draw_circle(Vector2(fx, fy - 65.0), 5.5, Color(0.05, 0.05, 0.05))
	# Красный карандашный круг и стрелка куратора
	_photo_canvas.draw_arc(Vector2(fx, fy - 34.0), 34.0, 0.0, TAU, 32, Color(0.75, 0.12, 0.10, 0.92), 2.6)
	_photo_canvas.draw_line(Vector2(fx + 28.0, fy - 56.0), Vector2(fx + 62.0, fy - 86.0), Color(0.75, 0.12, 0.10, 0.92), 2.2)
	# Плёночные царапины
	for i in range(18):
		var sx := rng.randf_range(0.0, w)
		var sy := rng.randf_range(0.0, h)
		_photo_canvas.draw_line(Vector2(sx, sy), Vector2(sx + rng.randf_range(-18.0, 18.0), sy + rng.randf_range(-3.0, 3.0)), Color(0.95, 0.95, 0.92, 0.18), 1.0)


func _build_undertaking_page() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 12)
	_pages_box.add_child(col)

	var body := Label.new()
	body.text = Loc.t(&"pc.doc.form_body")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override(&"font_size", 16)
	body.add_theme_color_override(&"font_color", Color(0.11, 0.11, 0.11))
	col.add_child(body)

	_stamp_lbl = Label.new()
	_stamp_lbl.text = Loc.t(&"pc.doc.signed_stamp") if _is_signed else Loc.t(&"pc.doc.unsigned_line")
	_stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stamp_lbl.add_theme_font_size_override(&"font_size", 18)
	_stamp_lbl.add_theme_color_override(&"font_color", Color(0.72, 0.12, 0.10) if _is_signed else Color(0.35, 0.33, 0.30))
	col.add_child(_stamp_lbl)


func _do_sign() -> void:
	if _is_signed:
		return
	_is_signed = true
	var a := AudioStreamPlayer.new()
	a.stream = AudioDirector.cached_stream(STAMP_SFX)
	a.volume_db = -3.0
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
	if _stamp_lbl != null:
		_stamp_lbl.text = Loc.t(&"pc.doc.signed_stamp")
		_stamp_lbl.add_theme_color_override(&"font_color", Color(0.72, 0.12, 0.10))
	_sign_btn.visible = false
	_close_btn.visible = true
	_close_btn.text = Loc.t(&"pc.doc.done_btn")


func _next_or_close() -> void:
	if _page < 2:
		_show_page(_page + 1)
	elif _is_signed:
		signed.emit()
		queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		if _page == 2 and not _is_signed:
			_do_sign()
		else:
			_next_or_close()
	elif event.is_action_pressed(&"ui_right"):
		get_viewport().set_input_as_handled()
		_show_page(mini(_page + 1, 2))
	elif event.is_action_pressed(&"ui_left"):
		get_viewport().set_input_as_handled()
		_show_page(maxi(_page - 1, 0))
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		if _is_signed:
			signed.emit()
			queue_free()

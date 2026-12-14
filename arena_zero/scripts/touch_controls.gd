class_name TouchControls
extends Control
## On-screen controls: left floating move stick, right touch drag look,
## PUBG-style lean left/right, jump, crouch, aim (ADS), fire, and reload buttons.
## Touching/dragging buttons NEVER rotates the camera.

signal reload_pressed
signal jump_pressed

const STICK_RADIUS := 105.0
const LEFT_ZONE := 0.42
const DEADZONE := 0.12

var move_vector := Vector2.ZERO   # x: right, y: down (screen space)
var fire_held := false
var aiming := false
var crouching := false
var lean_left := false
var lean_right := false
var edit_layout := false

var _look_delta := Vector2.ZERO
var _move_touch := -1
var _look_touch := -1
var _fire_touch := -1
var _aim_touch := -1
var _crouch_touch := -1
var _reload_touch := -1
var _jump_touch := -1
var _lean_l_touch := -1
var _lean_r_touch := -1
var _drag_btn_id := ""
var _drag_touch := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO

var _fire_center := Vector2.ZERO
var _aim_center := Vector2.ZERO
var _crouch_center := Vector2.ZERO
var _reload_center := Vector2.ZERO
var _jump_center := Vector2.ZERO
var _lean_l_center := Vector2.ZERO
var _lean_r_center := Vector2.ZERO

const FIRE_R := 80.0
const AIM_R := 56.0
const CROUCH_R := 54.0
const RELOAD_R := 52.0
const JUMP_R := 52.0
const LEAN_R := 46.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_centers()

func consume_look() -> Vector2:
	var d := _look_delta
	_look_delta = Vector2.ZERO
	return d

func reset() -> void:
	_move_touch = -1
	_look_touch = -1
	_fire_touch = -1
	_aim_touch = -1
	_crouch_touch = -1
	_reload_touch = -1
	_jump_touch = -1
	_lean_l_touch = -1
	_lean_r_touch = -1
	_drag_btn_id = ""
	_drag_touch = -1
	move_vector = Vector2.ZERO
	fire_held = false
	lean_left = false
	lean_right = false
	_look_delta = Vector2.ZERO

func set_edit_mode(enabled: bool) -> void:
	edit_layout = enabled
	_drag_btn_id = ""
	_drag_touch = -1
	if enabled:
		fire_held = false
		lean_left = false
		lean_right = false
		_fire_touch = -1
		_aim_touch = -1
		_crouch_touch = -1
		_reload_touch = -1
		_jump_touch = -1
		_lean_l_touch = -1
		_lean_r_touch = -1
		_move_touch = -1
		_look_touch = -1
		move_vector = Vector2.ZERO
	else:
		GameState.save_game()
	queue_redraw()

func reset_layout() -> void:
	GameState.reset_hud_layout()
	_update_centers()
	queue_redraw()

func _update_centers() -> void:
	var view := get_viewport_rect().size
	if view.x <= 1.0 or view.y <= 1.0:
		view = Vector2(1280.0, 720.0)
	_fire_center = Vector2(GameState.fire_pos.x * view.x, GameState.fire_pos.y * view.y)
	_aim_center = Vector2(GameState.aim_pos.x * view.x, GameState.aim_pos.y * view.y)
	_crouch_center = Vector2(GameState.crouch_pos.x * view.x, GameState.crouch_pos.y * view.y)
	_reload_center = Vector2(GameState.reload_pos.x * view.x, GameState.reload_pos.y * view.y)
	_jump_center = Vector2(GameState.jump_pos.x * view.x, GameState.jump_pos.y * view.y)
	_lean_l_center = Vector2(GameState.lean_left_pos.x * view.x, GameState.lean_left_pos.y * view.y)
	_lean_r_center = Vector2(GameState.lean_right_pos.x * view.x, GameState.lean_right_pos.y * view.y)

var _last_view := Vector2.ZERO
var _last_state := ""

func _process(_delta: float) -> void:
	var view := get_viewport_rect().size
	var state := "%.2f_%.2f_%.2f_%.2f_%.2f_%.2f_%.2f_%s_%s_%s_%s_%s_%s_%s" % [
		_stick_pos.x, _stick_pos.y, _fire_center.x, _fire_center.y,
		_jump_center.x, _lean_l_center.x, _lean_r_center.x,
		str(_move_touch != -1), str(fire_held), str(aiming), str(crouching),
		str(lean_left), str(lean_right), str(edit_layout)
	]
	if view != _last_view or state != _last_state:
		_last_view = view
		_last_state = state
		_update_centers()
		queue_redraw()

func _btn_radius(btn_id: String) -> float:
	match btn_id:
		"fire": return FIRE_R
		"aim": return AIM_R
		"crouch": return CROUCH_R
		"reload": return RELOAD_R
		"jump": return JUMP_R
		"lean_l", "lean_r": return LEAN_R
		_: return 50.0

func _hit_button(pos: Vector2) -> String:
	var best_id := ""
	var best_dist := INF
	var candidates := [
		["fire", _fire_center, FIRE_R * 1.35],
		["aim", _aim_center, AIM_R * 1.35],
		["crouch", _crouch_center, CROUCH_R * 1.35],
		["reload", _reload_center, RELOAD_R * 1.35],
		["jump", _jump_center, JUMP_R * 1.35],
		["lean_l", _lean_l_center, LEAN_R * 1.35],
		["lean_r", _lean_r_center, LEAN_R * 1.35],
	]
	for item in candidates:
		var d := pos.distance_to(item[1])
		if d <= item[2] and d < best_dist:
			best_dist = d
			best_id = item[0]
	return best_id

func _apply_btn_pos(btn_id: String, pos: Vector2) -> void:
	var view := get_viewport_rect().size
	if view.x <= 1.0 or view.y <= 1.0:
		view = Vector2(1280.0, 720.0)
	var r := _btn_radius(btn_id)
	var clamped_x := clampf(pos.x, r + 8.0, view.x - r - 8.0)
	var clamped_y := clampf(pos.y, r + 8.0, view.y - r - 8.0)
	var nx := clamped_x / view.x
	var ny := clamped_y / view.y
	match btn_id:
		"fire":
			GameState.fire_pos = Vector2(nx, ny)
			_fire_center = Vector2(clamped_x, clamped_y)
		"aim":
			GameState.aim_pos = Vector2(nx, ny)
			_aim_center = Vector2(clamped_x, clamped_y)
		"crouch":
			GameState.crouch_pos = Vector2(nx, ny)
			_crouch_center = Vector2(clamped_x, clamped_y)
		"reload":
			GameState.reload_pos = Vector2(nx, ny)
			_reload_center = Vector2(clamped_x, clamped_y)
		"jump":
			GameState.jump_pos = Vector2(nx, ny)
			_jump_center = Vector2(clamped_x, clamped_y)
		"lean_l":
			GameState.lean_left_pos = Vector2(nx, ny)
			_lean_l_center = Vector2(clamped_x, clamped_y)
		"lean_r":
			GameState.lean_right_pos = Vector2(nx, ny)
			_lean_r_center = Vector2(clamped_x, clamped_y)

func _unhandled_input(event: InputEvent) -> void:
	var t := event as InputEventScreenTouch
	if t != null:
		if t.pressed:
			_press(t.index, t.position)
		else:
			_release(t.index)
		return
	var d := event as InputEventScreenDrag
	if d != null:
		_drag(d.index, d.position, d.relative)

func _press(index: int, pos: Vector2) -> void:
	_update_centers()
	var hit := _hit_button(pos)
	if edit_layout:
		if hit != "" and _drag_btn_id == "":
			_drag_btn_id = hit
			_drag_touch = index
			_apply_btn_pos(hit, pos)
		return

	# Any touch starting on a button is strictly bound to that button and NEVER assigned to camera look
	if hit == "fire":
		if _fire_touch == -1:
			_fire_touch = index
			fire_held = true
		return
	elif hit == "aim":
		if _aim_touch == -1:
			_aim_touch = index
			aiming = not aiming
		return
	elif hit == "crouch":
		if _crouch_touch == -1:
			_crouch_touch = index
			if GameState.crouch_toggle:
				crouching = not crouching
			else:
				crouching = true
		return
	elif hit == "reload":
		if _reload_touch == -1:
			_reload_touch = index
			reload_pressed.emit()
		return
	elif hit == "jump":
		if _jump_touch == -1:
			_jump_touch = index
			jump_pressed.emit()
		return
	elif hit == "lean_l":
		if _lean_l_touch == -1:
			_lean_l_touch = index
			if GameState.lean_toggle:
				lean_left = not lean_left
				if lean_left:
					lean_right = false
			else:
				lean_left = true
				lean_right = false
		return
	elif hit == "lean_r":
		if _lean_r_touch == -1:
			_lean_r_touch = index
			if GameState.lean_toggle:
				lean_right = not lean_right
				if lean_right:
					lean_left = false
			else:
				lean_right = true
				lean_left = false
		return

	if pos.x < get_viewport_rect().size.x * LEFT_ZONE:
		if _move_touch == -1:
			_move_touch = index
			_stick_origin = pos
			_stick_pos = pos
	elif _look_touch == -1:
		_look_touch = index

func _drag(index: int, pos: Vector2, rel: Vector2) -> void:
	if edit_layout:
		if _drag_btn_id != "" and index == _drag_touch:
			_apply_btn_pos(_drag_btn_id, pos)
		return

	# Ignore drag completely if finger belongs to HUD buttons
	if index in [_fire_touch, _aim_touch, _crouch_touch, _reload_touch, _jump_touch, _lean_l_touch, _lean_r_touch]:
		return

	if index == _move_touch:
		var off := (pos - _stick_origin).limit_length(STICK_RADIUS)
		_stick_pos = _stick_origin + off
		move_vector = off / STICK_RADIUS
		if move_vector.length() < DEADZONE:
			move_vector = Vector2.ZERO
	elif index == _look_touch:
		var ads_mult := 0.65 if aiming else 1.0
		_look_delta += rel * GameState.sensitivity * ads_mult

func _release(index: int) -> void:
	if edit_layout:
		if index == _drag_touch:
			_drag_btn_id = ""
			_drag_touch = -1
		return
	if index == _move_touch:
		_move_touch = -1
		move_vector = Vector2.ZERO
	elif index == _look_touch:
		_look_touch = -1
	elif index == _fire_touch:
		_fire_touch = -1
		fire_held = false
	elif index == _aim_touch:
		_aim_touch = -1
	elif index == _crouch_touch:
		_crouch_touch = -1
		if not GameState.crouch_toggle:
			crouching = false
	elif index == _reload_touch:
		_reload_touch = -1
	elif index == _jump_touch:
		_jump_touch = -1
	elif index == _lean_l_touch:
		_lean_l_touch = -1
		if not GameState.lean_toggle:
			lean_left = false
	elif index == _lean_r_touch:
		_lean_r_touch = -1
		if not GameState.lean_toggle:
			lean_right = false

func _draw_circle_btn(font: Font, center: Vector2, r: float, fill: Color, border: Color, label: String, fsize: int) -> void:
	draw_circle(center, r, fill)
	draw_arc(center, r, 0.0, TAU, 36, border, 2.5)
	draw_string(font, center + Vector2(-r, fsize * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fsize)

func _draw() -> void:
	_update_centers()
	var font := ThemeDB.fallback_font
	var view := get_viewport_rect().size

	if edit_layout:
		draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.04, 0.08, 0.35), true)
		draw_string(font, Vector2(0.0, view.y * 0.16),
			"ПЕРЕТАЩИТЕ КНОПКИ В ЛЮБУЮ ТОЧКУ ЭКРАНА",
			HORIZONTAL_ALIGNMENT_CENTER, view.x, 24, Color(1.0, 0.88, 0.3))

	# Move stick visual
	if _move_touch != -1:
		draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.12))
		draw_arc(_stick_origin, STICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.38), 3.0)
		draw_circle(_stick_pos, 42.0, Color(1, 1, 1, 0.42))
	else:
		var hint := Vector2(195.0, view.y - 185.0)
		draw_arc(hint, STICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.18), 3.0)

	var border_col := Color(1.0, 0.85, 0.25, 0.95) if edit_layout else Color(1, 1, 1, 0.35)

	# Fire button
	var fire_alpha := 0.62 if fire_held else 0.34
	_draw_circle_btn(font, _fire_center, FIRE_R, Color(1.0, 0.26, 0.16, fire_alpha), border_col, "ОГОНЬ", 22)

	# Aim button
	var aim_col := Color(0.22, 0.72, 1.0, 0.55) if aiming else Color(0.15, 0.20, 0.28, 0.42)
	_draw_circle_btn(font, _aim_center, AIM_R, aim_col, border_col, "ПРИЦЕЛ", 16)

	# Crouch button
	var crouch_col := Color(1.0, 0.68, 0.18, 0.58) if crouching else Color(0.15, 0.20, 0.28, 0.42)
	_draw_circle_btn(font, _crouch_center, CROUCH_R, crouch_col, border_col, "СЕСТЬ", 16)

	# Reload button
	_draw_circle_btn(font, _reload_center, RELOAD_R, Color(0.15, 0.20, 0.28, 0.42), border_col, "ПЕРЕЗ", 16)

	# Jump button
	_draw_circle_btn(font, _jump_center, JUMP_R, Color(0.18, 0.68, 0.42, 0.48), border_col, "ПРЫЖ", 16)

	# PUBG-style Lean Left & Lean Right buttons
	var lean_l_col := Color(0.95, 0.55, 0.15, 0.65) if lean_left else Color(0.14, 0.19, 0.27, 0.45)
	_draw_circle_btn(font, _lean_l_center, LEAN_R, lean_l_col, border_col, "НАКЛ ◄", 15)

	var lean_r_col := Color(0.95, 0.55, 0.15, 0.65) if lean_right else Color(0.14, 0.19, 0.27, 0.45)
	_draw_circle_btn(font, _lean_r_center, LEAN_R, lean_r_col, border_col, "НАКЛ ►", 15)

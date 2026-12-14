class_name Player
extends CharacterBody3D
## First-person player: movement from the stick, look from touch drag,
## jump, PUBG-style lean left/right, ADS aim, crouch, PUBG-like recoil kick & recovery,
## hitscan weapons with headshots for all weapons, viewmodel with hands.

signal stats_changed
signal damaged
signal hit_confirmed(is_headshot: bool, dmg: float, world_pos: Vector3)
signal weapon_fired(origin: Vector3, direction: Vector3, spread: float, pellets: int, weapon_id: String)
signal died

const SPEED := 6.0
const CROUCH_SPEED := 3.3
const LEAN_SPEED_MULT := 0.85
const LOOK_SENS := 0.0024
const GRAVITY := 20.0
const JUMP_VELOCITY := 7.4
const MAX_HEALTH := 100.0
const MASK_SHOTS := 1 | 4 | 8   # world + bot body + bot head

const STAND_EYE_Y := 1.6
const CROUCH_EYE_Y := 0.95
const STAND_CAP_H := 1.8
const CROUCH_CAP_H := 1.1

const LEAN_OFFSET_X := 0.42
const LEAN_ROLL_DEG := 14.5

var controls: TouchControls
var camera: Camera3D
var health := MAX_HEALTH
var active := true
var weapon_id := "pistol"
var weapon: Dictionary = {}
var ammo := 0
var reloading := false
var is_crouching := false
var is_aiming := false
var lean_factor := 0.0   # -1.0 = lean left, +1.0 = lean right

var _cap: CapsuleShape3D
var _shape_node: CollisionShape3D
var _cooldown := 0.0
var _reload_left := 0.0
var _semi_lock := false
var _pitch := 0.0
var _recoil_pitch := 0.0
var _recoil_yaw := 0.0
var _recoil_dir_h := 1.0
var _shots_fired_burst := 0
var _coyote_timer := 0.0

var _gun: Node3D
var _model: Node3D
var _flash: Node3D
var _flash_t := 0.0
var _shake := 0.0
var _bob_t := 0.0
var _death_animating := false
var _death_anim_time := 0.0
var _death_start_pitch := 0.0
var _death_start_roll := 0.0
var _death_start_eye_y := STAND_EYE_Y
var _gun_hip := Vector3(0.17, -0.20, -0.42)
var _gun_ads := Vector3(0.0, -0.135, -0.34)

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	_shape_node = CollisionShape3D.new()
	_cap = CapsuleShape3D.new()
	_cap.radius = 0.4
	_cap.height = STAND_CAP_H
	_shape_node.shape = _cap
	_shape_node.position.y = STAND_CAP_H * 0.5
	add_child(_shape_node)

	camera = Camera3D.new()
	camera.position.y = STAND_EYE_Y
	camera.fov = 75.0
	camera.near = 0.03
	add_child(camera)
	camera.current = true

	_gun = Node3D.new()
	_gun.scale = Vector3.ONE * 0.72
	camera.add_child(_gun)

func setup(ctrl: TouchControls, id: String) -> void:
	controls = ctrl
	set_weapon(id)

func set_weapon(id: String) -> void:
	weapon_id = id
	weapon = GameState.WEAPONS[id]
	ammo = weapon.mag
	reloading = false
	_shots_fired_burst = 0
	if _model != null:
		_gun.remove_child(_model)
		_model.queue_free()
	_model = WeaponModels.build(id, true)
	_gun.add_child(_model)
	_flash = _model.get_meta("flash")
	_gun.position = _gun_ads if is_aiming else _gun_hip
	stats_changed.emit()

func apply_pickup(kind: String) -> bool:
	if not active:
		return false
	if kind == "medkit":
		if health >= MAX_HEALTH:
			return false
		health = minf(MAX_HEALTH, health + 30.0)
	else:
		var mag_size := int(weapon.get("mag", 0))
		if ammo >= mag_size:
			return false
		ammo = mini(mag_size, ammo + maxi(1, ceili(float(mag_size) * 0.4)))
		reloading = false
	stats_changed.emit()
	return true

func start_reload() -> void:
	if not active or reloading or ammo == int(weapon.mag):
		return
	reloading = true
	_reload_left = weapon.reload
	_shots_fired_burst = 0
	stats_changed.emit()

func jump() -> void:
	if not active or controls == null:
		return
	if is_on_floor() or _coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY
		_coyote_timer = 0.0
		_shake = maxf(_shake, 0.10)

func take_damage(amount: float) -> void:
	if not active:
		return
	health = maxf(0.0, health - amount)
	_shake = 0.25
	damaged.emit()
	stats_changed.emit()
	if health <= 0.0:
		active = false
		_begin_death_animation()
		died.emit()

func _begin_death_animation() -> void:
	_death_animating = true
	_death_anim_time = 0.0
	_death_start_pitch = camera.rotation.x
	_death_start_roll = camera.rotation.z
	_death_start_eye_y = camera.position.y
	_shake = 0.45

func reset_for_round() -> void:
	health = MAX_HEALTH
	active = true
	reloading = false
	ammo = int(weapon.get("mag", 0))
	is_crouching = false
	is_aiming = false
	lean_factor = 0.0
	_pitch = 0.0
	_recoil_pitch = 0.0
	_recoil_yaw = 0.0
	_death_animating = false
	_death_anim_time = 0.0
	camera.position = Vector3(0.0, STAND_EYE_Y, 0.0)
	camera.rotation = Vector3.ZERO
	camera.current = true
	_gun.visible = true
	_gun.position = _gun_hip
	if controls != null:
		controls.reset()
	stats_changed.emit()

func _process(delta: float) -> void:
	if _death_animating:
		_death_anim_time += delta
		var fall := clampf(_death_anim_time / 0.95, 0.0, 1.0)
		fall = fall * fall * (3.0 - 2.0 * fall)
		camera.position.y = lerpf(_death_start_eye_y, _death_start_eye_y - 0.48, fall)
		camera.rotation.x = _death_start_pitch + deg_to_rad(42.0) * fall
		camera.rotation.z = _death_start_roll + deg_to_rad(24.0) * fall
		_gun.position = _gun_hip + Vector3(0.04 * fall, -0.18 * fall, 0.12 * fall)
		return
	is_aiming = controls != null and controls.aiming and not reloading
	is_crouching = controls != null and controls.crouching

	var target_lean := 0.0
	if controls != null:
		if controls.lean_left and not controls.lean_right:
			target_lean = -1.0
		elif controls.lean_right and not controls.lean_left:
			target_lean = 1.0
	lean_factor = lerpf(lean_factor, target_lean, minf(1.0, delta * 12.0))

	# Smooth crouch collision & eye height
	var target_h := CROUCH_CAP_H if is_crouching else STAND_CAP_H
	_cap.height = lerpf(_cap.height, target_h, minf(1.0, delta * 14.0))
	_shape_node.position.y = _cap.height * 0.5

	var target_eye_y := CROUCH_EYE_Y if is_crouching else STAND_EYE_Y
	var shake_x := randf_range(-1, 1) * _shake * 0.03
	var shake_y := randf_range(-1, 1) * _shake * 0.03
	var next_cam_y := lerpf(camera.position.y, target_eye_y, minf(1.0, delta * 14.0))
	var next_cam_x := lerpf(camera.position.x, lean_factor * LEAN_OFFSET_X, minf(1.0, delta * 12.0))
	camera.position = Vector3(next_cam_x + shake_x, next_cam_y + shake_y, 0.0)
	camera.rotation.z = deg_to_rad(-lean_factor * LEAN_ROLL_DEG)

	# ADS FOV zoom
	var target_fov := 52.0 if is_aiming else 75.0
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 15.0))

	# Gun viewmodel position (ADS / hip + walk bob + reload dip + lean tilt)
	var target_pos := _gun_ads if is_aiming else _gun_hip
	var moving := 0.0
	if controls != null:
		moving = controls.move_vector.length()
	var bob_amp := 0.0025 if is_aiming else 0.006
	_bob_t += delta * (6.0 + moving * 4.0)
	target_pos.y += sin(_bob_t) * bob_amp * moving
	target_pos.x += cos(_bob_t * 0.5) * bob_amp * moving
	if reloading:
		target_pos.y -= 0.12
		target_pos.z += 0.04
	_gun.position = _gun.position.lerp(target_pos, minf(1.0, delta * 15.0))
	_gun.rotation.x = lerpf(_gun.rotation.x, -0.12 if reloading else 0.0, minf(1.0, delta * 10.0))
	_gun.rotation.z = lerpf(_gun.rotation.z, deg_to_rad(-lean_factor * 8.0), minf(1.0, delta * 12.0))

	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			_flash.visible = false

	_shake = maxf(0.0, _shake - delta * 1.2)

func _physics_process(delta: float) -> void:
	if not active or controls == null:
		velocity = Vector3.ZERO
		return

	# Recover recoil smoothly (PUBG-like vertical climb + gentle reset)
	var rec_speed: float = float(weapon.get("recoil_rec", 7.8))
	if absf(_recoil_pitch) > 0.0001 or absf(_recoil_yaw) > 0.0001:
		var old_p := _recoil_pitch
		var old_y := _recoil_yaw
		_recoil_pitch = lerpf(_recoil_pitch, 0.0, minf(1.0, delta * rec_speed))
		_recoil_yaw = lerpf(_recoil_yaw, 0.0, minf(1.0, delta * rec_speed))
		_pitch = clampf(_pitch - (old_p - _recoil_pitch), -1.4, 1.4)
		rotate_y(old_y - _recoil_yaw)

	# Touch drag plus optional Android gyroscope aim. Gyro reports angular speed in rad/sec.
	var look := controls.consume_look()
	if GameState.gyro_enabled and OS.has_feature("android"):
		var gyro := Input.get_gyroscope()
		var gyro_x := -gyro.y
		# Invert pitch: tilting the top of the phone down should aim down, not up.
		var gyro_y := -gyro.x
		var deadzone := 0.025
		gyro_x = signf(gyro_x) * maxf(0.0, absf(gyro_x) - deadzone)
		gyro_y = signf(gyro_y) * maxf(0.0, absf(gyro_y) - deadzone)
		look += Vector2(gyro_x, gyro_y) * delta * GameState.gyro_sensitivity * 1.6 / LOOK_SENS
	rotate_y(-look.x * LOOK_SENS)
	_pitch = clampf(_pitch - look.y * LOOK_SENS, -1.4, 1.4)
	camera.rotation.x = _pitch

	# Move (stick up = forward = -Z in local space)
	var mv := controls.move_vector
	var dir := transform.basis * Vector3(mv.x, 0.0, mv.y)
	var spd := CROUCH_SPEED if is_crouching else SPEED
	if is_aiming and not is_crouching:
		spd *= 0.8
	if absf(lean_factor) > 0.1:
		spd *= LEAN_SPEED_MULT
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd

	if is_on_floor():
		_coyote_timer = 0.12
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= GRAVITY * delta
	move_and_slide()

	# Weapon
	_cooldown = maxf(0.0, _cooldown - delta)
	if reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			reloading = false
			ammo = weapon.mag
			stats_changed.emit()
	if controls.fire_held:
		if not reloading and _cooldown <= 0.0 and (weapon.auto or not _semi_lock):
			if ammo > 0:
				_shoot()
			else:
				start_reload()
	else:
		_semi_lock = false
		_shots_fired_burst = 0

func _shoot() -> void:
	ammo -= 1
	_shots_fired_burst += 1
	_cooldown = weapon.rate
	_semi_lock = true

	var recoil_z := 0.045 if is_aiming else 0.075
	_gun.position += Vector3(0.0, 0.012, recoil_z)
	_gun.rotation.x += 0.065
	_flash.visible = true
	_flash.rotation.z = randf() * TAU
	_flash_t = 0.045

	var pellets: int = weapon.pellets
	var spread_mult := 0.55 if is_aiming else 1.0
	if is_crouching:
		spread_mult *= 0.72
	if not is_on_floor():
		spread_mult *= 1.45
	var burst_mult := 1.0 + minf(float(_shots_fired_burst) * 0.035, 0.55)
	var spread: float = weapon.spread * spread_mult * burst_mult
	var base_dmg: float = weapon.damage
	var head_mult: float = weapon.head_mult

	# PUBG-like vertical climb + horizontal sway
	var rv_base: float = float(weapon.get("recoil_v", 0.024))
	var rh_base: float = float(weapon.get("recoil_h", 0.014))
	var stance_rec := 1.0
	if is_aiming:
		stance_rec *= 0.85
	if is_crouching:
		stance_rec *= 0.78

	if _shots_fired_burst % 4 == 0:
		_recoil_dir_h *= -1.0
	var kick_v := rv_base * stance_rec * burst_mult * randf_range(0.85, 1.25)
	var kick_h := rh_base * stance_rec * _recoil_dir_h * randf_range(0.45, 1.35)

	_recoil_pitch += kick_v
	_recoil_yaw += kick_h
	_pitch = clampf(_pitch + kick_v, -1.4, 1.4)
	rotate_y(-kick_h)
	camera.rotation.x = _pitch
	_shake = maxf(_shake, clampf(kick_v * 5.0, 0.08, 0.35))

	var muzzle := (_model.get_node("Muzzle") as Node3D).global_position
	var origin := camera.global_position
	var basis := camera.global_transform.basis
	if GameState.net_mode != "solo":
		weapon_fired.emit(origin, -basis.z, spread, pellets, weapon_id)
	var space := get_world_3d().direct_space_state
	var world := get_parent()
	var any_hit := false
	var any_headshot := false
	var total_dmg := 0.0
	var last_hit_pos := Vector3.ZERO

	for i in pellets:
		var dir := -basis.z
		dir += basis.x * randf_range(-spread, spread)
		dir += basis.y * randf_range(-spread, spread)
		dir = dir.normalized()
		var end := origin + dir * 80.0
		var query := PhysicsRayQueryParameters3D.create(origin, end, MASK_SHOTS, [get_rid()])
		var hit := space.intersect_ray(query)
		var normal := Vector3.UP
		var hit_bot := false
		var is_head := false

		if not hit.is_empty():
			end = hit.position
			normal = hit.normal
			var col: Object = hit.collider
			var bot_target: Object = null

			if col != null:
				if col.has_meta("bot_owner"):
					bot_target = col.get_meta("bot_owner")
					is_head = true
				elif col.has_method("take_damage"):
					bot_target = col
					if (end.y - col.global_position.y) >= 1.48:
						is_head = true

			if bot_target != null and is_instance_valid(bot_target) and bot_target.has_method("take_damage"):
				if bot_target is Bot and (bot_target as Bot).team == "alpha":
					bot_target = null
			if bot_target != null and is_instance_valid(bot_target) and bot_target.has_method("take_damage"):
				var final_dmg := base_dmg * (head_mult if is_head else 1.0)
				bot_target.take_damage(final_dmg, is_head)
				any_hit = true
				any_headshot = any_headshot or is_head
				total_dmg += final_dmg
				last_hit_pos = end
				hit_bot = true

			if hit_bot:
				var spark_col := Color(1.0, 0.85, 0.1) if is_head else Color(0.9, 0.12, 0.08)
				Fx.impact(world, end, normal, spark_col)
			else:
				Fx.impact(world, end, normal, Color(1.0, 0.85, 0.4))
				Fx.bullet_hole(world, end, normal)
		if i < 3:
			Fx.tracer(world, muzzle + (end - muzzle).normalized() * 0.6, end)

	if any_hit:
		hit_confirmed.emit(any_headshot, total_dmg, last_hit_pos)
	stats_changed.emit()
	if ammo == 0:
		start_reload()

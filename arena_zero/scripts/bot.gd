class_name Bot
extends CharacterBody3D
## High-detail 3D soldier model (primitives + textures), dedicated Head Hitbox, walk animation, death fall.

signal died(bot: Bot, weapon_name: String, was_headshot: bool)

const GRAVITY := 20.0
const SIGHT_RANGE := 40.0

var target: Node3D
var team: String = "bravo"
var callsign: String = "Бот"
var difficulty_cfg: Dictionary = {}
var fp_camera: Camera3D
var _team_marker: MeshInstance3D
var health := 75.0
var bot_damage_min := 6.0
var bot_damage_max := 10.0
var speed := 3.4
var weapon_label := "Винтовка"

var _shoot_timer := 1.2
var _strafe_dir := 1.0
var _strafe_timer := 1.5
var _dead := false
var _visual: Node3D
var _head_hitbox: StaticBody3D
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _meshes: Array[MeshInstance3D] = []
var _gun_model: Node3D
var _flash: Node3D
var _flash_t := 0.0
var _hit_t := 0.0
var _walk_t := 0.0
var _los_timer := 0.0
var _can_see_cached := false

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.48
	shape.shape = cap
	shape.position.y = 0.74
	add_child(shape)

	# Dedicated Head Hitbox (layer 8) for all weapons
	_head_hitbox = StaticBody3D.new()
	_head_hitbox.collision_layer = 8
	_head_hitbox.collision_mask = 0
	_head_hitbox.position = Vector3(0.0, 1.71, 0.0)
	_head_hitbox.set_meta("bot_owner", self)
	var head_cs := CollisionShape3D.new()
	var head_sp := SphereShape3D.new()
	head_sp.radius = 0.22
	head_cs.shape = head_sp
	_head_hitbox.add_child(head_cs)
	add_child(_head_hitbox)

	_apply_difficulty_stats()
	_build_model()
	_build_team_indicator()
	_build_fp_camera()
	_collect_meshes(_visual)

func _collect_meshes(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			_meshes.append(c)
		_collect_meshes(c)

func _build_model() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var alpha_palettes := [Color(0.76, 0.88, 0.70), Color(0.68, 0.80, 0.91), Color(0.88, 0.78, 0.60)]
	var bravo_palettes := [Color(0.61, 0.72, 0.48), Color(0.70, 0.66, 0.54), Color(0.61, 0.68, 0.73)]
	var uniform_tint: Color = alpha_palettes.pick_random() if team == "alpha" else bravo_palettes.pick_random()
	var camo := Mats.camo(uniform_tint)
	var pants := Mats.camo(uniform_tint * Color(0.84, 0.86, 0.82))
	var helmet_mat := Mats.camo(uniform_tint * Color(0.76, 0.80, 0.74))
	var vest_tint := Color(1.12, 1.18, 1.06) if team == "alpha" else Color(1.30, 1.13, 0.88)
	var vest := Mats.vest(vest_tint)
	var skin := Mats.skin()
	var steel := Mats.steel()
	var poly := Mats.polymer()

	# Legs: hip -> thigh -> knee pad -> shin -> tactical boot + sole + laces
	for i in 2:
		var sx := -0.115 if i == 0 else 0.115
		var hip := Node3D.new()
		hip.position = Vector3(sx, 0.9, 0)
		_visual.add_child(hip)
		Kit.bevel_box(hip, Vector3(0.18, 0.44, 0.20), Vector3(0, -0.21, 0), pants, Vector3.ZERO, 0.005)
		Kit.box(hip, Vector3(0.19, 0.12, 0.07), Vector3(0, -0.14, -0.09), vest) # cargo pocket
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.42, 0)
		hip.add_child(knee)
		Kit.bevel_box(knee, Vector3(0.16, 0.40, 0.18), Vector3(0, -0.2, 0), pants, Vector3.ZERO, 0.005)
		Kit.bevel_box(knee, Vector3(0.165, 0.12, 0.06), Vector3(0, 0.02, -0.10), poly, Vector3.ZERO, 0.003, false)
		Kit.bevel_box(knee, Vector3(0.18, 0.135, 0.31), Vector3(0, -0.4, -0.05), poly, Vector3.ZERO, 0.004)
		Kit.box(knee, Vector3(0.19, 0.032, 0.32), Vector3(0, -0.466, -0.05), steel, Vector3.ZERO, false)
		Kit.box(knee, Vector3(0.12, 0.02, 0.14), Vector3(0, -0.32, -0.09), steel, Vector3.ZERO, false)
		_hips.append(hip)
		_knees.append(knee)

	# Pelvis, rigger belt + buckle, torso, plate carrier, armor plates, mag pouches, backpack, radio whip
	Kit.bevel_box(_visual, Vector3(0.39, 0.16, 0.25), Vector3(0, 0.96, 0), pants, Vector3.ZERO, 0.005)
	Kit.box(_visual, Vector3(0.42, 0.055, 0.28), Vector3(0, 1.03, 0), poly, Vector3.ZERO, false)
	Kit.box(_visual, Vector3(0.07, 0.062, 0.03), Vector3(0, 1.03, -0.145), steel, Vector3.ZERO, false)
	Kit.bevel_box(_visual, Vector3(0.47, 0.50, 0.27), Vector3(0, 1.28, 0), camo, Vector3.ZERO, 0.006)
	Kit.bevel_box(_visual, Vector3(0.51, 0.46, 0.33), Vector3(0, 1.3, 0), vest, Vector3.ZERO, 0.006)
	Kit.bevel_box(_visual, Vector3(0.31, 0.30, 0.045), Vector3(0, 1.33, -0.185), steel, Vector3.ZERO, 0.003, false)
	for px in [-0.155, 0.0, 0.155]:
		Kit.bevel_box(_visual, Vector3(0.105, 0.13, 0.065), Vector3(px, 1.13, -0.195), poly, Vector3.ZERO, 0.003, false)
		Kit.box(_visual, Vector3(0.08, 0.02, 0.015), Vector3(px, 1.18, -0.23), steel, Vector3.ZERO, false)
	# Readable tactical silhouette: shoulder harness, reinforced plate edges and team ID patch
	for strap_x in [-0.145, 0.145]:
		Kit.bevel_box(_visual, Vector3(0.052, 0.36, 0.045), Vector3(strap_x, 1.47, -0.174), poly, Vector3(0, 0, strap_x * 35.0), 0.003, false)
	Kit.box(_visual, Vector3(0.22, 0.028, 0.018), Vector3(0, 1.49, -0.219), steel, Vector3.ZERO, false)
	var patch_color := Color(0.92, 0.18, 0.12) if team == "alpha" else Color(0.12, 0.52, 0.95)
	Kit.bevel_box(_visual, Vector3(0.10, 0.075, 0.018), Vector3(-0.22, 1.43, -0.17), Mats.polymer(patch_color), Vector3.ZERO, 0.003, false)
	Kit.box(_visual, Vector3(0.045, 0.018, 0.008), Vector3(-0.22, 1.43, -0.183), Mats.emissive(Color(0.92, 0.92, 0.8), 0.4), Vector3.ZERO, false)
	# Radio pouch and aerial on the pack: different detail layers help the soldier read as one kit
	Kit.bevel_box(_visual, Vector3(0.09, 0.18, 0.10), Vector3(0.23, 1.39, 0.29), poly, Vector3.ZERO, 0.004, false)
	Kit.box(_visual, Vector3(0.055, 0.07, 0.012), Vector3(0.23, 1.40, 0.235), steel, Vector3.ZERO, false)
	Kit.cyl(_visual, 0.006, 0.30, Vector3(0.29, 1.69, 0.29), steel, false, false, 8)
	Kit.bevel_box(_visual, Vector3(0.35, 0.43, 0.19), Vector3(0, 1.32, 0.255), vest, Vector3.ZERO, 0.006)
	Kit.bevel_box(_visual, Vector3(0.31, 0.11, 0.21), Vector3(0, 1.58, 0.255), poly, Vector3.ZERO, 0.004, false)
	Kit.cyl(_visual, 0.008, 0.55, Vector3(0.14, 1.75, 0.26), steel, false, false, 8)
	# Shoulder pads
	Kit.bevel_box(_visual, Vector3(0.64, 0.11, 0.31), Vector3(0, 1.5, 0), camo, Vector3.ZERO, 0.005, false)

	# Neck, sculpted head, compact dark goggles and helmet with a front NVG mount
	Kit.cyl(_visual, 0.065, 0.11, Vector3(0, 1.57, 0), skin, false, false, 12)
	Kit.sphere(_visual, 0.132, Vector3(0, 1.69, 0), skin, Vector3(1.0, 1.12, 1.02), 16)
	var goggle_frame := Mats.polymer(Color(0.24, 0.29, 0.31))
	var goggle_lens := Mats.polymer(Color(0.16, 0.28, 0.30))
	Kit.bevel_box(_visual, Vector3(0.25, 0.062, 0.050), Vector3(0, 1.72, -0.116), goggle_frame, Vector3.ZERO, 0.009, false)
	for lens_x in [-0.061, 0.061]:
		Kit.bevel_box(_visual, Vector3(0.092, 0.036, 0.014), Vector3(lens_x, 1.722, -0.145), goggle_lens, Vector3.ZERO, 0.007, false)
	Kit.box(_visual, Vector3(0.014, 0.034, 0.014), Vector3(0, 1.72, -0.146), steel, Vector3.ZERO, false)
	Kit.box(_visual, Vector3(0.29, 0.018, 0.018), Vector3(0, 1.69, -0.108), poly, Vector3.ZERO, false)
	Kit.sphere(_visual, 0.168, Vector3(0, 1.75, 0.01), helmet_mat, Vector3(1.02, 0.82, 1.10), 16)
	Kit.cyl(_visual, 0.178, 0.022, Vector3(0, 1.72, 0.0), poly, false, false, 16)
	Kit.bevel_box(_visual, Vector3(0.072, 0.055, 0.035), Vector3(0, 1.78, -0.155), steel, Vector3.ZERO, 0.006, false)
	Kit.box(_visual, Vector3(0.012, 0.032, 0.012), Vector3(0, 1.78, -0.177), Mats.emissive(Color(0.28, 0.85, 0.62), 0.7), Vector3.ZERO, false)

	# Articulated arms + elbow pads + gloves + enemy armband
	for i in 2:
		var sx := -0.31 if i == 0 else 0.31
		var sh := Node3D.new()
		sh.position = Vector3(sx, 1.46, 0)
		sh.rotation_degrees = Vector3(55, 14 if i == 1 else -18, 0)
		_visual.add_child(sh)
		Kit.bevel_box(sh, Vector3(0.125, 0.30, 0.135), Vector3(0, -0.15, 0), camo, Vector3.ZERO, 0.004)
		if i == 0:
			Kit.box(sh, Vector3(0.145, 0.065, 0.155), Vector3(0, -0.12, 0), Mats.emissive(Color(0.9, 0.1, 0.08), 0.75), Vector3.ZERO, false)
		var elbow := Node3D.new()
		elbow.position = Vector3(0, -0.3, 0)
		elbow.rotation_degrees = Vector3(38, 0, 0)
		sh.add_child(elbow)
		Kit.bevel_box(elbow, Vector3(0.105, 0.28, 0.115), Vector3(0, -0.14, 0), camo, Vector3.ZERO, 0.003)
		Kit.box(elbow, Vector3(0.115, 0.06, 0.04), Vector3(0, -0.02, -0.055), poly, Vector3.ZERO, false)
		Kit.bevel_box(elbow, Vector3(0.105, 0.105, 0.125), Vector3(0, -0.31, 0), poly, Vector3.ZERO, 0.003, false)

	# Weapon
	var weapon_id: String = ["rifle", "smg"].pick_random()
	weapon_label = str(GameState.WEAPONS[weapon_id].name)
	_gun_model = WeaponModels.build(weapon_id, false)
	_gun_model.position = Vector3(0.12, 1.34, -0.42)
	_visual.add_child(_gun_model)
	_flash = _gun_model.get_meta("flash")

func _set_overlay(mat: Material) -> void:
	for m in _meshes:
		m.material_overlay = mat

func take_damage(amount: float, is_headshot: bool = false) -> void:
	if _dead:
		return
	health -= amount
	_hit_t = 0.09 if is_headshot else 0.07
	_set_overlay(Mats.hit_flash())
	if health <= 0.0:
		_die(is_headshot)

func _die(was_headshot: bool = false) -> void:
	_dead = true
	collision_layer = 0
	collision_mask = 0
	if _head_hitbox != null:
		_head_hitbox.collision_layer = 0
	_set_overlay(null)
	_flash.visible = false
	died.emit(self, weapon_label, was_headshot)
	var tw := create_tween()
	tw.tween_property(_visual, "rotation:x", PI / 2.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(2.5)
	tw.tween_callback(queue_free)

func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var amp := clampf(spd / speed, 0.0, 1.0)
	_walk_t += delta * (3.0 + spd * 1.6)
	for i in 2:
		var p := _walk_t + PI * i
		_hips[i].rotation.x = sin(p) * 0.6 * amp
		_knees[i].rotation.x = -maxf(0.0, sin(p + 1.2)) * 0.9 * amp
	_visual.position.y = absf(sin(_walk_t)) * 0.03 * amp
	if _head_hitbox != null:
		_head_hitbox.position.y = 1.71 + _visual.position.y
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0:
			_flash.visible = false
	if _hit_t > 0.0:
		_hit_t -= delta
		if _hit_t <= 0.0:
			_set_overlay(null)

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	_animate(delta)

	var aim_node: Node3D = _pick_enemy_target()
	if aim_node == null or not is_instance_valid(aim_node):
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	var to_t := aim_node.global_position - global_position
	to_t.y = 0.0
	var dist := to_t.length()
	var dir := to_t / maxf(dist, 0.001)
	rotation.y = atan2(-dir.x, -dir.z)

	_los_timer -= delta
	if _los_timer <= 0.0:
		_los_timer = 0.12
		_can_see_cached = _has_line_of_sight()
	var can_see := _can_see_cached

	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(1.0, 2.5)
		if randf() < 0.5:
			_strafe_dir = -_strafe_dir

	var side := Vector3(-dir.z, 0.0, dir.x) * _strafe_dir
	var move := Vector3.ZERO
	if not can_see or dist > 14.0:
		move = dir
	elif dist < 7.0:
		move = -dir + side * 0.6
	else:
		move = side
	move = move.normalized() * speed
	velocity.x = move.x
	velocity.z = move.z
	move_and_slide()

	if get_slide_collision_count() > 0 and randf() < 0.05:
		_strafe_dir = -_strafe_dir

	var cfg: Dictionary = difficulty_cfg if not difficulty_cfg.is_empty() else GameState.get_difficulty()
	_shoot_timer -= delta
	if _shoot_timer <= 0.0 and can_see and dist < SIGHT_RANGE:
		var cd_min := float(cfg.get("cd_min", 0.52))
		var cd_max := float(cfg.get("cd_max", 0.95))
		_shoot_timer = randf_range(cd_min, cd_max)
		_fire(dist, cfg)

func _pick_enemy_target() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var parent_n := get_parent()
	if parent_n != null:
		for c in parent_n.get_children():
			if c is Bot and c != self:
				var b := c as Bot
				if b.is_alive() and b.team != team:
					var d := global_position.distance_to(b.global_position)
					if d < best_d:
						best_d = d
						best = b
	if team == "bravo" and target != null and is_instance_valid(target):
		if target is Player and (target as Player).active:
			var d_p := global_position.distance_to(target.global_position)
			if d_p < best_d:
				best_d = d_p
				best = target
	return best

func _fire(dist: float, cfg: Dictionary) -> void:
	var aim_node := _pick_enemy_target()
	if aim_node == null or not is_instance_valid(aim_node):
		return
	var base_acc := float(cfg.get("acc", 0.66))
	var chance := clampf(base_acc - dist * 0.012, 0.15, 0.92)
	var hit := randf() < chance
	var target_pos: Vector3
	if aim_node is Player and (aim_node as Player).camera != null:
		target_pos = (aim_node as Player).camera.global_position
	else:
		target_pos = aim_node.global_position + Vector3(0.0, 1.45, 0.0)
	var spread_r := 0.42 if str(cfg.get("id", "medium")) == "hard" else 0.85
	var aim := target_pos if hit else target_pos + Vector3(randf_range(-spread_r, spread_r), randf_range(-0.45, 0.45), randf_range(-spread_r, spread_r))
	var muzzle := (_gun_model.get_node("Muzzle") as Node3D).global_position
	_flash.visible = true
	_flash_t = 0.06
	Fx.tracer(get_parent(), muzzle, muzzle + (aim - muzzle).normalized() * minf(muzzle.distance_to(aim), 60.0), Color(1.0, 0.55, 0.35))
	if hit:
		var dmg := randf_range(bot_damage_min, bot_damage_max)
		var is_hs := randf() < (0.14 if str(cfg.get("id", "medium")) == "hard" else 0.07)
		if is_hs:
			dmg *= 1.35
		if aim_node is Player:
			(aim_node as Player).take_damage(dmg)
		elif aim_node is Bot:
			(aim_node as Bot).take_damage(dmg, is_hs)

func _has_line_of_sight() -> bool:
	var aim_node := _pick_enemy_target()
	if aim_node == null or not is_instance_valid(aim_node):
		return false
	var from := global_position + Vector3(0.0, 1.5, 0.0)
	var to := aim_node.global_position + Vector3(0.0, 1.3, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _apply_difficulty_stats() -> void:
	var cfg: Dictionary = difficulty_cfg if not difficulty_cfg.is_empty() else GameState.get_difficulty()
	health = float(cfg.get("hp", 95.0))
	speed = float(cfg.get("speed", 4.3))
	bot_damage_min = float(cfg.get("dmg_min", 9.0))
	bot_damage_max = float(cfg.get("dmg_max", 15.0))

func _build_team_indicator() -> void:
	var is_ally := (team == "alpha")
	var badge_col := Color(0.15, 0.90, 0.45) if is_ally else Color(1.0, 0.22, 0.18)
	var badge_mat := Mats.emissive(badge_col, 2.2)
	_team_marker = Kit.box(_visual, Vector3(0.22, 0.08, 0.22), Vector3(0, 2.05, 0), badge_mat, Vector3.ZERO, false)
	Kit.box(_visual, Vector3(0.56, 0.07, 0.34), Vector3(0, 1.46, 0), badge_mat, Vector3.ZERO, false)

func _build_fp_camera() -> void:
	fp_camera = Camera3D.new()
	fp_camera.position = Vector3(0.0, 1.66, -0.10)
	fp_camera.fov = 75.0
	fp_camera.near = 0.05
	fp_camera.current = false
	add_child(fp_camera)

func set_fp_spectate(enabled: bool) -> void:
	if fp_camera != null and is_instance_valid(fp_camera):
		fp_camera.current = enabled
	if _visual != null and is_instance_valid(_visual):
		_visual.visible = not enabled

func is_alive() -> bool:
	return not _dead and health > 0.0

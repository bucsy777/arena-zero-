extends Node3D
## One arena, bots spawn in waves of up to MAX_ALIVE until TOTAL_BOTS are dead.

const ARENA := 30.0
const TOTAL_BOTS := 5
const ALLIES_PER_ROUND := 4
const ENEMIES_PER_ROUND := 5
const MAX_ALIVE := 5
const KILL_REWARD := 20
const HEADSHOT_REWARD := 5
const STREAK_BONUS := 50
const WIN_BONUS := 100
const BOT_NAMES := ["Альфа-1", "Браво-2", "Чарли-3", "Дельта-4", "Эхо-5", "Фокстрот-6", "Шторм-7", "Волк-8"]

const BOT_SPAWNS := [
	Vector3(-24, 0.05, -24), Vector3(-8, 0.05, -26), Vector3(8, 0.05, -26),
	Vector3(24, 0.05, -24), Vector3(-26, 0.05, -6), Vector3(26, 0.05, -6),
]
# [position, size] of cover objects
const COVER := [
	[Vector3(-10, 1, -8), Vector3(3, 2, 3)],
	[Vector3(10, 1, -8), Vector3(3, 2, 3)],
	[Vector3(0, 1.5, -14), Vector3(6, 3, 2)],
	[Vector3(-18, 1, -16), Vector3(3, 2, 3)],
	[Vector3(18, 1, -16), Vector3(3, 2, 3)],
	[Vector3(-6, 0.75, 2), Vector3(2, 1.5, 2)],
	[Vector3(6, 0.75, 2), Vector3(2, 1.5, 2)],
	[Vector3(0, 1, 8), Vector3(4, 2, 2)],
	[Vector3(-16, 1.5, 6), Vector3(2, 3, 6)],
	[Vector3(16, 1.5, 6), Vector3(2, 3, 6)],
	[Vector3(-8, 1, 16), Vector3(3, 2, 3)],
	[Vector3(8, 1, 16), Vector3(3, 2, 3)],
	[Vector3(0, 2, -2), Vector3(2, 4, 2)],
]
const CONTAINER_TINTS := [Color(0.14, 0.34, 0.68), Color(0.72, 0.16, 0.12), Color(0.14, 0.48, 0.28)]
const BARRELS := [
	Vector3(-22, 0, 12), Vector3(-21, 0, 13.3), Vector3(-22.9, 0, 13.6),
	Vector3(22, 0, -8), Vector3(21, 0, -9.2),
	Vector3(4, 0, -20), Vector3(5.2, 0, -20.8), Vector3(-24, 0, -12),
]
const BARRIERS := [
	[Vector3(-12, 0.45, -2), Vector3(3, 0.9, 0.5)],
	[Vector3(12, 0.45, -2), Vector3(3, 0.9, 0.5)],
	[Vector3(-3, 0.45, -19), Vector3(0.5, 0.9, 3)],
	[Vector3(3, 0.45, 20), Vector3(3, 0.9, 0.5)],
	[Vector3(-22, 0.45, 2), Vector3(0.5, 0.9, 3)],
	[Vector3(22, 0.45, 2), Vector3(0.5, 0.9, 3)],
]

var player: Player
var controls: TouchControls
var hud: CanvasLayer
var health_label: Label
var hp_fill: ColorRect
var ammo_label: Label
var kills_label: Label
var crosshair: Label
var hit_popup: Label
var vignette: ColorRect
var killfeed_box: VBoxContainer
var edit_btn: Button
var reset_btn: Button
var sens_val_btn: Button

var kills := 0
var headshot_kills := 0
var killstreak := 0
var best_killstreak := 0
var spawned := 0
var alive_bots := 0
var finished := false
var _spawn_timer := 1.0
var _hit_flash := 0.0
var _hit_was_head := false
var _popup_timer := 0.0
var _peer: ENetMultiplayerPeer
var _remote_players: Dictionary = {}
var _net_sync_timer := 0.0
var _net_status := ""
var _net_status_label: Label
var _network_peer_health: Dictionary = {}
var _pending_pvp_shots: Array[Dictionary] = []
var _network_shot_times: Dictionary = {}

func _ready() -> void:
	randomize()
	DisplayServer.screen_set_keep_on(true)
	get_viewport().msaa_3d = Viewport.MSAA_2X if GameState.high_quality else Viewport.MSAA_DISABLED
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	GameState.reset_match_state()
	_build_environment()
	_build_arena()
	_build_props()
	_setup_lan_if_needed()
	_build_player_and_controls()
	_build_hud()
	_build_spectate_choice_ui()
	_start_round_5v5()
	_refresh_hud()

func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or _pending_pvp_shots.is_empty():
		return
	var shots := _pending_pvp_shots.duplicate()
	_pending_pvp_shots.clear()
	for shot in shots:
		_resolve_pvp_shot(int(shot.shooter_id), shot.origin, shot.direction, float(shot.damage), float(shot.head_mult), float(shot.spread), int(shot.pellets))

func _exit_tree() -> void:
	DisplayServer.screen_set_keep_on(false)
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null

func _setup_lan_if_needed() -> void:
	if GameState.net_mode == "solo":
		_net_status = "СОЛО"
		return
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if GameState.net_mode == "host":
		_peer = ENetMultiplayerPeer.new()
		var err := _peer.create_server(GameState.lan_port, 1)
		if err == OK:
			multiplayer.multiplayer_peer = _peer
			_net_status = "ХОСТ • порт %d • ждём игрока" % GameState.lan_port
		else:
			_net_status = "ОШИБКА ХОСТА: %s" % error_string(err)
	elif GameState.net_mode == "client":
		_peer = ENetMultiplayerPeer.new()
		var ip := GameState.lan_ip.strip_edges()
		if ip.is_empty():
			_net_status = "УКАЖИТЕ IP ХОСТА"
			return
		multiplayer.connected_to_server.connect(_on_connection_succeeded)
		multiplayer.connection_failed.connect(_on_connection_failed)
		multiplayer.server_disconnected.connect(_on_server_disconnected)
		var err := _peer.create_client(ip, GameState.lan_port)
		if err == OK:
			multiplayer.multiplayer_peer = _peer
			_net_status = "ПОДКЛЮЧЕНИЕ К %s…" % ip
		else:
			_net_status = "ОШИБКА ПОДКЛЮЧЕНИЯ: %s" % error_string(err)

func _on_connection_succeeded() -> void:
	_net_status = "В СЕТИ • подключено к хосту"
	_on_peer_connected(1)

func _on_connection_failed() -> void:
	_net_status = "НЕ УДАЛОСЬ ПОДКЛЮЧИТЬСЯ • проверьте IP, Wi-Fi и порт"

func _on_server_disconnected() -> void:
	_net_status = "СВЯЗЬ С ХОСТОМ ПОТЕРЯНА"
	for peer_id in _remote_players.keys():
		_on_peer_disconnected(int(peer_id))

func _on_peer_connected(id: int) -> void:
	if id == multiplayer.get_unique_id():
		return
	_spawn_remote_player(id)
	if GameState.net_mode == "host":
		_net_status = "СОПЕРНИК #%d ПОДКЛЮЧЁН • LAN 1v1" % id
		_network_peer_health[id] = 100.0
		if multiplayer.is_server():
			rpc_id(id, "_rpc_network_round_state", GameState.score_alpha, GameState.score_bravo, GameState.current_round)
	_push_killfeed("Сеть", "LAN 1v1", "Игрок #%d вошёл" % id, false)

func _on_peer_disconnected(id: int) -> void:
	if _remote_players.has(id):
		var p_node: Node3D = _remote_players[id]
		if is_instance_valid(p_node):
			p_node.queue_free()
		_remote_players.erase(id)
	_network_peer_health.erase(id)
	_network_shot_times.erase(id)
	if GameState.net_mode == "host":
		_net_status = "СОПЕРНИК ОТКЛЮЧИЛСЯ • ждём переподключение"
	_push_killfeed("Сеть", "LAN", "Игрок #%d вышел" % id, false)

func _spawn_remote_player(id: int) -> void:
	if _remote_players.has(id):
		return
	var body := CharacterBody3D.new()
	body.name = "Peer_%d" % id
	body.set_meta("peer_id", id)
	body.collision_layer = 4
	body.collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.6
	cs.shape = cap
	cs.position.y = 0.8
	body.add_child(cs)
	var visual := Node3D.new()
	visual.name = "SoldierVisual"
	body.add_child(visual)
	var is_host_avatar := id == 1
	var team_tint := Color(0.72, 0.86, 0.72) if is_host_avatar else Color(0.68, 0.76, 0.58)
	var uniform := Mats.camo(team_tint)
	var armor := Mats.vest(Color(1.12, 1.16, 1.05) if is_host_avatar else Color(1.32, 1.12, 0.86))
	var polymer := Mats.polymer(Color(0.35, 0.40, 0.42))
	Kit.bevel_box(visual, Vector3(0.34, 0.18, 0.26), Vector3(0, 0.94, 0), armor, Vector3.ZERO, 0.015, false)
	Kit.bevel_box(visual, Vector3(0.48, 0.48, 0.27), Vector3(0, 1.30, 0), uniform, Vector3.ZERO, 0.02, false)
	Kit.bevel_box(visual, Vector3(0.50, 0.42, 0.31), Vector3(0, 1.30, 0), armor, Vector3.ZERO, 0.018, false)
	Kit.bevel_box(visual, Vector3(0.28, 0.30, 0.05), Vector3(0, 1.31, -0.18), polymer, Vector3.ZERO, 0.01, false)
	for side in [-1.0, 1.0]:
		Kit.bevel_box(visual, Vector3(0.17, 0.43, 0.18), Vector3(side * 0.12, 0.58, 0), uniform, Vector3.ZERO, 0.012, false)
		Kit.bevel_box(visual, Vector3(0.14, 0.34, 0.16), Vector3(side * 0.12, 0.34, 0), uniform, Vector3.ZERO, 0.01, false)
		Kit.bevel_box(visual, Vector3(0.15, 0.12, 0.055), Vector3(side * 0.12, 0.43, -0.11), polymer, Vector3.ZERO, 0.008, false)
		Kit.bevel_box(visual, Vector3(0.14, 0.28, 0.15), Vector3(side * 0.30, 1.34, 0), uniform, Vector3(0, 0, side * -12.0), 0.01, false)
		Kit.bevel_box(visual, Vector3(0.12, 0.25, 0.14), Vector3(side * 0.31, 1.10, -0.03), armor, Vector3.ZERO, 0.008, false)
		Kit.bevel_box(visual, Vector3(0.16, 0.11, 0.22), Vector3(side * 0.12, 0.16, -0.04), polymer, Vector3.ZERO, 0.01, false)
	Kit.cyl(visual, 0.064, 0.12, Vector3(0, 1.60, 0), Mats.skin(), false, false, 12)
	Kit.sphere(visual, 0.13, Vector3(0, 1.72, 0), Mats.skin(), Vector3(1.0, 1.08, 0.98), 12, false)
	Kit.sphere(visual, 0.16, Vector3(0, 1.78, 0.015), Mats.camo(team_tint * Color(0.78, 0.82, 0.76)), Vector3(1.04, 0.76, 1.12), 12, false)
	Kit.bevel_box(visual, Vector3(0.24, 0.055, 0.045), Vector3(0, 1.73, -0.115), polymer, Vector3.ZERO, 0.008, false)
	Kit.bevel_box(visual, Vector3(0.085, 0.034, 0.014), Vector3(-0.055, 1.73, -0.145), Mats.polymer(Color(0.16, 0.28, 0.30)), Vector3.ZERO, 0.005, false)
	Kit.bevel_box(visual, Vector3(0.085, 0.034, 0.014), Vector3(0.055, 1.73, -0.145), Mats.polymer(Color(0.16, 0.28, 0.30)), Vector3.ZERO, 0.005, false)
	Kit.box(visual, Vector3(0.075, 0.075, 0.025), Vector3(-0.22, 1.43, -0.17), Mats.polymer(Color(0.15, 0.72, 0.38) if is_host_avatar else Color(0.86, 0.22, 0.15)), Vector3.ZERO, false)
	var rifle := WeaponModels.build("rifle", false)
	rifle.position = Vector3(0.16, 1.20, -0.30)
	rifle.scale = Vector3.ONE * 0.7
	visual.add_child(rifle)
	body.position = Vector3(0, 0.05, -24 if id != 1 else 24)
	body.rotation.y = PI if id != 1 else 0.0
	body.set_meta("net_target_pos", body.position)
	body.set_meta("net_target_yaw", body.rotation.y)
	add_child(body)
	_remote_players[id] = body

func _process(delta: float) -> void:
	if finished:
		return
	_hit_flash = maxf(0.0, _hit_flash - delta)
	var cross_color := Color(1, 1, 1, 0.92)
	if _hit_flash > 0.0:
		cross_color = Color(1.0, 0.85, 0.12) if _hit_was_head else Color(1.0, 0.22, 0.2)
	elif player != null and player.is_aiming:
		cross_color = Color(0.35, 0.94, 1.0, 0.95)
	crosshair.add_theme_color_override("font_color", cross_color)
	crosshair.text = "•" if (player != null and player.is_aiming) else "+"

	if _popup_timer > 0.0:
		_popup_timer -= delta
		hit_popup.modulate.a = clampf(_popup_timer * 2.5, 0.0, 1.0)
		if _popup_timer <= 0.0:
			hit_popup.visible = false

	vignette.color.a = maxf(0.0, vignette.color.a - delta * 0.8)
	_net_sync_timer -= delta
	if _net_sync_timer <= 0.0:
		_net_sync_timer = 0.05
		_sync_lan_state()
	for peer_id in _remote_players.keys():
		var remote: Node3D = _remote_players[peer_id]
		if is_instance_valid(remote):
			var target_pos: Vector3 = remote.get_meta("net_target_pos", remote.global_position)
			var target_yaw: float = float(remote.get_meta("net_target_yaw", remote.rotation.y))
			remote.global_position = remote.global_position.lerp(target_pos, minf(1.0, delta * 14.0))
			remote.rotation.y = lerp_angle(remote.rotation.y, target_yaw, minf(1.0, delta * 14.0))
	if _net_status_label != null:
		_net_status_label.text = _net_status
	_update_spectate_camera()
	_check_round_state_5v5()

# ---------------------------------------------------------------- world

func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	var map_cfg: Dictionary = GameState.get_selected_map()
	sky_mat.sky_top_color = map_cfg.get("sky_top", Color(0.08, 0.19, 0.38))
	sky_mat.sky_horizon_color = map_cfg.get("sky_hor", Color(0.88, 0.58, 0.34))
	sky_mat.ground_horizon_color = Color(0.38, 0.32, 0.28)
	sky_mat.ground_bottom_color = Color(0.09, 0.10, 0.13)
	sky_mat.sun_angle_max = 20.0
	sky_mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.65
	env.ambient_light_color = Color(0.72, 0.76, 0.86)
	env.ambient_light_energy = 0.72
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# ACES Filmic HDR + Bloom/Glow + Color Grading
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.tonemap_white = 6.0

	env.glow_enabled = GameState.high_quality
	env.glow_intensity = 0.68
	env.glow_strength = 1.05
	env.glow_bloom = 0.20
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	env.fog_enabled = GameState.high_quality
	env.fog_light_color = Color(0.72, 0.58, 0.46)
	env.fog_light_energy = 0.68
	env.fog_sun_scatter = 0.28
	env.fog_density = 0.0065
	env.fog_sky_affect = 0.35

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.04
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.24

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Main golden-hour sun with crisp soft shadows
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 1.95
	sun.shadow_enabled = GameState.high_quality
	sun.shadow_blur = 1.6
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)

	# Cool sky bounce rim light from opposite angle for rich 3D depth
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-28, -142, 0)
	fill.light_color = Color(0.45, 0.66, 1.0)
	fill.light_energy = 0.52
	fill.shadow_enabled = false
	add_child(fill)

func _add_box(pos: Vector3, box_size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	bm.material = mat
	mesh.mesh = bm
	body.add_child(mesh)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box_size
	cs.shape = bs
	body.add_child(cs)
	add_child(body)

func _build_arena() -> void:
	var map_cfg: Dictionary = GameState.get_selected_map()
	var floor_tint: Color = map_cfg.get("floor_tint", Color(0.78, 0.80, 0.84))
	var wall_tint: Color = map_cfg.get("wall_tint", Color(1.06, 1.02, 1.0))
	_add_box(Vector3(0, -0.5, 0), Vector3(ARENA * 2.0, 1.0, ARENA * 2.0), Mats.floor_mat(floor_tint))
	var brick := Mats.brick(wall_tint)
	var trim := Mats.concrete(wall_tint.lerp(Color.WHITE, 0.18))
	var h := 5.0
	var t := 1.0
	var span := ARENA * 2.0 + t * 2.0
	_add_box(Vector3(0, h / 2.0, -ARENA - t / 2.0), Vector3(span, h, t), brick)
	_add_box(Vector3(0, h / 2.0, ARENA + t / 2.0), Vector3(span, h, t), brick)
	_add_box(Vector3(-ARENA - t / 2.0, h / 2.0, 0), Vector3(t, h, ARENA * 2.0), brick)
	_add_box(Vector3(ARENA + t / 2.0, h / 2.0, 0), Vector3(t, h, ARENA * 2.0), brick)
	# concrete cap along the top and a skirting at the base
	_add_box(Vector3(0, h + 0.15, -ARENA - t / 2.0), Vector3(span + 0.4, 0.3, t + 0.4), trim)
	_add_box(Vector3(0, h + 0.15, ARENA + t / 2.0), Vector3(span + 0.4, 0.3, t + 0.4), trim)
	_add_box(Vector3(-ARENA - t / 2.0, h + 0.15, 0), Vector3(t + 0.4, 0.3, ARENA * 2.0), trim)
	_add_box(Vector3(ARENA + t / 2.0, h + 0.15, 0), Vector3(t + 0.4, 0.3, ARENA * 2.0), trim)
	_add_box(Vector3(0, 0.25, -ARENA + 0.05), Vector3(ARENA * 2.0, 0.5, 0.2), trim)
	_add_box(Vector3(0, 0.25, ARENA - 0.05), Vector3(ARENA * 2.0, 0.5, 0.2), trim)
	_add_box(Vector3(-ARENA + 0.05, 0.25, 0), Vector3(0.2, 0.5, ARENA * 2.0), trim)
	_add_box(Vector3(ARENA - 0.05, 0.25, 0), Vector3(0.2, 0.5, ARENA * 2.0), trim)

	var container_i := 0
	for c in COVER:
		var sz: Vector3 = c[1]
		var mat: Material
		if sz.y >= 4.0:
			mat = Mats.concrete()
		elif sz.y >= 3.0:
			mat = Mats.container(CONTAINER_TINTS[container_i % CONTAINER_TINTS.size()])
			container_i += 1
		else:
			mat = Mats.wood()
		_add_box(c[0], sz, mat)
		if sz.y >= 3.0 and sz.y < 4.0:
			_add_container_ribs(c[0], sz)
		elif sz.y < 3.0:
			_add_crate_frame(c[0], sz)

func _add_container_ribs(pos: Vector3, sz: Vector3) -> void:
	var rib_mat := Mats.steel()
	var holder := Node3D.new()
	holder.position = pos
	add_child(holder)
	# Corner posts & top/bottom rails
	for sx in [-1, 1]:
		for sz_i in [-1, 1]:
			Kit.box(holder, Vector3(0.08, sz.y + 0.03, 0.08),
				Vector3(sx * (sz.x * 0.5 - 0.02), 0.0, sz_i * (sz.z * 0.5 - 0.02)), rib_mat, Vector3.ZERO, false)
	for sy in [-1, 1]:
		var y: float = sy * (sz.y * 0.5 - 0.03)
		Kit.box(holder, Vector3(sz.x + 0.03, 0.06, 0.06), Vector3(0, y, sz.z * 0.5), rib_mat, Vector3.ZERO, false)
		Kit.box(holder, Vector3(sz.x + 0.03, 0.06, 0.06), Vector3(0, y, -sz.z * 0.5), rib_mat, Vector3.ZERO, false)
		Kit.box(holder, Vector3(0.06, 0.06, sz.z + 0.03), Vector3(sz.x * 0.5, y, 0), rib_mat, Vector3.ZERO, false)
		Kit.box(holder, Vector3(0.06, 0.06, sz.z + 0.03), Vector3(-sz.x * 0.5, y, 0), rib_mat, Vector3.ZERO, false)

func _add_crate_frame(pos: Vector3, sz: Vector3) -> void:
	var frame := Mats.wood(Color(0.55, 0.42, 0.32))
	var e := 0.12
	var holder := Node3D.new()
	holder.position = pos
	add_child(holder)
	for sx in [-1, 1]:
		for sz_i in [-1, 1]:
			Kit.box(holder, Vector3(e, sz.y + 0.02, e),
				Vector3(sx * (sz.x / 2.0 - e / 2.0 + 0.005), 0, sz_i * (sz.z / 2.0 - e / 2.0 + 0.005)), frame, Vector3.ZERO, false)
	for sy in [-1, 1]:
		var y: float = sy * (sz.y / 2.0 - e / 2.0 + 0.005)
		Kit.box(holder, Vector3(sz.x + 0.02, e, e), Vector3(0, y, sz.z / 2.0 - e / 2.0 + 0.005), frame, Vector3.ZERO, false)
		Kit.box(holder, Vector3(sz.x + 0.02, e, e), Vector3(0, y, -sz.z / 2.0 + e / 2.0 - 0.005), frame, Vector3.ZERO, false)
		Kit.box(holder, Vector3(e, e, sz.z + 0.02), Vector3(sz.x / 2.0 - e / 2.0 + 0.005, y, 0), frame, Vector3.ZERO, false)
		Kit.box(holder, Vector3(e, e, sz.z + 0.02), Vector3(-sz.x / 2.0 - e / 2.0 - 0.005, y, 0), frame, Vector3.ZERO, false)

func _build_props() -> void:
	var barrel_tints := [Color(0.82, 0.22, 0.16), Color(0.22, 0.46, 0.78), Color(0.26, 0.62, 0.34)]
	var i := 0
	for p in BARRELS:
		_add_barrel(p, barrel_tints[i % barrel_tints.size()])
		i += 1
	var barrier_mat := Mats.concrete(Color(0.88, 0.89, 0.92))
	for b in BARRIERS:
		_add_box(b[0], b[1], barrier_mat)
		var bs: Vector3 = b[1]
		var along_x := bs.x > bs.z
		var stripe_size := Vector3(bs.x * 0.9, 0.12, bs.z + 0.02) if along_x else Vector3(bs.x + 0.02, 0.12, bs.z * 0.9)
		var holder := Node3D.new()
		holder.position = b[0] + Vector3(0, 0.15, 0)
		add_child(holder)
		Kit.box(holder, stripe_size, Vector3.ZERO, Mats.emissive(Color(1.0, 0.74, 0.12), 1.4), Vector3.ZERO, false)
	for corner in [Vector3(-27, 0, -27), Vector3(27, 0, -27), Vector3(-27, 0, 27), Vector3(27, 0, 27)]:
		_add_lamp_post(corner)

func _add_barrel(pos: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos + Vector3(0, 0.45, 0)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.3
	shape.height = 0.9
	cs.shape = shape
	body.add_child(cs)
	var drum := Mats.container(tint)
	var dark := Mats.container(tint * 0.55)
	Kit.cyl(body, 0.3, 0.9, Vector3.ZERO, drum, false, true, 16)
	Kit.cyl(body, 0.312, 0.05, Vector3(0, 0.24, 0), dark, false, false, 16)
	Kit.cyl(body, 0.312, 0.05, Vector3(0, -0.24, 0), dark, false, false, 16)
	Kit.cyl(body, 0.27, 0.02, Vector3(0, 0.455, 0), Mats.steel(), false, false, 16)
	Kit.cyl(body, 0.04, 0.03, Vector3(0.12, 0.47, 0.05), dark, false, false, 10)
	add_child(body)

func _add_lamp_post(pos: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = pos
	add_child(holder)
	var steel := Mats.steel()
	Kit.cyl(holder, 0.1, 6.0, Vector3(0, 3.0, 0), steel, false, true, 10)
	Kit.cyl(holder, 0.18, 0.3, Vector3(0, 0.15, 0), steel, false, false, 10)
	var inward := Vector3(-signf(pos.x), 0, -signf(pos.z)).normalized()
	Kit.box(holder, Vector3(0.1, 0.1, 1.2), Vector3(inward.x * 0.5, 6.0, inward.z * 0.5), steel,
		Vector3(0, rad_to_deg(atan2(inward.x, inward.z)), 0), false)
	Kit.box(holder, Vector3(0.35, 0.1, 0.6), Vector3(inward.x * 1.0, 5.95, inward.z * 1.0), steel,
		Vector3(0, rad_to_deg(atan2(inward.x, inward.z)), 0), false)
	Kit.box(holder, Vector3(0.28, 0.04, 0.5), Vector3(inward.x * 1.0, 5.88, inward.z * 1.0),
		Mats.emissive(Color(1.0, 0.94, 0.78), 3.2),
		Vector3(0, rad_to_deg(atan2(inward.x, inward.z)), 0), false)

	if GameState.high_quality:
		var lamp_light := OmniLight3D.new()
		lamp_light.position = Vector3(inward.x * 1.0, 5.5, inward.z * 1.0)
		lamp_light.light_color = Color(1.0, 0.88, 0.68)
		lamp_light.light_energy = 2.4
		lamp_light.omni_range = 16.0
		lamp_light.shadow_enabled = false
		holder.add_child(lamp_light)

func _build_player_and_controls() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)

	player = Player.new()
	player.position = Vector3(0, 0.05, 24)
	add_child(player)

	controls = TouchControls.new()
	layer.add_child(controls)
	player.setup(controls, GameState.equipped)

	controls.reload_pressed.connect(player.start_reload)
	controls.jump_pressed.connect(player.jump)
	player.stats_changed.connect(_refresh_hud)
	player.damaged.connect(_on_player_damaged)
	player.hit_confirmed.connect(_on_player_hit)
	player.weapon_fired.connect(_on_player_weapon_fired)
	player.died.connect(_on_player_died)

func _sync_lan_state() -> void:
	if GameState.net_mode == "solo" or multiplayer.multiplayer_peer == null or player == null:
		return
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	rpc("_rpc_peer_transform", player.global_position, player.rotation.y)

@rpc("any_peer", "unreliable")
func _rpc_peer_transform(pos: Vector3, yaw: float) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	if not _remote_players.has(sender):
		_spawn_remote_player(sender)
	var p_node: Node3D = _remote_players[sender]
	if is_instance_valid(p_node):
		p_node.set_meta("net_target_pos", pos)
		p_node.set_meta("net_target_yaw", yaw)

func _on_player_weapon_fired(origin: Vector3, direction: Vector3, spread: float, pellets: int, weapon_id: String) -> void:
	if GameState.net_mode == "solo" or not GameState.WEAPONS.has(weapon_id):
		return
	var weapon_cfg: Dictionary = GameState.WEAPONS[weapon_id]
	var damage := float(weapon_cfg.damage)
	var head_mult := float(weapon_cfg.head_mult)
	var safe_spread := clampf(spread, 0.0, float(weapon_cfg.spread) * 2.0)
	var safe_pellets := clampi(pellets, 1, int(weapon_cfg.pellets))
	if multiplayer.is_server():
		_resolve_pvp_shot(1, origin, direction, damage, head_mult, safe_spread, safe_pellets)
	elif multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		rpc_id(1, "_rpc_submit_pvp_shot", origin, direction, safe_spread, safe_pellets, weapon_id)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_submit_pvp_shot(origin: Vector3, direction: Vector3, spread: float, pellets: int, weapon_id: String) -> void:
	if not multiplayer.is_server() or _round_ending:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 1 or not _remote_players.has(sender) or not GameState.WEAPONS.has(weapon_id):
		return
	var weapon_cfg: Dictionary = GameState.WEAPONS[weapon_id]
	var now := Time.get_ticks_msec() / 1000.0
	var fire_rate := float(weapon_cfg.rate) * 0.82
	if now - float(_network_shot_times.get(sender, 0.0)) < fire_rate:
		return
	_network_shot_times[sender] = now
	var shooter: Node3D = _remote_players[sender]
	var expected_origin := shooter.global_position + Vector3(0, 1.6, 0)
	if origin.distance_to(expected_origin) > 2.5 or direction.length_squared() < 0.8:
		return
	_pending_pvp_shots.append({
		"shooter_id": sender,
		"origin": origin,
		"direction": direction.normalized(),
		"damage": float(weapon_cfg.damage),
		"head_mult": float(weapon_cfg.head_mult),
		"spread": clampf(spread, 0.0, float(weapon_cfg.spread) * 2.0),
		"pellets": clampi(pellets, 1, int(weapon_cfg.pellets)),
	})

func _resolve_pvp_shot(shooter_id: int, origin: Vector3, direction: Vector3, damage: float, head_mult: float, spread: float, pellets: int) -> void:
	if _round_ending or not multiplayer.is_server():
		return
	var shooter_body: CollisionObject3D = player if shooter_id == 1 else _remote_players.get(shooter_id)
	if shooter_body == null:
		return
	var forward := direction.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	if right.length_squared() < 0.01:
		right = Vector3.RIGHT
	var up := right.cross(forward).normalized()
	var ray_mask := 1 | 2 | 4 | 8
	for pellet in range(clampi(pellets, 1, 12)):
		var ray_dir := (forward + right * randf_range(-spread, spread) + up * randf_range(-spread, spread)).normalized()
		var ray_end := origin + ray_dir * 80.0
		var query := PhysicsRayQueryParameters3D.create(origin, ray_end, ray_mask, [shooter_body.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		var tracer_end: Vector3 = hit.position if not hit.is_empty() else ray_end
		Fx.tracer(self, origin, tracer_end, Color(1.0, 0.67, 0.34))
		for peer_id in multiplayer.get_peers():
			if int(peer_id) != shooter_id:
				rpc_id(int(peer_id), "_rpc_play_pvp_tracer", origin, tracer_end)
		if hit.is_empty():
			continue
		var collider: Object = hit.collider
		var target_id := 0
		var target_node: Node3D
		if collider == player:
			target_id = 1
			target_node = player
		elif collider is Node3D and collider.has_meta("peer_id"):
			target_id = int(collider.get_meta("peer_id"))
			target_node = collider as Node3D
		if target_id <= 0 or target_id == shooter_id or target_node == null:
			continue
		var hit_position: Vector3 = hit.get("position", Vector3.ZERO)
		var headshot: bool = hit_position.y - target_node.global_position.y > 1.42
		var dealt: float = damage * (head_mult if headshot else 1.0)
		var old_health := float(_network_peer_health.get(target_id, 100.0))
		var new_health := maxf(0.0, old_health - dealt)
		_network_peer_health[target_id] = new_health
		if target_id == 1:
			player.take_damage(dealt)
		else:
			rpc_id(target_id, "_rpc_apply_pvp_damage", dealt)
		if shooter_id == 1:
			player.hit_confirmed.emit(headshot, dealt, hit_position)
		else:
			rpc_id(shooter_id, "_rpc_pvp_hit_confirmed", headshot, dealt, hit_position)
		if new_health <= 0.0:
			_end_pvp_round(shooter_id, headshot)
			return

@rpc("authority", "call_remote", "unreliable")
func _rpc_play_pvp_tracer(origin: Vector3, endpoint: Vector3) -> void:
	Fx.tracer(self, origin, endpoint, Color(1.0, 0.67, 0.34))

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_pvp_damage(amount: float) -> void:
	if player != null:
		player.take_damage(amount)

@rpc("authority", "call_remote", "unreliable")
func _rpc_pvp_hit_confirmed(is_headshot: bool, amount: float, hit_pos: Vector3) -> void:
	if player != null:
		player.hit_confirmed.emit(is_headshot, amount, hit_pos)

func _end_pvp_round(winner_id: int, was_headshot: bool) -> void:
	if _round_ending or not multiplayer.is_server():
		return
	_round_ending = true
	if winner_id == 1:
		GameState.score_alpha += 1
		kills += 1
		killstreak += 1
		best_killstreak = maxi(best_killstreak, killstreak)
		if was_headshot:
			headshot_kills += 1
	else:
		GameState.score_bravo += 1
		killstreak = 0
	_push_killfeed("Игрок #%d" % winner_id, "LAN 1v1", "ПОБЕДА В РАУНДЕ", was_headshot)
	rpc("_rpc_network_round_end", GameState.score_alpha, GameState.score_bravo, GameState.current_round, winner_id, was_headshot)
	_refresh_hud()
	_advance_or_finish_match()

@rpc("authority", "call_remote", "reliable")
func _rpc_network_round_state(score_a: int, score_b: int, round_number: int) -> void:
	GameState.score_alpha = score_a
	GameState.score_bravo = score_b
	GameState.current_round = round_number
	_refresh_hud()

@rpc("authority", "call_remote", "reliable")
func _rpc_network_round_end(score_a: int, score_b: int, round_number: int, winner_id: int, was_headshot: bool) -> void:
	GameState.score_alpha = score_a
	GameState.score_bravo = score_b
	GameState.current_round = round_number
	if winner_id == multiplayer.get_unique_id():
		kills += 1
		killstreak += 1
		best_killstreak = maxi(best_killstreak, killstreak)
		if was_headshot:
			headshot_kills += 1
	else:
		killstreak = 0
	if not _round_ending:
		_round_ending = true
		call_deferred("_advance_or_finish_match")
	_refresh_hud()

func _on_player_damaged() -> void:
	vignette.color.a = 0.4
	killstreak = 0
	_refresh_hud()

func _on_player_hit(is_headshot: bool, dmg: float, _world_pos: Vector3) -> void:
	_hit_flash = 0.16 if is_headshot else 0.11
	_hit_was_head = is_headshot
	if hit_popup != null:
		hit_popup.visible = true
		_popup_timer = 0.55
		if is_headshot:
			hit_popup.text = "ГОЛОВА! -%d" % roundi(dmg)
			hit_popup.add_theme_color_override("font_color", Color(1.0, 0.86, 0.15))
		else:
			hit_popup.text = "-%d" % roundi(dmg)
			hit_popup.add_theme_color_override("font_color", Color(1.0, 0.35, 0.28))

# ---------------------------------------------------------------- HUD & Killfeed

func _hud_label(h_align: HorizontalAlignment, v_align: VerticalAlignment, font_size: int) -> Label:
	var l := Label.new()
	hud.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_left = 24.0
	l.offset_right = -24.0
	l.offset_top = 16.0
	l.offset_bottom = -16.0
	l.horizontal_alignment = h_align
	l.vertical_alignment = v_align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 2
	add_child(hud)

	vignette = ColorRect.new()
	vignette.color = Color(1, 0, 0, 0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	health_label = _hud_label(HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP, 30)
	kills_label = _hud_label(HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_TOP, 30)
	ammo_label = _hud_label(HORIZONTAL_ALIGNMENT_RIGHT, VERTICAL_ALIGNMENT_TOP, 30)
	crosshair = _hud_label(HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER, 44)
	crosshair.text = "+"
	_net_status_label = UI.make_label(_net_status, 15, UI.TEXT_MUTED)
	_net_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_net_status_label.visible = GameState.net_mode != "solo"
	hud.add_child(_net_status_label)
	_net_status_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_net_status_label.offset_left = 24.0
	_net_status_label.offset_top = 82.0
	_net_status_label.offset_right = 460.0
	_net_status_label.offset_bottom = 110.0

	# Damage / Headshot indicator just above crosshair
	hit_popup = Label.new()
	hud.add_child(hit_popup)
	hit_popup.anchor_left = 0.5
	hit_popup.anchor_right = 0.5
	hit_popup.anchor_top = 0.5
	hit_popup.anchor_bottom = 0.5
	hit_popup.offset_left = -160.0
	hit_popup.offset_right = 160.0
	hit_popup.offset_top = -78.0
	hit_popup.offset_bottom = -36.0
	hit_popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hit_popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hit_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit_popup.add_theme_font_size_override("font_size", 24)
	hit_popup.add_theme_color_override("font_outline_color", Color.BLACK)
	hit_popup.add_theme_constant_override("outline_size", 5)
	hit_popup.visible = false

	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0, 0, 0, 0.55)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.position = Vector2(24, 58)
	hp_bg.size = Vector2(280, 16)
	hud.add_child(hp_bg)
	hp_fill = ColorRect.new()
	hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_fill.position = Vector2(2, 2)
	hp_fill.size = Vector2(276, 12)
	hp_bg.add_child(hp_fill)

	# Top bar buttons: Menu + HUD layout editor + Sensitivity (1..4)
	var top_btns := HBoxContainer.new()
	top_btns.add_theme_constant_override("separation", 8)
	hud.add_child(top_btns)
	top_btns.anchor_left = 0.5
	top_btns.anchor_right = 0.5
	top_btns.anchor_top = 0.0
	top_btns.anchor_bottom = 0.0
	top_btns.offset_left = -460.0
	top_btns.offset_right = 460.0
	top_btns.offset_top = 56.0
	top_btns.offset_bottom = 104.0
	top_btns.alignment = BoxContainer.ALIGNMENT_CENTER

	var menu_btn := UI.make_button("Меню", Vector2(105, 44), 19, false)
	menu_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	top_btns.add_child(menu_btn)

	edit_btn = UI.make_button("Кнопки", Vector2(115, 44), 19, false)
	edit_btn.pressed.connect(_toggle_edit_layout)
	top_btns.add_child(edit_btn)

	reset_btn = UI.make_button("Сброс", Vector2(98, 44), 19, false)
	reset_btn.visible = false
	reset_btn.pressed.connect(func():
		controls.reset_layout()
		_refresh_hud())
	top_btns.add_child(reset_btn)

	# Sensitivity controls (1.0 .. 4.0)
	var sens_minus := UI.make_button("-", Vector2(46, 44), 22, false)
	sens_minus.pressed.connect(func():
		GameState.set_sensitivity(GameState.sensitivity - 0.5)
		_refresh_hud())
	top_btns.add_child(sens_minus)

	sens_val_btn = UI.make_button(_sens_label(), Vector2(142, 44), 18, false)
	sens_val_btn.pressed.connect(func():
		var next := GameState.sensitivity + 0.5
		if next > 4.0:
			next = 1.0
		GameState.set_sensitivity(next)
		_refresh_hud())
	top_btns.add_child(sens_val_btn)

	var sens_plus := UI.make_button("+", Vector2(46, 44), 22, false)
	sens_plus.pressed.connect(func():
		GameState.set_sensitivity(GameState.sensitivity + 0.5)
		_refresh_hud())
	top_btns.add_child(sens_plus)

	var crouch_hud_btn := UI.make_button("Сесть: " + ("Фикс" if GameState.crouch_toggle else "Зажим"), Vector2(124, 44), 17, false)
	crouch_hud_btn.pressed.connect(func():
		GameState.crouch_toggle = not GameState.crouch_toggle
		if not GameState.crouch_toggle:
			controls.crouching = false
		GameState.save_game()
		crouch_hud_btn.text = "Сесть: " + ("Фикс" if GameState.crouch_toggle else "Зажим"))
	top_btns.add_child(crouch_hud_btn)

	var lean_hud_btn := UI.make_button("Накл: " + ("Фикс" if GameState.lean_toggle else "Зажим"), Vector2(124, 44), 17, false)
	lean_hud_btn.pressed.connect(func():
		GameState.lean_toggle = not GameState.lean_toggle
		if not GameState.lean_toggle:
			controls.lean_left = false
			controls.lean_right = false
		GameState.save_game()
		lean_hud_btn.text = "Накл: " + ("Фикс" if GameState.lean_toggle else "Зажим"))
	top_btns.add_child(lean_hud_btn)

	# Compact combat log under the top HUD, away from the touch controls.
	var killfeed_title := UI.make_label("БОЕВОЙ ЖУРНАЛ  /  KILLFEED", 12, UI.TEXT_MUTED)
	killfeed_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	killfeed_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(killfeed_title)
	killfeed_title.anchor_left = 1.0
	killfeed_title.anchor_right = 1.0
	killfeed_title.anchor_top = 0.0
	killfeed_title.anchor_bottom = 0.0
	killfeed_title.offset_left = -356.0
	killfeed_title.offset_right = -20.0
	killfeed_title.offset_top = 108.0
	killfeed_title.offset_bottom = 130.0

	killfeed_box = VBoxContainer.new()
	killfeed_box.add_theme_constant_override("separation", 5)
	killfeed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(killfeed_box)
	killfeed_box.anchor_left = 1.0
	killfeed_box.anchor_right = 1.0
	killfeed_box.anchor_top = 0.0
	killfeed_box.anchor_bottom = 0.0
	killfeed_box.offset_left = -356.0
	killfeed_box.offset_right = -20.0
	killfeed_box.offset_top = 132.0
	killfeed_box.offset_bottom = 324.0

func _sens_label() -> String:
	return "Сенса: %.1f" % GameState.sensitivity

func _toggle_edit_layout() -> void:
	var next_state := not controls.edit_layout
	controls.set_edit_mode(next_state)
	edit_btn.text = "Готово" if next_state else "Кнопки"
	reset_btn.visible = next_state

func _push_killfeed(killer: String, weapon_name: String, victim: String, was_headshot: bool) -> void:
	if killfeed_box == null:
		return
	var entry := PanelContainer.new()
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.custom_minimum_size = Vector2(0, 42)
	var border := Color(1.0, 0.80, 0.25, 0.95) if was_headshot else UI.ACCENT
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.05, 0.075, 0.90)
	panel_style.border_color = border
	panel_style.set_border_width_all(1)
	panel_style.border_width_left = 4
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 8
	panel_style.content_margin_right = 8
	panel_style.content_margin_top = 5
	panel_style.content_margin_bottom = 5
	entry.add_theme_stylebox_override("panel", panel_style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.add_child(row)

	var kill_icon := MenuIcon.new()
	kill_icon.icon_kind = "headshot" if was_headshot else "kill"
	kill_icon.tint = border
	kill_icon.custom_minimum_size = Vector2(25, 25)
	kill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(kill_icon)

	var killer_label := Label.new()
	killer_label.text = killer
	killer_label.custom_minimum_size.x = 58.0
	killer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	killer_label.add_theme_font_size_override("font_size", 14)
	killer_label.add_theme_color_override("font_color", UI.TEXT_MAIN)
	killer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(killer_label)

	var weapon_label := Label.new()
	weapon_label.text = weapon_name
	weapon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	weapon_label.add_theme_font_size_override("font_size", 12)
	weapon_label.add_theme_color_override("font_color", UI.TEXT_MUTED)
	weapon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(weapon_label)

	var victim_label := Label.new()
	victim_label.text = victim
	victim_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	victim_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	victim_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	victim_label.clip_text = true
	victim_label.add_theme_font_size_override("font_size", 13)
	victim_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.30) if was_headshot else Color(0.82, 0.89, 0.97))
	victim_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(victim_label)

	if was_headshot:
		var hs_badge := Label.new()
		hs_badge.text = "HS"
		hs_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hs_badge.add_theme_font_size_override("font_size", 11)
		hs_badge.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
		hs_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hs_badge)

	killfeed_box.add_child(entry)
	while killfeed_box.get_child_count() > 4:
		var oldest := killfeed_box.get_child(0)
		killfeed_box.remove_child(oldest)
		oldest.queue_free()

	entry.modulate.a = 0.0
	var tw := entry.create_tween()
	tw.tween_property(entry, "modulate:a", 1.0, 0.16)
	tw.tween_interval(3.4)
	tw.tween_property(entry, "modulate:a", 0.0, 0.45)
	tw.tween_callback(entry.queue_free)

func _refresh_hud() -> void:
	if health_label == null:
		return
	health_label.text = "HP %d" % ceili(player.health)
	var frac := clampf(player.health / Player.MAX_HEALTH, 0.0, 1.0)
	hp_fill.size.x = 276.0 * frac
	hp_fill.color = Color(0.9, 0.15, 0.1).lerp(Color(0.25, 0.85, 0.3), frac)
	var w: Dictionary = GameState.WEAPONS[player.weapon_id]
	var ammo_text := "перезарядка..." if player.reloading else "%d / %d" % [player.ammo, int(w.mag)]
	var lean_tag := "  [НАКЛ ◄]" if player.lean_factor < -0.25 else ("  [НАКЛ ►]" if player.lean_factor > 0.25 else "")
	var mode_tag := ("  [ПРИЦЕЛ]" if player.is_aiming else ("  [СИДЯ]" if player.is_crouching else "")) + lean_tag
	if GameState.gyro_enabled:
		mode_tag += "  [ГИРО]"
	ammo_label.text = "%s  %s%s" % [w.name, ammo_text, mode_tag]
	var streak_tag := " • СЕРИЯ %d" % killstreak if killstreak >= 2 else ""
	if GameState.net_mode == "solo":
		kills_label.text = "РАУНД %d • %s • [%d:%d] • Свои:%d Враги:%d%s" % [GameState.current_round, str(GameState.get_difficulty().get("name", "Средне")), GameState.score_alpha, GameState.score_bravo, _alive_allies.size(), _alive_enemies.size(), streak_tag]
	else:
		kills_label.text = "LAN 1v1 • РАУНД %d • [%d:%d]" % [GameState.current_round, GameState.score_alpha, GameState.score_bravo]
	if sens_val_btn != null:
		sens_val_btn.text = _sens_label()

# ---------------------------------------------------------------- flow

func _spawn_bot() -> void:
	var candidates: Array = []
	for p in BOT_SPAWNS:
		if p.distance_to(player.global_position) > 18.0:
			candidates.append(p)
	if candidates.is_empty():
		candidates = BOT_SPAWNS.duplicate()
	var bot := Bot.new()
	bot.position = candidates.pick_random()
	bot.target = player
	var bot_callsign: String = BOT_NAMES[spawned % BOT_NAMES.size()]
	bot.set_meta("callsign", bot_callsign)
	bot.died.connect(_on_bot_died)
	add_child(bot)
	spawned += 1
	alive_bots += 1

func _on_bot_died(bot: Bot, _bot_weapon: String, was_headshot: bool) -> void:
	_alive_enemies.erase(bot)
	alive_bots = _alive_enemies.size()
	kills += 1
	killstreak += 1
	best_killstreak = maxi(best_killstreak, killstreak)
	if was_headshot:
		headshot_kills += 1
	if randf() < 0.48:
		var kind := "medkit" if player.health <= 65.0 and randf() < 0.7 else "ammo"
		call_deferred("_spawn_supply_drop", bot.global_position, kind)
	var victim_name := str(bot.get_meta("callsign", "Бот"))
	var my_weapon := str(GameState.WEAPONS[player.weapon_id].name)
	_push_killfeed("Вы", my_weapon, victim_name + " [ВРАГ]", was_headshot)
	_refresh_hud()
	_check_round_state_5v5()

func _spawn_supply_drop(drop_position: Vector3, kind: String) -> void:
	if finished:
		return
	var pickup := ArenaPickup.new()
	pickup.setup(kind)
	pickup.position = drop_position
	pickup.collected.connect(_on_supply_collected)
	add_child(pickup)

func _on_supply_collected(kind: String) -> void:
	if kind == "medkit":
		_push_killfeed("ПОДБОР", "МЕДКОМПЛЕКТ", "+30 HP", false)
	else:
		_push_killfeed("ПОДБОР", "БОЕПРИПАСЫ", "МАГАЗИН ПОПОЛНЕН", false)

var _alive_enemies: Array[Bot] = []
var _alive_allies: Array[Bot] = []
var _round_ending: bool = false
var _player_down: bool = false
var _spectating_fp: bool = false
var _spectate_idx: int = 0
var _spectate_panel: PanelContainer
var _spectate_info_lbl: Label
var _next_bot_btn: Button

func _build_spectate_choice_ui() -> void:
	_spectate_panel = UI.make_panel(Vector2(640, 0))
	_spectate_panel.visible = false
	hud.add_child(_spectate_panel)
	_spectate_panel.anchor_left = 0.5
	_spectate_panel.anchor_right = 0.5
	_spectate_panel.anchor_top = 1.0
	_spectate_panel.anchor_bottom = 1.0
	_spectate_panel.offset_left = -320.0
	_spectate_panel.offset_right = 320.0
	_spectate_panel.offset_top = -215.0
	_spectate_panel.offset_bottom = -20.0

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_spectate_panel.add_child(box)

	_spectate_info_lbl = UI.make_label("ВАС УБИЛИ — ВЫБЕРИТЕ ДЕЙСТВИЕ", 21, UI.ACCENT)
	box.add_child(_spectate_info_lbl)

	var btns_row := HBoxContainer.new()
	btns_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btns_row.add_theme_constant_override("separation", 10)
	box.add_child(btns_row)

	var watch_btn := UI.make_button("СЛЕДИТЬ ЗА БОТОМ (1-Е ЛИЦО)", Vector2(290, 50), 17, true)
	watch_btn.pressed.connect(_on_choose_spectate_fp)
	btns_row.add_child(watch_btn)

	var end_rnd_btn := UI.make_button("ЗАВЕРШИТЬ РАУНД (РАНДОМ КЛАТЧ)", Vector2(290, 50), 17, false)
	end_rnd_btn.pressed.connect(_on_choose_random_clutch_end)
	btns_row.add_child(end_rnd_btn)

	_next_bot_btn = UI.make_button("СЛЕДУЮЩИЙ БОТ ►", Vector2(290, 42), 16, false)
	_next_bot_btn.visible = false
	_next_bot_btn.pressed.connect(_cycle_spectate_bot)
	box.add_child(_next_bot_btn)

func _on_player_died() -> void:
	if finished or _round_ending:
		return
	_player_down = true
	if controls != null:
		controls.reset()
	_push_killfeed("Соперник", "Устранение", "Вы выбыли", true)
	_show_death_notice()
	if GameState.net_mode != "solo":
		if _spectate_panel != null:
			_spectate_panel.visible = false
		_refresh_hud()
		return
	if _spectate_panel != null:
		_spectate_panel.visible = true
		_spectate_info_lbl.text = "ВЫ ВЫБЫЛИ • РАУНД %d/%d ПРОДОЛЖАЕТСЯ" % [GameState.current_round, GameState.MAX_ROUNDS]
	_refresh_hud()

func _show_death_notice() -> void:
	var label := UI.make_label("ВЫ УБИТЫ", 42, Color(1.0, 0.28, 0.22))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.modulate.a = 0.0
	hud.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_top = -30.0
	var tw := create_tween()
	tw.tween_property(label, "modulate:a", 1.0, 0.18)
	tw.tween_interval(0.75)
	tw.tween_property(label, "modulate:a", 0.0, 0.5)
	tw.tween_callback(label.queue_free)

func _get_all_living_bots() -> Array[Bot]:

	var list: Array[Bot] = []
	for a in _alive_allies:
		if is_instance_valid(a) and a.is_alive():
			list.append(a)
	for b in _alive_enemies:
		if is_instance_valid(b) and b.is_alive():
			list.append(b)
	return list

func _on_choose_spectate_fp() -> void:
	var bots := _get_all_living_bots()
	if bots.is_empty():
		_on_choose_random_clutch_end()
		return
	_spectating_fp = true
	_spectate_idx = _spectate_idx % bots.size()
	_next_bot_btn.visible = true
	_update_spectate_camera()

func _cycle_spectate_bot() -> void:
	var bots := _get_all_living_bots()
	if bots.is_empty():
		return
	_spectate_idx = (_spectate_idx + 1) % bots.size()
	_spectating_fp = true
	_update_spectate_camera()

func _update_spectate_camera() -> void:
	if not _spectating_fp:
		return
	var bots := _get_all_living_bots()
	if bots.is_empty():
		_spectating_fp = false
		return
	_spectate_idx = clampi(_spectate_idx, 0, bots.size() - 1)
	var active_bot: Bot = bots[_spectate_idx]
	if player != null and player.camera != null:
		player.camera.current = false
	for b in bots:
		b.set_fp_spectate(b == active_bot)
	var side_ru := "СВОЙ (Alpha)" if active_bot.team == "alpha" else "ВРАГ (Bravo)"
	if _spectate_info_lbl != null:
		_spectate_info_lbl.text = "1-Е ЛИЦО: %s • %s (HP %d)" % [active_bot.callsign, side_ru, ceili(active_bot.health)]

func _on_choose_random_clutch_end() -> void:
	if finished or _round_ending:
		return
	_round_ending = true
	_spectating_fp = false
	if _spectate_panel != null:
		_spectate_panel.visible = false
	if randf() < 0.5:
		GameState.score_alpha += 1
		_push_killfeed("Рандом клатч", "5v5", "Победа вашей команды (Alpha)", false)
	else:
		GameState.score_bravo += 1
		_push_killfeed("Рандом клатч", "5v5", "Клатч противников (Bravo)", true)
	_advance_or_finish_match()

func _start_round_5v5() -> void:
	_round_ending = false
	_player_down = false
	_spectating_fp = false
	_spectate_idx = 0
	if _spectate_panel != null:
		_spectate_panel.visible = false
	if _next_bot_btn != null:
		_next_bot_btn.visible = false

	for b in _alive_enemies:
		if is_instance_valid(b):
			b.queue_free()
	for a in _alive_allies:
		if is_instance_valid(a):
			a.queue_free()
	_alive_enemies.clear()
	_alive_allies.clear()

	if player != null:
		player.reset_for_round()
		var client_side := GameState.net_mode != "solo" and not multiplayer.is_server()
		player.position = Vector3(0, 0.05, -24 if client_side else 24)
		player.rotation.y = PI if client_side else 0.0
		player.velocity = Vector3.ZERO
	if controls != null:
		controls.visible = true

	if GameState.net_mode != "solo":
		_network_peer_health.clear()
		if multiplayer.is_server():
			_network_peer_health[1] = 100.0
			for peer_id in _remote_players.keys():
				_network_peer_health[int(peer_id)] = 100.0
		_refresh_hud()
		return

	var diff_cfg: Dictionary = GameState.get_difficulty()
	var ally_spawns := [
		Vector3(-8, 0.05, 22), Vector3(8, 0.05, 22), Vector3(-16, 0.05, 20), Vector3(16, 0.05, 20)
	]
	for i in range(ALLIES_PER_ROUND):
		var ally := Bot.new()
		ally.team = "alpha"
		ally.callsign = "Свой-%d" % (i + 1)
		ally.difficulty_cfg = diff_cfg
		ally.position = ally_spawns[i % ally_spawns.size()]
		ally.set_meta("callsign", ally.callsign)
		ally.died.connect(_on_ally_died)
		add_child(ally)
		_alive_allies.append(ally)

	spawned = 0
	alive_bots = 0
	for i in range(ENEMIES_PER_ROUND):
		var enemy := Bot.new()
		enemy.team = "bravo"
		enemy.callsign = BOT_NAMES[i % BOT_NAMES.size()]
		enemy.difficulty_cfg = diff_cfg
		var sp: Vector3 = BOT_SPAWNS[i % BOT_SPAWNS.size()]
		enemy.position = sp
		enemy.target = player
		enemy.set_meta("callsign", enemy.callsign)
		enemy.died.connect(_on_bot_died)
		add_child(enemy)
		_alive_enemies.append(enemy)
		spawned += 1
		alive_bots += 1

func _on_ally_died(ally: Bot, _w: String, was_hs: bool) -> void:
	_alive_allies.erase(ally)
	var aname := str(ally.get_meta("callsign", "Свой"))
	_push_killfeed("Враг", "Бой", aname + " [СВОЙ]", was_hs)
	_check_round_state_5v5()

func _check_round_state_5v5() -> void:
	if finished or _round_ending:
		return
	if GameState.net_mode != "solo":
		_refresh_hud()
		return
	_alive_enemies = _alive_enemies.filter(func(b): return is_instance_valid(b) and b.is_alive())
	_alive_allies = _alive_allies.filter(func(a): return is_instance_valid(a) and a.is_alive())
	alive_bots = _alive_enemies.size()
	_refresh_hud()

	if _alive_enemies.is_empty():
		_round_ending = true
		GameState.score_alpha += 1
		_push_killfeed("Раунд %d" % GameState.current_round, "5v5", "Победа команды Alpha", false)
		_advance_or_finish_match()
	elif _player_down and _alive_allies.is_empty() and not _spectating_fp:
		_round_ending = true
		GameState.score_bravo += 1
		_push_killfeed("Раунд %d" % GameState.current_round, "5v5", "Победа команды Bravo", false)
		_advance_or_finish_match()

func _advance_or_finish_match() -> void:
	if GameState.score_alpha >= GameState.WINS_TO_MATCH:
		_finish(true)
		return
	if GameState.score_bravo >= GameState.WINS_TO_MATCH or GameState.current_round >= GameState.MAX_ROUNDS:
		var won_match := GameState.score_alpha > GameState.score_bravo
		_finish(won_match)
		return
	await _play_round_transition()
	if finished:
		return
	GameState.current_round += 1
	_start_round_5v5()

func _play_round_transition() -> void:
	if player != null:
		player.active = false
	if controls != null:
		controls.reset()
		controls.visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.06, 0.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := UI.make_label("РАУНД %d ЗАВЕРШЁН" % GameState.current_round, 40, UI.ACCENT)
	var score := UI.make_label("%d  :  %d\nСЛЕДУЮЩИЙ РАУНД" % [GameState.score_alpha, GameState.score_bravo], 28, UI.TEXT_MAIN)
	title.modulate.a = 0.0
	score.modulate.a = 0.0
	shade.add_child(title)
	shade.add_child(score)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.anchor_top = 0.39
	title.anchor_bottom = 0.55
	title.offset_left = -360.0
	title.offset_right = 360.0
	score.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	score.anchor_top = 0.52
	score.anchor_bottom = 0.72
	score.offset_left = -300.0
	score.offset_right = 300.0
	var tw := create_tween()
	tw.tween_property(shade, "color:a", 0.72, 0.22)
	tw.parallel().tween_property(title, "modulate:a", 1.0, 0.24)
	tw.parallel().tween_property(score, "modulate:a", 1.0, 0.24)
	tw.tween_interval(1.05)
	tw.tween_property(shade, "color:a", 0.0, 0.35)
	tw.parallel().tween_property(title, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(score, "modulate:a", 0.0, 0.35)
	await tw.finished
	shade.queue_free()

func _finish(won: bool) -> void:
	if finished:
		return
	finished = true
	player.active = false
	controls.reset()
	controls.visible = false
	controls.set_process_unhandled_input(false)
	var reward := kills * KILL_REWARD + headshot_kills * HEADSHOT_REWARD
	if best_killstreak >= 5:
		reward += STREAK_BONUS
	if won:
		reward += WIN_BONUS
	GameState.add_coins(reward)
	_build_end_screen(won, reward)

func _build_end_screen(won: bool, reward: int) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	hud.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := UI.make_panel(Vector2(520, 0))
	center.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)

	var title_color := Color(0.35, 0.95, 0.5) if won else Color(1.0, 0.35, 0.3)
	box.add_child(UI.make_label("ПОБЕДА" if won else "ПОРАЖЕНИЕ", 52, title_color))
	box.add_child(UI.make_label("Устранения: %d  •  В голову: %d" % [kills, headshot_kills], 25))
	box.add_child(UI.make_label("Лучшая серия: %d" % best_killstreak, 23, UI.TEXT_MUTED))
	box.add_child(UI.make_label("Награда: +%d монет" % reward, 28, UI.GOLD))
	box.add_child(UI.make_label("Всего монет: %d" % GameState.coins, 24, UI.TEXT_MUTED))

	var again := UI.make_button("ИГРАТЬ СНОВА", Vector2(440, 64), 25, true)
	again.pressed.connect(func(): get_tree().reload_current_scene())
	box.add_child(again)
	var menu := UI.make_button("В МЕНЮ", Vector2(440, 58), 23, false)
	menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	box.add_child(menu)

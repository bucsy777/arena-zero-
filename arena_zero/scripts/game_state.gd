extends Node
## Autoload "GameState": coins, owned weapons, equipped weapon, save file, HUD layout, sensitivity.

const SAVE_PATH := "user://save.cfg"
const START_COINS := 550

# damage = body damage per pellet; head_mult = headshot multiplier; rate = seconds between shots
const WEAPONS := {
	"pistol": {"name": "Пистолет", "price": 0, "damage": 23.0, "head_mult": 2.5, "rate": 0.30, "mag": 14,
		"reload": 1.15, "pellets": 1, "spread": 0.009, "auto": false, "gun_len": 0.30, "recoil_v": 0.020, "recoil_h": 0.008, "recoil_rec": 7.5},
	"deagle": {"name": "Дигл .50", "price": 250, "damage": 44.0, "head_mult": 2.4, "rate": 0.44, "mag": 8,
		"reload": 1.45, "pellets": 1, "spread": 0.012, "auto": false, "gun_len": 0.34, "recoil_v": 0.046, "recoil_h": 0.018, "recoil_rec": 6.8},
	"smg": {"name": "ПП", "price": 300, "damage": 14.0, "head_mult": 2.2, "rate": 0.085, "mag": 32,
		"reload": 1.55, "pellets": 1, "spread": 0.036, "auto": true, "gun_len": 0.45, "recoil_v": 0.015, "recoil_h": 0.014, "recoil_rec": 9.5},
	"shotgun": {"name": "Дробовик", "price": 500, "damage": 12.0, "head_mult": 2.0, "rate": 0.74, "mag": 6,
		"reload": 2.1, "pellets": 8, "spread": 0.066, "auto": false, "gun_len": 0.65, "recoil_v": 0.055, "recoil_h": 0.024, "recoil_rec": 6.2},
	"rifle": {"name": "Винтовка", "price": 700, "damage": 27.0, "head_mult": 2.6, "rate": 0.125, "mag": 30,
		"reload": 1.9, "pellets": 1, "spread": 0.017, "auto": true, "gun_len": 0.70, "recoil_v": 0.026, "recoil_h": 0.015, "recoil_rec": 8.2},
	"carbine": {"name": "Карабин MK", "price": 900, "damage": 24.0, "head_mult": 2.5, "rate": 0.105, "mag": 36,
		"reload": 1.75, "pellets": 1, "spread": 0.015, "auto": true, "gun_len": 0.66, "recoil_v": 0.022, "recoil_h": 0.012, "recoil_rec": 8.6},
	"sniper": {"name": "Снайперка", "price": 1200, "damage": 88.0, "head_mult": 2.5, "rate": 1.05, "mag": 5,
		"reload": 2.3, "pellets": 1, "spread": 0.002, "auto": false, "gun_len": 0.92, "recoil_v": 0.068, "recoil_h": 0.014, "recoil_rec": 5.5},
	"lmg": {"name": "Пулемёт", "price": 1500, "damage": 22.0, "head_mult": 2.2, "rate": 0.10, "mag": 80,
		"reload": 2.8, "pellets": 1, "spread": 0.030, "auto": true, "gun_len": 0.82, "recoil_v": 0.024, "recoil_h": 0.018, "recoil_rec": 7.8},
}
const WEAPON_ORDER := ["pistol", "deagle", "smg", "shotgun", "rifle", "carbine", "sniper", "lmg"]


const MAPS := [
	{"id": "arena", "name": "Арена", "sky_top": Color(0.08, 0.19, 0.38), "sky_hor": Color(0.88, 0.58, 0.34), "floor_tint": Color(0.78, 0.80, 0.84), "wall_tint": Color(1.06, 1.02, 1.0)},
	{"id": "warehouse", "name": "Склад", "sky_top": Color(0.14, 0.16, 0.20), "sky_hor": Color(0.55, 0.48, 0.38), "floor_tint": Color(0.68, 0.65, 0.60), "wall_tint": Color(0.85, 0.82, 0.78)},
	{"id": "desert", "name": "Пустыня", "sky_top": Color(0.16, 0.42, 0.72), "sky_hor": Color(0.95, 0.78, 0.50), "floor_tint": Color(0.96, 0.84, 0.58), "wall_tint": Color(0.95, 0.82, 0.56)},
	{"id": "night_city", "name": "Ночной город", "sky_top": Color(0.02, 0.03, 0.08), "sky_hor": Color(0.10, 0.16, 0.32), "floor_tint": Color(0.36, 0.40, 0.48), "wall_tint": Color(0.45, 0.50, 0.62)},
	{"id": "forest", "name": "Лес", "sky_top": Color(0.10, 0.28, 0.18), "sky_hor": Color(0.58, 0.72, 0.52), "floor_tint": Color(0.52, 0.68, 0.44), "wall_tint": Color(0.66, 0.54, 0.40)},
	{"id": "arctic", "name": "Арктика", "sky_top": Color(0.28, 0.48, 0.70), "sky_hor": Color(0.82, 0.90, 0.96), "floor_tint": Color(0.92, 0.96, 1.0), "wall_tint": Color(0.82, 0.88, 0.95)},
	{"id": "factory", "name": "Завод", "sky_top": Color(0.16, 0.11, 0.09), "sky_hor": Color(0.76, 0.36, 0.16), "floor_tint": Color(0.54, 0.50, 0.48), "wall_tint": Color(0.72, 0.56, 0.48)},
]

const DIFFICULTIES := [
	{"id": "easy", "name": "Легко", "hp": 65.0, "speed": 3.1, "dmg_min": 5.0, "dmg_max": 9.0, "acc": 0.42, "cd_min": 0.85, "cd_max": 1.45},
	{"id": "medium", "name": "Средне", "hp": 95.0, "speed": 4.3, "dmg_min": 9.0, "dmg_max": 15.0, "acc": 0.66, "cd_min": 0.52, "cd_max": 0.95},
	{"id": "hard", "name": "Сложно", "hp": 130.0, "speed": 5.5, "dmg_min": 14.0, "dmg_max": 22.0, "acc": 0.88, "cd_min": 0.30, "cd_max": 0.58},
]

const MAX_ROUNDS := 7
const WINS_TO_MATCH := 4
const TEAM_SIZE := 5

var selected_map_id: String = "arena"
var bot_difficulty: String = "medium"
var current_round: int = 1
var score_alpha: int = 0
var score_bravo: int = 0

func get_selected_map() -> Dictionary:
	for m in MAPS:
		if str(m.get("id", "")) == selected_map_id:
			return m
	return MAPS[0]

func select_map(map_id: String) -> void:
	for m in MAPS:
		if str(m.get("id", "")) == map_id:
			selected_map_id = map_id
			save_game()
			return

func get_difficulty() -> Dictionary:
	for d in DIFFICULTIES:
		if str(d.get("id", "")) == bot_difficulty:
			return d
	return DIFFICULTIES[1]

func select_difficulty(diff_id: String) -> void:
	for d in DIFFICULTIES:
		if str(d.get("id", "")) == diff_id:
			bot_difficulty = diff_id
			save_game()
			return

func reset_match_state() -> void:
	current_round = 1
	score_alpha = 0
	score_bravo = 0

var coins: int = START_COINS
var owned: Array = ["pistol"]
var equipped: String = "pistol"
var high_quality: bool = false   # false = max mobile FPS (recommended), true = shadows + extra lighting
var sensitivity: float = 2.0    # 1.0 .. 4.0 touch look
var gyro_enabled: bool = false
var gyro_sensitivity: float = 1.0 # 0.2 .. 3.0 gyro multiplier
var crouch_toggle: bool = false # false = hold (зажим), true = toggle (нажатие)
var lean_toggle: bool = false   # false = hold (зажим), true = toggle (нажатие)
var net_mode: String = "solo" # "solo", "host", "client"
var lan_ip: String = "192.168.1.10"
var lan_port: int = 24567

# Normalized layout ratios [x, y] (0.0..1.0 of viewport)
var fire_pos: Vector2 = Vector2(0.86, 0.76)
var aim_pos: Vector2 = Vector2(0.86, 0.54)
var crouch_pos: Vector2 = Vector2(0.73, 0.84)
var reload_pos: Vector2 = Vector2(0.73, 0.64)
var jump_pos: Vector2 = Vector2(0.86, 0.34)
var lean_left_pos: Vector2 = Vector2(0.58, 0.24)
var lean_right_pos: Vector2 = Vector2(0.70, 0.24)

func _ready() -> void:
	load_game()

func add_coins(amount: int) -> void:
	coins += amount
	save_game()

func set_sensitivity(val: float) -> void:
	sensitivity = clampf(snappedf(val, 0.5), 1.0, 4.0)
	save_game()

func set_gyro_sensitivity(val: float) -> void:
	gyro_sensitivity = clampf(snappedf(val, 0.1), 0.2, 3.0)
	save_game()

func buy(id: String) -> bool:
	if not WEAPONS.has(id) or owned.has(id):
		return false
	var price: int = WEAPONS[id].price
	if coins < price:
		return false
	coins -= price
	owned.append(id)
	save_game()
	return true

func equip(id: String) -> void:
	if owned.has(id):
		equipped = id
		save_game()

func reset_hud_layout() -> void:
	fire_pos = Vector2(0.86, 0.76)
	aim_pos = Vector2(0.86, 0.54)
	crouch_pos = Vector2(0.73, 0.84)
	reload_pos = Vector2(0.73, 0.64)
	jump_pos = Vector2(0.86, 0.34)
	lean_left_pos = Vector2(0.58, 0.24)
	lean_right_pos = Vector2(0.70, 0.24)
	save_game()

func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "coins", coins)
	cfg.set_value("save", "owned", owned)
	cfg.set_value("save", "equipped", equipped)
	cfg.set_value("save", "high_quality", high_quality)
	cfg.set_value("save", "sensitivity", sensitivity)
	cfg.set_value("save", "gyro_enabled", gyro_enabled)
	cfg.set_value("save", "gyro_sensitivity", gyro_sensitivity)
	cfg.set_value("save", "crouch_toggle", crouch_toggle)
	cfg.set_value("save", "lean_toggle", lean_toggle)
	cfg.set_value("save", "crouch_toggle", crouch_toggle)
	cfg.set_value("save", "lean_toggle", lean_toggle)
	cfg.set_value("hud", "fire_x", fire_pos.x)
	cfg.set_value("hud", "fire_y", fire_pos.y)
	cfg.set_value("hud", "aim_x", aim_pos.x)
	cfg.set_value("hud", "aim_y", aim_pos.y)
	cfg.set_value("hud", "crouch_x", crouch_pos.x)
	cfg.set_value("hud", "crouch_y", crouch_pos.y)
	cfg.set_value("hud", "reload_x", reload_pos.x)
	cfg.set_value("hud", "reload_y", reload_pos.y)
	cfg.set_value("hud", "jump_x", jump_pos.x)
	cfg.set_value("hud", "jump_y", jump_pos.y)
	cfg.set_value("hud", "lean_l_x", lean_left_pos.x)
	cfg.set_value("hud", "lean_l_y", lean_left_pos.y)
	cfg.set_value("hud", "lean_r_x", lean_right_pos.x)
	cfg.set_value("hud", "lean_r_y", lean_right_pos.y)
	cfg.save(SAVE_PATH)

func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	coins = int(cfg.get_value("save", "coins", START_COINS))
	var o = cfg.get_value("save", "owned", ["pistol"])
	owned = o if o is Array else ["pistol"]
	owned = owned.filter(func(id): return WEAPONS.has(id))
	if not owned.has("pistol"):
		owned.append("pistol")
	equipped = str(cfg.get_value("save", "equipped", "pistol"))
	if not owned.has(equipped):
		equipped = "pistol"
	high_quality = bool(cfg.get_value("save", "high_quality", false))
	sensitivity = clampf(float(cfg.get_value("save", "sensitivity", 2.0)), 1.0, 4.0)
	gyro_enabled = bool(cfg.get_value("save", "gyro_enabled", false))
	gyro_sensitivity = clampf(float(cfg.get_value("save", "gyro_sensitivity", 1.0)), 0.2, 3.0)
	crouch_toggle = bool(cfg.get_value("save", "crouch_toggle", false))
	lean_toggle = bool(cfg.get_value("save", "lean_toggle", false))
	crouch_toggle = bool(cfg.get_value("save", "crouch_toggle", false))
	lean_toggle = bool(cfg.get_value("save", "lean_toggle", false))
	fire_pos = Vector2(
		clampf(float(cfg.get_value("hud", "fire_x", 0.86)), 0.04, 0.96),
		clampf(float(cfg.get_value("hud", "fire_y", 0.76)), 0.08, 0.94)
	)
	aim_pos = Vector2(
		clampf(float(cfg.get_value("hud", "aim_x", 0.86)), 0.04, 0.96),
		clampf(float(cfg.get_value("hud", "aim_y", 0.54)), 0.08, 0.94)
	)
	crouch_pos = Vector2(
		clampf(float(cfg.get_value("hud", "crouch_x", 0.73)), 0.04, 0.96),
		clampf(float(cfg.get_value("hud", "crouch_y", 0.84)), 0.08, 0.94)
	)
	reload_pos = Vector2(
		clampf(float(cfg.get_value("hud", "reload_x", 0.73)), 0.04, 0.96),
		clampf(float(cfg.get_value("hud", "reload_y", 0.64)), 0.08, 0.94)
	)
	jump_pos = Vector2(
		clampf(float(cfg.get_value("hud", "jump_x", 0.86)), 0.04, 0.96),
		clampf(float(cfg.get_value("hud", "jump_y", 0.34)), 0.08, 0.94)
	)
	lean_left_pos = Vector2(
		clampf(float(cfg.get_value("hud", "lean_l_x", 0.58)), 0.04, 0.96),
		clampf(float(cfg.get_value("hud", "lean_l_y", 0.24)), 0.08, 0.94)
	)
	lean_right_pos = Vector2(
		clampf(float(cfg.get_value("hud", "lean_r_x", 0.70)), 0.04, 0.96),
		clampf(float(cfg.get_value("hud", "lean_r_y", 0.24)), 0.08, 0.94)
	)

static func get_local_ipv4() -> String:
	for addr in IP.get_local_addresses():
		if addr.contains(".") and not addr.begins_with("127.") and not addr.begins_with("0."):
			return addr
	return "127.0.0.1"

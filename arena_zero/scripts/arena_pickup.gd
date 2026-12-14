class_name ArenaPickup
extends Area3D
## Small glowing field supplies dropped by eliminated combatants.

signal collected(pickup_kind: String)

var pickup_kind := "medkit"
var _taken := false
var _visual: Node3D
var _life := 18.0

func setup(kind: String) -> void:
	pickup_kind = kind

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.85
	shape.shape = sphere
	add_child(shape)
	_visual = Node3D.new()
	_visual.position.y = 0.32
	add_child(_visual)
	_build_visual()
	body_entered.connect(_on_body_entered)

func _build_visual() -> void:
	var is_med := pickup_kind == "medkit"
	var base_color := Color(0.18, 0.92, 0.52) if is_med else Color(0.20, 0.72, 1.0)
	var shell := Mats.polymer(Color(0.32, 0.39, 0.43))
	var glow := Mats.emissive(base_color, 1.7)
	Kit.bevel_box(_visual, Vector3(0.34, 0.28, 0.28), Vector3.ZERO, shell, Vector3.ZERO, 0.035, false)
	Kit.box(_visual, Vector3(0.11, 0.20, 0.035), Vector3(0, 0.0, -0.158), glow, Vector3.ZERO, false)
	Kit.box(_visual, Vector3(0.22, 0.08, 0.035), Vector3(0, 0.0, -0.16), glow, Vector3.ZERO, false)
	Kit.cyl(_visual, 0.018, 0.38, Vector3(0, -0.17, 0), glow, false, false, 12)
	if is_med:
		Kit.box(_visual, Vector3(0.16, 0.13, 0.04), Vector3(0, 0.0, -0.19), glow, Vector3.ZERO, false)
	else:
		for i in 3:
			Kit.cyl(_visual, 0.035, 0.17, Vector3(-0.09 + float(i) * 0.09, 0.0, 0.0), Mats.steel(), false, false, 10)

func _process(delta: float) -> void:
	_life -= delta
	_visual.rotation.y += delta * 1.25
	_visual.position.y = 0.32 + sin(Time.get_ticks_msec() * 0.002) * 0.045
	if _life <= 0.0:
		queue_free()

func _on_body_entered(body: Node3D) -> void:
	if _taken or not (body is Player):
		return
	var player := body as Player
	if not player.apply_pickup(pickup_kind):
		return
	_taken = true
	collected.emit(pickup_kind)
	queue_free()

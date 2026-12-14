class_name Fx
extends RefCounted
## Mobile-friendly short-lived effects: tracers, impact sparks, bullet holes.

static var _holes: Array = []
static var _hole_mesh: CylinderMesh
static var _tracer_mesh: BoxMesh
static var _tracer_mat: StandardMaterial3D

static func _ensure_tracer_shared(color: Color) -> BoxMesh:
	if _tracer_mat == null:
		_tracer_mat = StandardMaterial3D.new()
		_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.albedo_color = color
	if _tracer_mesh == null:
		_tracer_mesh = BoxMesh.new()
		_tracer_mesh.size = Vector3(0.014, 0.014, 1.0)
		_tracer_mesh.material = _tracer_mat
	return _tracer_mesh

static func tracer(parent: Node, from: Vector3, to: Vector3, color: Color = Color(1.0, 0.9, 0.55)) -> void:
	var length := from.distance_to(to)
	if length < 1.0:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	var bm := _ensure_tracer_shared(color)
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.scale = Vector3(1.0, 1.0, length)
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = (from + to) * 0.5
	var up := Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT
	mi.look_at(to, up)
	var tw := mi.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.08)
	tw.tween_callback(mi.queue_free)

static func impact(parent: Node, pos: Vector3, normal: Vector3, color: Color) -> void:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.036, 0.036, 0.036)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	p.mesh = mesh
	p.amount = 6 if not GameState.high_quality else 10
	p.lifetime = 0.28
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = normal
	p.spread = 55.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.5
	p.gravity = Vector3(0, -9.0, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos + normal * 0.03
	p.emitting = true
	p.finished.connect(p.queue_free)

static func bullet_hole(parent: Node, pos: Vector3, normal: Vector3) -> void:
	if absf(normal.y) < 0.01 and normal.length() < 0.5:
		return
	if _hole_mesh == null:
		_hole_mesh = CylinderMesh.new()
		_hole_mesh.top_radius = 0.035
		_hole_mesh.bottom_radius = 0.035
		_hole_mesh.height = 0.004
		_hole_mesh.radial_segments = 6
		_hole_mesh.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.05, 0.05, 0.05)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hole_mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = _hole_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos + normal * 0.006
	var up := Vector3.UP if absf(normal.y) < 0.95 else Vector3.RIGHT
	mi.look_at(pos - normal, up)
	mi.rotate_object_local(Vector3.RIGHT, deg_to_rad(90.0))
	_holes.append(mi)
	var max_holes := 24 if not GameState.high_quality else 40
	while _holes.size() > max_holes:
		var old = _holes.pop_front()
		if is_instance_valid(old):
			old.queue_free()

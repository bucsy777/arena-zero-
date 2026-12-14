class_name Kit
extends RefCounted
## High-detail 3D model primitives with shared meshes, chamfers/bevels, tapered barrels, and mobile-safe segment counts.

static var _mesh_cache: Dictionary = {}

static func _get_box_mesh(box_size: Vector3, mat: Material) -> BoxMesh:
	var key := "box_%.4f_%.4f_%.4f_%d" % [box_size.x, box_size.y, box_size.z, mat.get_instance_id()]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var bm := BoxMesh.new()
	bm.size = box_size
	bm.material = mat
	_mesh_cache[key] = bm
	return bm

static func _get_cyl_mesh(top_r: float, bot_r: float, length: float, mat: Material, segments: int) -> CylinderMesh:
	var key := "cyl_%.4f_%.4f_%.4f_%d_%d" % [top_r, bot_r, length, segments, mat.get_instance_id()]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = length
	cm.radial_segments = segments
	cm.rings = 1
	cm.material = mat
	_mesh_cache[key] = cm
	return cm

static func _get_sphere_mesh(radius: float, mat: Material, segments: int) -> SphereMesh:
	var key := "sph_%.4f_%d_%d" % [radius, segments, mat.get_instance_id()]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = segments
	sm.rings = maxi(6, segments / 2 + 2)
	sm.material = mat
	_mesh_cache[key] = sm
	return sm

static func box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material,
		rot_deg: Vector3 = Vector3.ZERO, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_box_mesh(box_size, mat)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## Chamfered / beveled block built from a core slab + edge strips so silhouettes catch highlights cleanly
static func bevel_box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material,
		rot_deg: Vector3 = Vector3.ZERO, bevel: float = 0.004, shadow: bool = false) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = rot_deg
	parent.add_child(holder)
	var b := clampf(bevel, 0.001, minf(box_size.x, minf(box_size.y, box_size.z)) * 0.25)
	var core_x := maxf(0.002, box_size.x - b * 2.0)
	var core_y := maxf(0.002, box_size.y - b * 2.0)
	var core_z := maxf(0.002, box_size.z - b * 2.0)
	box(holder, Vector3(core_x, box_size.y, box_size.z), Vector3.ZERO, mat, Vector3.ZERO, shadow)
	box(holder, Vector3(box_size.x, core_y, box_size.z), Vector3.ZERO, mat, Vector3.ZERO, shadow)
	box(holder, Vector3(box_size.x, box_size.y, core_z), Vector3.ZERO, mat, Vector3.ZERO, shadow)
	# Corner/edge accent ribs for crisp specular edge catch
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			box(holder, Vector3(b * 1.4, b * 1.4, core_z),
				Vector3(sx * (box_size.x * 0.5 - b * 0.6), sy * (box_size.y * 0.5 - b * 0.6), 0.0),
				mat, Vector3.ZERO, false)
	return holder

## Cylinder; along_z = true makes its axis run along Z (barrels), otherwise along Y.
static func cyl(parent: Node3D, radius: float, length: float, pos: Vector3, mat: Material,
		along_z: bool = true, shadow: bool = false, segments: int = 14, bottom_radius: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var br := radius if bottom_radius < 0.0 else bottom_radius
	mi.mesh = _get_cyl_mesh(radius, br, length, mat, segments)
	mi.position = pos
	if along_z:
		mi.rotation_degrees = Vector3(90, 0, 0)
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material,
		squash: Vector3 = Vector3.ONE, segments: int = 14, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_sphere_mesh(radius, mat, segments)
	mi.position = pos
	mi.scale = squash
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## Adds a clean multi-lug Picatinny/tactical rail along Z
static func rail_z(parent: Node3D, pos: Vector3, length: float, width: float, height: float,
		mat: Material, lug_mat: Material, lugs: int = 6) -> void:
	box(parent, Vector3(width, height * 0.42, length), pos + Vector3(0, -height * 0.25, 0), mat, Vector3.ZERO, false)
	box(parent, Vector3(width * 0.74, height * 0.55, length), pos + Vector3(0, height * 0.22, 0), mat, Vector3.ZERO, false)
	if lugs > 1:
		var step := (length * 0.88) / float(lugs - 1)
		var start_z := pos.z + length * 0.44
		for i in lugs:
			var lz := start_z - step * float(i)
			box(parent, Vector3(width * 0.80, height * 0.36, minf(0.012, step * 0.40)),
				Vector3(pos.x, pos.y + height * 0.32, lz), lug_mat, Vector3.ZERO, false)

## Adds a detailed holographic/reflex sight with hood, side rails, glass lens tint, and glowing reticle
static func reflex_sight(parent: Node3D, pos: Vector3, frame_mat: Material, accent_mat: Material,
		reticle_color: Color = Color(1.0, 0.16, 0.1), scale_f: float = 1.0) -> void:
	bevel_box(parent, Vector3(0.046, 0.012, 0.058) * scale_f, pos, frame_mat, Vector3.ZERO, 0.002, false)
	box(parent, Vector3(0.006, 0.034, 0.050) * scale_f, pos + Vector3(-0.020 * scale_f, 0.019 * scale_f, 0.0), frame_mat, Vector3.ZERO, false)
	box(parent, Vector3(0.006, 0.034, 0.050) * scale_f, pos + Vector3(0.020 * scale_f, 0.019 * scale_f, 0.0), frame_mat, Vector3.ZERO, false)
	box(parent, Vector3(0.046, 0.006, 0.048) * scale_f, pos + Vector3(0.0, 0.036 * scale_f, 0.0), frame_mat, Vector3.ZERO, false)
	# Subtle translucent optic glass pane
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.85, 1.0, 0.18)
	glass.roughness = 0.08
	glass.metallic = 0.2
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box(parent, Vector3(0.034, 0.024, 0.003) * scale_f, pos + Vector3(0.0, 0.020 * scale_f, -0.006 * scale_f), glass, Vector3.ZERO, false)
	# Glowing dot reticle + adjustment turret
	box(parent, Vector3(0.006, 0.006, 0.006) * scale_f, pos + Vector3(0.0, 0.020 * scale_f, -0.012 * scale_f),
		Mats.emissive(reticle_color, 2.4), Vector3.ZERO, false)
	cyl(parent, 0.006 * scale_f, 0.010 * scale_f, pos + Vector3(0.025 * scale_f, 0.015 * scale_f, 0.004 * scale_f),
		accent_mat, false, false, 10)

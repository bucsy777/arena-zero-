class_name Mats
extends RefCounted
## PBR Material factory tuned for crisp visuals and smooth mobile FPS.

const DIR := "res://textures/"
static var _cache: Dictionary = {}

static func _make(key: String, albedo: String, normal: String, tiles_per_meter: float,
		tint: Color = Color.WHITE, roughness: float = 0.72, metallic: float = 0.0,
		normal_scale: float = 1.4, rim: float = 0.0, use_normal: bool = true) -> StandardMaterial3D:
	var full_key := "%s_%s_%.2f_%.2f_%.2f_%s" % [key, tint.to_html(), roughness, metallic, normal_scale, str(use_normal)]
	if _cache.has(full_key):
		return _cache[full_key]
	var m := StandardMaterial3D.new()
	var tex := load(DIR + albedo) as Texture2D
	if tex == null:
		push_warning("Missing texture: " + albedo)
	m.albedo_texture = tex
	m.albedo_color = tint
	m.roughness = roughness
	m.metallic = metallic
	m.metallic_specular = 0.55
	if use_normal and normal != "":
		var ntex := load(DIR + normal) as Texture2D
		if ntex != null:
			m.normal_enabled = true
			m.normal_texture = ntex
			m.normal_scale = normal_scale
	if rim > 0.0 and GameState.high_quality:
		m.rim_enabled = true
		m.rim = rim
		m.rim_tint = 0.4
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * tiles_per_meter
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cache[full_key] = m
	return m

static func floor_mat(tint: Color = Color(0.78, 0.80, 0.84)) -> StandardMaterial3D:
	return _make("floor", "floor.png", "floor_n.png", 0.28, tint, 0.54, 0.06, 1.5, 0.0, GameState.high_quality)

static func brick(tint: Color = Color(1.06, 1.02, 1.0)) -> StandardMaterial3D:
	return _make("brick", "brick.png", "brick_n.png", 0.55, tint, 0.78, 0.0, 1.7, 0.0, GameState.high_quality)

static func wood(tint: Color = Color.WHITE) -> StandardMaterial3D:
	return _make("wood", "wood.png", "wood_n.png", 1.05, tint, 0.62, 0.0, 1.4, 0.0, GameState.high_quality)

static func container(tint: Color) -> StandardMaterial3D:
	return _make("cont", "metal_corr.png", "metal_corr_n.png", 0.55, tint * 1.12, 0.36, 0.5, 1.7, 0.22, GameState.high_quality)

static func concrete(tint: Color = Color.WHITE) -> StandardMaterial3D:
	return _make("conc", "concrete.png", "concrete_n.png", 0.55, tint, 0.74, 0.02, 1.5, 0.0, GameState.high_quality)

static func camo(tint: Color = Color.WHITE) -> StandardMaterial3D:
	return _make("camo", "camo.png", "", 2.2, tint, 0.82, 0.0, 1.0, 0.2, false)

static func skin() -> StandardMaterial3D:
	return _make("skin", "skin.png", "", 3.0, Color(1.05, 0.98, 0.95), 0.65, 0.0, 1.0, 0.15, false)

static func steel() -> StandardMaterial3D:
	return _make("steel", "steel.png", "", 4.5, Color(1.38, 1.40, 1.45), 0.26, 0.72, 1.0, 0.3, false)

static func polymer(tint: Color = Color(1.1, 1.12, 1.16)) -> StandardMaterial3D:
	return _make("poly", "fabric_dark.png", "", 8.0, tint, 0.52, 0.12, 1.0, 0.16, false)

static func vest(tint: Color = Color(1.55, 1.65, 1.35)) -> StandardMaterial3D:
	return _make("vest", "fabric_dark.png", "", 6.0, tint, 0.78, 0.05, 1.0, 0.18, false)

static func emissive(color: Color, energy: float = 2.2) -> StandardMaterial3D:
	var key := "emis" + color.to_html() + str(energy)
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[key] = m
	return m

static func hit_flash() -> StandardMaterial3D:
	if _cache.has("hitflash"):
		return _cache["hitflash"]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.15, 0.08, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache["hitflash"] = m
	return m

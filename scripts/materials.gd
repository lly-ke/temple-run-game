extends RefCounted

static var _cache := {}


static func pbr(folder: String, uv_scale: float, wet: float = 0.0) -> StandardMaterial3D:
	var key := "%s:%.2f:%.2f" % [folder, uv_scale, wet]
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/%s/diff.jpg" % folder)
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/%s/nor.jpg" % folder)
	mat.roughness_texture = load("res://assets/textures/%s/rough.jpg" % folder)
	var ao_path := "res://assets/textures/%s/ao.jpg" % folder
	if ResourceLoader.exists(ao_path):
		mat.ao_enabled = true
		mat.ao_texture = load(ao_path)
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if wet > 0.0:
		mat.clearcoat_enabled = true
		mat.clearcoat = wet
		mat.clearcoat_roughness = 0.08
		mat.roughness = 0.42
	_cache[key] = mat
	return mat


static func gold() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.76, 0.28)
	mat.metallic = 1.0
	mat.roughness = 0.28
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.22)
	mat.emission_energy_multiplier = 0.35
	return mat


static func water() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.16, 0.18, 0.82)
	mat.metallic = 0.15
	mat.roughness = 0.06
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.8
	mat.clearcoat_roughness = 0.04
	return mat


static func flame() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.45, 0.08)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.42, 0.08)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

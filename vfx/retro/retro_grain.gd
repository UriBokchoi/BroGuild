class_name RetroGrain
extends RefCounted
## Pone el grano pixelado del estilo retro a los materiales de los objetos 3D: una textura pequeña
## sin suavizar, proyectada desde los tres ejes del mundo (sin coordenadas propias ni costuras), que
## multiplica su color. Solo a los materiales normales y opacos sin textura; los efectos, lo
## transparente y lo que no recibe luz se quedan como están. Cada material se toca una vez y
## [method clear] lo deja como estaba.

## Los efectos (destellos, partículas, auras) no llevan grano.
const SKIPPED_PREFIX := "res://vfx/"

var _texture: Texture2D
var _scale: float = 1.0
## Lo que tenía cada material tocado antes del grano, para devolvérselo.
var _originals: Dictionary[StandardMaterial3D, Dictionary] = {}


func _init(texture: Texture2D, scale: float) -> void:
	_texture = texture
	_scale = scale


## Pone el grano a los materiales de [param node] y de todo lo que cuelga de él.
func add(node: Node) -> void:
	var geometry := node as GeometryInstance3D
	if geometry:
		for material: Material in _materials_of(geometry):
			var standard := material as StandardMaterial3D
			if standard and _takes_grain(standard):
				_apply(standard)
	for child: Node in node.get_children():
		add(child)


## Quita el grano de todos los materiales que lo llevan.
func clear() -> void:
	for material: StandardMaterial3D in _originals:
		var original := _originals[material]
		material.albedo_texture = null
		material.uv1_triplanar = original["triplanar"]
		material.uv1_world_triplanar = original["world"]
		material.uv1_scale = original["scale"]
		material.texture_filter = original["filter"]
	_originals.clear()


## ¿Lleva grano [param material]?
func has_grain(material: StandardMaterial3D) -> bool:
	return _originals.has(material)


func _takes_grain(material: StandardMaterial3D) -> bool:
	return not _originals.has(material) \
		and material.albedo_texture == null \
		and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
		and material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED \
		and material.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED \
		and not material.resource_path.begins_with(SKIPPED_PREFIX)


func _apply(material: StandardMaterial3D) -> void:
	_originals[material] = {
		"triplanar": material.uv1_triplanar,
		"world": material.uv1_world_triplanar,
		"scale": material.uv1_scale,
		"filter": material.texture_filter,
	}
	material.albedo_texture = _texture
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * _scale
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS


## Los materiales que usa [param geometry]: el que lo cubre todo y los de cada superficie.
static func _materials_of(geometry: GeometryInstance3D) -> Array[Material]:
	var materials: Array[Material] = []
	if geometry.material_override:
		materials.append(geometry.material_override)
	var mesh_instance := geometry as MeshInstance3D
	if mesh_instance and mesh_instance.mesh:
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface)
			if material:
				materials.append(material)
	var multi := geometry as MultiMeshInstance3D
	if multi and multi.multimesh and multi.multimesh.mesh:
		var mesh := multi.multimesh.mesh
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface)
			if material:
				materials.append(material)
	return materials

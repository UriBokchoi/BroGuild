class_name RetroMaterials
extends RefCounted
## Prepara los materiales de lo 3D para el estilo retro. Lo del mundo lleva un grano pixelado: una
## textura pequeña sin suavizar, proyectada desde los ejes del mundo, que multiplica su color. Lo que
## debe verse nítido (personajes, enemigos, recogibles y proyectiles: [member RetroData.crisp_classes])
## no lleva grano y marca sus píxeles en el stencil, para que la capa de píxeles grandes se los salte.
## Solo materiales normales y opacos sin textura (no los efectos de [code]res://vfx/[/code]). Cada
## material se toca una vez y [method clear] lo deja como estaba.

## Lo que marca lo nítido en el stencil: el mismo valor en [code]retro_screen.gdshader[/code] y en los
## shaders de los recogibles (monedas y gemas).
const STENCIL_MARK := 1
## Los efectos (destellos, partículas, auras) no se tocan.
const SKIPPED_PREFIX := "res://vfx/"

var _data: RetroData
## Lo que tenía cada material con grano antes de ponérselo, para devolvérselo.
var _grained: Dictionary[StandardMaterial3D, Dictionary] = {}
## El stencil que tenía cada material nítido antes de marcarlo.
var _crisp: Dictionary[BaseMaterial3D, Dictionary] = {}


func _init(data: RetroData) -> void:
	_data = data


## Prepara los materiales de [param node] y de lo que cuelga de él: los nítidos se marcan y los demás
## llevan grano si [param grain].
func add(node: Node, grain: bool) -> void:
	_add(node, _inside_crisp(node), grain)


## Deja todos los materiales tocados como estaban.
func clear() -> void:
	for material: StandardMaterial3D in _grained:
		_restore_grain(material)
	_grained.clear()
	for material: BaseMaterial3D in _crisp:
		var original := _crisp[material]
		material.stencil_mode = original["mode"]
		material.stencil_flags = original["flags"]
		material.stencil_compare = original["compare"]
		material.stencil_reference = original["reference"]
	_crisp.clear()


## ¿Lleva grano [param material]?
func has_grain(material: BaseMaterial3D) -> bool:
	return _grained.has(material)


## ¿Se ve nítido [param material]?
func is_crisp(material: BaseMaterial3D) -> bool:
	return _crisp.has(material)


func _add(node: Node, crisp: bool, grain: bool) -> void:
	crisp = crisp or _is_crisp_root(node)
	var geometry := node as GeometryInstance3D
	if geometry:
		for material: Material in _materials_of(geometry):
			var base := material as BaseMaterial3D
			if base == null or not _is_plain(base):
				continue
			if crisp:
				_mark(base)
			elif grain and base is StandardMaterial3D:
				_add_grain(base as StandardMaterial3D)
	for child: Node in node.get_children():
		_add(child, crisp, grain)


## ¿Es de los que se ven nítidos (su script, o uno del que hereda, está en la lista)?
func _is_crisp_root(node: Node) -> bool:
	var script := node.get_script() as Script
	while script:
		if _data.crisp_classes.has(script.get_global_name()):
			return true
		script = script.get_base_script()
	return false


## ¿Está [param node] dentro de algo nítido (él o alguno de arriba)?
func _inside_crisp(node: Node) -> bool:
	var current := node
	while current:
		if _is_crisp_root(current):
			return true
		current = current.get_parent()
	return false


## Normal, opaco, con luz y sin textura propia (la del grano no cuenta), y no de un efecto.
func _is_plain(material: BaseMaterial3D) -> bool:
	return (material.albedo_texture == null or _grained.has(material)) \
		and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
		and material.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED \
		and material.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED \
		and not material.resource_path.begins_with(SKIPPED_PREFIX)


func _mark(material: BaseMaterial3D) -> void:
	if _crisp.has(material):
		return
	# Si ya tenía grano (lo comparte con algo del mundo), gana lo nítido.
	if _grained.has(material):
		_restore_grain(material as StandardMaterial3D)
		_grained.erase(material)
	_crisp[material] = {
		"mode": material.stencil_mode,
		"flags": material.stencil_flags,
		"compare": material.stencil_compare,
		"reference": material.stencil_reference,
	}
	material.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	material.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	material.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
	material.stencil_reference = STENCIL_MARK


func _add_grain(material: StandardMaterial3D) -> void:
	if _grained.has(material) or _crisp.has(material):
		return
	_grained[material] = {
		"triplanar": material.uv1_triplanar,
		"world": material.uv1_world_triplanar,
		"scale": material.uv1_scale,
		"filter": material.texture_filter,
	}
	material.albedo_texture = _data.grain_texture
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * _data.grain_scale
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS


func _restore_grain(material: StandardMaterial3D) -> void:
	var original := _grained[material]
	material.albedo_texture = null
	material.uv1_triplanar = original["triplanar"]
	material.uv1_world_triplanar = original["world"]
	material.uv1_scale = original["scale"]
	material.texture_filter = original["filter"]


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

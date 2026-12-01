extends GutTest
## Estilo PS1: ninguna malla primitiva de las escenas y recursos del juego tiene más lados que su tope
## (esferas, cilindros, cápsulas y toros), contando los valores por defecto de Godot cuando la línea no
## está en el archivo. Las copas de los árboles del bosque se generan con los suyos.

const ROOTS: Array[String] = ["res://entities", "res://levels", "res://systems", "res://assets", "res://vfx", "res://ui"]
## Tipo de malla → propiedad → [valor por defecto de Godot, tope].
const CAPS: Dictionary[String, Dictionary] = {
	"SphereMesh": {"radial_segments": [64, 6], "rings": [32, 4]},
	"CylinderMesh": {"radial_segments": [64, 6]},
	"CapsuleMesh": {"radial_segments": [64, 6], "rings": [8, 2]},
	"TorusMesh": {"rings": [64, 10], "ring_segments": [32, 4]},
}


func test_primitive_meshes_are_low_poly() -> void:
	var block := RegEx.create_from_string(r'\[sub_resource type="(\w+Mesh)"[^\n]*\]\n((?:(?!\[)[^\n]*\n)*)')
	var checked := 0
	for path: String in _files():
		var text := FileAccess.get_file_as_string(path)
		for found: RegExMatch in block.search_all(text):
			var type := found.get_string(1)
			if not CAPS.has(type):
				continue
			checked += 1
			var caps: Dictionary = CAPS[type]
			for property: String in caps:
				var limits: Array = caps[property]
				var fallback: int = limits[0]
				var cap: int = limits[1]
				var value := _value(found.get_string(2), property, fallback)
				assert_true(value <= cap, "%s: %s.%s = %d (tope %d)" % [path, type, property, value, cap])
	assert_gt(checked, 0, "encuentra mallas")


func test_forest_crowns_are_low_poly() -> void:
	assert_true(ForestBuilder.CROWN_SEGMENTS <= 6)
	assert_true(ForestBuilder.CROWN_RINGS <= 4)
	assert_true(ForestBuilder.RADIAL_SEGMENTS <= 6)


## Valor de [param property] en el bloque [param body] (o [param fallback] si no está).
static func _value(body: String, property: String, fallback: int) -> int:
	for line: String in body.split("\n"):
		if line.begins_with(property + " = "):
			return line.get_slice(" = ", 1).to_int()
	return fallback


static func _files() -> Array[String]:
	var files: Array[String] = []
	var folders: Array[String] = ROOTS.duplicate()
	while not folders.is_empty():
		var dir_path: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(dir_path):
			folders.append(dir_path.path_join(sub))
		for file_name: String in DirAccess.get_files_at(dir_path):
			if file_name.ends_with(".tscn") or file_name.ends_with(".tres"):
				files.append(dir_path.path_join(file_name))
	return files

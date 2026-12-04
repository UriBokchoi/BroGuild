extends GutTest
## RetroData: encuentra cada estilo por su id (uno que no existe, el primero) y su sitio en la lista.
## Los datos: ids sin repetir, el de serie de las opciones existe y el primero no pixela.

const RETRO := preload("res://data/vfx/retro.tres")
const SETTINGS := preload("res://data/settings/settings.tres")


func test_finds_each_style_and_its_place() -> void:
	for index: int in RETRO.styles.size():
		var style := RETRO.styles[index]
		assert_eq(RETRO.style(style.id), style)
		assert_eq(RETRO.index_of(style.id), index)
	assert_eq(RETRO.style(&"nope"), RETRO.styles[0], "uno que no existe: el primero")
	assert_eq(RETRO.index_of(&"nope"), 0)


func test_the_data_makes_sense() -> void:
	var ids: Array[StringName] = []
	for style: RetroStyleData in RETRO.styles:
		assert_false(ids.has(style.id), "id repetido: %s" % style.id)
		ids.append(style.id)
		assert_ne(tr(style.name_key), String(style.name_key), "falta el texto de %s" % style.name_key)
	assert_true(ids.has(SETTINGS.default_retro_style), "el estilo de serie existe")
	assert_false(RETRO.styles[0].is_pixelated(), "el primero (Desactivado) no pixela")
	assert_not_null(RETRO.grain_texture)

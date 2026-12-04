extends GutTest
## UiProfiles: sin cambios, todo va de serie; lo cambiado se queda en su perfil; uno nuevo copia el de
## ahora; el de serie no se borra; volver a lo de serie lo deja limpio; se guarda y se lee de un
## ConfigFile (lo que no vale, no). Los datos de data/settings/ui_elements.tres tienen ids únicos, y
## cada UiElement de las escenas, una parte que existe.

const CATALOG := preload("res://data/settings/ui_elements.tres")
const SCENES: Array[String] = [
	"res://ui/hud/hud.tscn",
	"res://ui/menus/main/main_menu.tscn",
	"res://ui/menus/pause/pause_menu.tscn",
]

var _ui: UiProfiles


func before_each() -> void:
	_ui = UiProfiles.new()


func test_everything_starts_as_it_comes() -> void:
	assert_eq(_ui.get_scale(&"hud_clock", 0.85), 0.85, "el tamaño de sus datos")
	assert_eq(_ui.get_opacity(&"hud_clock"), 1.0)
	assert_true(_ui.is_shown(&"hud_clock"))
	assert_eq(_ui.current, UiProfiles.DEFAULT)


func test_changes_stay_in_their_profile() -> void:
	_ui.set_value(&"hud_clock", UiProfiles.SCALE, 1.3)
	var other := _ui.add_profile("Perfil %d")
	assert_eq(_ui.current, other, "pasa a usar el nuevo")
	assert_almost_eq(_ui.get_scale(&"hud_clock", 1.0), 1.3, 0.001, "el nuevo copia el de ahora")
	_ui.set_value(&"hud_clock", UiProfiles.SHOWN, false)
	_ui.select(UiProfiles.DEFAULT)
	assert_true(_ui.is_shown(&"hud_clock"), "el de serie no cambia")
	_ui.select(other)
	assert_false(_ui.is_shown(&"hud_clock"))


func test_limits_and_resets() -> void:
	_ui.set_value(&"hud_clock", UiProfiles.SCALE, 9.0)
	assert_eq(_ui.get_scale(&"hud_clock", 1.0), UiProfiles.MAX_SCALE)
	_ui.reset_current()
	assert_eq(_ui.get_scale(&"hud_clock", 1.0), 1.0, "de serie otra vez")
	_ui.remove_current()
	assert_eq(_ui.names(), PackedStringArray([UiProfiles.DEFAULT]), "el de serie no se borra")


func test_round_trips_through_a_config_file() -> void:
	var profile := _ui.add_profile("Perfil %d")
	_ui.set_value(&"hud_xp", UiProfiles.OPACITY, 0.5)
	var config := ConfigFile.new()
	_ui.write_to(config)
	config.set_value(UiProfiles.SECTION, "broken", 7)
	var loaded := UiProfiles.new()
	loaded.read_from(config)
	assert_eq(loaded.current, profile)
	assert_almost_eq(loaded.get_opacity(&"hud_xp"), 0.5, 0.001)
	assert_false(loaded.names().has("broken"), "lo que no es un perfil, fuera")


func test_the_catalog_and_the_scenes_match() -> void:
	var ids: Array[StringName] = []
	for element: UiElementData in CATALOG.elements:
		assert_false(ids.has(element.id), "id repetido: %s" % element.id)
		ids.append(element.id)
	for path: String in SCENES:
		var scene := (load(path) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "Node", true, false):
			var element := node as UiElement
			if element:
				assert_has(ids, element.id, "%s: %s no está en el catálogo" % [path, element.id])
				assert_not_null(element.target, "%s: %s sin parte" % [path, element.id])
		scene.free()

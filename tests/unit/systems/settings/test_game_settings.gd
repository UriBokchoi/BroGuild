extends GutTest
## GameSettings: empieza con los valores de SettingsData, se guarda y se lee de un ConfigFile sin
## perder nada, ignora lo que no vale (y limita el volumen entre 0 y 1), pone el volumen de cada bus
## en el AudioServer (a 0, silenciado), pone el idioma (de serie, el español), se copia y compara
## sus opciones de pantalla y guarda las teclas cambiadas (si se repite una, se cambian) y el estilo retro.

const DATA := preload("res://data/settings/settings.tres")

var _settings: GameSettings
## Volumen y silencio de cada bus antes del test, para dejarlos como estaban.
var _saved_audio: Dictionary[StringName, Vector2] = {}


func before_each() -> void:
	_settings = GameSettings.create(DATA)
	for bus: StringName in DATA.volume_buses:
		var index := AudioServer.get_bus_index(bus)
		_saved_audio[bus] = Vector2(AudioServer.get_bus_volume_linear(index), float(AudioServer.is_bus_mute(index)))


func after_each() -> void:
	# Las teclas, como las tiene el juego.
	Save.settings.apply_bindings()
	for bus: StringName in _saved_audio:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_volume_linear(index, _saved_audio[bus].x)
		AudioServer.set_bus_mute(index, _saved_audio[bus].y > 0.0)


func test_starts_with_the_data_defaults() -> void:
	for bus: StringName in DATA.volume_buses:
		assert_eq(_settings.volumes[bus], DATA.default_volume)
	assert_eq(_settings.vsync, DATA.default_vsync)
	assert_eq(_settings.fps_limit, DATA.default_fps_limit)
	assert_gt(_settings.fps_limit, 0, "de serie, con límite")
	assert_false(_settings.fullscreen)
	assert_eq(_settings.resolution, Vector2i.ZERO, "sin tamaño elegido")
	assert_eq(_settings.locale, "es", "el juego empieza en español")


func test_round_trips_through_a_config_file() -> void:
	_settings.volumes[&"Music"] = 0.25
	_settings.fullscreen = true
	_settings.resolution = Vector2i(1600, 900)
	_settings.vsync = false
	_settings.fps_limit = 144
	var config := ConfigFile.new()
	_settings.write_to(config)
	var loaded := GameSettings.create(DATA)
	loaded.read_from(config)
	assert_eq(loaded.volumes[&"Music"], 0.25)
	assert_true(loaded.fullscreen)
	assert_eq(loaded.resolution, Vector2i(1600, 900))
	assert_false(loaded.vsync)
	assert_eq(loaded.fps_limit, 144)


func test_ignores_bad_values_and_clamps_the_volume() -> void:
	var config := ConfigFile.new()
	config.set_value(GameSettings.SECTION_AUDIO, "Master", 3.0)
	config.set_value(GameSettings.SECTION_AUDIO, "Music", "alto")
	config.set_value(GameSettings.SECTION_DISPLAY, "resolution", "grande")
	config.set_value(GameSettings.SECTION_DISPLAY, "fullscreen", 7)
	_settings.read_from(config)
	assert_eq(_settings.volumes[&"Master"], 1.0, "limitado a 1")
	assert_eq(_settings.volumes[&"Music"], DATA.default_volume, "un texto no vale")
	assert_eq(_settings.resolution, Vector2i.ZERO)
	assert_false(_settings.fullscreen)


func test_applies_the_volume_to_each_bus() -> void:
	_settings.volumes[&"Effects"] = 0.5
	_settings.volumes[&"Music"] = 0.0
	_settings.apply_audio()
	var effects := AudioServer.get_bus_index(&"Effects")
	var music := AudioServer.get_bus_index(&"Music")
	assert_almost_eq(AudioServer.get_bus_volume_linear(effects), 0.5, 0.001)
	assert_false(AudioServer.is_bus_mute(effects))
	assert_true(AudioServer.is_bus_mute(music), "a 0, silenciado")


func test_a_copy_is_independent() -> void:
	var copy := _settings.copy()
	copy.volumes[&"Master"] = 0.1
	copy.fullscreen = true
	assert_eq(_settings.volumes[&"Master"], DATA.default_volume)
	assert_false(_settings.fullscreen)


func test_compares_and_takes_the_display_options() -> void:
	var other := _settings.copy()
	assert_false(other.display_differs(_settings))
	other.fps_limit = 0
	assert_true(other.display_differs(_settings), "el límite de FPS es de pantalla")
	other.resolution = Vector2i(1600, 900)
	other.volumes[&"Music"] = 0.2
	assert_true(other.display_differs(_settings))
	_settings.take_display(other)
	assert_eq(_settings.resolution, Vector2i(1600, 900))
	assert_eq(_settings.fps_limit, 0)
	assert_eq(_settings.volumes[&"Music"], DATA.default_volume, "el volumen no es de pantalla")
	assert_false(other.display_differs(_settings))


func test_keeps_and_applies_the_language() -> void:
	_settings.locale = "en"
	var config := ConfigFile.new()
	_settings.write_to(config)
	var read := GameSettings.create(DATA)
	read.read_from(config)
	assert_eq(read.locale, "en")
	config.set_value(GameSettings.SECTION_GENERAL, "locale", "")
	read.read_from(config)
	assert_eq(read.locale, "en", "vacío no vale")
	var before := TranslationServer.get_locale()
	read.apply_locale()
	assert_eq(TranslationServer.get_locale(), "en")
	TranslationServer.set_locale(before)
	assert_eq(_settings.copy().locale, "en")


func test_screen_shake_is_saved_and_clamped() -> void:
	assert_eq(_settings.screen_shake, DATA.default_screen_shake, "el de serie")
	_settings.screen_shake = 0.4
	var config := ConfigFile.new()
	_settings.write_to(config)
	var loaded := GameSettings.create(DATA)
	loaded.read_from(config)
	assert_almost_eq(loaded.screen_shake, 0.4, 0.0001)
	config.set_value(GameSettings.SECTION_DISPLAY, "screen_shake", 7.0)
	loaded.read_from(config)
	assert_eq(loaded.screen_shake, 1.0, "nunca más que lo normal")


func test_mouse_controls_are_saved_and_clamped() -> void:
	assert_eq(_settings.mouse_sensitivity, DATA.default_mouse_sensitivity, "la de serie")
	assert_false(_settings.invert_y)
	_settings.mouse_sensitivity = 1.5
	_settings.invert_y = true
	var config := ConfigFile.new()
	_settings.write_to(config)
	var loaded := GameSettings.create(DATA)
	loaded.read_from(config)
	assert_almost_eq(loaded.mouse_sensitivity, 1.5, 0.0001)
	assert_true(loaded.invert_y)
	config.set_value(GameSettings.SECTION_CONTROLS, "mouse_sensitivity", 50.0)
	loaded.read_from(config)
	assert_eq(loaded.mouse_sensitivity, GameSettings.MAX_SENSITIVITY, "dentro de sus límites")


func test_bindings_are_saved_and_bad_ones_ignored() -> void:
	_settings.bindings[InputActions.JUMP] = "key:%d" % KEY_Q
	var config := ConfigFile.new()
	_settings.write_to(config)
	config.set_value(GameSettings.SECTION_BINDINGS, "no_such_action", "key:%d" % KEY_Z)
	config.set_value(GameSettings.SECTION_BINDINGS, String(InputActions.DASH), "nonsense")
	var loaded := GameSettings.create(DATA)
	loaded.read_from(config)
	assert_eq(loaded.bindings.size(), 1, "solo la que vale")
	assert_true(loaded.bindings.has(InputActions.JUMP))
	if loaded.bindings.has(InputActions.JUMP):
		assert_eq(loaded.bindings[InputActions.JUMP], "key:%d" % KEY_Q)
	assert_true(_settings.copy().bindings == _settings.bindings, "la copia, igual")


func test_binding_a_key_used_by_another_action_swaps_them() -> void:
	var actions: Array[StringName] = DATA.remappable_actions
	var jump_key := KeyBindings.code_of(KeyBindings.current(InputActions.JUMP))
	_settings.bind(InputActions.DASH, KeyBindings.event_of(jump_key), actions)
	assert_eq(KeyBindings.code_of(KeyBindings.current(InputActions.DASH)), jump_key)
	assert_ne(KeyBindings.code_of(KeyBindings.current(InputActions.JUMP)), jump_key, "saltar se queda con la del dash")
	assert_false(KeyBindings.label(InputActions.JUMP).is_empty(), "y sigue teniendo tecla")
	var keys := InputMap.action_get_events(InputActions.DASH).filter(func(event: InputEvent) -> bool: return not KeyBindings.is_pad(event))
	assert_eq(keys.size(), 1, "una tecla por acción")
	assert_not_null(KeyBindings.current(InputActions.DASH, true), "y su botón del mando sigue")


func test_pad_buttons_are_bound_apart_from_the_keys() -> void:
	var actions: Array[StringName] = DATA.remappable_actions
	var dash_key := KeyBindings.code_of(KeyBindings.current(InputActions.DASH))
	var jump_button := KeyBindings.code_of(KeyBindings.current(InputActions.JUMP, true))
	_settings.bind(InputActions.DASH, KeyBindings.event_of(jump_button), actions)
	assert_eq(KeyBindings.code_of(KeyBindings.current(InputActions.DASH, true)), jump_button)
	assert_ne(KeyBindings.code_of(KeyBindings.current(InputActions.JUMP, true)), jump_button, "saltar se queda con el del dash")
	assert_eq(KeyBindings.code_of(KeyBindings.current(InputActions.DASH)), dash_key, "la tecla no cambia")
	assert_true(_settings.bindings.is_empty())
	var config := ConfigFile.new()
	_settings.write_to(config)
	var loaded := GameSettings.create(DATA)
	loaded.read_from(config)
	assert_eq(loaded.pad_bindings, _settings.pad_bindings, "se guardan")
	assert_eq(_settings.copy().pad_bindings, _settings.pad_bindings, "la copia, igual")
	_settings.reset_bindings()
	assert_true(_settings.pad_bindings.is_empty(), "y vuelven a los de serie")
	assert_eq(KeyBindings.code_of(KeyBindings.current(InputActions.JUMP, true)), jump_button)


func test_a_key_where_a_pad_button_goes_is_ignored() -> void:
	var config := ConfigFile.new()
	config.set_value(GameSettings.SECTION_PAD_BINDINGS, String(InputActions.JUMP), "key:%d" % KEY_Q)
	config.set_value(GameSettings.SECTION_BINDINGS, String(InputActions.JUMP), "pad:%d" % JOY_BUTTON_Y)
	var loaded := GameSettings.create(DATA)
	loaded.read_from(config)
	assert_true(loaded.pad_bindings.is_empty())
	assert_true(loaded.bindings.is_empty())


func test_the_stick_sensitivity_and_the_vibration_are_saved() -> void:
	assert_eq(_settings.stick_sensitivity, DATA.default_stick_sensitivity)
	assert_eq(_settings.vibration, DATA.default_vibration)
	_settings.stick_sensitivity = 1.6
	_settings.vibration = 0.4
	var config := ConfigFile.new()
	_settings.write_to(config)
	var loaded := GameSettings.create(DATA)
	loaded.read_from(config)
	assert_almost_eq(loaded.stick_sensitivity, 1.6, 0.001)
	assert_almost_eq(loaded.vibration, 0.4, 0.001)
	assert_almost_eq(_settings.copy().stick_sensitivity, 1.6, 0.001)
	assert_almost_eq(_settings.copy().vibration, 0.4, 0.001)


func test_reset_goes_back_to_the_project_keys() -> void:
	var q := KeyBindings.event_of("key:%d" % KEY_Q)
	_settings.bind(InputActions.INTERACT, q, DATA.remappable_actions)
	assert_eq(KeyBindings.label(InputActions.INTERACT), "Q")
	_settings.reset_bindings()
	assert_true(_settings.bindings.is_empty())
	assert_eq(KeyBindings.label(InputActions.INTERACT), "E")


func test_the_interact_prompt_place_is_saved() -> void:
	assert_eq(_settings.prompt_above, DATA.default_prompt_above, "de serie, encima de la cosa")
	_settings.prompt_above = false
	var config := ConfigFile.new()
	_settings.write_to(config)
	var loaded := GameSettings.create(DATA)
	loaded.read_from(config)
	assert_false(loaded.prompt_above)
	assert_false(_settings.copy().prompt_above, "la copia, también")


func test_the_retro_style_is_saved() -> void:
	assert_eq(_settings.retro_style, DATA.default_retro_style, "de serie, el de los datos")
	_settings.retro_style = &"off"
	var config := ConfigFile.new()
	_settings.write_to(config)
	var loaded := GameSettings.create(DATA)
	loaded.read_from(config)
	assert_eq(loaded.retro_style, &"off")
	assert_eq(_settings.copy().retro_style, &"off", "la copia, también")

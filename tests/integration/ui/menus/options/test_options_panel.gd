extends GutTest
## Panel de opciones: un deslizador por bus que cambia el volumen al momento; las opciones de
## pantalla esperan a «Aplicar», que las aplica y las guarda, y «Volver» descarta las que no se
## aplicaron; la pantalla completa desactiva la resolución; al cerrar (Volver o Esc) se guarda. Cada
## acción que se puede cambiar tiene su tecla y su botón del mando: cada uno espera lo suyo, lo asigna
## (o lo deja con Esc, o Menú en el mando) y no coge lo de la pausa. El estilo retro se aplica al
## momento. Va en pestañas (Audio, Pantalla, Controles, Interfaz): cambiar de pestaña sube el scroll y
## deja de esperar una tecla, y al volver a abrir sigue en la última.
## Trabaja sobre Save.settings, que aquí es una copia de prueba.

const PanelScene := preload("res://ui/menus/options/options_panel.tscn")
const DATA := preload("res://data/settings/settings.tres")
const PATH := "user://test_options_settings.cfg"

var _panel: OptionsPanel
var _real_settings: GameSettings
var _real_path: String


func before_each() -> void:
	_real_settings = Save.settings
	_real_path = Save.settings_path
	Save.settings = GameSettings.create(DATA)
	Save.settings_path = PATH
	_panel = PanelScene.instantiate() as OptionsPanel
	add_child_autofree(_panel)
	_panel.open()


func after_each() -> void:
	Save.settings = _real_settings
	Save.settings_path = _real_path
	Save.settings.apply_audio()
	Save.settings.apply_bindings()
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_has_a_slider_per_bus_showing_its_volume() -> void:
	for bus: StringName in DATA.volume_buses:
		var slider := _panel.get_volume_slider(bus)
		assert_not_null(slider, "falta el volumen de %s" % bus)
		if slider:
			assert_eq(slider.value, DATA.default_volume)


func test_moving_a_slider_changes_the_volume_now() -> void:
	_panel.get_volume_slider(&"Effects").value = 0.3
	assert_almost_eq(Save.settings.volumes[&"Effects"], 0.3, 0.001)
	assert_almost_eq(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(&"Effects")), 0.3, 0.001)


func test_display_options_wait_for_apply() -> void:
	var apply := _panel.get_node(^"%Apply") as Button
	assert_true(apply.disabled, "sin cambios, no hay nada que aplicar")
	var resolution := _panel.get_node(^"%Resolution") as OptionButton
	var last := _panel.get_resolutions().size() - 1
	resolution.select(last)
	resolution.item_selected.emit(last)
	(_panel.get_node(^"%VSync") as CheckButton).button_pressed = not DATA.default_vsync
	assert_eq(Save.settings.resolution, Vector2i.ZERO, "aún sin aplicar")
	assert_eq(Save.settings.vsync, DATA.default_vsync)
	assert_false(apply.disabled)
	apply.pressed.emit()
	assert_eq(Save.settings.resolution, _panel.get_resolutions()[last])
	assert_eq(Save.settings.vsync, not DATA.default_vsync)
	assert_true(apply.disabled, "ya aplicado")
	assert_true(FileAccess.file_exists(PATH), "y guardado")


func test_offers_the_fps_limits_and_applies_the_chosen_one() -> void:
	var limits := _panel.get_node(^"%FpsLimit") as OptionButton
	assert_eq(limits.item_count, DATA.fps_limits.size())
	assert_eq(limits.selected, DATA.fps_limits.find(DATA.default_fps_limit), "el de serie, marcado")
	var unlimited := DATA.fps_limits.find(0)
	assert_eq(limits.get_item_text(unlimited), tr(&"OPTIONS_FPS_UNLIMITED"))
	limits.select(unlimited)
	limits.item_selected.emit(unlimited)
	assert_eq(Save.settings.fps_limit, DATA.default_fps_limit, "aún sin aplicar")
	(_panel.get_node(^"%Apply") as Button).pressed.emit()
	assert_eq(Save.settings.fps_limit, 0)


func test_back_drops_what_was_not_applied() -> void:
	(_panel.get_node(^"%Fullscreen") as CheckButton).button_pressed = true
	(_panel.get_node(^"%Back") as Button).pressed.emit()
	assert_false(Save.settings.fullscreen)
	_panel.open()
	assert_false((_panel.get_node(^"%Fullscreen") as CheckButton).button_pressed, "al volver a abrir")


func test_fullscreen_disables_the_resolution() -> void:
	var fullscreen := _panel.get_node(^"%Fullscreen") as CheckButton
	var resolution := _panel.get_node(^"%Resolution") as OptionButton
	fullscreen.button_pressed = true
	assert_true(resolution.disabled)
	var screen := DisplayServer.screen_get_size(get_window().current_screen)
	assert_eq(_panel.shown_resolution(), screen, "en pantalla completa, la de la pantalla")
	assert_eq(resolution.get_item_text(resolution.selected), tr(&"OPTIONS_RESOLUTION_VALUE") % [screen.x, screen.y])
	fullscreen.button_pressed = false
	assert_false(resolution.disabled)


func test_no_window_note_outside_the_editor() -> void:
	assert_false((_panel.get_node(^"%WindowNote") as Label).visible)
	assert_false((_panel.get_node(^"%Fullscreen") as CheckButton).disabled)


func test_offers_the_data_resolutions_and_the_current_window() -> void:
	var offered := _panel.get_resolutions()
	assert_has(offered, get_window().size, "el tamaño de ahora")
	for option: Vector2i in DATA.resolutions:
		assert_has(offered, option)


func test_back_saves_and_closes() -> void:
	watch_signals(_panel)
	_panel.get_volume_slider(&"Master").value = 0.4
	(_panel.get_node(^"%Back") as Button).pressed.emit()
	assert_false(_panel.visible)
	assert_signal_emitted(_panel, "closed")
	var config := ConfigFile.new()
	assert_eq(config.load(PATH), OK, "guardado en su archivo")
	var saved: float = config.get_value(GameSettings.SECTION_AUDIO, "Master")
	assert_almost_eq(saved, 0.4, 0.001)


func test_escape_closes() -> void:
	var event := InputEventAction.new()
	event.action = InputActions.PAUSE
	event.pressed = true
	_panel._unhandled_input(event)
	assert_false(_panel.visible)


func test_the_shake_slider_changes_the_setting_at_once() -> void:
	var slider := _panel.get_node(^"%ScreenShake") as HSlider
	assert_eq(slider.value, Save.settings.screen_shake, "muestra el actual")
	slider.value = 0.25
	assert_almost_eq(Save.settings.screen_shake, 0.25, 0.0001)
	assert_eq((_panel.get_node(^"%ScreenShakeValue") as Label).text, tr(&"OPTIONS_VOLUME_VALUE") % 25)


func test_each_remappable_action_shows_its_key() -> void:
	for action: StringName in DATA.remappable_actions:
		var button := _panel.get_key_button(action)
		assert_not_null(button, "falta el botón de %s" % action)
		if button:
			assert_eq(button.text, KeyBindings.label_of(KeyBindings.current(action)))
		var pad := _panel.get_key_list().get_pad_button(action)
		assert_not_null(pad, "falta el botón del mando de %s" % action)
	assert_true(_panel.get_key_list().get_pad_button(InputActions.MOVE_FORWARD).disabled, "moverse va con el stick: no se cambia")
	assert_false(_panel.get_key_list().get_pad_button(InputActions.JUMP).disabled)
	assert_null(_panel.get_key_button(InputActions.PAUSE), "la pausa no se cambia")
	assert_true((_panel.get_node(^"%ResetKeys") as Button).disabled, "nada que restablecer")


func test_pressing_a_key_button_waits_and_takes_the_next_key() -> void:
	watch_signals(EventBus)
	var button := _panel.get_key_button(InputActions.INTERACT)
	button.pressed.emit()
	assert_eq(_panel.get_rebinding(), InputActions.INTERACT)
	assert_eq(button.text, tr(&"OPTIONS_PRESS_KEY"))
	_panel.get_key_list()._input(_key(KEY_F))
	assert_eq(_panel.get_rebinding(), &"", "ya no espera")
	assert_eq(KeyBindings.label(InputActions.INTERACT), "F")
	assert_eq(button.text, "F")
	assert_eq(Save.settings.bindings[InputActions.INTERACT], "key:%d" % KEY_F)
	assert_signal_emitted(EventBus, "key_bindings_changed")
	assert_false((_panel.get_node(^"%ResetKeys") as Button).disabled)


func test_escape_stops_waiting_without_closing() -> void:
	_panel.get_key_button(InputActions.JUMP).pressed.emit()
	_panel.get_key_list()._input(_key(KEY_ESCAPE))
	assert_eq(_panel.get_rebinding(), &"")
	assert_true(_panel.visible, "sigue abierto")
	assert_eq(KeyBindings.label(InputActions.JUMP), tr(&"KEY_SPACE"), "sin cambios")


func test_keys_of_fixed_actions_cannot_be_taken() -> void:
	_panel.get_key_button(InputActions.JUMP).pressed.emit()
	var debug_key := KeyBindings.current(InputActions.TOGGLE_DEBUG) as InputEventKey
	_panel.get_key_list()._input(_key(debug_key.physical_keycode))
	assert_eq(_panel.get_rebinding(), InputActions.JUMP, "sigue esperando otra")
	assert_eq(KeyBindings.label(InputActions.JUMP), tr(&"KEY_SPACE"))


func test_a_pad_button_waits_and_takes_the_next_pad_button() -> void:
	var list := _panel.get_key_list()
	var button := list.get_pad_button(InputActions.DASH)
	button.pressed.emit()
	assert_true(list.is_rebinding_pad())
	assert_eq(button.text, tr(&"OPTIONS_PRESS_BUTTON"))
	list._input(_key(KEY_F))
	assert_eq(_panel.get_rebinding(), InputActions.DASH, "una tecla no vale: sigue esperando")
	list._input(_pad(JOY_BUTTON_LEFT_SHOULDER))
	assert_eq(_panel.get_rebinding(), &"", "ya no espera")
	assert_eq(KeyBindings.code_of(KeyBindings.current(InputActions.DASH, true)), "pad:%d" % JOY_BUTTON_LEFT_SHOULDER)
	assert_eq(button.text, KeyBindings.label_of(_pad(JOY_BUTTON_LEFT_SHOULDER)))
	assert_eq(_panel.get_key_button(InputActions.DASH).text, KeyBindings.label_of(KeyBindings.current(InputActions.DASH)), "la tecla, igual")
	assert_false((_panel.get_node(^"%ResetKeys") as Button).disabled)


func test_the_pause_button_of_the_pad_stops_waiting() -> void:
	var list := _panel.get_key_list()
	list.get_pad_button(InputActions.JUMP).pressed.emit()
	list._input(_pad(JOY_BUTTON_START))
	assert_eq(_panel.get_rebinding(), &"", "Menú es de la pausa: deja de esperar")
	assert_eq(KeyBindings.code_of(KeyBindings.current(InputActions.JUMP, true)), "pad:%d" % JOY_BUTTON_A, "sin cambios")


func test_reset_keys_restores_the_defaults() -> void:
	_panel.rebind(InputActions.INTERACT, _key(KEY_F))
	(_panel.get_node(^"%ResetKeys") as Button).pressed.emit()
	assert_eq(KeyBindings.label(InputActions.INTERACT), "E")
	assert_eq(_panel.get_key_button(InputActions.INTERACT).text, "E")


func _pad(index: JoyButton) -> InputEventJoypadButton:
	var button := InputEventJoypadButton.new()
	button.button_index = index
	button.pressed = true
	return button


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	return key


func test_the_interface_editor_changes_the_profile_at_once() -> void:
	watch_signals(EventBus)
	var slider := _panel.get_ui_scale_slider(&"hud_clock")
	assert_not_null(slider, "una fila por parte")
	slider.value = 1.25
	assert_almost_eq(Save.settings.ui.get_scale(&"hud_clock", 1.0), 1.25, 0.001)
	assert_signal_emitted(EventBus, "interface_changed")
	(_panel.get_node(^"%UiNewProfile") as Button).pressed.emit()
	assert_ne(Save.settings.ui.current, UiProfiles.DEFAULT, "un perfil nuevo")
	(_panel.get_node(^"%UiResetProfile") as Button).pressed.emit()
	assert_almost_eq(slider.value, 1.0, 0.001, "de serie")
	(_panel.get_node(^"%UiDeleteProfile") as Button).pressed.emit()
	assert_eq(Save.settings.ui.current, UiProfiles.DEFAULT)


func test_has_a_tab_per_group_and_starts_on_audio() -> void:
	var tabs := _panel.get_tabs()
	var titles: Array[String] = []
	for tab: Button in tabs.get_tabs():
		titles.append(tab.text)
	assert_eq(titles, ["OPTIONS_GROUP_AUDIO", "OPTIONS_GROUP_DISPLAY", "OPTIONS_GROUP_CONTROLS", "OPTIONS_GROUP_INTERFACE"])
	assert_true(tabs.get_current().is_ancestor_of(_panel.get_volume_slider(DATA.volume_buses[0])), "el volumen, en la primera")
	assert_false(_panel.get_key_button(InputActions.JUMP).is_visible_in_tree(), "las teclas, en otra")


func test_changing_tab_stops_waiting_for_a_key() -> void:
	var tabs := _panel.get_tabs()
	var controls := tabs.get_pages()[2]
	tabs.show_page(controls)
	var button := _panel.get_key_button(InputActions.JUMP)
	assert_true(button.is_visible_in_tree(), "las teclas, en Controles")
	button.pressed.emit()
	tabs.get_tabs()[1].pressed.emit()
	assert_eq(_panel.get_rebinding(), &"", "ya no espera")
	assert_eq(tabs.get_current(), tabs.get_pages()[1])
	assert_eq((_panel.get_node(^"%Scroll") as ScrollContainer).scroll_vertical, 0)


func test_reopening_keeps_the_last_tab() -> void:
	var tabs := _panel.get_tabs()
	var interface := tabs.get_pages()[3]
	tabs.show_page(interface)
	_panel.close()
	_panel.open()
	assert_eq(tabs.get_current(), interface)


func test_the_retro_style_changes_at_once() -> void:
	var list := _panel.get_node(^"%RetroStyle") as OptionButton
	var retro: RetroData = _panel.retro
	assert_eq(list.item_count, retro.styles.size(), "un estilo por fila")
	assert_eq(list.selected, retro.index_of(Save.settings.retro_style), "marca el de ahora")
	watch_signals(EventBus)
	list.select(0)
	list.item_selected.emit(0)
	assert_eq(Save.settings.retro_style, retro.styles[0].id)
	assert_signal_emitted(EventBus, "retro_style_changed")

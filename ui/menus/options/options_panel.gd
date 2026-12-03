class_name OptionsPanel
extends PanelContainer
## Las opciones, en pestañas ([PageTabs]: una por página de la escena; al abrir, la última vista):
## Audio (volumen), Pantalla (pantalla completa, tamaño de ventana, VSync, límite de FPS, estilo retro
## y temblor), Controles (sensibilidad del ratón y del mando, invertir el eje vertical y las teclas)
## e Interfaz.
## Todo se aplica al momento salvo lo de pantalla, que espera a «Aplicar». «Volver» o Esc guardan y
## cierran, descartando lo de pantalla sin aplicar.
##
## Cada acción que se puede cambiar ([member SettingsData.remappable_actions]) tiene un botón con su
## tecla: al pulsarlo espera la siguiente tecla o botón del ratón (Esc o un clic fuera lo dejan). Si
## otra acción la tenía, se cambian; las teclas de las demás (pausa, depuración) no se pueden coger.
##
## En la interfaz, el editor: perfiles (uno nuevo copia el de ahora; el de serie no se borra) y, por
## pantalla (menú, partida y pausa), cada parte de [member ui_elements] con si se ve, su tamaño y su
## opacidad. Se aplica al momento ([signal EventBus.interface_changed]).
##
## Dentro del editor la ventana no se puede cambiar: lo dice y desactiva esas opciones.

## Se cerró (ya guardado).
signal closed

## Qué buses tienen volumen, qué tamaños de ventana se ofrecen y qué teclas se pueden cambiar.
@export var data: SettingsData
## Ancho mínimo de los botones de las teclas (para que no bailen al cambiar el texto).
@export_range(40.0, 400.0, 1.0, "suffix:px") var key_button_width: float = 170.0
## Las partes de la interfaz que se pueden ajustar.
@export var ui_elements: UiElementCatalog
## Ancho de los deslizadores del editor de interfaz.
@export_range(40.0, 400.0, 1.0, "suffix:px") var ui_slider_width: float = 120.0
## Cuánto cambian el tamaño y la opacidad con cada paso del deslizador.
@export_range(0.01, 0.25, 0.01) var ui_step: float = 0.05
## Cómo se llama cada pantalla en el editor (claves de traducción, en el orden de
## [enum UiElementData.Screen]).
@export var ui_screen_keys: Array[StringName] = [&"OPTIONS_UI_SCREEN_MENU", &"OPTIONS_UI_SCREEN_GAME", &"OPTIONS_UI_SCREEN_PAUSE"]
## Los estilos retro que se pueden elegir.
@export var retro: RetroData

var _sliders: Dictionary[StringName, HSlider] = {}
var _value_labels: Dictionary[StringName, Label] = {}
var _resolutions: Array[Vector2i] = []
## Opciones de pantalla elegidas y aún sin aplicar.
var _pending: GameSettings
var _key_buttons: Dictionary[StringName, Button] = {}
## Acciones cuya tecla no se cambia ni se puede coger para otra.
var _fixed_actions: Array[StringName] = []
## Acción que espera su tecla nueva (vacía: ninguna).
var _rebinding: StringName = &""
## De cada parte de la interfaz, sus controles: si se ve, tamaño y opacidad.
var _ui_shown: Dictionary[StringName, CheckButton] = {}
var _ui_scale: Dictionary[StringName, HSlider] = {}
var _ui_opacity: Dictionary[StringName, HSlider] = {}

@onready var _tabs: PageTabs = %Tabs
@onready var _scroll: ScrollContainer = %Scroll
@onready var _volumes: VBoxContainer = %Volumes
@onready var _fullscreen: CheckButton = %Fullscreen
@onready var _resolution: OptionButton = %Resolution
@onready var _vsync: CheckButton = %VSync
@onready var _fps_limit: OptionButton = %FpsLimit
@onready var _retro_style: OptionButton = %RetroStyle
@onready var _shake: HSlider = %ScreenShake
@onready var _shake_value: Label = %ScreenShakeValue
@onready var _sensitivity: HSlider = %MouseSensitivity
@onready var _sensitivity_value: Label = %MouseSensitivityValue
@onready var _stick_sensitivity: HSlider = %StickSensitivity
@onready var _stick_sensitivity_value: Label = %StickSensitivityValue
@onready var _invert_y: CheckButton = %InvertY
@onready var _keys: GridContainer = %Keys
@onready var _prompt_above: CheckButton = %PromptAbove
@onready var _ui_profile: OptionButton = %UiProfile
@onready var _ui_new: Button = %UiNewProfile
@onready var _ui_delete: Button = %UiDeleteProfile
@onready var _ui_reset: Button = %UiResetProfile
@onready var _ui_editor: VBoxContainer = %UiEditor
@onready var _reset_keys: Button = %ResetKeys
@onready var _window_note: Label = %WindowNote
@onready var _apply: Button = %Apply
@onready var _back: Button = %Back


func _ready() -> void:
	_tabs.page_changed.connect(_on_page_changed)
	for bus: StringName in data.volume_buses:
		_add_volume_row(bus)
	_fullscreen.toggled.connect(_on_fullscreen_toggled)
	_resolution.item_selected.connect(_on_resolution_selected)
	_vsync.toggled.connect(_on_vsync_toggled)
	for limit: int in data.fps_limits:
		_fps_limit.add_item(str(limit) if limit > 0 else tr(&"OPTIONS_FPS_UNLIMITED"))
	_fps_limit.item_selected.connect(_on_fps_limit_selected)
	for style: RetroStyleData in retro.styles:
		_retro_style.add_item(tr(style.name_key))
	_retro_style.item_selected.connect(_on_retro_style_selected)
	_shake.value_changed.connect(_on_shake_changed)
	_sensitivity.min_value = GameSettings.MIN_SENSITIVITY
	_sensitivity.max_value = GameSettings.MAX_SENSITIVITY
	_sensitivity.value_changed.connect(_on_sensitivity_changed)
	_stick_sensitivity.min_value = GameSettings.MIN_SENSITIVITY
	_stick_sensitivity.max_value = GameSettings.MAX_SENSITIVITY
	_stick_sensitivity.value_changed.connect(_on_stick_sensitivity_changed)
	_invert_y.toggled.connect(_on_invert_y_toggled)
	for action: StringName in data.remappable_actions:
		_add_key_row(action)
	_fixed_actions.assign(InputActions.ALL.filter(
		func(action: StringName) -> bool: return not data.remappable_actions.has(action)))
	_reset_keys.pressed.connect(reset_keys)
	_prompt_above.toggled.connect(_on_prompt_above_toggled)
	_build_ui_editor()
	_ui_profile.item_selected.connect(_on_ui_profile_selected)
	_ui_new.pressed.connect(_on_ui_new_pressed)
	_ui_delete.pressed.connect(_on_ui_delete_pressed)
	_ui_reset.pressed.connect(_on_ui_reset_pressed)
	_apply.pressed.connect(apply)
	_back.pressed.connect(close)
	visible = false


## Mientras espera una tecla, se queda con las teclas y los botones del ratón (antes que los menús).
func _input(event: InputEvent) -> void:
	if _rebinding.is_empty() or not visible:
		return
	if event.is_action_pressed(InputActions.PAUSE):
		stop_rebinding()
	elif KeyBindings.is_bindable(event):
		if not KeyBindings.is_used_by(event, _fixed_actions):
			rebind(_rebinding, event)
	elif not event is InputEventKey:
		# El ratón sigue funcionando: un clic fuera deja de esperar y la rueda mueve la lista.
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			stop_rebinding()
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(InputActions.PAUSE):
		close()
		get_viewport().set_input_as_handled()


## Muestra las opciones actuales y deja el foco en «Volver».
func open() -> void:
	_pending = Save.settings.copy()
	_show_settings()
	UiMotion.reveal(self)
	_back.grab_focus()


## Aplica y guarda las opciones de pantalla pendientes.
func apply() -> void:
	Save.settings.take_display(_pending)
	Save.settings.apply_display(get_window())
	Save.save_settings()
	_refresh_apply()


## Guarda el volumen, descarta lo de pantalla sin aplicar y se cierra.
func close() -> void:
	if not visible:
		return
	stop_rebinding()
	visible = false
	Save.save_settings()
	closed.emit()


## Deslizador de volumen de [param bus] (o [code]null[/code]).
func get_volume_slider(bus: StringName) -> HSlider:
	return _sliders[bus] if _sliders.has(bus) else null


## Botón de la tecla de [param action] (o [code]null[/code]).
func get_key_button(action: StringName) -> Button:
	return _key_buttons.get(action)


## Acción que espera su tecla nueva (vacía: ninguna).
func get_rebinding() -> StringName:
	return _rebinding


## Da a [param action] la tecla [param event] (si otra acción la tenía, se cambian) y avisa a quien
## enseña teclas. Se guarda al cerrar.
func rebind(action: StringName, event: InputEvent) -> void:
	Save.settings.bind(action, event, data.remappable_actions)
	_rebinding = &""
	_show_keys()
	EventBus.key_bindings_changed.emit()


## Vuelve a las teclas de serie.
func reset_keys() -> void:
	Save.settings.reset_bindings()
	_rebinding = &""
	_show_keys()
	EventBus.key_bindings_changed.emit()


## Deja de esperar una tecla.
func stop_rebinding() -> void:
	if _rebinding.is_empty():
		return
	_rebinding = &""
	_show_keys()


## Las pestañas.
func get_tabs() -> PageTabs:
	return _tabs


## Tamaños de ventana que ofrece, en el orden de la lista.
func get_resolutions() -> Array[Vector2i]:
	return _resolutions.duplicate()


func _add_volume_row(bus: StringName) -> void:
	var row := HBoxContainer.new()
	row.theme_type_variation = &"OptionsRow"
	var name_label := Label.new()
	name_label.text = "OPTIONS_VOLUME_%s" % String(bus).to_upper()
	name_label.theme_type_variation = &"StatNameLabel"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = data.volume_step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var value_label := Label.new()
	value_label.theme_type_variation = &"OptionsValueLabel"
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	slider.value_changed.connect(_on_volume_changed.bind(bus))
	_sliders[bus] = slider
	_value_labels[bus] = value_label
	_volumes.add_child(row)


func _add_key_row(action: StringName) -> void:
	var name_label := Label.new()
	name_label.text = "ACTION_%s" % String(action).to_upper()
	name_label.theme_type_variation = &"StatNameLabel"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_keys.add_child(name_label)
	var button := Button.new()
	button.theme_type_variation = &"SmallButton"
	button.custom_minimum_size.x = key_button_width
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.pressed.connect(_start_rebinding.bind(action))
	_keys.add_child(button)
	_key_buttons[action] = button


func _start_rebinding(action: StringName) -> void:
	_rebinding = action
	_show_keys()


## Cada botón con su tecla (el que espera, «Pulsa una tecla…»); sin teclas cambiadas, no hay nada que
## restablecer.
func _show_keys() -> void:
	for action: StringName in _key_buttons:
		var waiting := action == _rebinding
		_key_buttons[action].text = tr(&"OPTIONS_PRESS_KEY") if waiting else KeyBindings.label(action)
	_reset_keys.disabled = Save.settings.bindings.is_empty()


func _show_settings() -> void:
	for bus: StringName in _sliders:
		var volumes := Save.settings.volumes
		_sliders[bus].set_value_no_signal(volumes[bus] if volumes.has(bus) else 0.0)
		_show_volume(bus)
	var can_change := GameSettings.can_change_window()
	_window_note.visible = not can_change
	_fullscreen.disabled = not can_change
	_shake.set_value_no_signal(Save.settings.screen_shake)
	_show_shake()
	_sensitivity.set_value_no_signal(Save.settings.mouse_sensitivity)
	_show_sensitivity()
	_stick_sensitivity.set_value_no_signal(Save.settings.stick_sensitivity)
	_show_stick_sensitivity()
	_invert_y.set_pressed_no_signal(Save.settings.invert_y)
	_show_keys()
	_prompt_above.set_pressed_no_signal(Save.settings.prompt_above)
	_show_ui()
	_fullscreen.set_pressed_no_signal(_pending.fullscreen)
	_vsync.set_pressed_no_signal(_pending.vsync)
	_fps_limit.select(data.fps_limits.find(_pending.fps_limit))
	_retro_style.select(retro.index_of(Save.settings.retro_style))
	_fill_resolutions()
	_refresh_apply()


## Lista los tamaños que caben en la pantalla (sin la barra de tareas) y el que hay ahora, si no está
## entre ellos.
func _fill_resolutions() -> void:
	var usable := DisplayServer.screen_get_usable_rect().size
	var current := shown_resolution()
	_resolutions.clear()
	for option: Vector2i in data.resolutions:
		# Sin pantalla (headless), el área es cero: se ofrecen todos.
		if usable == Vector2i.ZERO or (option.x <= usable.x and option.y <= usable.y):
			_resolutions.append(option)
	if not _resolutions.has(current):
		_resolutions.push_front(current)
	_resolution.clear()
	for option: Vector2i in _resolutions:
		_resolution.add_item(tr(&"OPTIONS_RESOLUTION_VALUE") % [option.x, option.y])
	_resolution.select(_resolutions.find(current))
	_refresh_resolution()


## El tamaño que enseña la lista: en pantalla completa, el de la pantalla (el de verdad, aunque haya
## un tamaño de ventana guardado); en ventana, el elegido o, si no hay, el de la ventana ahora.
func shown_resolution() -> Vector2i:
	if _pending.fullscreen:
		return DisplayServer.screen_get_size(get_window().current_screen)
	if _pending.resolution != Vector2i.ZERO:
		return _pending.resolution
	return get_window().size


## Sin tamaño de ventana en pantalla completa ni dentro del editor.
func _refresh_resolution() -> void:
	_resolution.disabled = _pending.fullscreen or not GameSettings.can_change_window()


func _refresh_apply() -> void:
	_apply.disabled = not _pending.display_differs(Save.settings)


func _show_volume(bus: StringName) -> void:
	_value_labels[bus].text = tr(&"OPTIONS_VOLUME_VALUE") % roundi(_sliders[bus].value * 100.0)


func _on_volume_changed(value: float, bus: StringName) -> void:
	Save.settings.volumes[bus] = value
	_show_volume(bus)
	Save.settings.apply_audio()


func _on_fullscreen_toggled(on: bool) -> void:
	_pending.fullscreen = on
	# Cambia el tamaño que se enseña (el de la pantalla o el de la ventana).
	_fill_resolutions()
	_refresh_apply()


func _on_resolution_selected(index: int) -> void:
	_pending.resolution = _resolutions[index]
	_refresh_apply()


func _show_shake() -> void:
	_shake_value.text = tr(&"OPTIONS_VOLUME_VALUE") % roundi(_shake.value * 100.0)


func _on_shake_changed(value: float) -> void:
	Save.settings.screen_shake = value
	_show_shake()


func _show_sensitivity() -> void:
	_sensitivity_value.text = tr(&"OPTIONS_VOLUME_VALUE") % roundi(_sensitivity.value * 100.0)


func _on_sensitivity_changed(value: float) -> void:
	Save.settings.mouse_sensitivity = value
	_show_sensitivity()


func _show_stick_sensitivity() -> void:
	_stick_sensitivity_value.text = tr(&"OPTIONS_VOLUME_VALUE") % roundi(_stick_sensitivity.value * 100.0)


func _on_stick_sensitivity_changed(value: float) -> void:
	Save.settings.stick_sensitivity = value
	_show_stick_sensitivity()


func _on_invert_y_toggled(on: bool) -> void:
	Save.settings.invert_y = on


## Deslizador de tamaño de la parte [param id] de la interfaz (o [code]null[/code]).
func get_ui_scale_slider(id: StringName) -> HSlider:
	return _ui_scale.get(id)


## Una tabla por pantalla con sus partes: nombre, si se ve, tamaño y opacidad.
func _build_ui_editor() -> void:
	if ui_elements == null:
		return
	for screen: int in UiElementData.Screen.values():
		var elements := ui_elements.on_screen(screen as UiElementData.Screen)
		if elements.is_empty():
			continue
		_ui_editor.add_child(RowParts.label(String(ui_screen_keys[screen]), &"StatNameLabel"))
		var grid := GridContainer.new()
		grid.columns = 4
		grid.theme_type_variation = &"OptionsGrid"
		_ui_editor.add_child(grid)
		for header: String in ["", "OPTIONS_UI_SHOWN", "OPTIONS_UI_SIZE", "OPTIONS_UI_OPACITY"]:
			grid.add_child(RowParts.label(header, &"StatBaseLabel"))
		for element: UiElementData in elements:
			_add_ui_row(grid, element)


func _add_ui_row(grid: GridContainer, element: UiElementData) -> void:
	var name_label := RowParts.label(String(element.name_key), &"StatBaseLabel")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(name_label)
	var shown := CheckButton.new()
	shown.disabled = not element.can_hide
	shown.toggled.connect(_on_ui_changed.bind(element.id, UiProfiles.SHOWN))
	grid.add_child(shown)
	_ui_shown[element.id] = shown
	_ui_scale[element.id] = _ui_slider(grid, UiProfiles.MIN_SCALE, UiProfiles.MAX_SCALE, element.id, UiProfiles.SCALE)
	_ui_opacity[element.id] = _ui_slider(grid, UiProfiles.MIN_OPACITY, 1.0, element.id, UiProfiles.OPACITY)


func _ui_slider(grid: GridContainer, from: float, to: float, id: StringName, key: String) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = from
	slider.max_value = to
	slider.step = ui_step
	slider.custom_minimum_size.x = ui_slider_width
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(_on_ui_changed.bind(id, key))
	grid.add_child(slider)
	return slider


## Enseña el perfil que se usa y lo suyo de cada parte.
func _show_ui() -> void:
	var ui := Save.settings.ui
	_ui_profile.clear()
	var names := ui.names()
	for profile: String in names:
		_ui_profile.add_item(tr(&"OPTIONS_UI_PROFILE_DEFAULT") if profile == UiProfiles.DEFAULT else profile)
	_ui_profile.select(names.find(ui.current))
	_ui_delete.disabled = ui.current == UiProfiles.DEFAULT
	for id: StringName in _ui_scale:
		var element := ui_elements.find(id)
		_ui_shown[id].set_pressed_no_signal(ui.is_shown(id) or not element.can_hide)
		_ui_scale[id].set_value_no_signal(ui.get_scale(id, element.default_scale))
		_ui_opacity[id].set_value_no_signal(ui.get_opacity(id))


func _on_ui_changed(value: Variant, id: StringName, key: String) -> void:
	Save.settings.ui.set_value(id, key, value)
	EventBus.interface_changed.emit()


func _on_ui_profile_selected(index: int) -> void:
	Save.settings.ui.select(Save.settings.ui.names()[index])
	_ui_profile_changed()


func _on_ui_new_pressed() -> void:
	Save.settings.ui.add_profile(tr(&"OPTIONS_UI_PROFILE_NAME"))
	_ui_profile_changed()


func _on_ui_delete_pressed() -> void:
	Save.settings.ui.remove_current()
	_ui_profile_changed()


func _on_ui_reset_pressed() -> void:
	Save.settings.ui.reset_current()
	_ui_profile_changed()


func _ui_profile_changed() -> void:
	_show_ui()
	EventBus.interface_changed.emit()


func _on_prompt_above_toggled(on: bool) -> void:
	Save.settings.prompt_above = on
	EventBus.interface_changed.emit()


func _on_vsync_toggled(on: bool) -> void:
	_pending.vsync = on
	_refresh_apply()


func _on_fps_limit_selected(index: int) -> void:
	_pending.fps_limit = data.fps_limits[index]
	_refresh_apply()


## Otra pestaña: empieza arriba y deja de esperar una tecla.
func _on_page_changed(_page: Control) -> void:
	_scroll.scroll_vertical = 0
	stop_rebinding()


func _on_retro_style_selected(index: int) -> void:
	Save.settings.retro_style = retro.styles[index].id
	EventBus.retro_style_changed.emit()

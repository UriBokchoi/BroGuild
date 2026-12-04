class_name KeyBindingList
extends GridContainer
## Las teclas y los botones del mando de las acciones que se pueden cambiar, en Opciones → Controles:
## por cada una, su nombre, un botón con su tecla y otro con su botón del mando. Al pulsar uno, espera
## la siguiente tecla (o botón del ratón) o el siguiente botón o gatillo del mando; si otra acción lo
## tenía, se cambian. Lo de las acciones fijas (pausa, depuración) no se puede coger. Esc, un clic
## fuera o, en el mando, lo de una acción fija (Menú) dejan de esperar. Lo que va con un stick
## (moverse) no se cambia en el mando: se enseña, desactivado.

## Cambió una tecla o un botón (o volvieron los de serie).
signal bindings_changed

## Ancho de los botones de tecla y de mando.
@export_range(40.0, 400.0, 1.0, "suffix:px") var button_width: float = 170.0

var _actions: Array[StringName] = []
## Acciones cuya tecla o botón no se cambia ni se puede coger para otra.
var _fixed: Array[StringName] = []
var _key_buttons: Dictionary[StringName, Button] = {}
var _pad_buttons: Dictionary[StringName, Button] = {}
## Acción que espera su tecla o botón nuevo (vacía: ninguna) y si espera uno del mando.
var _rebinding: StringName = &""
var _rebinding_pad: bool = false


func _ready() -> void:
	# Otro mando (de PlayStation o no) cambia los nombres de los botones.
	EventBus.key_bindings_changed.connect(refresh)


## Pone una fila por cada una de [param actions] (las que se pueden cambiar, en orden).
func setup(actions: Array[StringName]) -> void:
	_actions = actions
	_fixed.assign(InputActions.ALL.filter(func(action: StringName) -> bool: return not actions.has(action)))
	columns = 3
	_add_header()
	for action: StringName in actions:
		_add_row(action)
	refresh()


## Mientras espera, se queda con lo que toca (antes que los menús): teclas y botones del ratón, o
## botones, gatillos y sticks del mando.
func _input(event: InputEvent) -> void:
	# Solo se espera con la lista a la vista: cerrar las opciones o cambiar de pestaña deja de esperar.
	if _rebinding.is_empty():
		return
	if event.is_action_pressed(InputActions.PAUSE) and not KeyBindings.is_pad(event):
		stop_rebinding()
	elif _rebinding_pad and KeyBindings.is_pad(event):
		_take_pad(event)
	elif not _rebinding_pad and KeyBindings.is_bindable(event):
		if not KeyBindings.is_used_by(event, _fixed):
			rebind(_rebinding, event)
	elif KeyBindings.is_pad(event):
		# Esperando una tecla, tocar el mando deja de esperar.
		if event.is_pressed():
			stop_rebinding()
	elif not event is InputEventKey:
		# El ratón sigue funcionando: un clic fuera deja de esperar y la rueda mueve la lista.
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			stop_rebinding()
		return
	get_viewport().set_input_as_handled()


## Botón de la tecla de [param action] (o [code]null[/code]).
func get_key_button(action: StringName) -> Button:
	return _key_buttons.get(action)


## Botón del mando de [param action] (o [code]null[/code]).
func get_pad_button(action: StringName) -> Button:
	return _pad_buttons.get(action)


## Acción que espera su tecla o botón nuevo (vacía: ninguna).
func get_rebinding() -> StringName:
	return _rebinding


## ¿Espera un botón del mando (y no una tecla)?
func is_rebinding_pad() -> bool:
	return _rebinding_pad


## Empieza a esperar la tecla o, con [param pad], el botón del mando de [param action].
func start_rebinding(action: StringName, pad: bool) -> void:
	_rebinding = action
	_rebinding_pad = pad
	refresh()


## Da a [param action] [param event] (una tecla o un botón; si otra acción lo tenía, se cambian) y
## avisa a quien enseña teclas. Se guarda al cerrar las opciones.
func rebind(action: StringName, event: InputEvent) -> void:
	Save.settings.bind(action, event, _actions)
	_rebinding = &""
	refresh()
	EventBus.key_bindings_changed.emit()
	bindings_changed.emit()


## Vuelve a las teclas y los botones de serie.
func reset() -> void:
	Save.settings.reset_bindings()
	_rebinding = &""
	refresh()
	EventBus.key_bindings_changed.emit()
	bindings_changed.emit()


## Deja de esperar.
func stop_rebinding() -> void:
	if _rebinding.is_empty():
		return
	_rebinding = &""
	refresh()


## Cada botón con lo suyo (el que espera, «Pulsa una tecla…» o «Pulsa un botón…»).
func refresh() -> void:
	for action: StringName in _key_buttons:
		var waiting := action == _rebinding and not _rebinding_pad
		var key := KeyBindings.label_of(KeyBindings.current(action))
		_key_buttons[action].text = tr(&"OPTIONS_PRESS_KEY") if waiting else key
	for action: StringName in _pad_buttons:
		var current := KeyBindings.current(action, true)
		var pad := KeyBindings.label_of(current)
		_pad_buttons[action].disabled = KeyBindings.is_stick(current)
		if action == _rebinding and _rebinding_pad:
			pad = tr(&"OPTIONS_PRESS_BUTTON")
		elif pad.is_empty():
			pad = tr(&"OPTIONS_NO_BUTTON")
		_pad_buttons[action].text = pad


## Esperando un botón del mando: un botón o un gatillo lo cambia (lo de una acción fija, como Menú,
## deja de esperar); lo demás del mando (sticks, soltar) se ignora.
func _take_pad(event: InputEvent) -> void:
	if not KeyBindings.is_pad_bindable(event):
		return
	if KeyBindings.is_used_by(event, _fixed):
		stop_rebinding()
	else:
		rebind(_rebinding, event)


func _add_header() -> void:
	add_child(Control.new())
	for key: StringName in [&"OPTIONS_KEYBOARD", &"OPTIONS_PAD"]:
		var header := Label.new()
		header.text = key
		header.theme_type_variation = &"StatGroupLabel"
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(header)


func _add_row(action: StringName) -> void:
	var name_label := Label.new()
	name_label.text = "ACTION_%s" % String(action).to_upper()
	name_label.theme_type_variation = &"StatNameLabel"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(name_label)
	_key_buttons[action] = _add_button(action, false)
	_pad_buttons[action] = _add_button(action, true)


func _add_button(action: StringName, pad: bool) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"SmallButton"
	button.custom_minimum_size.x = button_width
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.pressed.connect(start_rebinding.bind(action, pad))
	add_child(button)
	return button

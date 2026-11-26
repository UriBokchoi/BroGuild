class_name KeyBindings
## Las teclas de las acciones del juego: cómo se guardan (un texto corto: [code]key:87[/code] es la W,
## [code]mouse:2[/code] el clic derecho), cómo se enseñan («W», «Espacio», «Clic derecho») y qué
## pulsaciones valen para asignar a una acción. Las teclas son físicas: no dependen del teclado.

const KEY_PREFIX := "key:"
const MOUSE_PREFIX := "mouse:"
## Prefijo de las claves de traducción de los nombres de teclas ([code]KEY_SPACE[/code]…); las que no
## tienen clave se enseñan con el nombre del motor («W», «F1»).
const KEY_NAME_PREFIX := "KEY_"
## Prefijo de los nombres de los botones del ratón ([code]KEY_MOUSE_2[/code]: clic derecho).
const MOUSE_NAME_PREFIX := "KEY_MOUSE_"
## Nombre de un botón del ratón sin clave propia («Ratón %d»).
const MOUSE_NAME_OTHER := &"KEY_MOUSE_OTHER"
## Botones del ratón que no se pueden asignar: el clic izquierdo (es el de los menús) y la rueda.
const UNBINDABLE_BUTTONS: Array[MouseButton] = [
	MOUSE_BUTTON_LEFT,
	MOUSE_BUTTON_WHEEL_UP,
	MOUSE_BUTTON_WHEEL_DOWN,
	MOUSE_BUTTON_WHEEL_LEFT,
	MOUSE_BUTTON_WHEEL_RIGHT,
]


## El texto con que se guarda [param event] (vacío si no es una tecla ni un botón del ratón).
static func code_of(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key:
		var keycode := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return KEY_PREFIX + str(keycode)
	var button := event as InputEventMouseButton
	if button:
		return MOUSE_PREFIX + str(button.button_index)
	return ""


## La pulsación que guarda [param code] ([method code_of]), o [code]null[/code] si no vale.
static func event_of(code: String) -> InputEvent:
	if code.begins_with(KEY_PREFIX):
		var keycode := code.trim_prefix(KEY_PREFIX)
		if keycode.is_valid_int() and keycode.to_int() > 0:
			var key := InputEventKey.new()
			key.physical_keycode = keycode.to_int() as Key
			return key
	elif code.begins_with(MOUSE_PREFIX):
		var index := code.trim_prefix(MOUSE_PREFIX)
		if index.is_valid_int() and index.to_int() > 0:
			var button := InputEventMouseButton.new()
			button.button_index = index.to_int() as MouseButton
			return button
	return null


## La primera tecla de [param action] ahora (o [code]null[/code]).
static func current(action: StringName) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	var events := InputMap.action_get_events(action)
	return events[0] if not events.is_empty() else null


## Nombre de la tecla de [param action] para enseñar («E», «Tab», «Clic derecho»), o vacío.
static func label(action: StringName) -> String:
	return label_of(current(action))


## Nombre de [param event] para enseñar, en el idioma del juego (vacío si no es tecla ni botón).
static func label_of(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key:
		var engine_name := key.as_text_physical_keycode() if key.physical_keycode != KEY_NONE else key.as_text_keycode()
		return _translated(KEY_NAME_PREFIX + engine_name.to_upper().replace(" ", "_"), engine_name)
	var button := event as InputEventMouseButton
	if button:
		var other := String(TranslationServer.translate(MOUSE_NAME_OTHER)) % button.button_index
		return _translated(MOUSE_NAME_PREFIX + str(button.button_index), other)
	return ""


## ¿Vale [param event] para asignarlo a una acción? Una tecla al pulsarla (sin repetición) o un botón
## del ratón que no sea de [constant UNBINDABLE_BUTTONS].
static func is_bindable(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key:
		return key.pressed and not key.echo and (key.physical_keycode != KEY_NONE or key.keycode != KEY_NONE)
	var button := event as InputEventMouseButton
	if button:
		return button.pressed and not UNBINDABLE_BUTTONS.has(button.button_index)
	return false


## ¿Es [param event] la tecla de alguna de [param actions]?
static func is_used_by(event: InputEvent, actions: Array[StringName]) -> bool:
	var code := code_of(event)
	return actions.any(func(action: StringName) -> bool: return code_of(current(action)) == code)


## La traducción de [param key], o [param fallback] si no la hay.
static func _translated(key: String, fallback: String) -> String:
	var text := String(TranslationServer.translate(key))
	return fallback if text == key else text

class_name KeyBindings
## Las teclas y botones del mando de las acciones del juego: cómo se guardan (un texto corto:
## [code]key:87[/code] es la W, [code]mouse:2[/code] el clic derecho, [code]pad:0[/code] el botón de
## abajo del mando, [code]axis:4:+[/code] el gatillo izquierdo), cómo se enseñan («W», «Clic derecho»,
## «A» o «Cruz») y qué pulsaciones valen para asignar. Teclado y mando son dos familias: cada acción
## tiene lo suyo en cada una, y se enseña la que se usa ahora (lo pone [InputDevice]).

const KEY_PREFIX := "key:"
const MOUSE_PREFIX := "mouse:"
const PAD_PREFIX := "pad:"
const AXIS_PREFIX := "axis:"
## Prefijo de las claves de traducción de los nombres de teclas ([code]KEY_SPACE[/code]…); las que no
## tienen clave se enseñan con el nombre del motor («W», «F1»).
const KEY_NAME_PREFIX := "KEY_"
## Prefijo de los nombres de los botones del ratón ([code]KEY_MOUSE_2[/code]: clic derecho).
const MOUSE_NAME_PREFIX := "KEY_MOUSE_"
## Nombre de un botón del ratón sin clave propia («Ratón %d»).
const MOUSE_NAME_OTHER := &"KEY_MOUSE_OTHER"
## Nombres de los botones y ejes del mando: los de Xbox ([code]PAD_BUTTON_0[/code]: «A»;
## [code]PAD_AXIS_4_POS[/code]: «LT») y, si los hay, los de PlayStation ([code]PAD_PS_BUTTON_0[/code]:
## «Cruz»); sin nombre, «Botón %d» y «Eje %d».
const PAD_NAME_PREFIX := "PAD_"
const PAD_PS_NAME_PREFIX := "PAD_PS_"
const PAD_BUTTON_OTHER := &"PAD_BUTTON_OTHER"
const PAD_AXIS_OTHER := &"PAD_AXIS_OTHER"
## Trozos del nombre de un mando de PlayStation ([method Input.get_joy_name], en minúsculas).
const PLAYSTATION_NAMES: Array[String] = ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]
## Botones del ratón que no se pueden asignar: el clic izquierdo (es el de los menús) y la rueda.
const UNBINDABLE_BUTTONS: Array[MouseButton] = [
	MOUSE_BUTTON_LEFT,
	MOUSE_BUTTON_WHEEL_UP,
	MOUSE_BUTTON_WHEEL_DOWN,
	MOUSE_BUTTON_WHEEL_LEFT,
	MOUSE_BUTTON_WHEEL_RIGHT,
]
## Ejes del mando que se pueden asignar (los gatillos; los sticks son para moverse y mirar) y cuánto
## hay que apretarlos para que cuente.
const BINDABLE_AXES: Array[JoyAxis] = [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
const AXIS_PRESS := 0.5

## Si se enseña el mando (lo último que se tocó fue un mando) y cuál; lo pone [InputDevice].
static var showing_pad: bool = false
static var pad_device: int = 0


## El texto con que se guarda [param event] (vacío si no es una tecla, un botón ni un eje).
static func code_of(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key:
		var keycode := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		return KEY_PREFIX + str(keycode)
	var button := event as InputEventMouseButton
	if button:
		return MOUSE_PREFIX + str(button.button_index)
	var pad_button := event as InputEventJoypadButton
	if pad_button:
		return PAD_PREFIX + str(pad_button.button_index)
	var motion := event as InputEventJoypadMotion
	if motion:
		return AXIS_PREFIX + str(motion.axis) + (":-" if motion.axis_value < 0.0 else ":+")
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
	elif code.begins_with(PAD_PREFIX):
		var pad_index := code.trim_prefix(PAD_PREFIX)
		if pad_index.is_valid_int() and pad_index.to_int() >= 0 and pad_index.to_int() < JOY_BUTTON_MAX:
			var pad_button := InputEventJoypadButton.new()
			pad_button.device = -1
			pad_button.button_index = pad_index.to_int() as JoyButton
			return pad_button
	elif code.begins_with(AXIS_PREFIX):
		return _axis_of(code.trim_prefix(AXIS_PREFIX))
	return null


## ¿Es de la familia del mando (un botón o un eje)?
static func is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


## Lo primero de [param action] ahora en el teclado y el ratón o, con [param pad], en el mando (o
## [code]null[/code]).
static func current(action: StringName, pad: bool = false) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	for event: InputEvent in InputMap.action_get_events(action):
		if is_pad(event) == pad:
			return event
	return null


## Nombre de lo que hace [param action] para enseñar ahora: con el mando, su botón («A», «Cruz»); si
## no, o si no tiene, su tecla («E», «Clic derecho»). Vacío si no tiene nada.
static func label(action: StringName) -> String:
	if showing_pad:
		var pad_event := current(action, true)
		if pad_event:
			return label_of(pad_event)
	return label_of(current(action))


## Nombre de [param event] para enseñar, en el idioma del juego (vacío si no es tecla, botón ni eje).
static func label_of(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key:
		var engine_name := key.as_text_physical_keycode() if key.physical_keycode != KEY_NONE else key.as_text_keycode()
		return _translated(KEY_NAME_PREFIX + engine_name.to_upper().replace(" ", "_"), engine_name)
	var button := event as InputEventMouseButton
	if button:
		var other := String(TranslationServer.translate(MOUSE_NAME_OTHER)) % button.button_index
		return _translated(MOUSE_NAME_PREFIX + str(button.button_index), other)
	var pad_button := event as InputEventJoypadButton
	if pad_button:
		var unnamed := String(TranslationServer.translate(PAD_BUTTON_OTHER)) % pad_button.button_index
		return _pad_name("BUTTON_%d" % pad_button.button_index, unnamed)
	var motion := event as InputEventJoypadMotion
	if motion:
		var unnamed_axis := String(TranslationServer.translate(PAD_AXIS_OTHER)) % motion.axis
		return _pad_name("AXIS_%d_%s" % [motion.axis, "NEG" if motion.axis_value < 0.0 else "POS"], unnamed_axis)
	return ""


## ¿Es el mando de ahora uno de PlayStation?
static func is_playstation() -> bool:
	return is_playstation_name(Input.get_joy_name(pad_device))


## ¿Es de PlayStation un mando que se llama [param joy_name]?
static func is_playstation_name(joy_name: String) -> bool:
	var lower := joy_name.to_lower()
	return PLAYSTATION_NAMES.any(func(part: String) -> bool: return lower.contains(part))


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


## ¿Vale [param event] para asignarlo a una acción en el mando? Un botón al pulsarlo o un gatillo
## apretado (los sticks, no).
static func is_pad_bindable(event: InputEvent) -> bool:
	var pad_button := event as InputEventJoypadButton
	if pad_button:
		return pad_button.pressed
	var motion := event as InputEventJoypadMotion
	return motion != null and BINDABLE_AXES.has(motion.axis) and motion.axis_value >= AXIS_PRESS


## ¿Es un stick del mando (un eje que no es un gatillo)? Lo que va con un stick no se cambia.
static func is_stick(event: InputEvent) -> bool:
	var motion := event as InputEventJoypadMotion
	return motion != null and not BINDABLE_AXES.has(motion.axis)


## ¿Es [param event] lo de alguna de [param actions] (en su misma familia: teclado o mando)?
static func is_used_by(event: InputEvent, actions: Array[StringName]) -> bool:
	var code := code_of(event)
	var pad := is_pad(event)
	return actions.any(func(action: StringName) -> bool: return code_of(current(action, pad)) == code)


## El eje que guarda [param code] («4:+»), o [code]null[/code].
static func _axis_of(code: String) -> InputEvent:
	var parts := code.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not ["+", "-"].has(parts[1]):
		return null
	var axis := parts[0].to_int()
	if axis < 0 or axis >= JOY_AXIS_MAX:
		return null
	var motion := InputEventJoypadMotion.new()
	motion.device = -1
	motion.axis = axis as JoyAxis
	motion.axis_value = -1.0 if parts[1] == "-" else 1.0
	return motion


## El nombre del botón o eje [param id] ([code]BUTTON_0[/code]): el de PlayStation si lo es y lo
## tiene; si no, el de Xbox; si no, [param fallback].
static func _pad_name(id: String, fallback: String) -> String:
	if is_playstation():
		var playstation := _translated(PAD_PS_NAME_PREFIX + id, "")
		if not playstation.is_empty():
			return playstation
	return _translated(PAD_NAME_PREFIX + id, fallback)


## La traducción de [param key], o [param fallback] si no la hay.
static func _translated(key: String, fallback: String) -> String:
	var text := String(TranslationServer.translate(key))
	return fallback if text == key else text

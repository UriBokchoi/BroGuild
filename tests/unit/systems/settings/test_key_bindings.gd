extends GutTest
## KeyBindings: guarda una tecla, un botón del ratón o del mando o un gatillo en un texto corto y lo
## recupera; enseña su nombre traducido (o el del motor, si no tiene traducción), del mando el de Xbox
## o el de PlayStation; solo deja asignar teclas al pulsarlas, botones del ratón que no sean el
## izquierdo ni la rueda y, del mando, botones y gatillos; y sabe si algo es de otra acción, en su
## misma familia (teclado o mando).


func after_each() -> void:
	InputMap.load_from_project_settings()
	KeyBindings.showing_pad = false


func test_a_key_round_trips_through_its_code() -> void:
	var code := KeyBindings.code_of(_key(KEY_W))
	assert_eq(code, "key:%d" % KEY_W)
	var event := KeyBindings.event_of(code) as InputEventKey
	assert_not_null(event)
	if event:
		assert_eq(event.physical_keycode, KEY_W)


func test_a_mouse_button_round_trips_through_its_code() -> void:
	var code := KeyBindings.code_of(_button(MOUSE_BUTTON_RIGHT))
	assert_eq(code, "mouse:%d" % MOUSE_BUTTON_RIGHT)
	var event := KeyBindings.event_of(code) as InputEventMouseButton
	assert_not_null(event)
	if event:
		assert_eq(event.button_index, MOUSE_BUTTON_RIGHT)


func test_a_bad_code_gives_nothing() -> void:
	for code: String in ["", "key:", "key:abc", "key:0", "mouse:-1", "pad:-1", "pad:x", "axis:4", "axis:99:+", "axis:4:*"]:
		assert_null(KeyBindings.event_of(code), "«%s» no vale" % code)


func test_names_are_translated_when_there_is_a_text() -> void:
	assert_eq(KeyBindings.label_of(_key(KEY_SPACE)), tr(&"KEY_SPACE"))
	assert_eq(KeyBindings.label_of(_key(KEY_W)), "W", "sin traducción, el nombre del motor")
	assert_eq(KeyBindings.label_of(_button(MOUSE_BUTTON_RIGHT)), tr(&"KEY_MOUSE_2"))
	var unnamed: int = MOUSE_BUTTON_XBUTTON2 + 3
	assert_eq(KeyBindings.label_of(_button(unnamed)), tr(&"KEY_MOUSE_OTHER") % unnamed, "sin nombre, su número")
	assert_eq(KeyBindings.label_of(null), "")


func test_the_label_of_an_action_is_its_first_key() -> void:
	assert_eq(KeyBindings.label(InputActions.INTERACT), "E")
	assert_eq(KeyBindings.label(InputActions.AIM), tr(&"KEY_MOUSE_2"))
	assert_eq(KeyBindings.label(&"no_such_action"), "")


func test_only_presses_of_keys_and_side_buttons_can_be_bound() -> void:
	assert_true(KeyBindings.is_bindable(_key(KEY_Q)))
	var released := _key(KEY_Q)
	released.pressed = false
	assert_false(KeyBindings.is_bindable(released), "al soltar, no")
	var echo := _key(KEY_Q)
	echo.echo = true
	assert_false(KeyBindings.is_bindable(echo), "la repetición, no")
	assert_true(KeyBindings.is_bindable(_button(MOUSE_BUTTON_XBUTTON1)))
	assert_false(KeyBindings.is_bindable(_button(MOUSE_BUTTON_LEFT)), "el clic de los menús, no")
	assert_false(KeyBindings.is_bindable(_button(MOUSE_BUTTON_WHEEL_UP)), "la rueda, no")
	assert_false(KeyBindings.is_bindable(InputEventMouseMotion.new()))


func test_knows_whether_a_key_belongs_to_some_action() -> void:
	var fixed: Array[StringName] = [InputActions.PAUSE]
	assert_true(KeyBindings.is_used_by(_key(KEY_ESCAPE), fixed))
	assert_false(KeyBindings.is_used_by(_key(KEY_Q), fixed))
	assert_true(KeyBindings.is_used_by(_pad(JOY_BUTTON_START), fixed), "también en el mando")
	assert_false(KeyBindings.is_used_by(_pad(JOY_BUTTON_A), fixed))


func test_pad_buttons_and_triggers_round_trip_through_their_code() -> void:
	var code := KeyBindings.code_of(_pad(JOY_BUTTON_RIGHT_SHOULDER))
	assert_eq(code, "pad:%d" % JOY_BUTTON_RIGHT_SHOULDER)
	var button := KeyBindings.event_of(code) as InputEventJoypadButton
	assert_not_null(button)
	if button:
		assert_eq(button.button_index, JOY_BUTTON_RIGHT_SHOULDER)
		assert_eq(button.device, -1, "vale para cualquier mando")
	var trigger_code := KeyBindings.code_of(_trigger(JOY_AXIS_TRIGGER_LEFT, 1.0))
	assert_eq(trigger_code, "axis:%d:+" % JOY_AXIS_TRIGGER_LEFT)
	var trigger := KeyBindings.event_of(trigger_code) as InputEventJoypadMotion
	assert_not_null(trigger)
	if trigger:
		assert_eq(trigger.axis, JOY_AXIS_TRIGGER_LEFT)
		assert_eq(trigger.axis_value, 1.0)


func test_each_action_has_its_key_and_its_pad_button() -> void:
	assert_true(KeyBindings.current(InputActions.JUMP) is InputEventKey)
	var pad_jump := KeyBindings.current(InputActions.JUMP, true) as InputEventJoypadButton
	assert_not_null(pad_jump)
	if pad_jump:
		assert_eq(pad_jump.button_index, JOY_BUTTON_A, "saltar, la A")


func test_with_a_pad_the_labels_are_its_buttons() -> void:
	KeyBindings.showing_pad = true
	assert_eq(KeyBindings.label(InputActions.JUMP), tr(&"PAD_BUTTON_0"))
	assert_eq(KeyBindings.label(InputActions.AIM), tr(&"PAD_AXIS_4_POS"), "apuntar, el gatillo izquierdo")
	assert_eq(KeyBindings.label(InputActions.TOGGLE_DEBUG), KeyBindings.label_of(KeyBindings.current(InputActions.TOGGLE_DEBUG)), "sin botón, su tecla")
	KeyBindings.showing_pad = false
	assert_eq(KeyBindings.label(InputActions.JUMP), tr(&"KEY_SPACE"))


func test_playstation_pads_are_known_by_their_name() -> void:
	assert_true(KeyBindings.is_playstation_name("PS5 Controller"))
	assert_true(KeyBindings.is_playstation_name("Sony DualSense"))
	assert_false(KeyBindings.is_playstation_name("Xbox Series Controller"))
	assert_false(KeyBindings.is_playstation_name(""))


func test_pad_buttons_and_squeezed_triggers_can_be_bound() -> void:
	assert_true(KeyBindings.is_pad_bindable(_pad(JOY_BUTTON_Y)))
	var released := _pad(JOY_BUTTON_Y)
	released.pressed = false
	assert_false(KeyBindings.is_pad_bindable(released), "al soltar, no")
	assert_true(KeyBindings.is_pad_bindable(_trigger(JOY_AXIS_TRIGGER_RIGHT, 0.9)))
	assert_false(KeyBindings.is_pad_bindable(_trigger(JOY_AXIS_TRIGGER_RIGHT, 0.1)), "rozarlo, no")
	assert_false(KeyBindings.is_pad_bindable(_trigger(JOY_AXIS_LEFT_X, 1.0)), "los sticks, no")
	assert_false(KeyBindings.is_pad_bindable(_key(KEY_Q)), "las teclas, aparte")


func _pad(index: JoyButton) -> InputEventJoypadButton:
	var button := InputEventJoypadButton.new()
	button.button_index = index
	button.pressed = true
	return button


func _trigger(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	return motion


func _key(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	return key


func _button(index: int) -> InputEventMouseButton:
	var button := InputEventMouseButton.new()
	button.button_index = index as MouseButton
	button.pressed = true
	return button

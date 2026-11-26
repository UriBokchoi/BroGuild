extends GutTest
## KeyBindings: guarda una tecla o un botón del ratón en un texto corto y lo recupera; enseña su
## nombre traducido (o el del motor, si no tiene traducción); solo deja asignar teclas al pulsarlas y
## botones del ratón que no sean el izquierdo ni la rueda; y sabe si una tecla es de otra acción.


func after_each() -> void:
	InputMap.load_from_project_settings()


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
	for code: String in ["", "key:", "key:abc", "key:0", "mouse:-1", "pad:3"]:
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

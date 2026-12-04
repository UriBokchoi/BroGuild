extends GutTest
## InputDevice: tocar el mando (un botón o un stick empujado de verdad) hace que se enseñen sus botones
## y avisa; el ruido de un stick en reposo no; una tecla o mover el ratón vuelven al teclado.

var _device: InputDevice


func before_each() -> void:
	InputDevice.use(false)
	_device = InputDevice.new()
	add_child_autofree(_device)


func after_each() -> void:
	InputDevice.use(false)


func test_a_pad_button_shows_the_pad() -> void:
	watch_signals(EventBus)
	var button := InputEventJoypadButton.new()
	button.device = 2
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	_device._input(button)
	assert_true(KeyBindings.showing_pad)
	assert_eq(KeyBindings.pad_device, 2, "y cuál")
	assert_signal_emitted(EventBus, "key_bindings_changed")


func test_a_resting_stick_does_not_count() -> void:
	var noise := InputEventJoypadMotion.new()
	noise.axis = JOY_AXIS_LEFT_X
	noise.axis_value = _device.stick_threshold / 2.0
	_device._input(noise)
	assert_false(KeyBindings.showing_pad)
	var push := InputEventJoypadMotion.new()
	push.axis = JOY_AXIS_LEFT_X
	push.axis_value = 1.0
	_device._input(push)
	assert_true(KeyBindings.showing_pad, "empujado, sí")


func test_a_key_goes_back_to_the_keyboard() -> void:
	InputDevice.use(true)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	_device._input(key)
	assert_false(KeyBindings.showing_pad)

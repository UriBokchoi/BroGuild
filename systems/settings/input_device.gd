class_name InputDevice
extends Node
## Con qué se juega: teclado y ratón o mando (lo último que se ha tocado), y qué mando. Lo apunta en
## KeyBindings, para que los avisos enseñen la tecla o el botón que toca, y al cambiar avisa por
## EventBus.key_bindings_changed. Va en la escena Game; sin él (una escena suelta), se enseña el
## teclado. Sigue con el juego en pausa.

## Lo que hay que mover un stick o un gatillo para que cuente como usar el mando (el ruido de un
## stick en reposo, no), y los píxeles que hay que mover el ratón para volver al teclado.
@export_range(0.0, 1.0, 0.05) var stick_threshold: float = 0.5
@export_range(0.0, 100.0, 1.0, "suffix:px") var mouse_threshold: float = 6.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if _is_pad(event):
		use(true, event.device)
	elif _is_keys_or_mouse(event):
		use(false)


## Pasa a enseñar el mando [param device] ([param pad]) o el teclado; avisa si cambia.
static func use(pad: bool, device: int = 0) -> void:
	if pad:
		KeyBindings.pad_device = device
	if pad == KeyBindings.showing_pad:
		return
	KeyBindings.showing_pad = pad
	EventBus.key_bindings_changed.emit()


func _is_pad(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		return true
	var motion := event as InputEventJoypadMotion
	return motion != null and absf(motion.axis_value) >= stick_threshold


func _is_keys_or_mouse(event: InputEvent) -> bool:
	if event is InputEventKey or event is InputEventMouseButton:
		return true
	var motion := event as InputEventMouseMotion
	return motion != null and motion.relative.length() >= mouse_threshold

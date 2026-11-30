class_name ControlsHint
extends MarginContainer
## Las teclas principales al empezar la partida, para quien juega por primera vez: «W A S D:
## moverte», «Espacio: saltar»… con las teclas de ahora ([KeyBindings]). Se va sola a los
## [member duration] s, desvaneciéndose. Se ajusta (o se oculta) en el editor de interfaz como las
## demás partes; por eso se desvanece su caja y no ella.

## Las acciones de moverse: salen juntas en una fila («W A S D»).
@export var move_actions: Array[StringName] = [
	&"move_forward", &"move_left", &"move_back", &"move_right",
]
## Lo que dice esa fila (clave de traducción).
@export var move_key: StringName = &"ACTION_MOVE"
## Las demás acciones, una fila cada una, en orden. Su texto es [code]ACTION_<ACCIÓN>[/code].
@export var actions: Array[StringName] = [
	&"jump", &"dash", &"slide", &"interact", &"show_stats", &"aim", &"pause",
]
## Segundos que se ve entera y segundos que tarda en irse.
@export_range(0.0, 120.0, 0.5, "suffix:s") var duration: float = 14.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var fade_time: float = 1.5

var _box: PanelContainer
var _rows: GridContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = PanelContainer.new()
	_box.theme_type_variation = &"PromptPanel"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Se ajusta a lo que dice, pegada a la derecha.
	_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_box)
	_rows = GridContainer.new()
	_rows.columns = 2
	_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(_rows)
	_fill()
	if not EventBus.key_bindings_changed.is_connected(_fill):
		EventBus.key_bindings_changed.connect(_fill)
	var tween := create_tween()
	tween.tween_interval(duration)
	tween.tween_property(_box, ^"modulate:a", 0.0, fade_time)
	tween.tween_callback(func() -> void: visible = false)


## Las filas con las teclas de ahora.
func _fill() -> void:
	for child: Node in _rows.get_children():
		child.free()
	var move_keys := PackedStringArray()
	for action: StringName in move_actions:
		move_keys.append(KeyBindings.label(action))
	_add_row(" ".join(move_keys), String(move_key))
	for action: StringName in actions:
		_add_row(KeyBindings.label(action), "ACTION_%s" % String(action).to_upper())


## Lo que se ve ahora (pares tecla y texto; para tests).
func get_rows() -> PackedStringArray:
	var texts := PackedStringArray()
	for label: Node in _rows.get_children():
		texts.append((label as Label).text)
	return texts


func _add_row(key_text: String, action_key: String) -> void:
	var key := RowParts.label(key_text, &"KeyCapLabel")
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rows.add_child(key)
	_rows.add_child(RowParts.label(action_key, &"PromptLabel"))

class_name TimerMeter
extends VBoxContainer
## Un power-up con tiempo en el HUD mientras dura: su nombre arriba, grande, y debajo una barra que
## se vacía. Salta y destella al empezar y al subir de nivel ([method punch]) y parpadea en los
## últimos segundos. La base del Día de paga y del modo diablo, que dicen qué enseñan.

## Color del nombre y de la barra.
@export var color: Color = Color.WHITE
## Segundos finales en los que parpadea, y cuántas veces por segundo.
@export_range(0.0, 30.0, 0.5, "suffix:s") var warning_time: float = 3.0
@export_range(0.5, 20.0, 0.5, "suffix:Hz") var blink_rate: float = 4.0
## Ancho y alto de la barra.
@export var bar_size: Vector2 = Vector2(240.0, 10.0)
## Lo más transparente que se pone al parpadear.
@export_range(0.0, 1.0, 0.05) var blink_floor: float = 0.35

var _label: Label
var _bar: ProgressBar


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	_label = Label.new()
	_label.theme_type_variation = &"MeterLabel"
	_label.add_theme_color_override(&"font_color", color)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	_bar = ProgressBar.new()
	_bar.theme_type_variation = &"ChargeBar"
	_bar.show_percentage = false
	_bar.custom_minimum_size = bar_size
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var fill := _bar.get_theme_stylebox(&"fill").duplicate() as StyleBoxFlat
	if fill:
		fill.bg_color = color
		_bar.add_theme_stylebox_override(&"fill", fill)
	add_child(_bar)
	visible = false


## Enseña [param text] con [param left] de [param total] segundos (la barra, de llena a vacía).
func show_timer(text: String, left: float, total: float) -> void:
	_label.text = text
	_bar.max_value = maxf(total, 0.01)
	_bar.value = left
	var blink := left < warning_time
	_bar.modulate.a = lerpf(blink_floor, 1.0, absf(cos(left * blink_rate * PI))) if blink else 1.0
	visible = true


func hide_timer() -> void:
	visible = false


## Salta y destella (al empezar o al subir de nivel).
func punch() -> void:
	UiMotion.pop(_label)
	UiMotion.flash(self, color)


## Lo que dice ahora (para tests).
func get_text() -> String:
	return _label.text if _label else ""

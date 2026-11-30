class_name PaydayMeter
extends Label
## El Día de paga en el HUD mientras dura: «Día de paga: oro ×3 · 18 s». Da un salto al subir.

var _multiplier: float = 0.0


func _enter_tree() -> void:
	if not EventBus.payday_changed.is_connected(_on_payday_changed):
		EventBus.payday_changed.connect(_on_payday_changed)


func _ready() -> void:
	visible = false


func _on_payday_changed(multiplier: float, seconds_left: float) -> void:
	visible = multiplier > 0.0
	if not visible:
		_multiplier = 0.0
		return
	text = tr(&"HUD_PAYDAY") % [StatFormat.number(multiplier), ceili(seconds_left)]
	if _multiplier > 0.0 and multiplier > _multiplier:
		UiMotion.pop(self)
	_multiplier = multiplier

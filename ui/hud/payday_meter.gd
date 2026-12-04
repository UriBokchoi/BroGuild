class_name PaydayMeter
extends TimerMeter
## El Día de paga en el HUD mientras dura: «DÍA DE PAGA ×3» y su tiempo en la barra. Salta al
## empezar y cada vez que sube el multiplicador.

## Lo que dice (clave de traducción con un %s: el multiplicador).
@export var text_key: StringName = &"HUD_PAYDAY"

var _multiplier: float = 0.0
## Lo que duraba al empezar (para la barra).
var _total: float = 0.0


func _enter_tree() -> void:
	if not EventBus.payday_changed.is_connected(_on_payday_changed):
		EventBus.payday_changed.connect(_on_payday_changed)


func _on_payday_changed(multiplier: float, seconds_left: float) -> void:
	if multiplier <= 0.0:
		_multiplier = 0.0
		hide_timer()
		return
	var started := _multiplier <= 0.0
	if started or seconds_left > _total:
		_total = seconds_left
	show_timer(tr(text_key) % StatFormat.number(multiplier), seconds_left, _total)
	if started or multiplier > _multiplier:
		punch()
	_multiplier = multiplier

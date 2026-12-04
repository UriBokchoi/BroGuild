class_name DevilModeMeter
extends TimerMeter
## El modo diablo (la bebida energética) en el HUD mientras dura: «MODO DIABLO» y su tiempo en la
## barra ([signal EventBus.power_up_timer] de su recompensa). Salta al empezar.

## La recompensa del power-up que enseña.
@export var reward: StringName = &"energy"
## Lo que dice (clave de traducción).
@export var text_key: StringName = &"HUD_DEVIL_MODE"


func _enter_tree() -> void:
	if not EventBus.power_up_timer.is_connected(_on_power_up_timer):
		EventBus.power_up_timer.connect(_on_power_up_timer)


func _on_power_up_timer(power_up: StringName, seconds_left: float, total: float) -> void:
	if power_up != reward:
		return
	if seconds_left <= 0.0:
		hide_timer()
		return
	var started := not visible
	show_timer(tr(text_key), seconds_left, total)
	if started:
		punch()

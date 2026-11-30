class_name MagnetEffect
extends PickupEffect
## Imán: todos los recogibles de [member attracts] que hay en el mapa (la experiencia) vuelan hacia
## el jugador a la vez. También al vencer al jefe de un tier, cuando ya ha caído su botín.

## Dónde están los recogibles.
@export var field: PickupField
## Recompensa de los recogibles que atrae.
@export var attracts: StringName = &"experience"
## Segundos tras vencer al jefe en que atrae (para que caiga antes lo que suelta). Negativo: no lo
## hace al vencerlo.
@export_range(-1.0, 5.0, 0.05, "suffix:s") var boss_delay: float = 0.6


func _enter_tree() -> void:
	super()
	if not EventBus.boss_defeated.is_connected(_on_boss_defeated):
		EventBus.boss_defeated.connect(_on_boss_defeated)


func apply(_amount: float) -> void:
	field.attract_all(attracts)


func _on_boss_defeated(_victory_key: StringName, _seconds: float, _bonus: float) -> void:
	if boss_delay < 0.0:
		return
	if boss_delay > 0.0:
		# Con la pausa, espera (el temporizador no corre pausado).
		await get_tree().create_timer(boss_delay, false).timeout
	if is_inside_tree() and is_instance_valid(field):
		apply(0.0)

class_name SlamAbility
extends CharacterAbility
## Porrazo (el Bárbaro): salta y cae de golpe ([LeapSlamState], su estado); al tocar suelo suelta su
## onda, que quita una parte de la vida máxima de lo que alcanza (a los jefes, mucho menos), lo
## empuja y lo aturde unos segundos (los jefes no se aturden). La onda crece con el área.

## Tocó suelo con el porrazo (para sus efectos).
signal slammed(at: Vector3)

## La onda del porrazo (una [Shockwave] con [member Shockwave.health_fraction]).
@export var wave: Shockwave
## Segundos que deja aturdido a lo que alcanza.
@export_range(0.0, 10.0, 0.1, "suffix:s") var stun_time: float = 0.0
## Temblor de cámara al caer.
@export_range(0.0, 1.0, 0.05) var trauma: float = 0.0


func activate(owner_player: Player) -> void:
	super(owner_player)
	(movement_state as LeapSlamState).slammed.connect(_on_slammed)
	wave.hit.connect(_on_wave_hit)


func _use() -> void:
	player.movement.transition_to(movement_state)


func _on_slammed(at: Vector3) -> void:
	var offense := player.stats.find_resolved(OffenseData) as OffenseData
	var size := offense.area / 100.0 if offense else 1.0
	wave.start(at, 0.0, null, size)
	slammed.emit(at)
	EventBus.player_blast.emit(trauma)


func _on_wave_hit(hurtbox: HurtboxComponent) -> void:
	var enemy := hurtbox.owner as Enemy
	if enemy:
		EventBus.enemy_stun_requested.emit(enemy, stun_time)

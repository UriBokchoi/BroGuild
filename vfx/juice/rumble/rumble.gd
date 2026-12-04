class_name Rumble
extends Node
## Hace vibrar el mando con lo gordo: al recibir daño, al subir de nivel, al morir, al lanzar la
## habilidad, con la bomba, el premio gordo de la tragaperras y al vencer a un jefe ([RumbleData]). Solo si se juega con mando
## (el que se usa) y tanto como diga la opción «Vibración del mando» (0: nada). Va en la escena Game.

@export var data: RumbleData

## La última vibración que ha mandado (para los tests).
var last_cue: RumbleCue
## Vida del jugador del último aviso (−1: aún ninguno en esta partida).
var _health: float = -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.run_started.connect(func(_run_seed: int) -> void: _health = -1.0)
	EventBus.player_health_changed.connect(_on_health_changed)
	EventBus.player_leveled_up.connect(func(_level: int) -> void: play(data.level_up))
	EventBus.player_died.connect(func() -> void: play(data.death))
	EventBus.ability_used.connect(func(_ability_id: StringName) -> void: play(data.ability))
	EventBus.pickup_collected.connect(_on_pickup_collected)
	EventBus.slot_resolved.connect(_on_slot_resolved)
	EventBus.boss_defeated.connect(func(_key: StringName, _seconds: float, _bonus: float) -> void: play(data.boss_defeated))


## Vibra con [param cue] si se juega con mando y la opción lo deja; dice si ha vibrado.
func play(cue: RumbleCue) -> bool:
	var strength := Save.settings.vibration if Save.settings else 0.0
	if cue == null or strength <= 0.0 or not KeyBindings.showing_pad:
		return false
	Input.start_joy_vibration(KeyBindings.pad_device, cue.weak * strength, cue.strong * strength, cue.duration)
	last_cue = cue
	return true


func _on_health_changed(current: float, _maximum: float) -> void:
	if _health >= 0.0 and current < _health:
		play(data.hurt)
	_health = current


func _on_pickup_collected(reward: StringName, _amount: float) -> void:
	var cue: RumbleCue = data.pickups.get(reward)
	play(cue)


func _on_slot_resolved(_text_key: StringName, _value: float, jackpot: bool) -> void:
	if jackpot:
		play(data.jackpot)

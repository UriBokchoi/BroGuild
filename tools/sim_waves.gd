extends SceneTree
## Herramienta de equilibrio (sin traducir): cuánta vida enemiga entra por segundo en cada tier del
## Brosque, minuto a minuto, con las oleadas de cada fase, su fuerza y el salto de dificultad entre
## tiers (los picos y los élites, en su media; sin hordas, minibosses ni jefes). Sirve para ver que
## cada tier empieza por encima del anterior y crece. Escribe líneas «SIM …» y sale.
##
## [codeblock]
## "$G" --headless --path . -s res://tools/sim_waves.gd
## [/codeblock]

const LEVEL := "res://levels/brosque/brosque.tscn"
const STAGES: Array[String] = [
	"res://data/levels/brosque/tier_1.tres",
	"res://data/levels/brosque/tier_2.tres",
	"res://data/levels/brosque/tier_3.tres",
]
const MINUTES: Array[int] = [1, 3, 5, 7, 9, 11]
const HEALTH_STAT := &"max_health"
## Tipos de [code]StatModifier.Kind[/code] que se leen aquí: porcentaje y multiplicador.
const KIND_PERCENT := 1
const KIND_MULTIPLIER := 2


func _initialize() -> void:
	var level := (load(LEVEL) as PackedScene).instantiate()
	var jump: float = level.get_node(^"Stages").get(&"tier_jump")
	level.free()
	for index: int in STAGES.size():
		var stage: Resource = load(STAGES[index])
		var map := (stage.get(&"map") as PackedScene).instantiate()
		var waves: Resource = map.get(&"waves")
		map.free()
		var strength: float = stage.get(&"strength")
		var stage_difficulty: float = stage.get(&"difficulty")
		var line := PackedStringArray()
		for minute: int in MINUTES:
			var difficulty := (jump if index > 0 else 0.0) + stage_difficulty + minute
			line.append("min %2d: %6.0f" % [minute, _health_per_second(waves, difficulty) * strength])
		print("SIM tier %d (fuerza x%.2f)  vida/s  %s" % [index + 1, strength, "  ".join(line)])
	quit()


## Vida que entra por segundo con las oleadas [param waves] a dificultad [param difficulty].
func _health_per_second(waves: Resource, difficulty: float) -> float:
	var rate: float = (waves.get(&"spawn_rate") as Curve).sample(difficulty)
	var interval: float = waves.get(&"peak_interval")
	var duration: float = waves.get(&"peak_duration")
	var peak: float = waves.get(&"peak_multiplier")
	rate *= 1.0 + (peak - 1.0) * duration / maxf(interval, 1.0)
	var total_weight := 0.0
	var weighted := 0.0
	for entry: Resource in waves.get(&"enemies"):
		if entry.get(&"from_difficulty") > difficulty:
			continue
		var weight: float = entry.get(&"weight")
		total_weight += weight
		var enemy: Resource = entry.get(&"enemy")
		weighted += weight * _enemy_health(waves, enemy, difficulty)
	if total_weight <= 0.0:
		return 0.0
	var elite_share: float = waves.call(&"elite_chance_at", difficulty) / 100.0
	var elite: Resource = waves.get(&"elite")
	var elite_factor := 1.0 + elite_share * (_health_multiplier(elite) - 1.0)
	return rate * weighted / total_weight * elite_factor


## Vida de [param enemy] con la dificultad [param difficulty] de [param waves].
func _enemy_health(waves: Resource, enemy: Resource, difficulty: float) -> float:
	var health := 0.0
	for source: Resource in enemy.get(&"stat_sources"):
		if HEALTH_STAT in source:
			health = source.get(HEALTH_STAT)
	var power: float = enemy.get(&"scaling_power")
	for scaling: Resource in waves.get(&"stat_scaling"):
		if scaling.get(&"stat") == HEALTH_STAT:
			var multiplier: float = scaling.call(&"multiplier_at", difficulty)
			health *= pow(multiplier, power)
	return health


## Multiplicador de vida de un élite ([param elite]).
func _health_multiplier(elite: Resource) -> float:
	if elite == null:
		return 1.0
	var factor := 1.0
	var modifiers: Resource = elite.get(&"stat_modifiers")
	for modifier: Resource in modifiers.get(&"stat_modifiers"):
		if modifier.get(&"stat") != HEALTH_STAT:
			continue
		var kind: int = modifier.get(&"kind")
		var value: float = modifier.get(&"value")
		if kind == KIND_MULTIPLIER:
			factor *= value
		elif kind == KIND_PERCENT:
			factor *= 1.0 + value / 100.0
	return factor

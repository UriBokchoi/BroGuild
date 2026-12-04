extends "res://tools/sim/sim_runner.gd"
## Herramienta de equilibrio (sin traducir). Pone a cada personaje de data/characters/ quieto contra
## una horda de esbirros inmortales y contra un solo enemigo, al empezar y con una build de mitad de
## partida, y compara su daño por segundo con la media. Escribe líneas «SIM …» y sale.
##
## [codeblock]
## "$G" --headless --path . --fixed-fps 60 -s res://tools/sim_balance.gd
## "$G" --headless --path . --fixed-fps 60 -s res://tools/sim_balance.gd -- weapon   # solo el arma
## [/codeblock]
## Se puede pedir solo una parte de la build: weapon, runes o level. Armas, runas y objetos uno a
## uno: tools/sim_content.gd.

const SEEDS: Array[int] = [7, 11, 23, 31, 47, 59]
const RUNES: Array[String] = ["strength", "multiplicity"]
const RUNE_LEVEL: int = 8
const WEAPON_LEVEL: int = 10
const PLAYER_LEVEL: int = 25

var _parts: PackedStringArray = PackedStringArray(["weapon", "runes", "level"])


func _make_scenarios() -> Array[Dictionary]:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_parts = args
	var scenarios: Array[Dictionary] = []
	for path: String in _resources_in(CHARACTERS_DIR):
		var character := path.get_file().get_basename()
		for crowd: bool in [true, false]:
			var place := "horda" if crowd else "jefe"
			scenarios.append({"key": "base|%s|%s" % [place, character], "character": character, "crowd": crowd})
			for seed_value: int in SEEDS:
				scenarios.append({"key": "build|%s|%s" % [place, character], "character": character,
						"crowd": crowd, "seed": seed_value})
	return scenarios


func _prepare(player: Node3D, scenario: Dictionary) -> void:
	if not scenario.has("seed"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = scenario["seed"]
	var weapons: Object = player.get(&"weapons")
	var weapon: Node = (weapons.call(&"get_weapons") as Array)[0]
	_level_weapon(weapon, WEAPON_LEVEL if _parts.has("weapon") else 1, rng)
	for rune_name: String in (RUNES if _parts.has("runes") else [] as Array[String]):
		_add_rune(player, "res://data/runes/%s.tres" % rune_name, RUNE_LEVEL, rng)
	var experience: Node = player.get(&"experience")
	var level: int = experience.call(&"get_level")
	while _parts.has("level") and level < PLAYER_LEVEL:
		var needed: float = experience.call(&"needed")
		experience.call(&"add", needed * 2.0)
		level = experience.call(&"get_level")


## Una línea por escenario y personaje: su daño por segundo y cuánto se aleja de la media.
func _report() -> void:
	var groups: Dictionary[String, Array] = {}
	for key: String in _results:
		var group := key.get_slice("|", 0) + " " + key.get_slice("|", 1)
		if not groups.has(group):
			groups[group] = []
		groups[group].append(key)
	for group: String in groups:
		var total := 0.0
		for key: String in groups[group]:
			total += _mean(key)
		var average := total / groups[group].size()
		for key: String in groups[group]:
			var dps := _mean(key)
			print("SIM %-12s %-10s DPS %8.1f  (%3d %% de la media)" % [group, key.get_slice("|", 2), dps, roundi(dps / average * 100.0)])

extends "res://tools/sim/sim_runner.gd"
## Herramienta de equilibrio (sin traducir): armas, runas y objetos uno a uno, con el Guerrero quieto
## contra una horda de esbirros inmortales y contra uno solo. Cada arma, sola, a nivel 1 y a nivel
## 10 (su % de la media de las armas); cada runa a nivel 8 y cada objeto (una copia) junto a la
## espada a nivel 1 (lo que suben el daño por segundo). Escribe líneas «SIM …» y sale.
##
## [codeblock]
## "$G" --headless --path . --fixed-fps 60 -s res://tools/sim_content.gd
## "$G" --headless --path . --fixed-fps 60 -s res://tools/sim_content.gd -- items   # solo objetos
## [/codeblock]
## Partes: weapons, runes o items. Las runas y objetos que no dan daño (vida, robo de vida, oro…)
## salen con +0 %: se miran jugando.

const CHARACTER := "warrior"
const WEAPONS_DIR := "res://data/weapons"
const RUNES_DIR := "res://data/runes"
const ITEMS_DIR := "res://data/items"
const WEAPON_LEVEL: int = 10
const RUNE_LEVEL: int = 8
## Tiradas de cada escenario (el combate tiene azar: críticos, efectos al golpear).
const WEAPON_SEEDS: Array[int] = [7, 11]
const LEVELED_SEEDS: Array[int] = [7, 11, 23, 31]
const RUNE_SEEDS: Array[int] = [7, 11, 23]
const ITEM_SEEDS: Array[int] = [7, 11]
## Lo que lleva de serie para medir runas y objetos.
const BASE_KEY := "ninguno"

var _parts: PackedStringArray = PackedStringArray(["weapons", "runes", "items"])


func _make_scenarios() -> Array[Dictionary]:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_parts = args
	var scenarios: Array[Dictionary] = []
	for crowd: bool in [true, false]:
		var place := "horda" if crowd else "jefe"
		if _parts.has("weapons"):
			for path: String in _resources_in(WEAPONS_DIR):
				var weapon := path.get_file().get_basename()
				_add(scenarios, "arma-n1|%s|%s" % [place, weapon], crowd, WEAPON_SEEDS, {"weapon": path, "level": 1})
				_add(scenarios, "arma-n%d|%s|%s" % [WEAPON_LEVEL, place, weapon], crowd, LEVELED_SEEDS,
						{"weapon": path, "level": WEAPON_LEVEL})
		if _parts.has("runes") or _parts.has("items"):
			_add(scenarios, "%s|%s" % [BASE_KEY, place], crowd, LEVELED_SEEDS, {})
		if _parts.has("runes"):
			for path: String in _resources_in(RUNES_DIR):
				_add(scenarios, "runa|%s|%s" % [place, path.get_file().get_basename()], crowd, RUNE_SEEDS, {"rune": path})
		if _parts.has("items"):
			for path: String in _resources_in(ITEMS_DIR):
				_add(scenarios, "objeto|%s|%s" % [place, path.get_file().get_basename()], crowd, ITEM_SEEDS, {"item": path})
	return scenarios


func _prepare(player: Node3D, scenario: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = scenario["seed"]
	var weapons: Object = player.get(&"weapons")
	if scenario.has("weapon"):
		var current: Array = (weapons.call(&"get_weapons") as Array).duplicate()
		for weapon: Node in current:
			weapons.call(&"remove", weapon.get(&"data"))
		var weapon_path: String = scenario["weapon"]
		var level: int = scenario["level"]
		var added: Node = weapons.call(&"add", load(weapon_path))
		_level_weapon(added, level, rng)
	if scenario.has("rune"):
		var rune_path: String = scenario["rune"]
		_add_rune(player, rune_path, RUNE_LEVEL, rng)
	if scenario.has("item"):
		var items: Object = player.get(&"items")
		var item_path: String = scenario["item"]
		items.call(&"add", load(item_path))


func _report() -> void:
	_report_weapons()
	for kind: String in ["runa", "objeto"]:
		for place: String in ["horda", "jefe"]:
			var base := _mean("%s|%s" % [BASE_KEY, place])
			if base <= 0.0:
				continue
			for key: String in _results:
				if key.begins_with("%s|%s|" % [kind, place]):
					var name_part := key.get_slice("|", 2)
					print("SIM %-7s %-6s %-20s %-10s DPS %8.1f  (%+4d %%)" % [kind, place, name_part,
							_rarity_of(name_part) if kind == "objeto" else "", _mean(key), roundi((_mean(key) / base - 1.0) * 100.0)])


## Cada arma, con su % de la media de las armas en su escenario.
func _report_weapons() -> void:
	var groups: Dictionary[String, Array] = {}
	for key: String in _results:
		if not key.begins_with("arma"):
			continue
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
			print("SIM %-15s %-10s DPS %8.1f  (%3d %% de la media)" % [group, key.get_slice("|", 2), _mean(key),
					roundi(_mean(key) / average * 100.0)])


## Rareza del objeto [param item_name] (nombre de su archivo).
func _rarity_of(item_name: String) -> String:
	var item: Resource = load("%s/%s.tres" % [ITEMS_DIR, item_name])
	var rarity: Resource = item.get(&"rarity")
	return rarity.resource_path.get_file().get_basename() if rarity else "?"


## Un escenario por tirada de [param seeds], con [param extra] (lo que lleva).
static func _add(scenarios: Array[Dictionary], key: String, crowd: bool, seeds: Array[int], extra: Dictionary) -> void:
	for seed_value: int in seeds:
		var scenario: Dictionary = {"key": key, "character": CHARACTER, "crowd": crowd, "seed": seed_value}
		scenario.merge(extra)
		scenarios.append(scenario)

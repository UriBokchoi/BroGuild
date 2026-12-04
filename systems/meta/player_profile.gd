class_name PlayerProfile
extends RefCounted
## Lo que el jugador tiene fuera de las partidas: sus bro-monedas, el nivel de cada mejora permanente
## que compró con ellas (comprar, reembolsar) y las misiones cumplidas. Se guarda en un ConfigFile
## (write_to, read_from); lo carga y lo guarda Save.

const SECTION := "profile"
## Claves de lo que guarda.
const KEY_COINS := "bro_coins"
const KEY_UPGRADES := "upgrades"
const KEY_COMPLETED := "completed_quests"
const KEY_DATES := "quest_dates"
const KEY_UNSEEN := "unseen_quests"

## Bro-monedas que tiene para gastar.
var bro_coins: int = 0
## Nivel comprado de cada mejora permanente (por id; sin entrada, 0).
var upgrades: Dictionary[StringName, int] = {}
## Misiones cumplidas (por id), en el orden en que se cumplieron.
var completed_quests: Array[StringName] = []
## Cuándo se cumplió cada una (segundos desde 1970, UTC; sin entrada, no se sabe).
var quest_dates: Dictionary[StringName, float] = {}
## Cumplidas que aún no se han visto en la ventana de misiones (para avisar de ellas).
var unseen_quests: Array[StringName] = []


## Suma [param amount] bro-monedas (nunca resta).
func add_bro_coins(amount: int) -> void:
	bro_coins += maxi(amount, 0)


## ¿Cumplió la misión [param id]?
func has_completed(id: StringName) -> bool:
	return completed_quests.has(id)


## Apunta la misión [param id] como cumplida en [param when] (segundos desde 1970; por defecto, ahora);
## si ya lo estaba, devuelve [code]false[/code].
func complete_quest(id: StringName, when: float = -1.0) -> bool:
	if id.is_empty() or has_completed(id):
		return false
	completed_quests.append(id)
	quest_dates[id] = when if when >= 0.0 else Time.get_unix_time_from_system()
	unseen_quests.append(id)
	return true


## Las cumplidas ya se han visto: no hay de qué avisar.
func mark_quests_seen() -> void:
	unseen_quests.clear()


## ¿Está [param id] cumplida y aún sin ver?
func is_unseen(id: StringName) -> bool:
	return unseen_quests.has(id)


## Cuándo se cumplió la misión [param id] (segundos desde 1970; 0 si no se cumplió o no se sabe).
func completed_at(id: StringName) -> float:
	return quest_dates.get(id, 0.0)


## Nivel comprado de [param id] (0 sin comprar).
func level_of(id: StringName) -> int:
	return upgrades.get(id, 0)


## ¿Puede comprar el siguiente nivel de [param upgrade]? (No está al máximo y le llegan las monedas.)
func can_buy(upgrade: MetaUpgradeData) -> bool:
	var next := level_of(upgrade.id) + 1
	return next <= upgrade.max_level() and bro_coins >= upgrade.cost_of(next)


## Compra el siguiente nivel de [param upgrade] si puede ([method can_buy]); si no, no hace nada y
## devuelve [code]false[/code].
func buy(upgrade: MetaUpgradeData) -> bool:
	if not can_buy(upgrade):
		return false
	var next := level_of(upgrade.id) + 1
	bro_coins -= upgrade.cost_of(next)
	upgrades[upgrade.id] = next
	return true


## Deshace todas las mejoras de [param catalog] y devuelve las bro-monedas que costaron (y cuántas
## son). Las que no están en el catálogo se quedan: no se sabe lo que costaron.
func refund(catalog: MetaUpgradeCatalog) -> int:
	var refunded := 0
	for upgrade: MetaUpgradeData in catalog.upgrades:
		refunded += upgrade.spent_up_to(level_of(upgrade.id))
		upgrades.erase(upgrade.id)
	bro_coins += refunded
	return refunded


func write_to(config: ConfigFile) -> void:
	config.set_value(SECTION, KEY_COINS, bro_coins)
	config.set_value(SECTION, KEY_UPGRADES, _to_plain(upgrades))
	config.set_value(SECTION, KEY_COMPLETED, PackedStringArray(completed_quests))
	config.set_value(SECTION, KEY_DATES, _to_plain(quest_dates))
	config.set_value(SECTION, KEY_UNSEEN, PackedStringArray(unseen_quests))


func read_from(config: ConfigFile) -> void:
	var saved: Variant = config.get_value(SECTION, KEY_COINS, 0)
	bro_coins = maxi(saved as int, 0) if saved is int else 0
	upgrades.clear()
	var levels := _read_dictionary(config, KEY_UPGRADES)
	for id: StringName in levels:
		if levels[id] is int and levels[id] > 0:
			upgrades[id] = levels[id]
	completed_quests.clear()
	quest_dates.clear()
	var dates := _read_dictionary(config, KEY_DATES)
	for id: StringName in _read_names(config, KEY_COMPLETED):
		var when: Variant = dates.get(id, 0.0)
		complete_quest(id, (when as float) if (when is float or when is int) else 0.0)
	# Las que no se han visto (sin la lista, de antes de guardarla: todas vistas).
	unseen_quests.clear()
	for id: StringName in _read_names(config, KEY_UNSEEN):
		if has_completed(id):
			unseen_quests.append(id)


## [param source] con las claves como texto (lo que guarda un ConfigFile).
static func _to_plain(source: Dictionary) -> Dictionary:
	var plain := {}
	for key: Variant in source:
		plain[str(key)] = source[key]
	return plain


## El diccionario guardado en [param key], con las claves como ids (vacío si no hay o no es uno).
static func _read_dictionary(config: ConfigFile, key: String) -> Dictionary[StringName, Variant]:
	var read: Dictionary[StringName, Variant] = {}
	var saved: Variant = config.get_value(SECTION, key, {})
	if saved is Dictionary:
		for entry: Variant in saved:
			if entry is String or entry is StringName:
				read[StringName(str(entry))] = (saved as Dictionary)[entry]
	return read


## La lista de ids guardada en [param key] (vacía si no hay o no es una).
static func _read_names(config: ConfigFile, key: String) -> Array[StringName]:
	var names: Array[StringName] = []
	var saved: Variant = config.get_value(SECTION, key, PackedStringArray())
	if saved is PackedStringArray:
		for id: String in saved:
			names.append(StringName(id))
	return names

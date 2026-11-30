class_name LevelUpController
extends Node
## Al subir de nivel, ofrece las cartas (LevelUpPanel) y aplica la elegida a las armas o runas del
## jugador. Lo mismo con las mejoras gratis de la tragaperras. Si llegan varias a la vez, van en
## cola; si no queda nada que ofrecer o el jugador ha muerto, no pregunta.
##
## Volver a tirar cuesta oro, cada vez más. En el doble o nada, la mejora apostada sube a la rareza
## siguiente con una probabilidad que mejora la Suerte; si sale mal, esa subida se pierde. Con la
## mejora del menú, saltar se salta la elección y vetar quita una carta del resto de la partida (las
## stats skips y bans: cuántas veces por partida).

@export var data: LevelUpData
@export var player: Player
@export var panel: LevelUpPanel
## Título de las elecciones gratis (clave de traducción).
@export var free_choice_title_key: StringName = &""

## Azar de las opciones. Si no se asigna antes de entrar en el árbol, el flujo de apuestas de
## [code]Rng[/code].
var rng: RandomNumberGenerator

var _catalog: Array[ItemData] = []
## Elecciones por hacer, por orden: [code]true[/code] si es gratis (no de subir de nivel).
var _queue: Array[bool] = []

## Saltos y vetos usados en la partida, y lo vetado (ya no sale).
var _skips_used: int = 0
var _bans_used: int = 0
var _banned: Array[ItemData] = []


func _ready() -> void:
	if rng == null:
		rng = Rng.stream(Rng.Stream.GAMBLE)
	_catalog.assign(ResourceDir.load_all(data.weapons_dir, WeaponData))
	_catalog.append_array(ResourceDir.load_all(data.runes_dir, RuneData))
	EventBus.player_leveled_up.connect(_on_leveled_up)
	EventBus.upgrade_choice_requested.connect(_on_choice_requested)
	panel.chosen.connect(_on_chosen)
	panel.reroll_requested.connect(_on_reroll_requested)
	panel.skip_requested.connect(_on_skip_requested)
	panel.ban_requested.connect(_on_ban_requested)
	panel.double_requested.connect(_on_double_requested)
	_warm_up_panel.call_deferred()


## Lo que puede ofrecer ahora: armas y runas, sin lo que aún no se ha desbloqueado con misiones (si
## ya lo lleva, sí: se puede subir).
func get_offerable() -> Array[ItemData]:
	var owned := _owned_levels()
	var offerable: Array[ItemData] = []
	for item: ItemData in _catalog:
		if _banned.has(item):
			continue
		if owned.has(item.id) or not RunState.locked.has(item):
			offerable.append(item)
	return offerable


## Saltos que le quedan en la partida.
func skips_left() -> int:
	return maxi(player.stats.get_int(&"skips") - _skips_used, 0)


## Vetos que le quedan en la partida.
func bans_left() -> int:
	return maxi(player.stats.get_int(&"bans") - _bans_used, 0)


## Elecciones que quedan por hacer.
func pending() -> int:
	return _queue.size()


## Probabilidad de ganar ahora un doble o nada (con la Suerte del jugador).
func double_chance() -> float:
	return data.double_chance_with(player.stats.get_value(&"luck"))


## Lo que cuesta ahora volver a tirar (el mismo precio que en el círculo de setas: ver
## [member RunState.rerolls]).
func reroll_cost() -> int:
	return data.reroll_cost_at(RunState.rerolls)


## Aplica [param option] al jugador: añade el objeto o lo sube de nivel.
func apply(option: LevelUpOption) -> void:
	if option.item is WeaponData:
		var weapon_data := option.item as WeaponData
		if option.is_new():
			player.weapons.add(weapon_data)
		else:
			player.weapons.get_weapon(weapon_data).add_upgrade(option.upgrade)
	elif option.item is RuneData:
		var rune := option.item as RuneData
		if option.is_new():
			player.runes.add(rune)
		else:
			player.runes.upgrade(rune, option.upgrade)


func _on_leveled_up(_level: int) -> void:
	_enqueue(false, 1)


func _on_choice_requested(count: int) -> void:
	_enqueue(true, count)


func _enqueue(free: bool, count: int) -> void:
	# Muerto, no elige: las gemas que aún volaban no le abren las cartas encima de los resultados.
	if player.health.is_dead():
		return
	for _choice: int in count:
		_queue.append(free)
	if not panel.is_open():
		_offer()


func _on_chosen(option: LevelUpOption) -> void:
	# Sin opción: un doble o nada perdido; esta subida no da nada.
	if option:
		apply(option)
	_queue.pop_front()
	if not _queue.is_empty():
		# Diferido: la carta pulsada está emitiendo su señal y la siguiente elección la reemplaza.
		_offer.call_deferred()
	else:
		panel.close()


func _offer() -> void:
	var weapon_slots := data.clamp_weapon_slots(player.stats.get_int(&"weapon_slots"))
	var rune_slots := data.clamp_rune_slots(player.stats.get_int(&"rune_slots"))
	var luck := player.stats.get_value(&"luck")
	var options := LevelUpOffer.build(
		get_offerable(), _owned_levels(), data.choices, weapon_slots, rune_slots, data.rarities, rng,
		luck, player.stats
	)
	if options.is_empty():
		_queue.clear()
		panel.close()
		return
	for option: LevelUpOption in options:
		option.stats = _stats_for(option)
	var free: bool = _queue.front()
	var title := free_choice_title_key if free else &""
	var cost := reroll_cost()
	var affordable := player.wallet.get_gold() >= cost
	var has_skip_ban := player.stats.get_int(&"skips") > 0 or player.stats.get_int(&"bans") > 0
	panel.set_skip_ban(skips_left(), bans_left(), has_skip_ban)
	panel.open(options, player.experience.get_level(), title, cost, affordable, double_chance())


func _on_reroll_requested() -> void:
	if _queue.is_empty() or not player.wallet.spend(reroll_cost()):
		return
	RunState.rerolls += 1
	_offer()


## Se salta la elección: no coge nada y pasa a la siguiente (o cierra).
func _on_skip_requested() -> void:
	if _queue.is_empty() or skips_left() <= 0:
		return
	_skips_used += 1
	_on_chosen(null)


## Veta lo de [param option] para el resto de la partida y ofrece otras cartas (sin coste).
func _on_ban_requested(option: LevelUpOption) -> void:
	if _queue.is_empty() or bans_left() <= 0 or option == null:
		return
	_bans_used += 1
	_banned.append(option.item)
	_offer.call_deferred()


func _on_double_requested(option: LevelUpOption) -> void:
	var next := data.next_rarity(option.rarity())
	var won := next != null and rng.randf() < double_chance()
	var result: LevelUpOption = null
	if won:
		result = LevelUpOption.create_upgrade(option.item, option.level, option.item.roll_upgrade(next, rng))
		result.stats = option.stats
	panel.resolve_double(result)


## Prepara el panel al cargar con una carta de ejemplo (una mejora mítica y un objeto nuevo), para que
## la primera subida de nivel no dé un tirón. Con su propio azar: no toca el de las apuestas.
func _warm_up_panel() -> void:
	if _catalog.is_empty() or data.rarities == null or data.rarities.entries.is_empty():
		return
	var sample_rng := RandomNumberGenerator.new()
	var strongest := data.rarities.entries[-1] as Rarity
	var first := _catalog[0]
	var sample: Array[LevelUpOption] = [
		LevelUpOption.create_upgrade(first, 2, first.roll_upgrade(strongest, sample_rng)),
		LevelUpOption.create(_catalog[-1], 1),
	]
	panel.warm_up(sample)


## Stats a las que iría [param option]: las de su arma si ya la lleva (un arma nueva no mejora nada aún)
## y, si es una runa, las del jugador.
func _stats_for(option: LevelUpOption) -> StatsComponent:
	if option.item is WeaponData:
		var weapon := player.weapons.get_weapon(option.item as WeaponData)
		return weapon.stats if weapon else null
	return player.stats


func _owned_levels() -> Dictionary[StringName, int]:
	var levels: Dictionary[StringName, int] = {}
	for weapon: Weapon in player.weapons.get_weapons():
		levels[weapon.data.id] = weapon.level
	for rune: RuneData in player.runes.get_runes():
		levels[rune.id] = player.runes.get_level(rune)
	return levels

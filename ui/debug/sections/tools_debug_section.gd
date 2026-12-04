class_name ToolsDebugSection
extends DebugSection
## Trucos para probar la partida. Arriba, campos que se aplican todos a la vez con «actualizar»: oro
## que dar, niveles que subir y dificultad de más. Debajo, elegir y dar un arma, una runa o un objeto
## (si ya lo lleva, lo sube de nivel), sacar el enemigo elegido (cuántos y si élites) cerca del
## jugador, curarlo, matar a todos los enemigos y sacar al jefe ya.

## Carpetas de lo que se puede dar y sacar.
@export_dir var weapons_dir: String = "res://data/weapons"
@export_dir var runes_dir: String = "res://data/runes"
@export_dir var items_dir: String = "res://data/items"
@export_dir var enemies_dir: String = "res://data/enemies"
## Entre qué distancias del jugador salen los enemigos que se sacan.
@export var spawn_distance: Vector2 = Vector2(8.0, 14.0)
## A qué distancia delante del jugador sale el jefe.
@export_range(1.0, 100.0, 0.5, "suffix:m") var boss_distance: float = 15.0
## Límites de los campos.
@export_range(0, 1000000, 1) var max_gold: int = 100000
@export_range(0, 200, 1) var max_levels: int = 100
@export_range(0.0, 200.0, 0.5) var max_difficulty: float = 100.0

var _player: Player
var _gold: SpinBox
var _levels: SpinBox
var _difficulty: SpinBox
var _weapons: Array[Resource] = []
var _runes: Array[Resource] = []
var _items: Array[Resource] = []
var _enemies: Array[Resource] = []
var _weapon_pick: OptionButton
var _rune_pick: OptionButton
var _item_pick: OptionButton
var _enemy_pick: OptionButton
var _enemy_count: SpinBox
var _elite: CheckBox
## Dificultad que pone esta sección (sobre las stats del jugador).
var _extra_difficulty := StatModifier.create(&"difficulty", StatModifier.Kind.FLAT, 0.0)


func setup(player: Player) -> void:
	_player = player
	add_title("tools")
	var fields := GridContainer.new()
	fields.columns = 2
	_gold = _spin_row(fields, "gold +", max_gold, 1.0)
	_levels = _spin_row(fields, "levels +", max_levels, 1.0)
	_difficulty = _spin_row(fields, "difficulty extra", max_difficulty, 0.5)
	add_child(fields)
	add_child(make_button("actualizar", apply_fields))
	_weapons = ResourceDir.load_all(weapons_dir, WeaponData)
	_weapon_pick = _pick_row("weapon", _weapons, give_weapon)
	_runes = ResourceDir.load_all(runes_dir, RuneData)
	_rune_pick = _pick_row("rune", _runes, give_rune)
	_items = ResourceDir.load_all(items_dir, PassiveItemData)
	_item_pick = _pick_row("item", _items, give_item)
	_enemies = ResourceDir.load_all(enemies_dir, EnemyData)
	_enemy_pick = _pick_row("enemy", _enemies, spawn_enemy)
	var enemy_options := HBoxContainer.new()
	_enemy_count = SpinBox.new()
	_enemy_count.min_value = 1
	_enemy_count.max_value = 500
	_enemy_count.value = 1
	enemy_options.add_child(make_label("count"))
	enemy_options.add_child(_enemy_count)
	_elite = CheckBox.new()
	_elite.text = "elite"
	_elite.focus_mode = Control.FOCUS_NONE
	enemy_options.add_child(_elite)
	add_child(enemy_options)
	var actions := HBoxContainer.new()
	actions.add_child(make_button("heal", heal))
	actions.add_child(make_button("kill all", kill_all))
	actions.add_child(make_button("boss now", summon_boss))
	add_child(actions)


## Aplica los campos: da el oro, sube los niveles y pone la dificultad de más (y vacía los dos
## primeros, que se suman cada vez).
func apply_fields() -> void:
	if _gold.value > 0.0:
		_player.wallet.add(_gold.value)
	for _level: int in int(_levels.value):
		_player.experience.add(_player.experience.needed() - _player.experience.get_xp())
	_player.stats.remove_modifiers_from(self)
	_extra_difficulty.value = _difficulty.value
	if _extra_difficulty.value != 0.0:
		_player.stats.add_modifier(_extra_difficulty, self)
	_gold.value = 0.0
	_levels.value = 0.0


## Da el arma elegida o, si ya la lleva, la sube un nivel.
func give_weapon() -> void:
	var weapon_data := _picked(_weapon_pick, _weapons) as WeaponData
	if weapon_data == null:
		return
	var weapon := _player.weapons.get_weapon(weapon_data)
	if weapon:
		weapon.add_upgrade(weapon_data.default_upgrade())
	else:
		_player.weapons.add(weapon_data)


## Da la runa elegida o, si ya la lleva, la sube un nivel.
func give_rune() -> void:
	var rune := _picked(_rune_pick, _runes) as RuneData
	if rune == null:
		return
	if _player.runes.has(rune):
		_player.runes.upgrade(rune, rune.default_upgrade())
	else:
		_player.runes.add(rune)


## Da el objeto elegido (otra copia si ya lo lleva).
func give_item() -> void:
	var item := _picked(_item_pick, _items) as PassiveItemData
	if item:
		_player.items.add(item)


## Saca los enemigos elegidos cerca del jugador (élites, si se marca).
func spawn_enemy() -> void:
	var systems := _systems()
	var enemy := _picked(_enemy_pick, _enemies) as EnemyData
	if systems == null or enemy == null:
		return
	var director := systems.director
	for _index: int in int(_enemy_count.value):
		var spawned := director.spawn_one_around(enemy, _player.global_position, spawn_distance.x, spawn_distance.y)
		if spawned and _elite.button_pressed and director.data and director.data.elite:
			spawned.promote(director.data.elite)


## Llena la vida del jugador.
func heal() -> void:
	_player.health.heal(_player.health.get_maximum())


## Mata a todos los enemigos en juego (también al jefe).
func kill_all() -> void:
	var systems := _systems()
	if systems == null:
		return
	for enemy: Enemy in systems.director.swarm.get_active():
		if enemy.is_alive():
			enemy.health.take_damage(DamageInfo.create(enemy.health.get_maximum() * 10.0))


## Saca al jefe ya, delante del jugador.
func summon_boss() -> void:
	var systems := _systems()
	if systems == null:
		return
	var forward := -_player.global_basis.z
	systems.encounter.summon(_player.global_position + Vector3(forward.x, 0.0, forward.z).normalized() * boss_distance)


func _systems() -> RunSystems:
	return get_tree().get_first_node_in_group(RunSystems.GROUP) as RunSystems


func _spin_row(grid: GridContainer, title: String, maximum: float, step: float) -> SpinBox:
	grid.add_child(make_label(title))
	var spin := SpinBox.new()
	spin.max_value = maximum
	spin.step = step
	spin.allow_greater = false
	grid.add_child(spin)
	return spin


## Una fila con la lista de [param options] (por su id) y un botón que llama a [param action].
func _pick_row(title: String, options: Array[Resource], action: Callable) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_child(make_label(title))
	var pick := OptionButton.new()
	pick.focus_mode = Control.FOCUS_NONE
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for option: Resource in options:
		pick.add_item(String(option.get(&"id") as StringName))
	row.add_child(pick)
	row.add_child(make_button("go", action))
	add_child(row)
	return pick


static func _picked(pick: OptionButton, options: Array[Resource]) -> Resource:
	return options[pick.selected] if pick.selected >= 0 and pick.selected < options.size() else null

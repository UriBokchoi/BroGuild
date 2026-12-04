class_name ItemChoicePanel
extends ModalPanel
## Elegir un objeto pasivo (el círculo de setas, EventBus.item_choice_offered): pausa el juego, pide
## el cursor y muestra una carta por objeto y un botón para pedir otros por oro, cada vez más caro en
## la partida: el mismo precio que al subir de nivel, que sube con los dos ([member RunState.rerolls]).
## Hay que elegir: Esc no la salta. El elegido va a los objetos del jugador y su icono vuela desde la
## carta hasta la barra de objetos (EventBus.upgrade_taken). Las cartas se reparten una tras otra.

## Adonde va el objeto elegido (los objetos del jugador; su Suerte ayuda al volver a tirar).
@export var inventory: PassiveInventory
## El oro del jugador (para volver a tirar).
@export var wallet: WalletComponent
## De dónde salen los objetos al volver a tirar (el del círculo de setas).
@export var pool: ItemPool
## De dónde sale el precio de volver a tirar: el de subir de nivel.
@export var level_up: LevelUpData
## Color con el que vuela un objeto sin rareza.
@export var plain_color: Color = Color.WHITE

## Azar de los objetos nuevos. Si no se asigna antes de entrar en el árbol, el flujo de apuestas de
## Rng.
var rng: RandomNumberGenerator


## Objetos que se enseñan ahora y los que pueden salir.
var _shown: Array[PassiveItemData] = []
var _catalog: Array[PassiveItemData] = []

@onready var _cards: HBoxContainer = %Cards
@onready var _reroll: Button = %Reroll


func _enter_tree() -> void:
	if not EventBus.item_choice_offered.is_connected(open):
		EventBus.item_choice_offered.connect(open)


func _ready() -> void:
	super()
	if rng == null:
		rng = Rng.stream(Rng.Stream.GAMBLE)
	if pool:
		_catalog = pool.load_catalog()
	_reroll.pressed.connect(reroll)


## Muestra [param items] para elegir uno. Sin objetos, nada.
func open(items: Array[PassiveItemData]) -> void:
	if items.is_empty():
		return
	_show(items)
	_set_open(true)


## Cambia los objetos por otros (distintos de los de ahora si quedan bastantes) a cambio de oro.
## Devuelve si pudo (sin oro suficiente, no).
func reroll() -> bool:
	if not is_open() or pool == null or wallet == null or not wallet.spend(current_reroll_cost()):
		return false
	RunState.rerolls += 1
	var fresh := _catalog.filter(func(item: PassiveItemData) -> bool: return not _shown.has(item))
	var catalog: Array[PassiveItemData] = []
	catalog.assign(fresh if fresh.size() >= _shown.size() else _catalog)
	var luck := inventory.stats.get_value(&"luck") if is_instance_valid(inventory) else 0.0
	_show(pool.roll_several(catalog, _shown.size(), luck, rng))
	return true


## Oro que cuesta volver a tirar ahora.
func current_reroll_cost() -> int:
	return level_up.reroll_cost_at(RunState.rerolls) if level_up else 0


## ¿Se puede volver a tirar ahora (hay con qué y oro suficiente)?
func can_reroll() -> bool:
	return not _reroll.disabled


## Se queda con [param item] y cierra.
func choose(item: PassiveItemData) -> void:
	var card := _card_of(item)
	var from := card.get_global_rect().get_center() if card else Vector2.ZERO
	if is_instance_valid(inventory):
		inventory.add(item)
	_set_open(false)
	if card:
		EventBus.upgrade_taken.emit(item, item.icon, item.rarity.color if item.rarity else plain_color, from)


## Cartas que muestra ahora (para tests).
func get_cards() -> Array[ItemChoiceCard]:
	var cards: Array[ItemChoiceCard] = []
	for child: Node in _cards.get_children():
		cards.append(child as ItemChoiceCard)
	return cards


func _card_of(item: PassiveItemData) -> ItemChoiceCard:
	for card: ItemChoiceCard in get_cards():
		if card.item == item:
			return card
	return null


func _show(items: Array[PassiveItemData]) -> void:
	_shown = items.duplicate()
	for card: Node in _cards.get_children():
		card.free()
	for index: int in items.size():
		var card := ItemChoiceCard.new(items[index], inventory.stats if is_instance_valid(inventory) else null)
		card.pressed.connect(choose.bind(items[index]))
		_cards.add_child(card)
		UiMotion.deal(card, UiMotion.DATA.deal_stagger * index)
	var cost := current_reroll_cost()
	_reroll.text = tr(&"ITEM_CHOICE_REROLL") % cost
	_reroll.disabled = pool == null or wallet == null or wallet.get_gold() < cost

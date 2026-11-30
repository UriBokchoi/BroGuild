class_name QuestsPanel
extends PanelContainer
## La pestaña «Misiones» del menú principal (también hace de logros), con dos pestañas: las pendientes
## (lo que desbloquean y lo que hay que hacer) y las completadas, de la última a la primera, con su
## fecha. Si hay cumplidas sin ver, arriba un aviso dice lo desbloqueado y se abre en las completadas,
## con esas marcadas «¡Nuevo!». Lo que aún no se ha desbloqueado de los tipos secretos (personajes,
## runas, objetos) sale como «???», con un candado; las armas se ven. «Volver» o Esc la cierran.

## Se cerró.
signal closed

@export var catalog: QuestCatalog
## Los tipos de contenido: si lo bloqueado de uno se oculta
## ([member ContentCategory.secret_while_locked]).
@export var content: ContentCatalog
## Icono de lo que aún es secreto.
@export var secret_icon: Texture2D
## Lado del icono de lo que desbloquea.
@export_range(16.0, 128.0, 1.0, "suffix:px") var icon_size: float = 44.0
## Transparencia del icono de lo que aún no se ha desbloqueado.
@export_range(0.0, 1.0, 0.05) var locked_icon_alpha: float = 0.45

var _showing_done: bool = false
var _tab_group := ButtonGroup.new()
## Las cumplidas sin ver al abrir (se marcan «¡Nuevo!» hasta que se cierra).
var _new: Array[StringName] = []

@onready var _notice: Label = %Notice
@onready var _pending_tab: Button = %PendingTab
@onready var _done_tab: Button = %DoneTab
@onready var _list: VBoxContainer = %List
@onready var _empty: Label = %Empty
@onready var _scroll: ScrollContainer = %Scroll
@onready var _back: Button = %Back


func _ready() -> void:
	_back.pressed.connect(close)
	_pending_tab.button_group = _tab_group
	_done_tab.button_group = _tab_group
	_pending_tab.pressed.connect(show_tab.bind(false))
	_done_tab.pressed.connect(show_tab.bind(true))
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(InputActions.PAUSE):
		close()
		get_viewport().set_input_as_handled()


## Muestra las misiones. Con cumplidas sin ver, avisa de lo desbloqueado y abre las completadas; ya
## quedan vistas.
func open() -> void:
	if Save.profile == null:
		Save.load_profile()
	_new = Save.profile.unseen_quests.duplicate()
	_notice.visible = not _new.is_empty()
	_notice.text = tr(&"QUESTS_UNLOCKED_NOTICE") % _new_rewards()
	Save.mark_quests_seen()
	show_tab(not _new.is_empty())
	UiMotion.reveal(self)
	_back.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	_new.clear()
	closed.emit()


## Enseña las completadas ([param done]) o las pendientes.
func show_tab(done: bool) -> void:
	_showing_done = done
	var pending := _quests(false)
	var completed := _quests(true)
	_pending_tab.text = tr(&"QUESTS_TAB_PENDING") % pending.size()
	_done_tab.text = tr(&"QUESTS_TAB_DONE") % completed.size()
	_pending_tab.set_pressed_no_signal(not done)
	_done_tab.set_pressed_no_signal(done)
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var shown := completed if done else pending
	for index: int in shown.size():
		_list.add_child(_row(shown[index], index % 2 == 1))
	_empty.text = &"QUESTS_EMPTY_DONE" if done else &"QUESTS_EMPTY_PENDING"
	_empty.visible = shown.is_empty()
	_scroll.scroll_vertical = 0


## ¿Enseña las completadas?
func is_showing_done() -> bool:
	return _showing_done


## El estado de cada misión que se ve, en orden («Pendiente», o la fecha en que se completó).
func get_states() -> PackedStringArray:
	return _texts_of(&"State")


## Lo que desbloquea cada misión que se ve, en orden, como se lee («???» lo secreto).
func get_reward_texts() -> PackedStringArray:
	return _texts_of(&"Rewards")


## Lo que dice el aviso de lo desbloqueado (vacío si no sale).
func get_notice() -> String:
	return _notice.text if _notice.visible else ""


func _texts_of(label_name: StringName) -> PackedStringArray:
	var texts := PackedStringArray()
	for row: Node in _list.get_children():
		texts.append((row.find_child(label_name, true, false) as Label).text)
	return texts


## Las misiones completadas ([param done], de la última a la primera) o las pendientes (en orden).
func _quests(done: bool) -> Array[QuestData]:
	var found: Array[QuestData] = []
	for quest: QuestData in catalog.quests:
		if Save.profile.has_completed(quest.id) == done:
			found.append(quest)
	if done:
		found.sort_custom(func(a: QuestData, b: QuestData) -> bool:
			return Save.profile.completed_at(a.id) > Save.profile.completed_at(b.id))
	return found


## Lo que desbloquearon las cumplidas sin ver, juntas («Martillo, Paladín»).
func _new_rewards() -> String:
	var names := PackedStringArray()
	for quest: QuestData in catalog.quests:
		if _new.has(quest.id):
			names.append(quest.reward_names())
	return ", ".join(names)


## Lo que desbloquea [param quest] como se lee: lo secreto de una pendiente, «???».
func _reward_text(quest: QuestData, done: bool) -> String:
	var names := PackedStringArray()
	for reward: Resource in quest.rewards:
		if reward:
			var shown := tr(reward.get(&"name_key") as StringName)
			names.append(tr(&"QUESTS_SECRET") if _is_hidden(reward, done) else shown)
	return (" %s " % tr(&"QUESTS_AND")).join(names)


func _is_hidden(reward: Resource, done: bool) -> bool:
	return not done and content != null and content.is_secret(reward)


func _row(quest: QuestData, alternate: bool) -> PanelContainer:
	var done := Save.profile.has_completed(quest.id)
	var row := RowParts.row(alternate)
	var layout := row.get_child(0) as HBoxContainer
	layout.add_child(_icon(quest, done))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(text)
	var rewards := RowParts.label(_reward_text(quest, done), &"StatNameLabel")
	rewards.name = "Rewards"
	text.add_child(rewards)
	text.add_child(RowParts.label(catalog.describe(quest, content, Save.profile), &"StatBaseLabel", true))
	var state := RowParts.label(_state_text(quest, done), &"StatModifiedLabel" if done else &"StatBaseLabel")
	state.name = "State"
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layout.add_child(state)
	return row


## El icono de lo primero que desbloquea: apagado si aún no, y un candado si es secreto.
func _icon(quest: QuestData, done: bool) -> TextureRect:
	var first: Resource = quest.rewards[0] if not quest.rewards.is_empty() else null
	var secret := first != null and _is_hidden(first, done)
	var texture := secret_icon if secret else (first.get(&"icon") as Texture2D if first else null)
	return RowParts.icon(texture, icon_size, 1.0 if done else locked_icon_alpha)


func _state_text(quest: QuestData, done: bool) -> String:
	if not done:
		return tr(&"QUESTS_PENDING")
	var when := Save.profile.completed_at(quest.id)
	var text := tr(&"QUESTS_DONE_AT") % DateText.format(when) if when > 0.0 else tr(&"QUESTS_DONE")
	return tr(&"QUESTS_NEW") % text if _new.has(quest.id) else text

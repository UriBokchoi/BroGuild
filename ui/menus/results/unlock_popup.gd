class_name UnlockPopup
extends Control
## El aviso de lo desbloqueado, encima de los resultados: un título dorado que late, una carta por
## cada cosa nueva (icono, tipo y nombre) que salta una tras otra, confeti y su sonido
## ([signal EventBus.unlocks_shown]). Se cierra con su botón, Intro, Esc o la tecla de reintentar (que
## esta vez no reintenta: solo cierra el aviso).

## Se cerró.
signal closed

## Cómo cae el confeti: segundos que dura cada trozo, gravedad, velocidad al salir (mínima y máxima,
## en px/s) y tamaño (en px).
const CONFETTI_LIFETIME := 2.5
const CONFETTI_GRAVITY := 420.0
const CONFETTI_SPEED := Vector2(80.0, 260.0)
const CONFETTI_SIZE := Vector2(4.0, 8.0)
## Cuánto sale de golpe (1: todo a la vez), lo que se abre al caer (grados) y lo que gira (grados/s).
const CONFETTI_BURST := 0.85
const CONFETTI_SPREAD := 35.0
const CONFETTI_SPIN := 360.0

## De qué tipo es cada cosa ([member ContentCategory.entry_key]).
@export var content: ContentCatalog
## Lado del icono de cada carta.
@export_range(16.0, 256.0, 1.0, "suffix:px") var icon_size: float = 96.0
## Ancho de cada carta.
@export_range(80.0, 600.0, 1.0, "suffix:px") var card_width: float = 200.0
## Segundos entre que salta una carta y la siguiente, y lo que tarda cada una en saltar.
@export_range(0.0, 2.0, 0.05, "suffix:s") var card_stagger: float = 0.2
@export_range(0.05, 2.0, 0.05, "suffix:s") var card_pop_time: float = 0.35
## Cuánto crece el título al latir y cuánto tarda cada latido.
@export_range(1.0, 2.0, 0.01) var pulse_scale: float = 1.08
@export_range(0.1, 5.0, 0.05, "suffix:s") var pulse_time: float = 0.7
## Oscuro del fondo, encima de los resultados.
@export var dim_color: Color = Color(0.0, 0.0, 0.0, 0.55)
## Colores del confeti.
@export var confetti_colors: Array[Color] = [
	Color(1.0, 0.82, 0.25), Color(0.35, 0.85, 0.4), Color(0.3, 0.6, 1.0), Color(1.0, 0.3, 0.3),
]
## Trozos de confeti de cada estallido.
@export_range(0, 500, 1) var confetti_amount: int = 160

var _title: Label
var _cards: HBoxContainer
var _ok: Button
var _confetti: CPUParticles2D
var _pulse: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = dim_color
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_confetti = _make_confetti()
	add_child(_confetti)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame := PanelContainer.new()
	frame.theme_type_variation = &"ChestPanel"
	center.add_child(frame)
	var column := VBoxContainer.new()
	column.theme_type_variation = &"MenuList"
	frame.add_child(column)
	_title = RowParts.label("RESULTS_UNLOCK_TITLE", &"VictoryLabel")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.theme_type_variation = &"CardRow"
	column.add_child(_cards)
	_ok = Button.new()
	_ok.text = "RESULTS_UNLOCK_OK"
	_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ok.pressed.connect(close)
	column.add_child(_ok)
	visible = false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var closes := event.is_action_pressed(&"ui_accept") or event.is_action_pressed(InputActions.PAUSE) \
		or event.is_action_pressed(InputActions.RETRY)
	if closes:
		close()
		get_viewport().set_input_as_handled()


## Enseña [param rewards] (lo recién desbloqueado). Sin nada, no se abre.
func show_unlocks(rewards: Array[Resource]) -> void:
	if rewards.is_empty():
		return
	for card: Node in _cards.get_children():
		card.free()
	for index: int in rewards.size():
		var card := _card(rewards[index])
		_cards.add_child(card)
		_pop(card, card_stagger * index)
	visible = true
	_title.pivot_offset = _title.size / 2.0
	if _pulse:
		_pulse.kill()
	_pulse = create_tween().set_loops()
	_pulse.tween_property(_title, ^"scale", Vector2.ONE * pulse_scale, pulse_time / 2.0).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(_title, ^"scale", Vector2.ONE, pulse_time / 2.0).set_trans(Tween.TRANS_SINE)
	_confetti.position = get_viewport_rect().size * Vector2(0.5, 0.0)
	_confetti.emission_rect_extents = Vector2(get_viewport_rect().size.x / 2.0, 1.0)
	_confetti.restart()
	_ok.grab_focus()
	EventBus.unlocks_shown.emit(rewards.size())


## Lo cierra (si estaba abierto).
func close() -> void:
	if not visible:
		return
	visible = false
	if _pulse:
		_pulse.kill()
	closed.emit()


## Nombres de lo que enseña, en orden (para tests).
func get_names() -> PackedStringArray:
	var names := PackedStringArray()
	for card: Node in _cards.get_children():
		names.append((card.find_child("Name", true, false) as Label).text)
	return names


## La carta de [param reward]: su icono, de qué tipo es y su nombre.
func _card(reward: Resource) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size.x = card_width
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)
	var icon := reward.get(&"icon") as Texture2D
	if icon:
		column.add_child(RowParts.icon(icon, icon_size))
	var category := content.category_of(reward) if content else null
	if category:
		var kind := RowParts.label(String(category.entry_key), &"StatGroupLabel")
		kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(kind)
	var title := RowParts.label(String(reward.get(&"name_key") as StringName), &"HeaderLabel", true)
	title.name = "Name"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	return card


## La carta salta (de nada a su tamaño, con rebote) tras [param wait] segundos.
func _pop(card: Control, wait: float) -> void:
	card.modulate.a = 0.0
	card.scale = Vector2.ZERO
	card.resized.connect(func() -> void: card.pivot_offset = card.size / 2.0)
	var tween := create_tween()
	tween.tween_interval(wait)
	tween.tween_property(card, ^"modulate:a", 1.0, 0.0)
	tween.tween_property(card, ^"scale", Vector2.ONE, card_pop_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _make_confetti() -> CPUParticles2D:
	var confetti := CPUParticles2D.new()
	confetti.emitting = false
	confetti.one_shot = true
	confetti.amount = maxi(confetti_amount, 1)
	confetti.lifetime = CONFETTI_LIFETIME
	confetti.explosiveness = CONFETTI_BURST
	confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	confetti.direction = Vector2.DOWN
	confetti.spread = CONFETTI_SPREAD
	confetti.gravity = Vector2(0.0, CONFETTI_GRAVITY)
	confetti.initial_velocity_min = CONFETTI_SPEED.x
	confetti.initial_velocity_max = CONFETTI_SPEED.y
	confetti.angular_velocity_min = -CONFETTI_SPIN
	confetti.angular_velocity_max = CONFETTI_SPIN
	confetti.scale_amount_min = CONFETTI_SIZE.x
	confetti.scale_amount_max = CONFETTI_SIZE.y
	# Cada trozo, de uno de los colores (sin mezclarlos).
	var offsets := PackedFloat32Array()
	for index: int in confetti_colors.size():
		offsets.append(float(index) / confetti_colors.size())
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = offsets
	colors.colors = PackedColorArray(confetti_colors)
	confetti.color_initial_ramp = colors
	return confetti

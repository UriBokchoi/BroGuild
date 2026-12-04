class_name SlotPanel
extends PanelContainer
## Los rodillos de la tragaperras en el HUD, sin pausar: giran (estirados, como borrosos), se paran
## uno tras otro en lo que salió (cada uno con un salto, un destello y su tic) y enseñan el premio un
## rato. Ganar destella en dorado y hace saltar monedas; el premio gordo, además, sacude el panel y
## echa confeti; perder (o una maldición) lo sacude y destella en rojo. Sin oro, solo el aviso.

## Segundos entre cambios de símbolo mientras gira un rodillo.
@export_range(0.01, 0.5, 0.01, "suffix:s") var flicker_interval: float = 0.06
## Segundos que se queda el resultado a la vista.
@export_range(0.1, 10.0, 0.1, "suffix:s") var linger: float = 2.5
## Lado de cada rodillo.
@export_range(16.0, 256.0, 1.0, "suffix:px") var reel_size: float = 72.0
## Lo que se estira el símbolo mientras gira y lo transparente que se ve.
@export_range(1.0, 3.0, 0.05) var spin_stretch: float = 1.3
@export_range(0.1, 1.0, 0.05) var spin_alpha: float = 0.7

@export_group("result")
## Resultados que son malos (nada, maldiciones, sin oro): sacuden en vez de celebrar.
@export var bad_keys: Array[StringName] = [
	&"SLOT_NOTHING", &"SLOT_NOT_ENOUGH_GOLD", &"SLOT_CURSE_FRAILTY", &"SLOT_CURSE_ELITES",
]
## Destello al ganar y al perder.
@export var win_color: Color = Color(1.0, 0.85, 0.35)
@export var lose_color: Color = Color(1.0, 0.35, 0.3)
## Monedas que saltan al ganar y con el premio gordo, y el confeti del premio gordo.
@export_range(0, 200, 1) var win_coins: int = 14
@export_range(0, 400, 1) var jackpot_coins: int = 45
@export_range(0, 400, 1) var jackpot_confetti: int = 90
## Lo fuerte que salen las monedas del premio gordo y lo que se sacude el panel con él.
@export_range(0.5, 3.0, 0.05) var jackpot_power: float = 1.4
@export_range(0.0, 4.0, 0.05) var jackpot_shake: float = 1.5

var _data: SlotMachineData
var _results: Array[SlotSymbol] = []
var _elapsed: float = 0.0
var _flicker: float = 0.0
var _hide_left: float = 0.0
## Rodillos que ya se han parado en esta tirada.
var _stopped: int = 0
## Azar de los símbolos que pasan (solo visual).
var _rng: RandomNumberGenerator

@onready var _reels: HBoxContainer = %Reels
@onready var _result: Label = %SlotResult


func _enter_tree() -> void:
	if not EventBus.slot_spun.is_connected(show_spin):
		EventBus.slot_spun.connect(show_spin)
		EventBus.slot_resolved.connect(show_result)


func _ready() -> void:
	_rng = Rng.stream(Rng.Stream.COSMETIC)
	visible = false
	set_process(false)


## Empieza a girar los rodillos de [param data] hasta parar en [param results].
func show_spin(data: SlotMachineData, results: Array[SlotSymbol]) -> void:
	_data = data
	_results = results
	_elapsed = 0.0
	_flicker = 0.0
	_hide_left = 0.0
	_stopped = 0
	_build_reels(results.size())
	for reel: Node in _reels.get_children():
		_blur(reel.get_child(0) as TextureRect, true)
	_reels.visible = true
	_result.visible = false
	UiMotion.reveal(self)
	set_process(true)


## Muestra el resultado [param text_key] (con [param value] si lleva [code]%d[/code]).
func show_result(text_key: StringName, value: float, jackpot: bool) -> void:
	var text := tr(text_key)
	_result.text = text % roundi(value) if text.contains("%d") else text
	_result.theme_type_variation = &"SlotJackpotLabel" if jackpot else &"SlotResultLabel"
	_result.visible = true
	if _data == null:
		# Sin tirada (no había oro): solo el aviso.
		_reels.visible = false
	UiMotion.reveal(self)
	_hide_left = linger
	set_process(true)
	_celebrate(text_key, jackpot)


## ¿Sigue girando algún rodillo?
func is_spinning() -> bool:
	return _data != null and _elapsed < _data.total_time()


## Símbolos que se ven ahora en los rodillos.
func get_shown() -> Array[Texture2D]:
	var shown: Array[Texture2D] = []
	for reel: Node in _reels.get_children():
		shown.append((reel.get_child(0) as TextureRect).texture)
	return shown


func _process(delta: float) -> void:
	if _data:
		_spin(delta)
	if _hide_left > 0.0:
		_hide_left -= delta
		if _hide_left <= 0.0:
			visible = false
			_data = null
			set_process(false)


func _spin(delta: float) -> void:
	_elapsed += delta
	_flicker -= delta
	var flicker := _flicker <= 0.0
	if flicker:
		_flicker = flicker_interval
	for index: int in _results.size():
		var reel := _reels.get_child(index) as Control
		var icon := reel.get_child(0) as TextureRect
		if _elapsed >= _data.spin_time + _data.reel_delay * index:
			icon.texture = _results[index].icon
			if index >= _stopped:
				_stop_reel(reel, icon)
		elif flicker:
			var symbol := _data.symbols.pick(_rng) as SlotSymbol
			icon.texture = symbol.icon


## Un rodillo se para: deja de estar borroso, salta, destella y hace tic.
func _stop_reel(reel: Control, icon: TextureRect) -> void:
	_stopped += 1
	_blur(icon, false)
	UiMotion.pop(reel)
	UiMotion.flash(reel)
	EventBus.reel_ticked.emit()


## El símbolo estirado y algo transparente (girando) o normal.
func _blur(icon: TextureRect, on: bool) -> void:
	icon.pivot_offset = icon.size / 2.0
	icon.scale = Vector2(1.0, spin_stretch) if on else Vector2.ONE
	icon.modulate.a = spin_alpha if on else 1.0


## Lo que se ve con el resultado: celebrar o lamentarlo.
func _celebrate(text_key: StringName, jackpot: bool) -> void:
	var center := size / 2.0
	if bad_keys.has(text_key):
		UiMotion.shake(self)
		UiMotion.flash(self, lose_color)
	elif jackpot:
		UiMotion.shake(self, jackpot_shake)
		UiMotion.flash(self, win_color)
		UiBursts.coins(self, center, jackpot_coins, jackpot_power)
		UiBursts.confetti(self, Vector2(center.x, 0.0), size.x, jackpot_confetti)
	else:
		UiMotion.flash(self, win_color)
		UiBursts.coins(self, center, win_coins)


func _build_reels(count: int) -> void:
	while _reels.get_child_count() < count:
		var reel := PanelContainer.new()
		reel.theme_type_variation = &"SlotReel"
		reel.custom_minimum_size = Vector2(reel_size, reel_size)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		reel.add_child(icon)
		_reels.add_child(reel)
	for index: int in _reels.get_child_count():
		(_reels.get_child(index) as Control).visible = index < count

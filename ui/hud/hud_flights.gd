class_name HudFlights
extends Control
## Lo que vuela por el HUD hasta su sitio. En el Día de paga, la moneda de cada enemigo, desde donde
## murió hasta el oro (EventBus.gold_banked). Al coger una mejora o un objeto, su icono, desde la carta
## hasta su ranura, con una estela (EventBus.upgrade_taken); al llegar, la ranura salta, destella y
## echa chispas del color de su rareza. Solo visual; sigue con el juego en pausa.

## Cuántos tamaños de curva distintos se alternan (para que no vuelen todas por el mismo sitio).
const BEND_STEPS := 4
## Lo que se abre la estela (grados) y lo que tarda cada chispa en apagarse.
const TRAIL_SPREAD := 180.0
const TRAIL_LIFETIME := 0.45
const TRAIL_SPEED := Vector2(10.0, 60.0)
const TRAIL_SIZE := Vector2(3.0, 6.0)

## Adónde van: el icono del oro, las armas y runas, y los objetos.
@export var gold_target: Control
@export var loadout: LoadoutBar
@export var passives: PassiveBar

@export_group("coins")
## La moneda: su textura, su lado al salir y al llegar, los segundos de vuelo y cuánto se curva.
@export var coin_texture: Texture2D
@export_range(4.0, 128.0, 1.0, "suffix:px") var coin_size: float = 26.0
@export_range(4.0, 128.0, 1.0, "suffix:px") var coin_end_size: float = 16.0
@export_range(0.05, 3.0, 0.05, "suffix:s") var coin_time: float = 0.6
@export_range(0.0, 800.0, 5.0, "suffix:px") var coin_bend: float = 140.0
## Monedas volando a la vez como mucho: con más muertes, el oro entra igual, sin moneda.
@export_range(1, 200, 1) var max_coins: int = 24
## Chispas al llegar, su color y cada cuánto como mucho (con muchas monedas, no en cada una).
@export_range(0, 50, 1) var coin_sparks: int = 6
@export var coin_color: Color = Color(1.0, 0.8, 0.25)
@export_range(0.0, 2.0, 0.01, "suffix:s") var coin_spark_interval: float = 0.15

@export_group("upgrades")
## El icono: su lado al salir y al llegar, los segundos de vuelo y cuánto se curva.
@export_range(8.0, 256.0, 1.0, "suffix:px") var upgrade_size: float = 84.0
@export_range(8.0, 256.0, 1.0, "suffix:px") var upgrade_end_size: float = 40.0
@export_range(0.05, 3.0, 0.05, "suffix:s") var upgrade_time: float = 0.65
@export_range(0.0, 800.0, 5.0, "suffix:px") var upgrade_bend: float = 180.0
## Chispas al llegar y de la estela.
@export_range(0, 200, 1) var upgrade_sparks: int = 26
@export_range(0, 200, 1) var trail_amount: int = 40

var _coins_flying: int = 0
var _idle_coins: Array[TextureRect] = []
## Vuelos lanzados (para alternar la curva).
var _launched: int = 0
var _last_spark: float = -INF


func _enter_tree() -> void:
	if not EventBus.gold_banked.is_connected(_on_gold_banked):
		EventBus.gold_banked.connect(_on_gold_banked)
		EventBus.upgrade_taken.connect(_on_upgrade_taken)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Monedas volando ahora.
func coins_flying() -> int:
	return _coins_flying


func _on_gold_banked(at: Vector3, _amount: float) -> void:
	if _coins_flying >= max_coins or not is_instance_valid(gold_target) or not is_visible_in_tree():
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.is_position_behind(at):
		return
	var coin := _take_coin()
	_coins_flying += 1
	var lookup := func() -> Control: return gold_target
	var sizes := Vector2(coin_size, coin_end_size)
	_fly(coin, null, camera.unproject_position(at), lookup, sizes, coin_time, _bend(coin_bend), _land_coin.bind(coin))


func _on_upgrade_taken(item: Resource, icon: Texture2D, color: Color, from: Vector2) -> void:
	var lookup := _slot_lookup(item)
	if icon == null or not lookup.is_valid() or not is_visible_in_tree():
		return
	# Sin ranura donde caer (no está en el HUD), no vuela.
	var target: Control = lookup.call()
	if not is_instance_valid(target):
		return
	var flyer := _new_icon(icon)
	var trail := _make_trail(color)
	var sizes := Vector2(upgrade_size, upgrade_end_size)
	_fly(flyer, trail, from, lookup, sizes, upgrade_time, _bend(upgrade_bend), _land_upgrade.bind(flyer, trail, lookup, color))


## Hace volar [param flyer] (y [param trail], si lo hay) desde [param from] hasta el centro de lo que
## da [param lookup] (que puede moverse mientras), de [param sizes].x a [param sizes].y px, en
## [param seconds], curvándose [param bend] px; al llegar, [param landed].
func _fly(flyer: Control, trail: Node2D, from: Vector2, lookup: Callable, sizes: Vector2, seconds: float, bend: float, landed: Callable) -> void:
	_place(0.0, flyer, trail, from, lookup, sizes, bend)
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(_place.bind(flyer, trail, from, lookup, sizes, bend), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(landed)


## Lo pone a [param progress] (0–1) del camino: una curva que sale de [param from] y llega al centro
## del destino.
func _place(progress: float, flyer: Control, trail: Node2D, from: Vector2, lookup: Callable, sizes: Vector2, bend: float) -> void:
	var target: Control = lookup.call()
	var to := _center_of(target) if is_instance_valid(target) else from
	var middle := (from + to) / 2.0 + (to - from).orthogonal().normalized() * bend
	var point := from.lerp(middle, progress).lerp(middle.lerp(to, progress), progress)
	flyer.size = Vector2.ONE * lerpf(sizes.x, sizes.y, progress)
	flyer.global_position = point - flyer.size / 2.0
	if trail:
		trail.global_position = point


func _land_coin(coin: TextureRect) -> void:
	_coins_flying -= 1
	coin.visible = false
	_idle_coins.append(coin)
	if not is_instance_valid(gold_target):
		return
	UiMotion.pop(gold_target)
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_spark >= coin_spark_interval:
		_last_spark = now
		UiBursts.sparks(self, _center_of(gold_target), coin_color, coin_sparks)


func _land_upgrade(flyer: TextureRect, trail: CPUParticles2D, lookup: Callable, color: Color) -> void:
	flyer.queue_free()
	# La estela deja de salir y se borra cuando se apagan las últimas chispas.
	trail.emitting = false
	get_tree().create_timer(trail.lifetime, true).timeout.connect(trail.queue_free)
	var target: Control = lookup.call()
	if not is_instance_valid(target):
		return
	UiMotion.pop(target)
	UiMotion.flash(target, color)
	UiBursts.sparks(self, _center_of(target), color, upgrade_sparks)


## Cómo encontrar la ranura de [param item]: en las armas y runas o en los objetos (vacío si no va a
## ninguna).
func _slot_lookup(item: Resource) -> Callable:
	if item is ItemData and is_instance_valid(loadout):
		var weapon_or_rune := item as ItemData
		return func() -> Control: return loadout.slot_of(weapon_or_rune)
	if item is PassiveItemData and is_instance_valid(passives):
		var passive := item as PassiveItemData
		return func() -> Control: return passives.slot_of(passive)
	return Callable()


## Una moneda sin usar (o una nueva).
func _take_coin() -> TextureRect:
	var coin: TextureRect
	if _idle_coins.is_empty():
		coin = _new_icon(coin_texture)
	else:
		coin = _idle_coins.pop_back()
	coin.visible = true
	return coin


func _new_icon(texture: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	return icon


## Chispas de [param color] que se quedan atrás mientras vuela.
func _make_trail(color: Color) -> CPUParticles2D:
	var trail := CPUParticles2D.new()
	trail.process_mode = Node.PROCESS_MODE_ALWAYS
	trail.local_coords = false
	trail.amount = maxi(trail_amount, 1)
	trail.lifetime = TRAIL_LIFETIME
	trail.spread = TRAIL_SPREAD
	trail.gravity = Vector2.ZERO
	trail.initial_velocity_min = TRAIL_SPEED.x
	trail.initial_velocity_max = TRAIL_SPEED.y
	trail.scale_amount_min = TRAIL_SIZE.x
	trail.scale_amount_max = TRAIL_SIZE.y
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(color.lightened(0.4), 1.0), Color(color, 0.0)])
	trail.color_ramp = fade
	trail.emitting = trail_amount > 0
	# Detrás del icono.
	add_child(trail)
	move_child(trail, 0)
	return trail


## Cuánto se curva el siguiente vuelo: a un lado y a otro, y cada vez algo distinto.
func _bend(amount: float) -> float:
	_launched += 1
	var side := 1.0 if _launched % 2 == 0 else -1.0
	return side * amount * (0.5 + 0.5 * float(_launched % BEND_STEPS) / (BEND_STEPS - 1))


static func _center_of(control: Control) -> Vector2:
	return control.get_global_rect().get_center()

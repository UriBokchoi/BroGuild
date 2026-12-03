class_name AbilitySlot
extends VBoxContainer
## La habilidad en el HUD, abajo a la derecha: su icono en un círculo que se va llenando mientras se
## recarga (en gris) y, lista, se enciende, late y echa chispas; debajo, la tecla o el botón que la
## lanza. Sin números. Se entera por EventBus.ability_changed y ability_ready; sin habilidad, no se
## ve.

## Radio del círculo, grosor del aro y lado del icono.
@export_range(16.0, 128.0, 1.0, "suffix:px") var radius: float = 38.0
@export_range(1.0, 16.0, 0.5, "suffix:px") var ring_width: float = 6.0
@export_range(8.0, 128.0, 1.0, "suffix:px") var icon_size: float = 48.0
## Colores: el fondo, el aro mientras se recarga y lista, y el icono mientras se recarga.
@export var back_color: Color = Color(0.08, 0.09, 0.12, 0.85)
@export var charging_color: Color = Color(0.55, 0.6, 0.7)
@export var ready_color: Color = Color(1.0, 0.8, 0.3)
@export var charging_tint: Color = Color(0.4, 0.4, 0.45)
## Lista: cuánto crece al latir, cuántas veces por segundo y las chispas al quedar lista.
@export_range(0.0, 0.5, 0.01) var ready_pulse: float = 0.06
@export_range(0.1, 5.0, 0.1, "suffix:Hz") var pulse_rate: float = 1.2
@export_range(0, 100, 1) var ready_sparks: int = 24
## Puntos de cada círculo.
@export_range(8, 128, 1) var circle_points: int = 40

var _icon: Texture2D
var _charge: float = 0.0
var _time: float = 0.0

@onready var _ring: Control = %AbilityRing
@onready var _key: Label = %AbilityKey


func _enter_tree() -> void:
	# En _enter_tree para no perder el primer aviso, que llega en el _ready del jugador.
	if not EventBus.ability_changed.is_connected(show_ability):
		EventBus.ability_changed.connect(show_ability)
		EventBus.ability_ready.connect(_on_ready)
		EventBus.key_bindings_changed.connect(_show_key)


func _ready() -> void:
	_ring.custom_minimum_size = Vector2.ONE * radius * 2.0
	_ring.draw.connect(_draw_ring)
	_show_key()
	visible = _icon != null
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	var beat := 0.5 + 0.5 * sin(_time * pulse_rate * TAU)
	_ring.pivot_offset = _ring.size / 2.0
	_ring.scale = Vector2.ONE * (1.0 + ready_pulse * beat)


## Enseña la habilidad de [param icon] (sin icono, se esconde) a [param charge] de su recarga (1: lista).
func show_ability(icon: Texture2D, charge: float) -> void:
	_icon = icon
	_charge = charge
	visible = icon != null
	var charged := is_ready()
	set_process(charged and visible)
	if not charged and is_node_ready():
		_ring.scale = Vector2.ONE
	if is_node_ready():
		_ring.queue_redraw()


## ¿Está lista (el aro lleno)?
func is_ready() -> bool:
	return _icon != null and _charge >= 1.0


## La carga que enseña (0–1).
func get_charge() -> float:
	return _charge


func _draw_ring() -> void:
	var center := _ring.size / 2.0
	var ring_radius := radius - ring_width / 2.0
	_ring.draw_circle(center, radius, back_color)
	if is_ready():
		_ring.draw_arc(center, ring_radius, 0.0, TAU, circle_points, ready_color, ring_width, true)
	elif _charge > 0.0:
		var points := maxi(2, ceili(circle_points * _charge))
		_ring.draw_arc(center, ring_radius, -PI / 2.0, -PI / 2.0 + TAU * _charge, points, charging_color, ring_width, true)
	if _icon:
		var tint := Color.WHITE if is_ready() else charging_tint
		_ring.draw_texture_rect(_icon, Rect2(center - Vector2.ONE * icon_size / 2.0, Vector2.ONE * icon_size), false, tint)


func _show_key() -> void:
	if is_node_ready():
		_key.text = KeyBindings.label(InputActions.ABILITY)


## Lista otra vez: salta, destella y echa chispas.
func _on_ready() -> void:
	if not visible:
		return
	UiMotion.flash(_ring, ready_color)
	UiBursts.sparks(self, _ring.position + _ring.size / 2.0, ready_color, ready_sparks)

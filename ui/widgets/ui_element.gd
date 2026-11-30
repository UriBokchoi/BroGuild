class_name UiElement
extends Node
## Hace ajustable una parte de la interfaz ([member target], o su padre si no se dice) desde
## Opciones → Interfaz: le pone el tamaño, la opacidad y si se ve que dice el perfil que se usa
## ([member GameSettings.ui]) para la parte [member id] de [code]data/settings/ui_elements.tres[/code].
## Crece y encoge desde [member pivot], para que no se salga de su sitio. Oculto, solo se hace
## transparente (quien lo enseña o lo esconde sigue mandando). Va en un Control que no anime su
## escala ni su opacidad (si no, se pisarían).

const CATALOG := preload("res://data/settings/ui_elements.tres")

## La parte de la interfaz que es (su id en el catálogo).
@export var id: StringName = &""
## La parte (vacío: su padre). Así puede vivir fuera de contenedores que recorren a sus hijos.
@export var target: Control
## Desde dónde crece y encoge, en partes de su tamaño (0, 0: arriba a la izquierda; 0,5, 1: abajo en
## el centro).
@export var pivot: Vector2 = Vector2(0.5, 0.5)

var _target: Control


func _enter_tree() -> void:
	if not EventBus.interface_changed.is_connected(apply):
		EventBus.interface_changed.connect(apply)


func _ready() -> void:
	_target = target if target else get_parent() as Control
	if _target == null:
		push_error("UiElement «%s»: no tiene un Control que ajustar." % id)
		return
	_target.resized.connect(_place_pivot)
	apply()


## Le pone lo que diga el perfil que se usa.
func apply() -> void:
	if _target == null:
		return
	var data := CATALOG.find(id)
	var ui := Save.settings.ui if Save.settings else UiProfiles.new()
	var default_scale := data.default_scale if data else 1.0
	_place_pivot()
	_target.scale = Vector2.ONE * ui.get_scale(id, default_scale)
	var shown := ui.is_shown(id) or (data != null and not data.can_hide)
	_target.modulate.a = ui.get_opacity(id) if shown else 0.0


func _place_pivot() -> void:
	_target.pivot_offset = _target.size * pivot

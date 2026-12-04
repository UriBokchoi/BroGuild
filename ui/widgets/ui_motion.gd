class_name UiMotion
extends RefCounted
## Movimientos de la interfaz con tweens: un salto (un contador que sube), una aparición (un panel
## que se abre), un botón que crece con el ratón, una barra que llega a su valor sin saltos, una
## sacudida (algo que sale mal, o un premio gordo) y un destello (algo que se acaba de conseguir).
## Los tiempos viven en data/ui/motion.tres. Siguen con el juego en pausa.

## Metadatos donde cada control guarda su sacudida y su destello en marcha.
const SHAKE_META := &"ui_motion_shake"
const FLASH_META := &"ui_motion_flash"
## Dónde estaba antes de sacudirse, y cuánto se mueve en vertical respecto a lo que va de lado.
const SHAKE_ORIGIN := &"ui_motion_shake_origin"
const SHAKE_LIFT := 0.3

const DATA: UiMotionData = preload("res://data/ui/motion.tres")
## Metadato donde cada control guarda su tween de tamaño en marcha.
const TWEEN_META := &"ui_motion_tween"


## Salta: crece hasta [member UiMotionData.pop_scale] y vuelve a su tamaño, desde su centro.
static func pop(control: Control) -> Tween:
	var tween := _restart(control)
	control.scale = Vector2.ONE * DATA.pop_scale
	tween.tween_property(control, ^"scale", Vector2.ONE, DATA.pop_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


## Aparece: de transparente y algo más pequeño a como es, desde su centro.
static func appear(control: Control) -> Tween:
	var tween := _restart(control)
	control.scale = Vector2.ONE * DATA.appear_scale
	control.modulate.a = 0.0
	tween.set_parallel()
	tween.tween_property(control, ^"scale", Vector2.ONE, DATA.appear_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, ^"modulate:a", 1.0, DATA.appear_time)
	return tween


## Entra como una carta repartida: tras [param delay] segundos, de pequeña y transparente a como es,
## con un rebote.
static func deal(control: Control, delay: float) -> Tween:
	var tween := _restart(control)
	control.scale = Vector2.ONE * DATA.deal_scale
	control.modulate.a = 0.0
	tween.tween_interval(delay)
	tween.tween_property(control, ^"scale", Vector2.ONE, DATA.deal_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# La opacidad, en otro tween: si el ratón le cambia el tamaño antes de acabar, aparece igual.
	var fade := control.create_tween()
	fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_interval(delay)
	fade.tween_property(control, ^"modulate:a", 1.0, DATA.deal_time)
	return tween


## Entra de golpe: desde [member UiMotionData.slam_scale] veces su tamaño hasta el normal (un título).
static func slam(control: Control) -> Tween:
	var tween := _restart(control)
	control.scale = Vector2.ONE * DATA.slam_scale
	tween.tween_property(control, ^"scale", Vector2.ONE, DATA.slam_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


## Lo muestra con [method appear] si estaba oculto (si ya se veía, no hace nada).
static func reveal(control: Control) -> void:
	if control.visible:
		return
	control.visible = true
	if control.is_inside_tree():
		appear(control)


## Lleva el tamaño de [param control] a [param target] (1 = normal) en
## [member UiMotionData.hover_time]: un botón con el ratón encima, pulsado o soltado.
static func scale_to(control: Control, target: float) -> Tween:
	var tween := _restart(control)
	tween.tween_property(control, ^"scale", Vector2.ONE * target, DATA.hover_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tween


## Lleva [param bar] a [param value] en [member UiMotionData.bar_time] (sin saltos). Devuelve el tween.
static func slide(bar: Range, value: float) -> Tween:
	var tween := bar.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(bar, ^"value", value, DATA.bar_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tween


## Lo sacude de lado a lado, cada vez menos, y lo deja donde estaba. [param strength] multiplica
## [member UiMotionData.shake_pixels] (2: el doble).
static func shake(control: Control, strength: float = 1.0) -> Tween:
	# Si ya se sacudía, vuelve antes a su sitio: si no, se quedaría movido.
	if _kill(control, SHAKE_META):
		control.position = control.get_meta(SHAKE_ORIGIN)
	var origin := control.position
	control.set_meta(SHAKE_ORIGIN, origin)
	var tween := control.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	control.set_meta(SHAKE_META, tween)
	var step_time := DATA.shake_time / DATA.shake_steps
	for step: int in DATA.shake_steps:
		var reach := DATA.shake_pixels * strength * (1.0 - float(step) / DATA.shake_steps)
		var side := 1.0 if step % 2 == 0 else -1.0
		var lift := reach * SHAKE_LIFT * (1.0 if step % 3 == 0 else -1.0)
		tween.tween_property(control, ^"position", origin + Vector2(side * reach, lift), step_time)
	tween.tween_property(control, ^"position", origin, step_time)
	return tween


## Lo aclara de golpe (y, con [param tint], lo tiñe) y vuelve a su color en
## [member UiMotionData.flash_time]. Solo toca el color: su opacidad es de quien lo hace aparecer.
static func flash(control: Control, tint: Color = Color.WHITE) -> Tween:
	_kill(control, FLASH_META)
	var tween := control.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel()
	control.set_meta(FLASH_META, tween)
	var channels: Dictionary[String, float] = {"r": tint.r, "g": tint.g, "b": tint.b}
	for channel: String in channels:
		var path := NodePath("modulate:" + channel)
		control.set_indexed(path, channels[channel] * DATA.flash_brightness)
		tween.tween_property(control, path, 1.0, DATA.flash_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tween


## Corta el tween de [param meta] de [param control]; dice si había uno en marcha.
static func _kill(control: Control, meta: StringName) -> bool:
	if not control.has_meta(meta):
		return false
	var previous := control.get_meta(meta) as Tween
	if previous == null or not previous.is_valid():
		return false
	previous.kill()
	return true


## Corta el tween de tamaño de [param control] (si lleva uno), centra su pivote y le crea otro.
static func _restart(control: Control) -> Tween:
	if control.has_meta(TWEEN_META):
		var previous := control.get_meta(TWEEN_META) as Tween
		if previous and previous.is_valid():
			previous.kill()
	# Recién creado aún no tiene tamaño: su mínimo da el centro.
	var size := control.size if control.size != Vector2.ZERO else control.get_combined_minimum_size()
	control.pivot_offset = size / 2.0
	var tween := control.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	control.set_meta(TWEEN_META, tween)
	return tween

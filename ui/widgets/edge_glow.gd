class_name EdgeGlow
extends ColorRect
## El borde de la pantalla teñido de un color: nada en el centro y más hacia los bordes. Se deja fijo
## con set_glow (el aura de un power-up) o se enciende y se apaga solo con flash (una mejora muy rara).
## Ocupa todo su padre y no coge el ratón; sigue con el juego en pausa.

const SHADER := preload("res://vfx/juice/damage_vignette/damage_vignette.gdshader")

var _flash: Tween


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow := ShaderMaterial.new()
	glow.shader = SHADER
	glow.set_shader_parameter(&"strength", 0.0)
	material = glow


## Lo tiñe de [param glow_color] con [param strength] (0–1).
func set_glow(glow_color: Color, strength: float) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"color", glow_color)
	set_strength(strength)


func set_strength(strength: float) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"strength", clampf(strength, 0.0, 1.0))


## Cuánto se ve ahora (0–1).
func get_strength() -> float:
	return (material as ShaderMaterial).get_shader_parameter(&"strength")


## Se enciende de [param glow_color] con [param strength] y se apaga en [param seconds].
func flash(glow_color: Color, strength: float, seconds: float) -> Tween:
	if _flash:
		_flash.kill()
	set_glow(glow_color, strength)
	_flash = create_tween()
	_flash.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_flash.tween_method(set_strength, strength, 0.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return _flash

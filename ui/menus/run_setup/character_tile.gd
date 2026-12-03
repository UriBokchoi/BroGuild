class_name CharacterTile
extends Button
## Una casilla de la rejilla de personajes: su retrato con el borde de su color. Bloqueado, con
## candado y apagado (secreto, además, en silueta); sin personaje, la casilla del bro al azar (un
## dado). Se queda marcada la que se mira (las de la rejilla van en un mismo grupo).

## Estados que llevan el borde del color del personaje (al pasar por encima o marcada, el del tema).
const BORDER_STATES: Array[StringName] = [&"normal", &"disabled", &"focus"]

## El personaje (vacío: la casilla del bro al azar).
var character: CharacterData

var _icon: TextureRect


## [param data]: su personaje (o nada, el azar); [param picture]: su retrato; [param side]: su lado;
## bloqueado ([param locked]) o, además, secreto ([param secret]), con [param lock] encima.
func _init(data: CharacterData, picture: Texture2D, side: float, locked: bool = false, secret: bool = false, lock: Texture2D = null) -> void:
	character = data
	theme_type_variation = &"SmallButton"
	custom_minimum_size = Vector2.ONE * side
	toggle_mode = true
	disabled = locked
	_icon = _picture(picture, 0.0)
	if secret:
		_icon.modulate = Color.BLACK
	elif locked:
		_icon.modulate = Color(1.0, 1.0, 1.0, 0.35)
	if locked and lock:
		var padlock := _picture(lock, side * 0.3)
		padlock.modulate = Color(1.0, 1.0, 1.0, 0.85)


func _ready() -> void:
	if character:
		CardParts.color_border(self, character.color, BORDER_STATES)


## ¿Es la casilla del bro al azar?
func is_random() -> bool:
	return character == null


## Un dibujo que llena la casilla con su margen ([param inset] de más: el candado, más pequeño).
func _picture(texture: Texture2D, inset: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := roundi(CardParts.COLUMN_MARGIN * 0.5 + inset / 2.0)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, margin)
	add_child(picture)
	return picture

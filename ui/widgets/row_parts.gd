class_name RowParts
## Piezas de las filas de las listas de los menús (Bro-mejoras, Misiones): la fila con su fondo
## alterno, sus textos y su icono. Las cartas de elegir tienen las suyas ([CardParts]).


## Una fila con fondo ([code]StatRow[/code] o, si [param alternate], [code]StatRowAlt[/code]) y su
## contenido en línea; el contenido es [code]get_child(0)[/code].
static func row(alternate: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"StatRowAlt" if alternate else &"StatRow"
	var layout := HBoxContainer.new()
	layout.theme_type_variation = &"CardRow"
	panel.add_child(layout)
	return panel


## Un texto [param text_value] con el estilo [param variation]; con [param wrapped], parte las líneas.
static func label(text_value: String, variation: StringName, wrapped: bool = false) -> Label:
	var line := Label.new()
	line.text = text_value
	line.theme_type_variation = variation
	if wrapped:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return line


## El icono [param texture] en un cuadrado de [param size] de lado, centrado, con [param alpha] de
## opacidad.
static func icon(texture: Texture2D, size: float, alpha: float = 1.0) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.custom_minimum_size = Vector2.ONE * size
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.modulate.a = alpha
	return picture

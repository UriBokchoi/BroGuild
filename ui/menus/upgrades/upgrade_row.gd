class_name UpgradeRow
extends PanelContainer
## Una mejora permanente en la pestaña «Bro-mejoras»: icono, nombre y lo que hace, su nivel
## («Nivel 2/5»), lo que suma ahora y con el siguiente («+2 % → +3 %») y el botón de comprar con su
## precio. Avisa al pulsarlo (buy_pressed); comprar lo hace el panel.

## Se pulsó «Comprar».
signal buy_pressed(upgrade: MetaUpgradeData)

var upgrade: MetaUpgradeData

var _level: Label
var _value: Label
var _buy: Button


## [param data] en una fila (con el fondo alterno si [param alternate]), con su icono de
## [param icon_size] de lado y el botón de comprar de [param buy_width] de ancho.
func _init(data: MetaUpgradeData, alternate: bool, icon_size: float, buy_width: float) -> void:
	upgrade = data
	theme_type_variation = &"StatRowAlt" if alternate else &"StatRow"
	var layout := HBoxContainer.new()
	layout.theme_type_variation = &"CardRow"
	add_child(layout)
	layout.add_child(RowParts.icon(data.icon, icon_size))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(text)
	text.add_child(RowParts.label(data.name_key, &"StatNameLabel"))
	text.add_child(RowParts.label(data.description_key, &"StatBaseLabel", true))
	_level = RowParts.label("", &"StatBaseLabel")
	text.add_child(_level)
	_value = RowParts.label("", &"StatValueLabel")
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layout.add_child(_value)
	_buy = Button.new()
	_buy.theme_type_variation = &"SmallButton"
	_buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_buy.custom_minimum_size.x = buy_width
	_buy.pressed.connect(func() -> void: buy_pressed.emit(upgrade))
	layout.add_child(_buy)


## Lo pinta con el nivel comprado en [param profile] y si le llegan las monedas.
func refresh(profile: PlayerProfile) -> void:
	var level := profile.level_of(upgrade.id)
	var maxed := level >= upgrade.max_level()
	_level.text = tr(&"UPGRADES_LEVEL") % [level, upgrade.max_level()]
	if maxed:
		_value.text = upgrade.value_text(level)
		_buy.text = tr(&"UPGRADES_MAXED")
	else:
		var now := upgrade.value_text(level) if level > 0 else tr(&"UPGRADES_NONE")
		_value.text = tr(&"UPGRADES_NEXT") % [now, upgrade.value_text(level + 1)]
		_buy.text = tr(&"UPGRADES_BUY") % upgrade.cost_of(level + 1)
	_buy.disabled = not profile.can_buy(upgrade)


## El botón de comprar (tests y foco).
func get_buy_button() -> Button:
	return _buy


## Lo que suma ahora y con el siguiente, como se ve.
func get_value_text() -> String:
	return _value.text

class_name LevelCard
extends Button
## Una tarjeta de la fila de niveles: su nombre y cuántos niveles tiene (sus tiers) o «Próximamente»,
## apagada, si aún no existe. Se queda marcada la elegida (las de la fila van en un mismo grupo).

## El nivel.
var level: LevelData


## [param data]: su nivel; [param card_size]: su tamaño (crece si el nombre no cabe).
func _init(data: LevelData, card_size: Vector2) -> void:
	level = data
	theme_type_variation = &"CardButton"
	custom_minimum_size = card_size
	toggle_mode = true
	disabled = not level.is_available()
	var column := CardParts.column(self)
	CardParts.label(column, level.name_key, &"StatNameLabel")
	CardParts.label(column, _subtitle(), &"StatBaseLabel")
	CardParts.fit_height(self, column)


func _subtitle() -> String:
	if not level.is_available():
		return tr(&"LEVEL_CARD_SOON")
	return tr(&"LEVEL_CARD_TIERS") % maxi(level.tiers.size(), 1)

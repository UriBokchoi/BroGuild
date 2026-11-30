class_name UiElementCatalog
extends Resource
## Las partes de la interfaz que se pueden ajustar en Opciones → Interfaz, en el orden en que salen.
## Vive en [code]data/settings/ui_elements.tres[/code].

@export var elements: Array[UiElementData] = []


## La parte con id [param id], o [code]null[/code].
func find(id: StringName) -> UiElementData:
	for element: UiElementData in elements:
		if element.id == id:
			return element
	return null


## Las de la pantalla [param screen], en orden.
func on_screen(screen: UiElementData.Screen) -> Array[UiElementData]:
	var found: Array[UiElementData] = []
	for element: UiElementData in elements:
		if element.screen == screen:
			found.append(element)
	return found

class_name PageTabs
extends HBoxContainer
## Una fila de pestañas que enseña una página a la vez: una pestaña por cada página de [member pages]
## (cada hijo [Control], en su orden), titulada con su metadato [code]title_key[/code] (o su nombre).
## Para añadir una pestaña basta con añadir una página. Empieza en la primera.

## Se pasó a [param page].
signal page_changed(page: Control)

## Metadato de cada página con la clave de traducción de su título.
const TITLE_META := &"title_key"
## Metadato de cada pestaña con su página.
const PAGE_META := &"page"

## El contenedor de las páginas.
@export var pages: Container

var _group := ButtonGroup.new()
var _current: Control


func _ready() -> void:
	var all := get_pages()
	for page: Control in all:
		add_child(_make_tab(page))
	if not all.is_empty():
		show_page(all[0])


## Las páginas, en orden.
func get_pages() -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in pages.get_children():
		if child is Control:
			found.append(child)
	return found


## Las pestañas, en el orden de las páginas.
func get_tabs() -> Array[Button]:
	var tabs: Array[Button] = []
	for child: Node in get_children():
		if child is Button and child.has_meta(PAGE_META):
			tabs.append(child)
	return tabs


## La página que se ve ([code]null[/code] sin páginas).
func get_current() -> Control:
	return _current


## Enseña [param page], esconde las demás y marca su pestaña.
func show_page(page: Control) -> void:
	_current = page
	for candidate: Control in get_pages():
		candidate.visible = candidate == page
	for tab: Button in get_tabs():
		var tab_page: Control = tab.get_meta(PAGE_META)
		tab.set_pressed_no_signal(tab_page == page)
	page_changed.emit(page)


func _make_tab(page: Control) -> Button:
	var tab := Button.new()
	tab.theme_type_variation = &"SmallButton"
	tab.toggle_mode = true
	tab.button_group = _group
	var title: StringName = page.get_meta(TITLE_META, page.name)
	tab.text = title
	tab.set_meta(PAGE_META, page)
	tab.pressed.connect(show_page.bind(page))
	return tab

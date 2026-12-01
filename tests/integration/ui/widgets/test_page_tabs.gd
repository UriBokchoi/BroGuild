extends GutTest
## Pestañas de páginas: una pestaña por página (titulada con su metadato title_key o, sin él, con su
## nombre), empieza en la primera y, al pulsar otra, enseña solo esa página, marca su pestaña y avisa.

var _pages: VBoxContainer
var _tabs: PageTabs


func before_each() -> void:
	_pages = VBoxContainer.new()
	for page_name: String in ["First", "Second", "Third"]:
		var page := VBoxContainer.new()
		page.name = page_name
		_pages.add_child(page)
	_pages.get_child(0).set_meta(PageTabs.TITLE_META, &"OPTIONS_GROUP_AUDIO")
	add_child_autofree(_pages)
	_tabs = PageTabs.new()
	_tabs.pages = _pages
	add_child_autofree(_tabs)


func test_one_tab_per_page_with_its_title() -> void:
	var tabs := _tabs.get_tabs()
	assert_eq(tabs.size(), 3)
	assert_eq(tabs[0].text, "OPTIONS_GROUP_AUDIO", "de su metadato")
	assert_eq(tabs[1].text, "Second", "sin metadato, su nombre")


func test_starts_on_the_first_page() -> void:
	assert_eq(_tabs.get_current(), _pages.get_child(0))
	assert_true((_pages.get_child(0) as Control).visible)
	assert_false((_pages.get_child(1) as Control).visible)
	assert_true(_tabs.get_tabs()[0].button_pressed)


func test_pressing_a_tab_shows_only_its_page() -> void:
	watch_signals(_tabs)
	var third := _pages.get_child(2) as Control
	_tabs.get_tabs()[2].pressed.emit()
	assert_eq(_tabs.get_current(), third)
	for page: Control in _tabs.get_pages():
		assert_eq(page.visible, page == third, "%s" % page.name)
	assert_true(_tabs.get_tabs()[2].button_pressed)
	assert_false(_tabs.get_tabs()[0].button_pressed)
	assert_signal_emitted_with_parameters(_tabs, "page_changed", [third])

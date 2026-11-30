extends GutTest
## La ayuda de controles del HUD: al empezar enseña las teclas de ahora (moverse junto, luego cada
## acción) y se va sola; la versión del menú sale de project.godot.

const HudScene := preload("res://ui/hud/hud.tscn")


func test_shows_the_current_keys_and_then_leaves() -> void:
	var hud := HudScene.instantiate()
	var hint := hud.get_node(^"%ControlsHint") as ControlsHint
	hint.duration = 0.1
	hint.fade_time = 0.1
	add_child_autofree(hud)
	var rows := hint.get_rows()
	assert_eq(rows.size(), (hint.actions.size() + 1) * 2, "una fila de moverse y una por acción")
	assert_true(rows[0].contains(KeyBindings.label(&"move_forward")), "moverse, con sus teclas")
	assert_has(rows, KeyBindings.label(&"jump"))
	assert_has(rows, "ACTION_JUMP")
	assert_true(hint.visible)
	await wait_seconds(0.4)
	assert_false(hint.visible, "se va sola")


func test_the_version_comes_from_the_project() -> void:
	assert_false(VersionLabel.version().is_empty(), "project.godot tiene versión")
	var label := VersionLabel.new()
	add_child_autofree(label)
	assert_true(label.text.contains(VersionLabel.version()))

extends GutTest
## La versión del menú principal sale de project.godot.


func test_the_version_comes_from_the_project() -> void:
	assert_false(VersionLabel.version().is_empty(), "project.godot tiene versión")
	var label := VersionLabel.new()
	add_child_autofree(label)
	assert_true(label.text.contains(VersionLabel.version()))

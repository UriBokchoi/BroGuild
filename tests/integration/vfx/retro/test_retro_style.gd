extends GutTest
## RetroStyle: con un estilo pixelado dibuja el 3D a menos resolución (un píxel grande por cada
## tantos de la ventana); pone el grano a los materiales opacos que aparecen, no a los transparentes;
## al desactivarlo, o al irse, todo vuelve a como estaba.
## Trabaja sobre Save.settings, que aquí es una copia de prueba.

const StyleScene := preload("res://vfx/retro/retro_style.tscn")
const SETTINGS := preload("res://data/settings/settings.tres")
const RETRO := preload("res://data/vfx/retro.tres")

var _real_settings: GameSettings


func before_each() -> void:
	_real_settings = Save.settings
	Save.settings = GameSettings.create(SETTINGS)
	Save.settings.retro_style = &"ps1"


func after_each() -> void:
	Save.settings = _real_settings


func test_a_pixelated_style_draws_the_world_with_big_pixels() -> void:
	var style := _make()
	var expected := maxi(1, roundi(float(get_window().size.y) / RETRO.style(&"ps1").lines))
	assert_eq(style.pixel_size(), expected)
	assert_almost_eq(get_viewport().scaling_3d_scale, clampf(1.0 / expected, RetroStyle.MIN_3D_SCALE, 1.0), 0.001)
	assert_eq(style.visible, expected > 1, "la capa solo se ve si pixela")


func test_opaque_materials_get_the_grain_until_it_is_turned_off() -> void:
	var style := _make()
	var solid := StandardMaterial3D.new()
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh(solid)
	_mesh(glass)
	await wait_process_frames(2)
	assert_true(style.has_grain(solid))
	assert_eq(solid.albedo_texture, RETRO.grain_texture)
	assert_true(solid.uv1_world_triplanar, "pegado al mundo")
	assert_false(style.has_grain(glass), "lo transparente, sin grano")
	Save.settings.retro_style = &"off"
	EventBus.retro_style_changed.emit()
	assert_false(style.has_grain(solid))
	assert_null(solid.albedo_texture)
	assert_false(solid.uv1_triplanar)
	assert_eq(style.pixel_size(), 1)
	assert_almost_eq(get_viewport().scaling_3d_scale, 1.0, 0.001)


func test_leaving_gives_back_the_full_resolution() -> void:
	var style := StyleScene.instantiate() as RetroStyle
	add_child(style)
	var solid := StandardMaterial3D.new()
	_mesh(solid)
	style.apply()
	style.free()
	assert_almost_eq(get_viewport().scaling_3d_scale, 1.0, 0.001)
	assert_null(solid.albedo_texture)


func _make() -> RetroStyle:
	var style := StyleScene.instantiate() as RetroStyle
	add_child_autofree(style)
	return style


func _mesh(material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.material_override = material
	add_child_autofree(mesh)
	return mesh

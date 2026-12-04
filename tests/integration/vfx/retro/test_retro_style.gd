extends GutTest
## RetroStyle: con un estilo pixelado se ve el rectángulo de los píxeles grandes (un píxel grande por
## cada tantos de la ventana); el mundo lleva grano en sus materiales opacos (no en los
## transparentes) y lo nítido (un recogible) no lleva grano y marca el stencil; el rectángulo y los
## recogibles usan la misma marca. Al desactivarlo, o al irse, todo vuelve a como estaba.
## Trabaja sobre Save.settings, que aquí es una copia de prueba.

const StyleScene := preload("res://vfx/retro/retro_style.tscn")
const SETTINGS := preload("res://data/settings/settings.tres")
const RETRO := preload("res://data/vfx/retro.tres")
const SCREEN_SHADER := preload("res://vfx/retro/retro_screen.gdshader")
const CRISP_SHADERS: Array[Shader] = [
	preload("res://entities/pickups/gold_coin/gold_coin.gdshader"),
	preload("res://entities/pickups/xp_gem/xp_gem.gdshader"),
]

var _real_settings: GameSettings


func before_each() -> void:
	_real_settings = Save.settings
	Save.settings = GameSettings.create(SETTINGS)
	Save.settings.retro_style = &"ps1"


func after_each() -> void:
	Save.settings = _real_settings


func test_a_pixelated_style_shows_big_pixels() -> void:
	var style := _make()
	var expected := maxi(1, roundi(float(get_window().size.y) / RETRO.style(&"ps1").lines))
	assert_eq(style.pixel_size(), expected)
	assert_eq(style.screen.visible, expected > 1, "el rectángulo solo se ve si pixela")


func test_the_world_gets_grain_and_actors_stay_crisp() -> void:
	var style := _make()
	var world := StandardMaterial3D.new()
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var actor := StandardMaterial3D.new()
	add_child_autofree(_mesh(world))
	add_child_autofree(_mesh(glass))
	var pickup := Pickup.new()
	pickup.add_child(_mesh(actor))
	add_child_autofree(pickup)
	await wait_process_frames(2)
	assert_true(style.has_grain(world))
	assert_eq(world.albedo_texture, RETRO.grain_texture)
	assert_true(world.uv1_world_triplanar, "pegado al mundo")
	assert_false(style.has_grain(glass), "lo transparente, sin grano")
	assert_false(style.has_grain(actor), "lo nítido, sin grano")
	assert_true(style.is_crisp(actor))
	assert_eq(actor.stencil_flags, BaseMaterial3D.STENCIL_FLAG_WRITE)
	assert_eq(actor.stencil_reference, RetroMaterials.STENCIL_MARK)
	Save.settings.retro_style = &"off"
	EventBus.retro_style_changed.emit()
	assert_false(style.screen.visible)
	assert_null(world.albedo_texture)
	assert_false(world.uv1_triplanar)
	assert_eq(actor.stencil_mode, BaseMaterial3D.STENCIL_MODE_DISABLED, "deja el stencil como estaba")


func test_leaving_puts_the_materials_back() -> void:
	var style := StyleScene.instantiate() as RetroStyle
	add_child(style)
	var world := StandardMaterial3D.new()
	add_child_autofree(_mesh(world))
	style.apply()
	style.free()
	assert_null(world.albedo_texture)


func test_the_screen_and_the_crisp_shaders_share_the_mark() -> void:
	var mark := RetroMaterials.STENCIL_MARK
	assert_string_contains(SCREEN_SHADER.code, "compare_not_equal, %d;" % mark)
	for shader: Shader in CRISP_SHADERS:
		assert_string_contains(shader.code, "stencil_mode write, compare_always, %d;" % mark)


func _make() -> RetroStyle:
	var style := StyleScene.instantiate() as RetroStyle
	add_child_autofree(style)
	return style


func _mesh(material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.material_override = material
	return mesh

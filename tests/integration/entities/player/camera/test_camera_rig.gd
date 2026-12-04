extends GutTest
## CameraRig: sigue al objetivo, gira dentro de sus límites (con el ratón o con el stick derecho) y se
## aleja con el nivel.

const RigScene := preload("res://entities/player/camera/camera_rig.tscn")
const TARGET_YAW := 0.5

var _target: Node3D
var _rig: CameraRig


func before_each() -> void:
	_target = Node3D.new()
	_target.position = Vector3(3.0, 1.0, -2.0)
	_target.rotation.y = TARGET_YAW
	add_child_autofree(_target)
	_rig = RigScene.instantiate() as CameraRig
	_rig.target = _target
	add_child_autofree(_rig)


func test_starts_behind_the_target_at_pivot_height() -> void:
	var pivot := _target.global_position + Vector3.UP * _rig.data.pivot_height
	assert_true(_rig.global_position.is_equal_approx(pivot), "pivote sobre los pies del objetivo")
	assert_almost_eq(_rig.rotation.y, TARGET_YAW, 1e-6, "mira hacia donde mira el objetivo")
	assert_almost_eq(_rig.rotation.x, _rig.data.initial_pitch, 1e-6)


func test_level_moves_the_camera_away() -> void:
	var arm := _rig.get_node(^"%SpringArm3D") as SpringArm3D
	assert_almost_eq(arm.spring_length, _rig.data.distance_at(1), 1e-6)
	_rig.level = 100
	assert_almost_eq(arm.spring_length, _rig.data.distance_at(100), 1e-6)


func test_pitch_stays_within_limits() -> void:
	_rig.rotate_view(Vector2(0.0, -100000.0))
	assert_almost_eq(_rig.rotation.x, _rig.data.pitch_max, 1e-6, "ratón arriba: mira arriba hasta el tope")
	_rig.rotate_view(Vector2(0.0, 100000.0))
	assert_almost_eq(_rig.rotation.x, _rig.data.pitch_min, 1e-6, "ratón abajo: mira abajo hasta el tope")


func test_horizontal_motion_turns_by_sensitivity() -> void:
	_rig.rotate_view(Vector2(10.0, 0.0))
	var expected := TARGET_YAW - deg_to_rad(_rig.data.mouse_sensitivity) * 10.0
	assert_almost_eq(_rig.rotation.y, expected, 1e-6)


func test_fov_opens_when_the_target_goes_fast() -> void:
	var body := CharacterBody3D.new()
	add_child_autofree(body)
	body.velocity = Vector3(28.0, 0.0, 0.0)
	var rig := RigScene.instantiate() as CameraRig
	rig.target = body
	add_child_autofree(rig)
	var camera := rig.get_node(^"%Camera3D") as Camera3D
	await wait_process_frames(90)
	assert_almost_eq(camera.fov, rig.data.fov_at(28.0), 0.5, "se abre hasta el FOV de esa velocidad")
	assert_gt(camera.fov, rig.data.fov + 5.0)


func test_fov_stays_with_a_target_that_does_not_move() -> void:
	var camera := _rig.get_node(^"%Camera3D") as Camera3D
	await wait_process_frames(10)
	assert_almost_eq(camera.fov, _rig.data.fov, 1e-3)


func test_the_options_scale_and_invert_the_mouse() -> void:
	var settings := Save.settings
	var sensitivity := settings.mouse_sensitivity
	var invert := settings.invert_y
	settings.mouse_sensitivity = 2.0
	settings.invert_y = true
	var pitch := _rig.rotation.x
	_rig.rotate_view(Vector2(10.0, 0.0))
	var expected := TARGET_YAW - deg_to_rad(_rig.data.mouse_sensitivity) * 2.0 * 10.0
	assert_almost_eq(_rig.rotation.y, expected, 1e-6, "el doble de rápido")
	_rig.rotate_view(Vector2(0.0, -1.0))
	assert_lt(_rig.rotation.x, pitch, "ratón arriba con el eje invertido: mira abajo")
	settings.mouse_sensitivity = sensitivity
	settings.invert_y = invert


func test_the_right_stick_turns_the_view() -> void:
	var yaw := _rig.get_yaw()
	Input.action_press(InputActions.LOOK_RIGHT, 1.0)
	await wait_process_frames(5)
	Input.action_release(InputActions.LOOK_RIGHT)
	assert_lt(_rig.get_yaw(), yaw, "stick a la derecha: gira a la derecha")
	var pitch := _rig.rotation.x
	Input.action_press(InputActions.LOOK_UP, 1.0)
	await wait_process_frames(5)
	Input.action_release(InputActions.LOOK_UP)
	assert_gt(_rig.rotation.x, pitch, "stick arriba: mira arriba")

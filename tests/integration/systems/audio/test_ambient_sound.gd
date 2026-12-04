extends GutTest
## AmbientSound: el viento sube y baja con las rachas sin pasarse de su margen, cada llamada suena
## las veces seguidas que toque y, entre una y otra, espera lo que dice su AmbientData. Cada mapa del
## Brosque y la arena final tienen su fondo, con un viento que suena en bucle.

const MAPS: Array[String] = [
	"res://levels/brosque/brosque_map.tscn",
	"res://levels/brosque/brosque_autumn.tscn",
	"res://levels/brosque/brosque_winter.tscn",
	"res://levels/final_arena/final_arena.tscn",
]
const DATA_DIR := "res://data/audio/ambient"

var _cue: SoundCue


func before_each() -> void:
	_cue = SoundCue.new()
	_cue.stream = AudioStreamWAV.new()
	Sfx.reset()


func after_each() -> void:
	Sfx.reset()


func test_the_wind_stays_within_its_gusts() -> void:
	var data := _data()
	data.calls.clear()
	var sound := _sound(data)
	for step: int in 200:
		sound._process(0.25)
		var volume := sound.get_wind_volume_db()
		assert_between(volume, data.wind_volume_db - data.gust_depth_db, data.wind_volume_db + data.gust_depth_db)
	assert_null(Sfx.last_cue, "sin llamadas, nada más que el viento")


func test_a_call_repeats_and_then_waits() -> void:
	var data := _data()
	data.call_repeats = Vector2i(3, 3)
	data.call_interval = Vector2(10.0, 10.0)
	data.repeat_spacing = 0.2
	var sound := _sound(data)
	var played := 0
	# Hasta la primera llamada (10 s), luego sus tres veces (cada 0,2 s) y nada hasta la siguiente.
	for step: int in 130:
		Sfx.reset()
		sound._process(0.1)
		if Sfx.last_cue == _cue:
			played += 1
	assert_eq(played, 3, "tres veces seguidas y luego espera")


func test_each_map_has_its_ambience_with_a_looping_wind() -> void:
	for path: String in MAPS:
		var map := (load(path) as PackedScene).instantiate()
		var ambient := map.get_node_or_null(^"Ambient") as AmbientSound
		assert_not_null(ambient, "%s no tiene sonido de fondo" % path)
		if ambient:
			assert_not_null(ambient.data, "%s: sin AmbientData" % path)
		map.free()


func test_every_ambience_is_valid() -> void:
	for resource: Resource in ResourceDir.load_all(DATA_DIR, AmbientData):
		var data := resource as AmbientData
		var wind := data.wind as AudioStreamWAV
		assert_not_null(wind, "%s: sin viento" % data.resource_path)
		if wind:
			assert_ne(wind.loop_mode, AudioStreamWAV.LOOP_DISABLED, "%s: el viento no se repite" % data.resource_path)
		assert_true(data.call_interval.x > 0.0 and data.call_interval.x <= data.call_interval.y, data.resource_path)
		assert_true(data.call_repeats.x >= 1 and data.call_repeats.x <= data.call_repeats.y, data.resource_path)
		for cue: SoundCue in data.calls:
			assert_not_null(cue.stream, "%s: una llamada sin sonido" % data.resource_path)


func _data() -> AmbientData:
	var data := AmbientData.new()
	data.wind = AudioStreamWAV.new()
	data.wind_volume_db = -20.0
	data.gust_depth_db = 4.0
	data.gust_period = 3.0
	data.calls = [_cue]
	data.call_pitch_spread = 0.0
	return data


func _sound(data: AmbientData) -> AmbientSound:
	var sound := AmbientSound.new()
	sound.data = data
	add_child_autofree(sound)
	# Lo avanza el test, no el árbol.
	sound.set_process(false)
	return sound

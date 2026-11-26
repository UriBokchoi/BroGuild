class_name AmbientSound
extends Node
## Hace sonar el fondo de un mapa ([AmbientData]): el viento en bucle, con rachas que lo suben y lo
## bajan poco a poco, y las llamadas de vez en cuando (por [code]Sfx[/code]). Se para con la pausa.
## Sin pantalla (tests) lleva la cuenta pero el viento no suena.

## El ruido de las rachas rara vez pasa de ±0,5: por esto llega a ±1 (a toda la racha).
const GUST_NOISE_GAIN := 2.0

@export var data: AmbientData
## Bus del viento.
@export var bus: StringName = &"Effects"

var _wind: AudioStreamPlayer
var _gusts: FastNoiseLite
var _rng: RandomNumberGenerator
var _time: float = 0.0
## Segundos hasta la próxima llamada (o repetición).
var _wait: float = 0.0
var _call: SoundCue
var _call_pitch: float = 1.0
var _repeats_left: int = 0


func _ready() -> void:
	if data == null:
		set_process(false)
		return
	_rng = Rng.stream(Rng.Stream.COSMETIC)
	_wind = AudioStreamPlayer.new()
	_wind.bus = bus
	_wind.stream = data.wind
	_wind.volume_db = data.wind_volume_db
	add_child(_wind)
	if data.wind and DisplayServer.get_name() != "headless":
		_wind.play()
	_gusts = FastNoiseLite.new()
	_gusts.seed = _rng.randi()
	_gusts.frequency = 1.0 / data.gust_period
	_wait = _next_interval()


func _process(delta: float) -> void:
	_time += delta
	_wind.volume_db = get_wind_volume_db()
	_wait -= delta
	if _wait > 0.0 or data.calls.is_empty():
		return
	if _repeats_left <= 0:
		_call = data.calls[_rng.randi() % data.calls.size()]
		_call_pitch = 1.0 + _rng.randf_range(-data.call_pitch_spread, data.call_pitch_spread)
		_repeats_left = _rng.randi_range(data.call_repeats.x, maxi(data.call_repeats.y, data.call_repeats.x))
	Sfx.play(_call, _call_pitch)
	_repeats_left -= 1
	_wait = data.repeat_spacing if _repeats_left > 0 else _next_interval()


## Volumen del viento ahora: el suyo más la racha.
func get_wind_volume_db() -> float:
	return data.wind_volume_db + data.gust_depth_db * clampf(_gusts.get_noise_1d(_time) * GUST_NOISE_GAIN, -1.0, 1.0)


func _next_interval() -> float:
	return _rng.randf_range(data.call_interval.x, maxf(data.call_interval.y, data.call_interval.x))

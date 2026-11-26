class_name AmbientData
extends Resource
## El sonido de fondo de un mapa: un viento en bucle que sube y baja en rachas y, de vez en cuando,
## una llamada (un pájaro, un cuervo, el viento que silba) que se repite unas pocas veces seguidas.
## Lo hace sonar un [AmbientSound].

## El viento: un sonido en bucle (vacío: sin viento).
@export var wind: AudioStream
@export_range(-60.0, 12.0, 0.5, "suffix:dB") var wind_volume_db: float = -18.0
## Cuánto sube y baja el viento con las rachas (arriba y abajo).
@export_range(0.0, 24.0, 0.5, "suffix:dB") var gust_depth_db: float = 4.0
## Cuánto dura una racha, más o menos.
@export_range(0.5, 60.0, 0.5, "suffix:s") var gust_period: float = 7.0

@export_group("calls")
## Las llamadas: cada vez suena una al azar (vacío: ninguna).
@export var calls: Array[SoundCue] = []
## Segundos entre una llamada y la siguiente (x: como poco; y: como mucho).
@export var call_interval: Vector2 = Vector2(4.0, 12.0)
## Cuántas veces seguidas suena cada llamada (x: como poco; y: como mucho).
@export var call_repeats: Vector2i = Vector2i(1, 3)
## Segundos entre las repeticiones de una llamada.
@export_range(0.05, 3.0, 0.01, "suffix:s") var repeat_spacing: float = 0.2
## Cada llamada (con sus repeticiones) va a un tono al azar de ±esto: así parecen pájaros distintos.
@export_range(0.0, 0.5, 0.01) var call_pitch_spread: float = 0.15

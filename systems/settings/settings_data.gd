class_name SettingsData
extends Resource
## Cómo son las opciones del juego: qué buses de audio tienen volumen, los valores al estrenar el
## juego (también el idioma) y las resoluciones de ventana que se ofrecen. Los valores viven en
## [code]data/settings/settings.tres[/code]; aquí todo vale 0 o vacío a propósito.

## Buses de audio con control de volumen ([code]default_bus_layout.tres[/code]). En las opciones se
## llaman [code]OPTIONS_VOLUME_<BUS>[/code].
@export var volume_buses: Array[StringName] = []
## Volumen de cada bus al estrenar el juego (de 0 a 1).
@export_range(0.0, 1.0, 0.05) var default_volume: float = 0.0
## Cuánto cambia el volumen con cada paso del deslizador.
@export_range(0.01, 0.25, 0.01) var volume_step: float = 0.0
## VSync al estrenar el juego.
@export var default_vsync: bool = false
## Límites de fotogramas por segundo que se ofrecen, en orden (0 = sin límite).
@export var fps_limits: Array[int] = []
## Límite de FPS al estrenar el juego (0 = sin límite). Sin él, con el VSync quitado, el juego dibuja
## cientos de fotogramas por segundo y el ordenador va a tope sin que se note nada.
@export_range(0, 1000, 1) var default_fps_limit: int = 0
## Tamaños de ventana que se ofrecen (solo los que caben en la pantalla).
@export var resolutions: Array[Vector2i] = []
## Partidas que guarda la clasificación (las mejores).
@export_range(1, 200, 1) var leaderboard_size: int = 0
## Idioma al estrenar el juego (código de [TranslationServer]: [code]es[/code], [code]en[/code]…).
@export var default_locale: String = ""
## Temblor de pantalla al estrenar el juego (0 = nada, 1 = lo normal).
@export_range(0.0, 1.0, 0.05) var default_screen_shake: float = 0.0
## Sensibilidad del ratón al estrenar el juego (multiplica la de la cámara).
@export_range(0.2, 3.0, 0.05) var default_mouse_sensitivity: float = 0.0
## Sensibilidad del stick derecho del mando al estrenar el juego (multiplica la de la cámara).
@export_range(0.2, 3.0, 0.05) var default_stick_sensitivity: float = 0.0
## Vibración del mando al estrenar el juego (0 = nada, 1 = lo normal).
@export_range(0.0, 1.0, 0.05) var default_vibration: float = 0.0
## Acciones cuya tecla se puede cambiar en las opciones, en el orden en que salen. En las opciones se
## llaman [code]ACTION_<ACCIÓN>[/code]. Las demás (pausa, depuración) no se cambian ni se pueden
## asignar a otra.
@export var remappable_actions: Array[StringName] = []
## Si el aviso de «interactuar» flota encima de la cosa al estrenar el juego (si no, abajo).
@export var default_prompt_above: bool = false
## Estilo retro al estrenar el juego (el [code]id[/code] de un [RetroStyleData]).
@export var default_retro_style: StringName = &""

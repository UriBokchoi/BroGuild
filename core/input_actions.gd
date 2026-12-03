class_name InputActions
## Nombres de las acciones del InputMap. El código usa estas constantes, nunca
## cadenas sueltas. Las teclas y los botones del mando se asignan en Project Settings > Input Map
## (teclas físicas, para que no dependan de la distribución del teclado), no aquí.
## Una tecla con varios usos es UNA acción; cada estado decide qué significa.

const MOVE_FORWARD: StringName = &"move_forward"
const MOVE_BACK: StringName = &"move_back"
const MOVE_LEFT: StringName = &"move_left"
const MOVE_RIGHT: StringName = &"move_right"
## Salto; también doble salto, salto en pared, dash-jump, slide-jump y mantle.
const JUMP: StringName = &"jump"
const DASH: StringName = &"dash"
## Slide en el suelo; caída rápida en el aire.
const SLIDE: StringName = &"slide"
## Interactuar al pulsar; cobrar el bote al mantener.
const INTERACT: StringName = &"interact"
const SHOW_STATS: StringName = &"show_stats"
const PAUSE: StringName = &"pause"
## Muestra u oculta el panel de depuración (solo en builds de depuración).
const TOGGLE_DEBUG: StringName = &"toggle_debug"
## Reintentar en la pantalla de resultados (reinicio rápido).
const RETRY: StringName = &"retry"
## Mantener para apuntar con la cámara (clic derecho): las armas van a por lo que hay en la mira.
const AIM: StringName = &"aim"
## Fijar al jefe como objetivo o soltarlo (clic central).
const LOCK_TARGET: StringName = &"lock_target"
## Lanzar la habilidad del personaje (Q; LB en el mando).
const ABILITY: StringName = &"ability"
## Mirar con el stick derecho del mando (con el ratón se mira moviéndolo, sin acción).
const LOOK_LEFT: StringName = &"look_left"
const LOOK_RIGHT: StringName = &"look_right"
const LOOK_UP: StringName = &"look_up"
const LOOK_DOWN: StringName = &"look_down"

## Las de la interfaz de Godot que usa el juego: aceptar (Intro, Espacio, A del mando) y cancelar
## (Esc, B del mando).
const UI_ACCEPT: StringName = &"ui_accept"
const UI_CANCEL: StringName = &"ui_cancel"

## Todas las acciones propias del juego (sin las ui_* de Godot).
const ALL: Array[StringName] = [
	MOVE_FORWARD,
	MOVE_BACK,
	MOVE_LEFT,
	MOVE_RIGHT,
	JUMP,
	DASH,
	SLIDE,
	INTERACT,
	SHOW_STATS,
	PAUSE,
	TOGGLE_DEBUG,
	RETRY,
	AIM,
	LOCK_TARGET,
	ABILITY,
	LOOK_LEFT,
	LOOK_RIGHT,
	LOOK_UP,
	LOOK_DOWN,
]


## ¿Es «volver» en un menú? Esc (la pausa) o cancelar (B en el mando).
static func is_back(event: InputEvent) -> bool:
	return event.is_action_pressed(PAUSE) or event.is_action_pressed(UI_CANCEL)

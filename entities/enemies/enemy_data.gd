class_name EnemyData
extends Resource
## Un tipo de enemigo: nombre, escena (con su aspecto y sus componentes) y stats (su [HealthData] y
## su [EnemyStats]). Añadir un enemigo es crear su [code].tres[/code] en [code]data/enemies/[/code]
## (y su escena si se ve o se comporta distinto).

## Identificador estable (pool, guardado, desbloqueos del Archivo).
@export var id: StringName = &""
## Clave de traducción del nombre (p. ej. [code]ENEMY_SWARMER_NAME[/code]).
@export var name_key: StringName = &""
## Clave de traducción de la descripción.
@export var description_key: StringName = &""
## Icono (Archivo).
@export var icon: Texture2D
## Su color (el de su cuerpo): lo usan sus efectos, como el humo al morir.
@export var color: Color = Color.WHITE
## Escena del enemigo: su raíz es un [Enemy].
@export var scene: PackedScene
## Resources de stats del enemigo ([HealthData], [EnemyStats]…): las fuentes de su [StatsComponent].
@export var stat_sources: Array[Resource] = []
## Armas con las que ataca además de al tocar (el tirador, su disparo). Son [WeaponData] como las
## del jugador, pero apuntan a [code]player_hurtbox[/code]; viven en
## [code]data/enemies/weapons/[/code] para que no salgan en la armería ni al subir de nivel.
@export var weapons: Array[WeaponData] = []
## Bro-monedas (plateadas) que suelta al morir: las de los jefes y minibosses. Un élite suelta además
## las de [member BroCoinData.per_elite].
@export_range(0, 1000, 1) var bro_coins: int = 0
## Cuánto escala con la dificultad: los multiplicadores de las oleadas, elevados a esto. Con 1, como
## todos; con más, se hace fuerte más deprisa que los demás (un ×4 de vida, con 1,2, es ×5,3).
@export_range(0.5, 3.0, 0.05) var scaling_power: float = 1.0

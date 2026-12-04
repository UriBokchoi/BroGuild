extends Node
## Bus global de señales entre sistemas lejanos. Solo declara señales tipadas:
## nunca guarda estado ni tiene lógica. Quien emite y quien escucha no se conocen.

# Las señales se emiten desde otros scripts; sin esto, Godot avisa con
# UNUSED_SIGNAL en cada una.
@warning_ignore_start("unused_signal")

## Ha empezado una partida con la semilla indicada.
signal run_started(run_seed: int)
## La partida en curso ha terminado.
signal run_ended
## Empieza un nivel: sus mensajes de bienvenida (claves de traducción; el primero, el grande).
signal level_intro(text_keys: Array[StringName])
## Se pide reintentar la partida (pausa, resultados): lo atiende [Game]. Ver [RunFlow].
signal retry_requested
## Se pide volver al menú principal (pausa, resultados): lo atiende [Game]. Ver [RunFlow].
signal main_menu_requested
## Una interfaz pide ([param wants_cursor] = true) o suelta el cursor del ratón. Mientras alguna
## lo pida, el ratón no se captura (lo gestiona MouseCapture).
signal cursor_requested(requester: Object, wants_cursor: bool)
## Han cambiado las teclas o los botones (en las opciones), o se pasó del teclado al mando o al revés:
## los avisos que dicen una tecla la vuelven a leer.
signal key_bindings_changed
## Cambió la stamina del jugador (cargas actuales, que pueden ser fraccionarias, y máximo).
signal player_stamina_changed(charges: float, max_charges: int)
## Cambió la vida del jugador (actual y máxima).
signal player_health_changed(current: float, maximum: float)
## El jugador ha muerto.
signal player_died
## Un enemigo recibió un golpe de [param amount] (tras su defensa) en [param position], el punto
## donde mostrar los efectos (encima de su cabeza).
signal enemy_damaged(position: Vector3, amount: float, info: DamageInfo)
## A [param target] (su vida, [param health]) le dieron el golpe [param info], que le quitó
## [param amount]. Lo escuchan los efectos al golpear de los objetos ([OnHitEffects]).
signal enemy_hit(target: Node3D, health: HealthComponent, info: DamageInfo, amount: float)
## Cambió lo que el jugador puede hacer con «interactuar» (clave de traducción; vacía = nada).
signal interaction_prompt_changed(prompt_key: StringName)
## Cambió con qué se interactuaría ahora (un [Interactable]; null, nada): el aviso flota encima.
signal interaction_target_changed(target: Node3D)
## Cambió algo de la interfaz en las opciones (dónde sale el aviso de interactuar…).
signal interface_changed
## Cambió el estilo retro en las opciones (pixelado y grano del mundo 3D).
signal retro_style_changed
## Una tragaperras empezó a girar: sus datos (símbolos y ritmo) y lo que va a salir en cada rodillo.
signal slot_spun(data: SlotMachineData, results: Array[SlotSymbol])
## Una tragaperras dio su resultado (o no se pudo pagar): el texto (clave; si lleva [code]%d[/code],
## [param value]) y si fue jackpot.
signal slot_resolved(text_key: StringName, value: float, jackpot: bool)
## Se abrió un cofre (los cofres lo cuentan para subir su coste; lo que sale llega por
## [signal item_revealed]).
signal chest_opened
## Sale un objeto pasivo (de un cofre, del jefe): el HUD revela [param item] durante
## [param reveal_time] segundos y luego llega al jugador.
signal item_revealed(item: PassiveItemData, reveal_time: float)
## Los resultados enseñan [param count] cosas recién desbloqueadas (el aviso llamativo).
signal unlocks_shown(count: int)
## No se pudo abrir un cofre: falta oro (cuesta [param cost]).
signal chest_denied(cost: int)
## Murió [param enemy] (aún en su sitio, con su tipo y sus stats): botín, experiencia, Archivo…
signal enemy_died(enemy: Enemy)
## Salió un enemigo (del pool, ya en su sitio): empieza a salir del suelo.
signal enemy_spawned(enemy: Enemy)
## Un enemigo empezó a hundirse para desaparecer (al cambiar de mapa): no muere ni cuenta.
signal enemy_vanished(enemy: Enemy)
## El jugador rompió un rompible (calavera, bolsita…) de [param data] en [param at].
signal breakable_broken(data: BreakableData, at: Vector3)
## Se recogió un recogible que da [param reward] (p. ej. [code]experience[/code]) por [param amount].
signal pickup_collected(reward: StringName, amount: float)
## El oro de un enemigo muerto en [param at] entró directo, sin moneda que recoger (en el Día de
## paga): su moneda vuela por el HUD hasta el oro.
signal gold_banked(at: Vector3, amount: float)
## Se cogió [param item] (un arma, una runa o un objeto) desde [param from] (su carta, en la pantalla):
## su [param icon] vuela hasta su ranura del HUD y todo brilla de [param color] (el de su rareza).
signal upgrade_taken(item: Resource, icon: Texture2D, color: Color, from: Vector2)
## La habilidad del jugador ([param icon]; sin icono, no tiene) va por [param charge] de su recarga
## (1: lista). Avisa a cada paso mientras se recarga.
signal ability_changed(icon: Texture2D, charge: float)
## El jugador lanzó su habilidad ([param ability_id]).
signal ability_used(ability_id: StringName)
## Un golpe fuerte del jugador que hace temblar la cámara [param trauma] (el porrazo, la nova).
signal player_blast(trauma: float)
## Algo pide aturdir a [param enemy] [param seconds] (el porrazo del Bárbaro): lo atiende el
## [EnemySwarm].
signal enemy_stun_requested(enemy: Enemy, seconds: float)
## La habilidad del jugador ya está lista otra vez (no al empezar).
signal ability_ready
## Cambió la experiencia del jugador ([param current] de [param needed]) o su nivel.
signal player_xp_changed(current: float, needed: float, level: int)
## El jugador subió al nivel [param level].
signal player_leveled_up(level: int)
## Cambió el oro del jugador.
signal player_gold_changed(gold: float)
## Cambió la dificultad (la stat [code]difficulty[/code] del jugador; sube con el tiempo y con objetos).
signal difficulty_changed(difficulty: float)
## Cambió el nivel de un arma o runa del jugador: al conseguirla (1), al subirla y al perderla (0).
signal player_item_changed(item: ItemData, level: int, max_level: int)
## Cambió cuántas copias lleva el jugador de un objeto pasivo (0 = ya no lo lleva).
signal player_passive_changed(item: PassiveItemData, count: int)
## Cambiaron las ranuras abiertas del jugador (sin limitar a las que hay: eso lo hace [LevelUpData]).
signal player_slots_changed(weapon_slots: int, rune_slots: int)
## Pasó un segundo de la ronda: van [param seconds] y si ya pasó su duración ([param overtime]). Con
## [param seconds] negativo, no hay ronda en marcha.
signal run_clock_changed(seconds: float, overtime: bool)
## El jugador cogió una llave del jefe (en el Brosque, una tarjeta de socio).
signal boss_key_collected
## Cambió cuántas llaves del jefe lleva el jugador ([param keys]) de las que hacen falta
## ([param needed]) para invocarlo antes de tiempo.
signal boss_keys_changed(keys: int, needed: int)
## El portal del jefe pide sacarlo en [param at]: con [param forced], aunque falten llaves (se acabó
## la ronda).
signal boss_summon_requested(at: Vector3, forced: bool)
## Salió el jefe del nivel ([param name_key]: su nombre).
signal boss_spawned(name_key: StringName)
## Cambió la vida del jefe (actual y máxima).
signal boss_health_changed(current: float, maximum: float)
## Vencieron al jefe: se abre su portal (cruzarlo pasa el nivel). [param victory_key] es el título de la
## victoria, [param seconds] lo que duró la partida y [param bonus] el multiplicador del premio por
## rapidez.
signal boss_defeated(victory_key: StringName, seconds: float, bonus: float)
## Cambiaron las bro-monedas ganadas en la partida (al recoger una).
signal bro_coins_changed(coins: int)
## El portal del jefe se abrió (jefe vencido) en [param at]: cruzarlo pasa el nivel (la flecha lo
## señala).
signal boss_portal_opened(at: Vector3)
## El jugador cruzó el portal abierto del jefe.
signal level_exit_reached
## Se ganó la partida: se cruzó el portal del jefe, o se murió pasado el final de la ronda con el jefe
## ya vencido. [param victory_key] es el título de la victoria, [param seconds] lo que duró y
## [param bonus] el multiplicador del premio por rapidez (el del momento en que cayó el jefe).
signal run_won(victory_key: StringName, seconds: float, bonus: float)
## Empezó una fase de un nivel con tiers (también la primera): su nombre, su número (desde 0) y
## cuántas tiene la partida.
signal stage_started(name_key: StringName, index: int, count: int)
## Salió un miniboss ([param name_key]: su nombre; ver [MiniBossEncounter]).
signal mini_boss_spawned(name_key: StringName)
## Cambió la vida del miniboss (actual y máxima).
signal mini_boss_health_changed(current: float, maximum: float)
## Vencieron al miniboss [param name_key] (no termina el nivel).
signal mini_boss_defeated(name_key: StringName)
## Un texto breve en el HUD (un power-up recogido, una mejora): [param text_key] con sus valores
## [param args] (los que son claves también se traducen), del color [param color].
signal announced(text_key: StringName, args: Array, color: Color)
## Se piden [param count] elecciones de mejora como al subir de nivel, sin subir (la tragaperras).
signal upgrade_choice_requested(count: int)
## Una carta de la ruleta al subir de nivel pasó a la siguiente rareza (para el tic-tic).
signal upgrade_spin_ticked
## Viene una horda ([param horde]): sale en [param seconds] segundos.
signal horde_incoming(horde: HordeData, seconds: float)
## Una carta de la ruleta al subir de nivel se paró en [param rarity].
signal upgrade_revealed(rarity: Rarity)
## Se resolvió un doble o nada al subir de nivel: [param won] si la carta subió de rareza.
signal double_or_nothing_resolved(won: bool)
## Se paró el tiempo (los enemigos y sus disparos, quietos) o volvió a correr.
signal time_stop_changed(active: bool)
## Una mejora de movimiento soltó su golpe en [param at]: la onda del dash o la explosión de la caída
## rápida ([SynergyWave]), por la stat de su daño ([param damage_stat]).
signal synergy_released(damage_stat: StringName, at: Vector3)
## Se ofrece elegir uno de [param items] (el círculo de setas): lo atiende el [ItemChoicePanel].
signal item_choice_offered(items: Array[PassiveItemData])
## El Día de paga (el power-up) cambió: su multiplicador del oro de ahora y los segundos que le
## quedan. Con [param multiplier] 0, se acabó.
signal payday_changed(multiplier: float, seconds_left: float)
## Un power-up con tiempo ([param reward]: el de la bebida energética, el modo diablo) sigue: le quedan
## [param seconds_left] de [param total]. Con 0, se acabó.
signal power_up_timer(reward: StringName, seconds_left: float, total: float)
## Avanza un paso algo que gira en el HUD (un rodillo que para, la luz del cofre): el tic.
signal reel_ticked
## El jugador empezó o dejó de apuntar con el clic derecho (la mira del HUD).
signal aim_changed(aiming: bool)
## El jugador fijó a [param target] como objetivo con el clic central (null: lo soltó).
signal target_locked(target: Node3D)
## Una pesa-santuario se cargó: ofrece elegir una de estas mejoras de stats (las enseña el
## StatChoicePanel).
signal stat_choice_offered(offers: Array[StatOffer])
## Llegó un heraldo del Gremio a [param at] (la flecha lo señala).
signal herald_arrived(at: Vector3)
## El heraldo ofrece elegir uno de [param pacts] o rechazarlos: lo atiende el [PactPanel].
signal pact_offered(pacts: Array[PactData])
## Se selló un pacto (el elegido).
signal pact_sealed(pact: PactData)

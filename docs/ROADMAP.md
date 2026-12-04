# ROADMAP

- La tarea actual es la **primera casilla sin marcar**. Claude la marca `[x]` al terminarla.
- Cada hito acaba con algo jugable. **Hecho** = validación sin errores + lo he probado y me convence.
- Si una tarea es grande, se parte aquí en subtareas antes de empezarla.
- Los nombres del casino ya están adaptados a la temática medieval (GDD §11): botín, el Gremio, el tahúr, el torneo y «¿Retirarse o seguir?».

## Hito 0 — Cimientos
- [x] Proyecto Godot 4.7 (Forward+) con `.gitignore` y `.gitattributes`; git y GitHub funcionando (push y PR)
- [x] Comandos de Godot verificados y anotados en `CLAUDE.md`
- [x] Estructura de carpetas de `CLAUDE.md`
- [x] Autoloads tipados: `EventBus`, `RunState`, `Rng` (con semilla)
- [x] InputMap con todas las acciones del GDD y capas de física con nombre
- [x] GUT instalado con un test de ejemplo que pase
- [x] Escena de pruebas en gris: suelo, rampas, bordes, paredes y plataformas
- [x] `docs/DECISIONES.md` con las primeras decisiones

## Hito 1 — Movimiento (si no se siente bien, no se avanza)
- [x] `StatBlock` + `StatModifier` (con tests): los parámetros de movimiento se leen como stats, para que mejoras y personajes los modifiquen
- [x] Jugador (`CharacterBody3D`) y cámara en tercera persona con ratón (distancia que crece con el nivel, curva en datos; interpolación de física activada); Esc suelta el ratón (aún sin menú de pausa)
- [x] Máquina de estados + `data/player/movement.tres` (gana la primera acción; nada se cancela salvo con el dash)
- [x] Correr, saltar, coyote time, jump buffer y control aéreo
- [x] Panel de depuración con F3 (velocidad, estado, suelo/coyote y nivel de la cámara; cada sistema nuevo añade lo suyo), con las stats modificables como haría una mejora
- [x] Textos traducibles (CSV en `data/i18n/`, español e inglés) y `Theme` global, antes del primer HUD
- [x] Menú de pausa (Esc): continuar, opciones (aún sin función), reintentar y salir, con un panel fijo de todas las stats del jugador (con scroll)
- [x] Stamina por cargas + HUD mínimo
- [x] Dash (suelo y aire), picado (doble Shift en el aire sin dirección) y doble salto
- [x] Slide con pendientes y slide-jump
- [x] Dash-jump con ventana y aviso visual
- [x] Cancelar el dash con un slide (solo en el suelo), que sigue con la velocidad del dash
- [x] Salto en pared al estilo Deadlock (el primero gratis; encadenados sin tocar suelo, media carga)
- [x] Caída rápida (Ctrl en el aire)
- [x] Mantle (subir bordes a media altura; con Ctrl sale deslizando)
- [x] Sensación de velocidad: FOV dinámico, estela de dash, líneas de velocidad
- [x] Toque Deadlock: arranque progresivo, sprint tras unos segundos, velocidad mínima para el dash en el suelo, caída rápida con doble Ctrl (sustituye al picado de doble Shift) y slides encadenados al aterrizar con Ctrl

## Hito 2 — Combate en la zona de pruebas
- [x] Stats de combate y progresión del personaje en datos (vida, regeneración, defensa, esquiva, robo de vida, daño, crítico, velocidad de ataque, proyectiles, área, duración, retroceso, experiencia, fichas, suerte, radio de recogida), visibles en la pausa y en F3
- [x] Personajes en datos: stats básicas comunes y cada personaje con sus diferencias (`data/characters/`; de momento solo el personaje base)
- [x] Vida, daño y muerte: `HealthComponent`, `HitboxComponent`, `HurtboxComponent` con las fórmulas del GDD (defensa, esquiva, crítico); hurtbox baja en el slide
- [x] Armas: `WeaponData` (stats del arma y mejoras por nivel) y base de arma automática (cadencia y objetivo); la espada (cuerpo a cuerpo)
- [x] Zona de práctica de combate en el gimnasio: teletransporte de ida y vuelta, muñecos (cuentan como enemigos, no mueren ni se mueven, muestran su DPS) y armería para equipar, quitar y cambiar de nivel las armas; números de daño (blancos, críticos amarillos y más grandes)
- [x] Enemigo cuerpo a cuerpo con `EnemyData`, steering simple y pooling; barra de vida en el HUD (la del jugador, hecha con «Vida, daño y muerte»); invocador de enemigos en la zona de práctica
- [x] Director de oleadas en la zona de pruebas (curva en datos) y escena de estrés con 300 y 500 enemigos y fps medidos (se repite al cerrar cada hito). Primera medición: 300 a 130 fps y 500 a 57 fps (RX 6800 XT, ver DECISIONES)
- [x] Experiencia: gemas atraídas por el radio de recogida, niveles con curva en datos (la cámara ya se aleja con el nivel); barra de experiencia y nivel arriba en el HUD
- [x] Subir de nivel: elegir 1 de 3 entre armas y runas nuevas o mejorarlas; 4 ranuras de armas y 4 de runas, nivel máximo 5
- [x] Runas: `RuneData` (modificadores por nivel) y las 5 iniciales: Fuerza (daño), Amplitud (área), Prisa (velocidad de ataque), Vigor (vida) y Multiplicidad (cantidad de proyectiles); también en la armería de práctica. Se hizo antes que «Subir de nivel», para que la elección tenga opciones
- [x] Bastón de mago (proyectiles que explotan al contacto con daño en área) y daga (proyectil rápido a un objetivo; sus mejoras pueden subir su rebote, que da todo el daño al enemigo más cercano dentro de una distancia máxima)
- [x] Segundo enemigo: el tirador, que se queda a distancia y dispara bolas de fuego lentas. Los enemigos pueden llevar armas desde sus datos (`EnemyData.weapons`), con el mismo sistema que las del jugador
- [x] Oro (antes «fichas»): cada enemigo lo suelta y vuela solo hacia el jugador al matarlo, sin pasar por encima; contador en el HUD
- [x] Gemas de experiencia por niveles: las que están juntas se funden en una de otro color con su valor sumado
- [x] Élites: cada enemigo tiene un % de salir élite (más grande, pega más, más vida y suelta más experiencia y oro)
- [x] Dificultad: ronda normal de 10 minutos; enemigos más fuertes con el tiempo y, desde el minuto 10, muy duros (hace falta buena build para aguantar); curva de experiencia del jugador ajustada a esa duración; reloj de la ronda en el HUD
- [x] Muerte, resultados y reinicio rápido: al morir, pantalla de resultados (tiempo, nivel, enemigos y élites derrotados, oro y daño) y «Reintentar» (R) en unos 0,2 s; HUD de experiencia, nivel, oro y tiempo
- [x] Personajes iniciales: Guerrero (espada), Mago (bastón) y Pícaro (daga), cada uno con sus diferencias de stats, su rasgo de movimiento y su habilidad pasiva (Aguante, Eco arcano y Letal); pedestales en la zona de combate para cambiar de personaje

## Hito 3 — Menús, flujo de partida y el Brosque
- [x] Aspecto de cada personaje: su color y sus piezas en el modelo (Guerrero: espada y escudo; Mago: bastón y sombrero; Pícaro: dos dagas), en el jugador y en los pedestales. Las piezas son assets reutilizables (`assets/models/props/`)
- [x] HUD de armas y runas: ranuras con su icono y su nivel; al empezar, 2 de cada abiertas y 2 bloqueadas (se desbloquearán más adelante). Las cartas de subir de nivel también llevan el icono
- [x] Opciones básicas (desde la pausa): volumen (general, música y efectos), resolución, pantalla completa y VSync, guardadas entre partidas (`Save`)
- [x] Escena raíz `Game` con el flujo de pantallas; `RunState` guarda personaje, nivel y semilla; «Salir» de la pausa vuelve al menú
- [x] Menú principal: Jugar, Opciones, Récords, Archivo (desactivado hasta su tarea) y Abandonar (cierra el juego). Jugar lleva a la selección de personaje y nivel
- [x] El Brosque v1 (gimnasio en el bosque, **generado al cargar, distinto en cada partida**): claro con pesas de piedra y bancos de tronco (y bienvenida en el HUD al empezar); paredes invisibles con un bosque grande detrás que tapa el borde (los enemigos salen solo dentro); mesetas con rampa; bosque low-poly de colores (generado, con MultiMesh). Los sistemas de partida van en `RunSystems`, común a todos los niveles. Jugar lo carga y las oleadas empiezan solas
- [x] Rompibles: calaveras (experiencia) y bolsitas (oro) repartidas por el nivel en sitios distintos cada partida (30 y 20 en el Brosque), que se rompen con E
- [x] Dificultad como stat del jugador: sube sola 1 por minuto y con objetos o runas; las oleadas (cantidad, enemigos, élites, vida y daño) van según ella y calaveras y bolsitas dan más con ella; indicador en el HUD
- [x] Recogibles del suelo: imán (atrae toda la experiencia), comida (cura un 25 %) y bomba (mata a los enemigos cercanos), que salen a veces de rompibles (3, 3 y 2 %) y élites (10, 15 y 10 %)
- [x] Probabilidad de botín (stat, 0,5 %; élites ×8 y rompibles ×12) que tira de una tabla ponderada (`WeightedTable`) de power-ups; nuevo power-up: bebida energética (más velocidad, velocidad de ataque y daño 10 s)
- [x] Tragaperras (GDD §5.3; adelantadas del Hito 7): 4 en el Brosque (claro y mesetas); 5 tiradas y revientan; coste en oro que sube con la dificultad y con cada uso; moneda, corazón, estrella y calavera con premio de pareja y de trío (oro, cura, mejoras gratis, maldición de −vida máxima u oleada de élites); rodillos en el HUD sin pausar y cámara lenta en el jackpot
- [x] Rarezas de las mejoras (común gris, rara verde, improbable azul, de leyenda amarilla y mítica roja) en datos: cada subida de nivel es una mejora tirada que toca de 1 a todas las stats del arma o runa, más fuerte cuanto más rara; borde de la carta del color de la rareza. Nivel máximo: armas 10, runas 20
- [x] Suerte (stat): cada entrada de una tabla ponderada gana peso con ella según su `luck_scaling`; las rarezas altas suben más (con 100, la mítica pasa del 1 al 3,7 %). La usan las cartas de subir de nivel y las mejoras gratis
- [x] Cofres y objetos pasivos: cofres por el nivel (5 en el suelo y 2 en mesetas del Brosque) que cuestan oro (sube con la dificultad y con cada cofre abierto) y dan un objeto pasivo con rareza (la Suerte ayuda), revelado en el HUD sin pausar; 15 objetos de cultura bro que se apilan, a la vista bajo las runas
- [x] Jefe del Brosque, el Ent-renador (un árbol entrenador personal): altar (hoy portal) al borde del claro que lo invoca con las 3 tarjetas de socio del mapa (las justas) o se activa solo al minuto 10; ataques Burpee (salto con onda), Series (embestidas) y Bro-tes (refuerzos) y rabia por debajo de la mitad de su vida; su barra y sus gritos en el HUD; vencerlo da oro × rapidez (×3 al empezar, ×1 desde el minuto 10) y un objeto de rareza alta, y pasa el nivel (pantalla de victoria «¡Brosque superado!»)
- [x] Taberna en el centro de la pared norte del Brosque (no se entra): cura la mitad de la vida por oro, cada vez más cara y más con la dificultad. Charquitos de agua con una flor por el suelo, de decorado
- [x] Círculo de setas (2 por el Brosque): elegir 1 de 3 objetos pasivos (la Suerte ayuda), una vez cada uno. 8 objetos medievales más (23 en total)
- [x] Récords: las 20 mejores partidas en local, por enemigos derrotados, con personaje, tiempo, nivel, mapa y resultado; en el menú principal y, al acabar, el puesto en los resultados
- [x] Selección de personaje: lista a la izquierda, modelo 3D en el centro, a la derecha (al pasar el ratón) nombre, stats, arma principal y habilidad pasiva
- [x] Selección de nivel (sustituye al panel de info al elegir personaje): el Brosque; la Torre del Mago y la Mazmorra salen como «próximamente» hasta que existan
- [x] Catálogo de contenido (`data/content.tres`) y `Save` con lo descubierto entre partidas (los desbloqueos de personajes y armas, en el Hito 8)
- [x] Archivo: personajes, armas, runas, objetos y enemigos; se descubren al jugar con el personaje, al conseguirlos o al derrotar al enemigo («?» y una pista mientras tanto); ficha con lo que hace cada uno

## Hito 4 — Apuestas v1
- [x] GDD adaptado a la temática medieval: botín, el Gremio, el tahúr, el torneo, «¿Retirarse o seguir?» y luz de antorchas
- [x] Ruleta de nivel: las cartas de mejora giran por las rarezas y se paran una tras otra (clic o Espacio para pararlas); «volver a tirar» por oro, 10 y ×1,5 cada vez en la partida
- [x] Doble o nada sobre la opción elegida: 50 % de subirla una rareza (más con Suerte) o perderla; la carta gira entre las dos rarezas
- [x] 3 mejoras con sinergia de movimiento, como objetos pasivos: Zapatillas en llamas (rastro de fuego al deslizarte), Bocina de estadio (onda al hacer dash) y Cinturón de campeón (explosión al caer)
- [x] Más armas en `.tres`: hacha arrojadiza (va y vuelve atravesando), nube de colonia (aura de pulsos) y martillo de guerra (cae sobre el grupo más denso)
- [x] Pantalla de estadísticas (Tab, mientras se mantiene y sin pausar), reutilizando la lista de stats de la pausa

## Hito 5 — Juice y look
- [x] Entorno según la dirección visual del GDD: sol de media tarde, cielo azul con horizonte cálido, niebla dorada, ACES, glow, SSAO y hierba con manchas (compartido por el Brosque y el menú)
- [x] Color propio por tipo de enemigo y por rareza: cada enemigo con el suyo (también en sus datos, `EnemyData.color`, para sus efectos), élites con brillo y rarezas iguales en cartas, cofres, HUD y Archivo
- [x] Feedback al golpear y al recibir: números de daño (Hito 2), temblor de pantalla, borde rojo y destello blanco (tras el Hito 3). Hit-stop descartado: el diseñador no quiere parones al golpear
- [x] Balanceo al andar y correr: el cuerpo rebota a cada paso y se mece, más cuanto más rápido vas
- [x] Partículas: humo al morir (del color del enemigo), chispas al golpear, restos al romper, destellos al abrir un cofre y polvo de las ondas de suelo (las monedas ya saltaban como botín)
- [x] Alcance de la nube de colonia: un dibujo en el suelo que gira despacio (como en Megabonk), en vez de la burbuja
- [x] Límite del mapa: un muro que solo se ve al acercarte
- [x] Power-ups con su efecto al cogerlos: la bomba, una explosión nuclear (destello, hongo y onda); el imán, la comida, la bebida energética y el reloj de arena, el suyo
- [x] Enemigos que aparecen con una animación: salen del suelo creciendo, con polvo (los jefes, más despacio y desde más hondo)
- [x] Hojitas que caen de las copas de los árboles al meterte dentro
- [x] Polvo pequeño a cada paso (con el aviso de pasos del balanceo). Lo último del hito, a petición del diseñador
- [x] UI animada: botones que crecen y se hunden, paneles que aparecen, contadores y casillas que saltan, experiencia que se llena suave y vida con rastro de lo perdido (los sonidos llegaron tras el Hito 3)
- [x] Rendimiento: 300+ enemigos a 60 fps (medido: 300 a 120 fps de media en el equipo de desarrollo)

## Hito 5b — Pulido tras las pruebas (2026-11-23)
Lo que salió al probar la partida; va antes que el resto de hitos.
- [x] Opciones: la resolución que se ve es la de verdad (en pantalla completa, la de la pantalla)
- [x] El tejado de la taberna choca (se podía atravesar subiendo encima)
- [x] Los jefes no hablan: fuera sus gritos
- [x] Barras de jefe más pequeñas y claras: nombre a la izquierda, vida en números («4530 / 5000») a la derecha y una barra fina
- [x] Barra de experiencia abajo, fina y minimalista
- [x] Ver tus stats al subir de nivel y al elegir un objeto
- [x] Elegir nivel: su objetivo (en el Brosque, vencer al Ent-renador) y una descripción con su lore
- [x] `docs/LORE.md`: el lore del juego en un archivo para leerlo y cambiarlo a mano (los textos del juego, con su clave en `data/i18n/strings.csv`, se apuntan ahí)
- [x] Hacha arrojadiza: gira tumbada (en horizontal) y es más grande (×1,7 y su filo, 1,2 m); crece con el área
- [x] Mejoras con el valor actual y el que queda (p. ej. «Daño 18 → 22»), para ver cuánto se gana: cartas de subir de nivel, de elegir objeto y revelado de cofres

## Hito 5c — Pulido tras las pruebas (2) (2026-11-24)
Lo que salió en la segunda tanda de pruebas; va antes que el resto.
- [x] Elegir nivel: primero se elige el nivel (clic), debajo su objetivo y su lore, y abajo «Jugar» encima de «Volver»
- [x] Estadísticas: solo las que se pueden mejorar (fuera las fijas), para que se vean las importantes
- [x] El rastro de fuego del slide escala con las stats del jugador
- [x] Optimizar: el ordenador va a tope jugando. Límite de FPS (de serie, 60), enemigos y objetos redondos con menos polígonos, bosque por trozos (un 83 % menos de triángulos)

## Hito 5d — Pedidos tras las pruebas (3) (2026-11-24)
- [x] Pesas de piedra que se activan como los santuarios de Megabonk: quedarse cerca 5 s (de base) da a elegir una de 3 mejoras de stats, con rarezas
- [x] Subir de nivel: con «Quedármela» y «Doble o nada» a la vista, el clic derecho deshace la elección y deja escoger otra carta
- [x] Árboles alrededor de los trolls de piedra (ahora están en un claro pelado)

## Hito 6 — Niveles
- [x] El Brosque más grande: paredes a 110 m (antes 80), casi el doble de área, con más piezas, rompibles y árboles en proporción
- [x] El Brosque: más detalle (decoración, variedad del suelo, props de gimnasio, sonido ambiente); la v1 llegó en el Hito 3. Lo último, el sonido de fondo de cada estación
- [x] Brosque: el miniboss Trolleador Cara a los 4:30 (barra propia bajo la del jefe, porrazo en área y salto) y dos trolls de piedra fuera de la pared este (guiño a El Hobbit); los jefes ya trepan por las pesas
- [ ] La Torre del Mago (su Nivel 1, en «La actualización de la Torre del Mago», abajo)
- [ ] La Mazmorra
- [x] Tiers de nivel: cada nivel tiene 3. Superar uno abre el siguiente en la selección de nivel; elegir el 2 es jugar el 1 y, al cruzar su portal, pasar al 2 conservando todo (y así con el 3). Más grande y más difícil cada uno. El Brosque: verano, otoño (130 m) e invierno (150 m), con sus colores y su clima y las mismas piezas
- [x] Tras el tier 3, la arena del jefe final (la misma para todos los niveles): solo el jefe, Mr. Brolympia; al vencerlo aparece el portal y ya es victoria, pero sigue la oleada infinita hasta morir o cruzarlo
- [x] Más dificultad, más experiencia y oro: los enemigos sueltan más cuanto más alta es
- [x] Detalles del Guerrero (yelmo, hombreras y cinturón) y del Pícaro (pañuelo y cinturón con bolsitas)
- Élites con afijos: descartados (2026-12-04), no convencen al diseñador

## Hito 7 — El torneo
- [x] Élites: todos tienen una probabilidad de soltar un cofre
- [x] Apuntar: mantener el clic derecho apunta con el ratón (las armas van a por lo que miras); el clic central fija al jefe como objetivo
- [x] Racha como power-up de 30 s, sin botín: matar seguido sube el multiplicador de oro, experiencia y Suerte; un golpe lo baja
- [x] Pactos del Gremio: un heraldo aparece cada 1000 enemigos derrotados y ofrece pactos (una maldición a cambio de un premio), que se pueden rechazar
- [x] Pactos: valores fijos y «volver a tirar» por oro (10, ×1,5 por uso en la partida), que trae otros pactos
- [x] Objetos con efectos además de stats: veneno con probabilidad al golpear, y más del estilo (Pre-entreno caducado: veneno; Cable pelado: rayo; Spray de frío: frena)

## Hito 8 — Cierre de partida y meta
- [x] Portal del jefe en lugar del altar: el jefe se invoca en él y, tras vencerlo, hay que cruzarlo para pasar el nivel. Al vencerlo, un texto lo explica y una flecha amarilla señala el portal unos 3 s
- [x] Pasado el minuto 10, con el jefe vencido, morir también cuenta como victoria
- [ ] Jefe de la Mazmorra (el del Brosque llegó en el Hito 3; el de la Torre, en su actualización)
- [ ] ¿Retirarse o seguir? y torneos siguientes
- [x] Resumen de partida (la pantalla de resultados)
- [x] Desbloqueos (personajes, armas, ventajas) y condiciones para conseguirlos (las misiones)
- [x] Más opciones (sensibilidad, remapeo)

## Mantenimiento (siempre)
- [x] Repaso del código para que se lea como escrito a mano: comentarios que expliquen el porqué en lo que no se entiende solo, comentarios de documentación más cortos y sin jerga (primera pasada: las cabeceras de clase de 97 scripts; la norma, en CLAUDE.md)

## Orden de trabajo acordado (2026-11-23)
1. Hito 5b (pulido tras las pruebas).
2. Del Hito 8: el portal del jefe y la victoria al morir tras el minuto 10.
3. Del Hito 5: colonia, límite del mapa, power-ups y aparición de enemigos.
4. Hito 5c (segunda tanda de pruebas): elegir nivel, stats importantes, fuego del slide y optimizar.
5. Del Hito 5: las hojas de los árboles.
6. Del Hito 6: el Brosque más grande.
7. Del Hito 7: objetos con efectos.
8. Polvo de los pasos (Hito 5) y repaso del código.
9. Hito 5d: pesas que activan mejoras, deshacer la elección con clic derecho y árboles en los trolls.
10. Hito 7 (2026-11-24): cofres de élite, apuntar y fijar al jefe, racha como power-up y pactos con el heraldo. Los afijos y los tiers, más adelante (Hito 6).

11. Hito 6 (2026-11-25): tiers con desbloqueo, arena del jefe final, más recompensa con la dificultad y detalles del Guerrero y el Pícaro. Todo en un solo PR junto con el Hito 7. Los afijos de los élites, después.
12. (2026-12-04) «Pedidos tras probar (8)» y, después, la actualización de la Torre del Mago. Los afijos de los élites, descartados.

## Pulido antes de la Torre del Mago (2026-11-25)
Lo que pidió el diseñador antes de seguir con niveles nuevos, de fácil a difícil.
- [x] El Pícaro, sin capucha: pañuelo al cuello y cinturón con bolsitas
- [x] «Logros (WIP)» en el menú principal, desactivado hasta que se diseñen
- [x] Selección de nivel y opciones con scroll: ya no se salen de la pantalla
- [x] Los archivos de prueba (tests, validación, capturas) se borran solos al cerrar
- [x] El tier en partida (pequeño, bajo la dificultad) y en los resultados
- [x] Opciones: sensibilidad del ratón e invertir el eje vertical
- [x] Icono propio de Mr. Brolympia en el Archivo
- [x] Fondo del menú principal: un claro del Brosque con ruinas, pesas, bosque y hojas que caen
- [x] Récords fijos a la derecha del menú: cada partida con su personaje y sus enemigos; al hacer clic, su detalle y su build
- [x] Repaso del resto de menús y paneles en ventana pequeña (Archivo, pausa y resultados caben; los paneles de elegir se ajustan solos)
- [x] Arena final redonda: paredes, borde y bosque en círculo, y los enemigos salen dentro
- [x] «God mode» en F3 (con «next stage», para recorrer los tiers y el jefe final)
- [ ] Ajuste de los tiers 2 y 3 y del jefe final (jugando)
- [x] Economía de los tiers altos: revisada, proporcional (ver DECISIONES); sin cambios
- [x] Rendimiento en el invierno: unos 300 FPS con 180 enemigos, como el otoño
- [x] Sonidos propios del heraldo y del sello de un pacto (Mr. Brolympia usa el de los jefes)
- [ ] Plantilla de exportación ligera (cuando estén Python y SCons)
- Pendiente de diseño: la música (los logros ya son las misiones)

## Pedidos tras probar (2) (2026-11-25)
De fácil a difícil, como pidió el diseñador.
- [x] Récords: solo los 10 mejores
- [x] Enemigos un 10 % más lentos de base (esbirros, tiradores y Bro-tes)
- [x] El oro a la vista al subir de nivel, en el círculo de setas y en los pactos
- [x] El detalle de una partida de los récords, en una ventana aparte
- [x] «Volver a tirar» en el círculo de setas (10 de oro, ×1,5 por uso en la partida)
- [x] Robo de vida que funciona (cura un % del daño hecho), en las mejoras de las pesas y con su runa, Sed de sangre
- [x] Al cruzar el portal: el jugador entra en él (encoge, sin control), los enemigos se hunden en el suelo con su humo (sin botín ni contar) y suena el portal
- [x] Enemigo raro y rápido: el Cardioadicto (frágil, casi el doble de rápido)
- [x] Enemigo raro que vuela: el Murciébro, a la altura de la cabeza (para que no se pueda saltar por encima de la horda)
- [x] Bro-monedas: 1 por élite y 5 por jefe, guardadas entre partidas (se ven en los resultados)
- [x] Pestaña «Mejoras» en el menú, con bro-monedas y reembolso: daño, área, crítico, vida, armadura, velocidad, Suerte y dificultad; más oro y bro-monedas; ranuras de armas y runas; nivel máximo de armas (12 a 20) y de runas (25 a 40). Precios provisionales; la recarga de las habilidades, cuando existan
- [x] Misiones y desbloqueos: espada, bastón y daga abiertos; martillo (espada a 10 y ganar) y hacha (Guerrero a nivel 30). Pestaña «Misiones» en el menú. Las de Paladín, Bárbaro y Brujo, con sus personajes
- [x] En vez de las mesetas cuadradas, montañitas o árboles grandes con parkour para subir (árbol con setas de repisa en espiral y montañita de rocas escalonadas)
- [x] El arma del Brujo: proyectil dirigido que rebota, rojo con estela, que explota en área al hacer crítico (el Mal de ojo; se desbloquea con la misión del Mago a nivel 30)
- [x] Personajes nuevos: Paladín, Bárbaro y Brujo
- [x] Habilidades únicas (una por personaje, 3 min de recarga, 2:30 con mejora; icono abajo a la derecha con su indicador sin números)

## Pedidos tras probar (3) (2026-11-26)
De fácil a difícil.
- [x] El robo de vida, a la mitad (pesas: 0,5 %; Sed de sangre: 0,4 % por nivel)
- [x] Los minibosses también dan bro-monedas (3)
- [x] Mejoras del menú más caras (unas el doble)
- [x] El Ent-renador, con más vida de base: 8000 (antes 5000)
- [x] Contador de enemigos derrotados encima de la dificultad
- [x] Colores sin repetir: Guerrero azul, Paladín amarillo, Bárbaro rojo, Brujo morado
- [x] Menú: sin «Logros» (los logros serán las misiones); Opciones junto al idioma (y en la pausa, como ya estaba)
- [x] Fondo del menú: sin personajes, con una tragaperras y un cofre
- [x] En la selección de tier, que diga cuánto más fuertes son los enemigos (tier 2: +20 %; tier 3: +50 %), y que lo sean (escalan igual que el tier 1)
- [x] Más enemigos en las hordas (un 60 % más)
- [x] Que la descripción de las mejoras al subir de nivel no se salga de la carta
- [x] Sonidos: levantar las pesas y coger la tarjeta de socio
- [x] Charcos de invierno cambiados (montoncitos de nieve y muñecos de nieve)
- [x] Caminitos de tierra cortos de decorado (ahora, senderos pintados en la hierba)
- [x] Que los enemigos puedan subir al árbol grande (tronco ancho y trepable)
- [x] Brújula abajo a la izquierda
- [x] Misiones: pestaña «Completadas» con su fecha
- [x] Runas que se desbloquean: Sed de sangre (Bárbaro a nivel 50) y una de crítico, el Ojo clínico (2500 enemigos en una partida)
- [x] Saltar y vetar al subir de nivel (hasta 3 de cada, con una mejora cara del menú; saltar en verde, vetar en rojo)
- [x] En la taberna, un cofre que se abre con 1500 enemigos derrotados en el tier 1 y deja elegir entre 3 objetos (azules o mejores); cuenta los de cada tier
- [x] El burpee de los jefes, cambiado: una bola roja que se carga donde va el jugador y da tiempo a esquivarla
- [x] Personajes nuevos (ver arriba), con la pasiva del Bárbaro: la primera vez que iba a morir se queda a 1 de vida 10 s sin poder morir, rojo de rabia y con +30 % en sus stats
- [x] Bro-monedas plateadas que saltan de élites, jefes y minibosses y vuelan como el oro; su contador, encima del oro
- [x] En la selección, «Nivel 1, 2 y 3» (el 2 juega los tiers 1 y 2); en la partida, «Nivel 2 · Tier 1 · Verano»

## Pulido (4) (2026-11-26)
- [x] «Mejoras» pasa a «Bro-mejoras», más caras
- [x] Pieles para el Bárbaro y capa con cuello para el Brujo
- [x] Aviso de lo desbloqueado en Misiones (y en el botón del menú), aunque sean varias cosas
- [x] Lo bloqueado, oculto como «???» (personajes, runas y objetos; las armas se ven), también en la selección
- [x] Repaso del código: piezas comunes de las filas, parámetros en vez de números sueltos

## Pedidos tras probar (5) (2026-11-27)
De fácil a difícil. El análisis de Megabonk (sensación y números), cuando lo diga el diseñador.
- [x] Menos ruido de viento
- [x] Sin sonido al coger bro-monedas
- [x] Muñecos de nieve sin pesas; invierno menos blanco y con los senderos más marcados
- [x] Mejoras verdes un poco más comunes
- [x] Al elegir mejora, sin la descripción en las de armas y runas
- [x] Sin el texto azul de objetivos en la selección de nivel
- [x] El reloj del HUD, más arriba
- [x] Más dificultad: todos los enemigos con más vida, velocidad y resistencia al empuje; jefes más rápidos y más grandes; los niveles 2 y 3, más duros
- [x] Bro-tes con el triple de vida; Cardioadicto y Murciébro con el triple de vida, un poco más comunes y escalando mejor que los demás
- [x] El área de las pesas, algo más grande
- [x] «Volver a tirar»: el mismo precio en el círculo de setas y al subir de nivel
- [x] Imán al vencer al jefe de un tier
- [x] El portal del jefe se cruza con E (interactuar), no al pisarlo
- [x] Al pasar de tier, la dificultad sigue y sube de golpe
- [x] El jefe, si está muy lejos, desaparece y aparece cerca del jugador
- [x] Misiones: lo secreto también en el texto (la del Bárbaro decía «Bárbaro»); los nombres, por parámetros
- [x] Lo desbloqueado sale en un aviso llamativo en los resultados
- [x] La bola roja, arreglada; también para el Trolleador Cara, que además dispara
- [x] La racha pasa a ser el Día de paga: más oro cuantos más enemigos matas, y escala con la dificultad
- [x] El aviso de interactuar, encima de la cosa y mirando a la cámara (en Opciones, se puede volver a abajo)
- [x] La experiencia y lo que brilla, ocultos muy lejos; una niebla lejana que esconde lo que no se ve
- [x] En invierno, las áreas de armas y ataques se ven mejor
- [x] Menú principal y pausa un poco más pequeños, y recolocados
- [x] Editor de interfaz en Opciones (menú, partida y pausa): perfiles, de serie, ocultar, opacidad y tamaño
- [x] Consola de depuración: más cosas, un botón para aplicar, dar el arma o la runa que se elija y sacar el enemigo que se elija
- [x] Pruebas de dificultad con cada personaje y números equilibrados

## Pedidos tras probar (6) (2026-11-30)
- [x] La interfaz de siempre con más carácter: contornos negros finos, placas biseladas, botones gruesos y títulos inclinados
- [x] Más feedback: tragaperras y cofres (tic, tensión, monedas, chispas, confeti, sacudidas)
- [x] Día de paga: lluvia de monedas, borde dorado, contador con barra y «ka-ching» al subir
- [x] Modo diablo: el jugador rojo con cuernos y brasas, borde rojo que late, contador y su sonido

## Pedidos tras probar (7) (2026-12-01)
- [x] Pruebas de equilibrio con todo: personajes, cada arma, runa y objeto, y la vida enemiga de cada tier (`sim_content.gd`, `sim_waves.gd`)
- [x] Colonia con mejora de pulsos; Mal de ojo con más daño y rebotes; daga con más rebotes (Multiplicidad, como está)
- [x] Estilo PS1 remasterizado: mundo pixelado con grano (Opciones → Estilo retro) y menos polígonos
- [x] Lo que importa, nítido: personaje, enemigos, recogibles y proyectiles sin pixelar ni grano; sin tramado; aún menos polígonos (6 lados)
- [x] Opciones en pestañas (Audio, Pantalla, Controles, Interfaz), listas para añadir más
- [x] El Mal de ojo, con misión propia: 3000 enemigos con el Brujo en una sola partida
- [x] El orbe del bastón ya no atraviesa enemigos: tiene grosor y da a los que están pegados
- [x] Robo de vida, más flojo: no cuenta lo que sobra al matar; Sed de sangre +0,25 % por nivel y pesas +0,3 %
- [x] Equilibrio con todo (2): bastón más flojo al empezar (igual a nivel 10), espada con menos área por nivel y Ojo clínico con más crítico y daño crítico
- [x] Conseguir mejoras, con fiesta: cartas repartidas, chispas por rareza (confeti y borde de su color las de leyenda), el icono vuela a su ranura y un aro de luz en el personaje
- [x] Día de paga: el oro de los enemigos, al momento (sin moneda que recoger), y su moneda vuela al contador
- [x] Mando (1): botones estilo shooter, cámara con el stick derecho (con su sensibilidad en Opciones) y los avisos dicen el botón del mando, con nombres de PlayStation si lo es
- [x] Mando (2): menús y paneles de elegir con el mando (foco, B para volver)
- [x] Mando (3): cambiar los botones del mando en Opciones, como las teclas
- [x] Mando (4): vibración (con su opción)
- [x] Habilidades (1): la base (Q / LB, 3 min de recarga, lista al empezar, icono abajo a la derecha, bro-mejora de recarga a 2:30, en la selección de personaje), Luz sagrada (Paladín) y Nova arcana (Mago)
- [x] Habilidades (2): Escudazo (Guerrero) y Porrazo (Bárbaro)
- [x] Habilidades (3): Lluvia de dagas (Pícaro) y Maldición (Brujo)
- [x] Selección de personaje para muchos personajes (rejilla de retratos, ficha con scroll, «Al azar») y de nivel en tarjetas; las dos con su mejor partida de los récords

## Pedidos tras probar (8) (2026-12-04)
Va antes que la Torre del Mago; de fácil a difícil.
- [ ] Robo de vida, aún más flojo: sigue roto
- [ ] La animación de conseguir un arma o una runa, solo la primera vez (al conseguirla, no al subirla de nivel)
- [ ] Letras de los títulos y de las armas (las inclinadas) más separadas: que no se pisen las letras ni las tildes
- [ ] Personajes con nombre propio y, debajo, una breve descripción de lo que son; el lore de cada uno en el Archivo
- [ ] El Brosque: árboles gigantes de fondo, de vez en cuando
- [ ] Tele de tubo: opción para ver el juego como en una tele antigua, de recompensa por pasarse el Nivel 1 del Brosque
- [ ] Ideas y conceptos de la Torre del Mago (`docs/CONCEPTOS_TORRE.md`), sin hacerla aún

## La actualización de la Torre del Mago
Objetivo: mejorar el juego y sacar el primer nivel de la Torre. Se parte en subtareas al empezarla, a partir de los conceptos.
- [ ] La Torre del Mago, Nivel 1: se desbloquea al pasarse el Nivel 2 del Brosque. Rollo Shadow Wizard Money Gang: fajos de billetes, calderos, cadenas de oro, orbes y memes. Con tragaperras, cofres y heraldo; sin taberna
- [ ] El jefe de la Torre
- [ ] Personajes nuevos: el Bardo, un cerdo y un ruso con un nombre ruso de los de siempre
- [ ] Skins de los personajes que se desbloquean con misiones
- [ ] Un buen logo de Bro Guild
- [ ] Que el juego parezca hecho por una persona, no genérico

## Backlog (sin orden)
- Física de la horda: con 180 esbirros apretados, la física se lleva unos 4–6 ms por tick (el rumbo del enjambre, 1 ms; el resto, el motor). Mirar con el profiler del editor si hiciera falta (formas más simples, menos contactos)
- Raíles/ziplines y plataformas de salto
- Más armas, enemigos y personajes con movimiento propio
- Nuevas arenas; generación procedural
- Retos diarios con semilla compartida
- Actualizar a Godot 4.8 cuando sea estable
- Que el juego pese menos: plantillas de exportación propias (sin los módulos que no usamos, `optimize=size`); hace falta instalar Python y SCons

class_name BroCoinData
extends Resource
## Cuántas bro-monedas (la moneda de fuera de la partida, para la tienda de mejoras) suelta cada élite;
## las de los jefes y minibosses van en su [EnemyData] ([member EnemyData.bro_coins]). Los valores
## viven en data/meta/bro_coins.tres; aquí todo vale 0 a propósito.

## Por cada élite derrotado.
@export_range(0, 100, 1) var per_elite: int = 0

class_name RumbleData
extends Resource
## Cuándo y cuánto vibra el mando ([Rumble]): al recibir daño, al subir de nivel, al morir, al lanzar
## la habilidad, al coger ciertos recogibles (la bomba), con el premio gordo de la tragaperras y al
## vencer a un jefe. Los valores viven en [code]data/vfx/rumble.tres[/code]; aquí todo vacío a
## propósito.

@export var hurt: RumbleCue
@export var level_up: RumbleCue
@export var death: RumbleCue
@export var ability: RumbleCue
@export var jackpot: RumbleCue
@export var boss_defeated: RumbleCue
## Por la recompensa del recogible ([code]bomb[/code]…).
@export var pickups: Dictionary[StringName, RumbleCue] = {}

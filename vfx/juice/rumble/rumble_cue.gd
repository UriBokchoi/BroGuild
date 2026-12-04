class_name RumbleCue
extends Resource
## Una vibración del mando: cuánto vibra cada motor (el débil, agudo y rápido; el fuerte, grave) y
## cuánto dura. Las usa [Rumble]; viven dentro de [code]data/vfx/rumble.tres[/code].

@export_range(0.0, 1.0, 0.05) var weak: float = 0.0
@export_range(0.0, 1.0, 0.05) var strong: float = 0.0
@export_range(0.0, 3.0, 0.01, "suffix:s") var duration: float = 0.0

class_name CircleTransitionConfig
extends Resource
## Qué transición de círculo se usa al vencer al jefe (GDD §2.2).
## Por defecto se elige una al azar de `options` sin repetir la anterior.
## Para forzar una: `random_order = false` + `selected`, o el menú debug F1 → Transición de círculo.

## false = al vencer al jefe se va directo al descanso, como antes.
@export var enabled: bool = true
## true = cada paso de círculo usa una opción al azar distinta de la anterior.
@export var random_order: bool = true
## Opción fija cuando `random_order` es false.
@export var selected: CircleTransitionData
## Todas las opciones disponibles (sorteo y menú debug).
@export var options: Array[CircleTransitionData] = []

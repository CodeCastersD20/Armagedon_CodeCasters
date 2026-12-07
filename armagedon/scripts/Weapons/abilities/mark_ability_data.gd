class_name MarkAbilityData
extends WeaponAbilityData
## Marca (Rifle FX-05, GDD §6.4): un disparo marca al enemigo; recibe daño extra y, al morir,
## la marca salta al enemigo más cercano.

## Multiplicador del daño que recibe el enemigo marcado.
@export var damage_taken_multiplier: float = 1.5
## Segundos que dura la marca (se conservan al saltar).
@export var mark_seconds: float = 10.0
## Metros alrededor del enemigo muerto donde busca a quién pasar la marca.
@export var jump_radius: float = 15.0
## Alcance del disparo que marca.
@export var reach: float = 80.0
@export_group("Efecto visual")
## Altura del rombo sobre los pies del enemigo marcado.
@export var marker_height: float = 2.4
@export var marker_color: Color = Color(1.0, 0.15, 0.15, 0.9)

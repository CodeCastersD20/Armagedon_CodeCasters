class_name ArenaLayoutData
extends Resource
## Parámetros configurables del layout del Coliseo: medidas, coberturas, movilidad,
## spawns, zona del Mercante y capacidad máxima (GDD §10, #51).

@export_group("Geometría base")
## Radio interior transitable del suelo del Coliseo (metros).
@export var playable_radius: float = 25.0
## Radio exterior de la muralla perimetral (metros).
@export var outer_wall_radius: float = 27.0
## Altura de la muralla perimetral (metros).
@export var wall_height: float = 12.0
## Lados del cilindro poligonal low-poly PSX.
@export var polygon_sides: int = 24
## Posición de la AgujaTrono de Lucifer en el muro norte.
@export var throne_spire_position: Vector3 = Vector3(0.0, 12.0, -26.0)
## Radio y altura de la AgujaTrono (metros).
@export var throne_spire_radius: float = 5.0
@export var throne_spire_height: float = 24.0

@export_group("Flujo y coberturas")
## Radio medio del anillo de coberturas (metros).
@export var cover_ring_radius: float = 14.0
## Ancho mínimo garantizado de pasillos de kiting (metros) para 30 enemigos.
@export var min_corridor_width: float = 6.0
## Posiciones (en planta) de las 6 coberturas sólidas (4 pilares + 2 ruinas E/O).
@export var cover_positions: Array[Vector3] = [
	Vector3(-10.0, 0.0, -10.0),
	Vector3(10.0, 0.0, -10.0),
	Vector3(-10.0, 0.0, 10.0),
	Vector3(10.0, 0.0, 10.0),
	Vector3(-14.0, 0.0, 0.0),
	Vector3(14.0, 0.0, 0.0),
]
## Radio de exclusión horizontal por cobertura para validar spawns (metros).
@export var cover_clearance_radius: float = 1.85
## Posiciones de las 4 zonas de movilidad perimetral (terrazas con escalera y bordillos).
@export var mobility_ledge_positions: Array[Vector3] = [
	Vector3(22.6, 0.0, 0.0),
	Vector3(-22.6, 0.0, 0.0),
	Vector3(7.2, 0.0, -21.8),
	Vector3(-7.2, 0.0, -21.8),
]
## Radio de exclusión horizontal por bordillo/terraza para spawns (metros).
@export var ledge_clearance_radius: float = 3.2

@export_group("Spawns y capacidad")
## Puntos de aparición de enemigos frente a los 4 portones diagonales.
@export var spawn_points: Array[Vector3] = [
	Vector3(15.2, 0.5, -15.2),
	Vector3(-15.2, 0.5, -15.2),
	Vector3(15.2, 0.5, 15.2),
	Vector3(-15.2, 0.5, 15.2),
]
## Radio al que se colocan los portones decorativos con reja sobre el muro interior.
@export var spawn_gate_radius: float = 24.3
## Margen interior mínimo desde el muro para cualquier spawn con jitter (metros).
@export var spawn_wall_margin: float = 1.2
## Tope duro de enemigos simultáneos en la arena (GDD §7, §10.2, §17).
@export var max_concurrent_enemies: int = 30
## Cantidad objetivo constante de enemigos de la horda por ronda (GDD §9).
@export var target_horde_enemies: int = 12

@export_group("Zona del Mercante")
## Radio del hueco central (`HuecoCentral`) y de la plataforma elevadora (`PlataformaMercader`).
@export var center_hole_radius: float = 5.0
## Radio seguro alrededor del centro para spawns y navegación (metros).
@export var center_safe_radius: float = 5.4
## Altura de la plataforma sellando el suelo durante la ronda (metros).
@export var merchant_lowered_y: float = -3.2
## Altura de la plataforma elevada durante el descanso de 40 s (metros).
@export var merchant_raised_y: float = 0.0


## Comprueba si `pos` cae dentro del suelo transitable respetando el muro y el hueco central.
func is_within_walkable_bounds(
	pos: Vector3, avoid_center: bool = true, extra_wall_margin: float = 0.0
) -> bool:
	var dist_sq: float = Vector2(pos.x, pos.z).length_squared()
	var max_r: float = maxf(playable_radius - spawn_wall_margin - extra_wall_margin, 1.0)
	if dist_sq > max_r * max_r:
		return false
	if avoid_center and dist_sq < center_safe_radius * center_safe_radius:
		return false
	return true


## Comprueba si `pos` está libre de las coberturas sólidas del anillo intermedio.
func is_clear_of_covers(pos: Vector3, extra_margin: float = 0.0) -> bool:
	var min_r: float = maxf(cover_clearance_radius + extra_margin, 0.1)
	var min_sq: float = min_r * min_r
	for cover: Vector3 in cover_positions:
		var dx: float = pos.x - cover.x
		var dz: float = pos.z - cover.z
		if dx * dx + dz * dz < min_sq:
			return false
	return true


## Comprueba si `pos` está libre de las terrazas/bordillos perimetrales.
func is_clear_of_ledges(pos: Vector3, extra_margin: float = 0.0) -> bool:
	var min_r: float = maxf(ledge_clearance_radius + extra_margin, 0.1)
	var min_sq: float = min_r * min_r
	for ledge: Vector3 in mobility_ledge_positions:
		var dx: float = pos.x - ledge.x
		var dz: float = pos.z - ledge.z
		if dx * dx + dz * dz < min_sq:
			return false
	return true

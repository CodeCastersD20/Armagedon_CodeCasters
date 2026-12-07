class_name ScytheAbilityData
extends Resource
## Habilidad cargada de una guadaña (la de la Guadaña del Ojo es "Cazadora de Brujas").
## Se mantiene clic derecho para cargar (el arma se transforma) y al soltar golpea a todos los
## enemigos del frente: más daño cuanto más cerca y menos cuanto más lejos. Los jefes reciben daño
## reducido. Enfriamiento muy alto porque pega mucho.

# TODO(GDD): todos los valores son provisionales [PENDIENTE].
## Id de la mejora de tienda que la desbloquea (GDD §6.4). Vacío = viene desbloqueada.
@export var unlock_id: StringName = &""
@export_group("Carga")
## Segundos manteniendo el botón para llegar a carga completa (dura lo que la transformación).
@export var charge_seconds: float = 1.25
## Si se suelta antes de esto, la carga se cancela: vuelve a la forma normal sin gastar
## la habilidad.
@export var min_charge_seconds: float = 0.45
## Multiplicador de daño con la carga mínima (a carga completa es 1).
@export_range(0.0, 1.0, 0.05) var min_charge_multiplier: float = 0.4

@export_group("Daño")
## Daño a quemarropa (distancia 0) y en el borde del alcance; en medio se interpola.
@export var near_damage: float = 260.0
@export var far_damage: float = 40.0
## Multiplicador de daño contra jefes (EnemyData.is_boss).
@export_range(0.0, 1.0, 0.05) var boss_damage_multiplier: float = 0.35
## Ignora blindajes frontales (como la media luna de la espada).
@export var ignores_armor: bool = true

@export_group("Área")
## Metros hacia delante que alcanza el golpe.
@export var reach: float = 24.0
## Ángulo total del frente (grados, en el plano horizontal).
@export_range(10.0, 360.0, 5.0) var cone_degrees: float = 110.0
## Tope de enemigos alcanzados por golpe.
@export var max_targets: int = 40

@export_group("Uso")
## Segundos de enfriamiento desde que se suelta el golpe.
@export var cooldown_seconds: float = 30.0
## Segundos en forma transformada tras el golpe antes de volver a la forma normal.
@export var linger_seconds: float = 0.35

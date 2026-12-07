class_name WeaponAbilityData
extends Resource
## Datos comunes de una habilidad de arma (GDD §6.4). Cada habilidad hereda y añade los suyos.
## Todos los valores son provisionales: TODO(GDD) [PENDIENTE].

## Id de la mejora de tienda (UpgradeData.id) que la desbloquea. Vacío = viene desbloqueada.
@export var unlock_id: StringName = &""
## Segundos de enfriamiento tras usarla (sigue corriendo con el arma guardada).
@export var cooldown_seconds: float = 12.0
## Segundos que bloquea los ataques normales al activarse.
@export var attack_lock_seconds: float = 0.35
## Daño fijo por enemigo (habilidades de daño). Puede ser crítico con la tirada del arma.
@export var damage: float = 100.0
## Multiplicador de daño contra jefes (EnemyData.is_boss).
@export_range(0.0, 1.0, 0.05) var boss_damage_multiplier: float = 1.0
## Ignora blindajes frontales.
@export var ignores_armor: bool = true
## SFX al activarse (vacío = el SFX de ataque del arma).
@export var sfx_activate: AudioStream

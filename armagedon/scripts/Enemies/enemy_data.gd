class_name EnemyData
extends Resource
## Stats base de un enemigo (ronda 1). Se editan en data/enemies/.
## El escalado por ronda se aplica en runtime desde Enemy (GDD §9).

enum DeathExplosionType { BLOOD, BONES }

@export var display_name: String = ""
@export var enemy_type: StringName = &""
## Jefe (los de cada 10 rondas y Lucifer): algunas habilidades le hacen daño reducido.
@export var is_boss: bool = false

## Vida base en la ronda 1 (GDD §7).
@export var max_health: float = 30.0

## Daño por contacto base en la ronda 1 (GDD §7).
@export var contact_damage: float = 10.0

## Velocidad de movimiento base. Se escala por ronda como multiplicador (GDD §9).
# TODO(GDD): velocidad base no definida.
@export var move_speed: float = 3.0

## Tiempo mínimo entre golpes por contacto (segundos).
# TODO(GDD): intervalo de daño por contacto no definido.
@export var contact_cooldown: float = 1.2

## Tiempo desde que inicia el ataque hasta que conecta el golpe (segundos).
# TODO(GDD): tiempo de preparación del ataque no definido.
@export var contact_windup: float = 0.8

## Distancia máxima (metros) a la que aplica daño por contacto.
# TODO(GDD): alcance de contacto no definido.
@export var contact_range: float = 1.5

## Segundos desde el inicio del ataque hasta que el golpe conecta (0 = inmediato).
# TODO(GDD): momento de impacto por enemigo no definido.
@export var contact_hit_delay_seconds: float = 0.0

## Incremento de stats por ronda (GDD §9: propuesta 0.1 → +10% por ronda).
# TODO(GDD): fórmula propuesta pendiente de confirmación (§366).
@export var scaling_per_round: float = 0.1
## Ronda a partir de la cual la velocidad deja de subir (vida y daño siguen escalando).
## 11 = primera ronda de Lujuria (GDD §9). 0 = sin tope.
@export var speed_scaling_max_round: int = 11
## Desaceleración progresiva del incremento de daño por ronda (0 = lineal sin freno).
@export var damage_scaling_decay: float = 0.04
## Ronda desde la cual el incremento de daño empieza a desacelerar suavemente.
@export var damage_scaling_decay_start_round: int = 10
## Factor extra de HP por ronda para jefes (`is_boss = true`) para compensar mejoras acumuladas.
@export var boss_hp_extra_per_round: float = 0.08

## Altura sobre el origen donde aparece el número de daño.
@export var damage_number_height: float = 1.8

@export_group("Variant")
## Tinte multiplicado sobre la textura (blanco = sin tinte). Distingue la variante con habilidad.
# TODO(GDD): colores por habilidad propuestos, pendientes de confirmación.
@export var tint_color: Color = Color.WHITE
## Escala del modelo y la colisión (1 = tamaño normal).
@export var scale_multiplier: float = 1.0

## Habilidad especial (nulo = enemigo normal). Script que extiende EnemyAbility + sus parámetros.
@export var ability_script: Script
@export var ability: AbilityData

@export_group("Behavior")
## Comportamientos de movimiento (GDD §7.2). Al aparecer se sortea uno según su `weight`.
## Vacío = persigue directo al jugador.
@export var behaviors: Array[BehaviorData] = []

@export_group("Death Explosion")
## Tipo de explosión al morir (sangre para demonios, piezas óseas para esqueletos).
@export var death_explosion_type: DeathExplosionType = DeathExplosionType.BLOOD
## Cantidad de líneas rojas que salen del círculo al morir.
@export var death_gib_count: int = 20
## Paleta de colores de la explosión de sangre.
@export var death_gib_colors: Array[Color] = [
	Color(0.92, 0.05, 0.05),
	Color(0.68, 0.02, 0.02),
	Color(0.45, 0.01, 0.01),
]
## Cantidad de piezas que quedan en el suelo (modo BONES).
@export var bone_piece_count: int = 12
## Segundos que permanecen las piezas en el suelo antes de desaparecer (modo BONES).
@export var bone_floor_lifetime: float = 2.5

@export_group("Drops")
## Probabilidades y cantidades por tipo de enemigo (GDD §11.2).
@export var drops: DropData

@export_group("Audio")
## SFX del enemigo: suena al azar mientras está cerca del jugador, no al golpear (GDD §14).
## Null = sin sonido.
@export var sfx_proximity: AudioStream
## Variaciones aleatorias de sfx_proximity (si tiene elementos, se elige uno al azar).
@export var sfx_proximity_variations: Array[AudioStream] = []

## Distancia (metros) a la que puede sonar sfx_proximity.
@export var sfx_proximity_range: float = 8.0

## Probabilidad (0..1) de que suene en cada chequeo (cada 0,7 s) dentro del rango.
@export_range(0.0, 1.0, 0.05) var sfx_proximity_chance: float = 0.25

## Segundos mínimos entre reproducciones de sfx_proximity; la espera real es de 1x a 2x.
@export var sfx_proximity_cooldown: float = 3.5

## Volumen (dB) de sfx_proximity antes del bus SFX, que aplica el slider del jugador.
@export_range(-60.0, 6.0, 0.5) var sfx_proximity_volume_db: float = -4.0

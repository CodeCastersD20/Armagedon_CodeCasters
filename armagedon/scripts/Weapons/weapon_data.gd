class_name WeaponData
extends Resource
## Stats de un arma. Cada arma tiene su .tres en data/weapons/.

enum Kind { FIRE, MELEE }

@export var display_name: String = ""
@export var kind: Kind = Kind.FIRE
@export var damage: float = 10.0
## Tamaño del cargador (munición infinita). 0 = sin cargador (melee).
@export var magazine_size: int = 0
@export var reload_seconds: float = 0.0
## Probabilidad de crítico por golpe (0.05 = 5 %). GDD §6.3.
@export_range(0.0, 1.0) var crit_chance: float = 0.05
## Multiplicador de daño del crítico.
@export var crit_multiplier: float = 2.0
## Segundos entre ataques. 650 RPM = 60 / 650 ≈ 0.092 s.
# TODO(GDD): la cadencia de pistola, escopeta y subfusil es [PENDIENTE] (§6.2).
@export var attack_interval: float = 0.5
## Si es true, mantener clic izquierdo sigue disparando según la cadencia.
@export var automatic: bool = true
## Alcance máximo en metros: rayo hitscan (fuego) o alcance del arco (melee).
@export var max_range: float = 100.0
## Solo melee: ángulo total del arco frontal en grados.
@export_range(10.0, 360.0, 5.0) var arc_angle_degrees: float = 90.0
## Solo melee: segundos desde el clic hasta que el golpe conecta (sincroniza con la animación).
@export var hit_delay_seconds: float = 0.0
## Solo melee: el arma va con escudo (se ve, se cubre con clic derecho y da el pasivo de §6.1).
## Solo la espada + escudo; las guadañas son a dos manos y no lo llevan.
@export var has_shield: bool = false
## Escena con un script que herede de Weapon (#41, #45...). Si está vacía se usa Weapon base.
@export var weapon_scene: PackedScene
## Modelo provisional mientras no haya escena propia.
@export var mesh: Mesh

@export_group("Audio")
## SFX al atacar (disparo o tajo). Se reproduce con AudioManager.play_sfx (GDD §14).
@export var sfx_attack: AudioStream
## SFX al empezar la recarga del cargador (SFX_Mag_Reload).
@export var sfx_reload: AudioStream
## Ajuste de volumen en dB para los SFX de esta arma (0 = original, negativo = más bajo).
@export_range(-40.0, 12.0, 0.5) var sfx_volume_db: float = 0.0

@export_group("Perdigones y caída de daño (armas de fuego)")
## Rayos por disparo. `damage` es el total si todos impactan a quemarropa: cada perdigón
## hace damage / pellet_count. 1 = disparo normal.
@export_range(1, 32) var pellet_count: int = 1
## Medio ángulo del cono de dispersión de los perdigones, en grados.
@export_range(0.0, 45.0, 0.5) var pellet_spread_degrees: float = 0.0
## Hasta esta distancia (m) el daño es completo. Con falloff_end_distance <= 0 no hay caída.
@export var falloff_start_distance: float = 0.0
## Desde esta distancia (m) el daño queda en falloff_min_multiplier.
@export var falloff_end_distance: float = 0.0
## Multiplicador de daño a partir de falloff_end_distance.
@export_range(0.0, 1.0, 0.05) var falloff_min_multiplier: float = 1.0

@export_group("Animación procedural (armas de fuego)")
## Cuánto sube el cañón al disparar (grados). 0 = sin recoil.
@export var recoil_kick_degrees: float = 0.0
## Cuánto sube el arma entera al disparar (metros).
@export var recoil_lift: float = 0.0
## Segundos que tarda en recuperarse del recoil.
@export var recoil_recovery_seconds: float = 0.25
## Al recargar: grados que baja el cañón (positivo = hacia abajo).
@export var reload_tilt_pitch_degrees: float = 0.0
## Al recargar: grados de giro lateral del arma.
@export var reload_tilt_roll_degrees: float = 0.0
## Al recargar: metros que baja el arma.
@export var reload_tilt_drop: float = 0.0

@export_group("Animación de melee (pack)")
## Solo melee: true = usa la animación de la mano del pack (Sword_Regular_*); false = el tajo
## procedural por código (Tween).
@export var use_pack_animation: bool = false
## Escala del recorrido de la mano (metros del modelo → metros en pantalla). 0 = sin movimiento.
@export_range(0.0, 1.5, 0.05) var pack_animation_position_scale: float = 0.5
## Escala de la rotación de la mano. 0 = sin giro, 1 = completo.
@export_range(0.0, 1.5, 0.05) var pack_animation_rotation_scale: float = 0.6
## Giro de la espada sobre su eje dentro del puño, en grados (se ve en el visor de depuración).
@export_range(-180.0, 180.0, 5.0) var pack_grip_roll_degrees: float = 25.0
## Dónde está el puño respecto a la mano (X = palma, Y = hacia los dedos, Z = hacia el pulgar).
@export var pack_grip_offset: Vector3 = Vector3(-0.02, 0.08, 0.0)
## Velocidad de reproducción (1 = la del pack).
@export_range(0.25, 3.0, 0.05) var pack_animation_speed: float = 1.0

@export_group("Efectos de impacto y cámara")
## Golpe seco de cámara (FOV + sacudida en Z) al disparar.
@export var camera_punch_on_fire: float = 0.0
## Sacudida de cámara al disparar.
@export var camera_shake_on_fire: float = 0.0
## Duración de la sacudida de cámara al disparar (segundos).
@export var camera_shake_duration: float = 0.1
## Retroceso hacia atrás del arma al disparar (0 = usa RECOIL_Z por defecto).
@export var recoil_z_kick: float = 0.0
## Si es true, dibuja un trazador rápido en disparos hitscan.
@export var tracer_enabled: bool = true

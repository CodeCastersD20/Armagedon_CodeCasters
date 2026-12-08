class_name BossAttackData
extends Resource
## Un ataque del kit de un jefe (GDD §7.3). Sin `attack_script` usa `BossAttack` base: golpe en
## área sobre el punto donde estaba el jugador al avisar. Valores provisionales: TODO(GDD).

@export var display_name: String = ""
## Script que extiende BossAttack (cada ataque concreto). Vacío = golpe en área base.
@export var attack_script: Script
## Peso en el sorteo del kit.
@export var weight: float = 1.0

@export_group("Aviso")
## Segundos que dura la marca en el suelo antes del golpe.
@export var telegraph_seconds: float = 1.0
## El jefe se queda quieto mirando al jugador mientras avisa.
@export var stop_while_telegraphing: bool = true
## Sonido propio del aviso (vacío = sin sonido).
@export var warning_sfx: AudioStream
## Ataque fuerte: Lucifer dice «esquiva esto».
@export var lucifer_warning: bool = false
@export var marker_color: Color = Color(1.0, 0.1, 0.05, 0.55)

@export_group("Golpe")
## Daño base (se escala con la ronda como el daño de contacto del jefe).
@export var damage: float = 40.0
## Radio del área (golpe base) en metros.
@export var radius: float = 4.0

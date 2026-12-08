class_name SecretBunkerData
extends CircleTransitionData
## Ruta del jefe secreto (GDD §7.4): zona de bolsillo (bosque → búnker → pasillo → arena) y el
## jefe que espera al final. No entra en el sorteo de transiciones: la usa el rayo rojo.
## Valores provisionales: TODO(GDD).

@export_group("Jefe secreto")
## Escena del jefe (extiende Enemy, collision_layer = 4).
@export var boss_scene: PackedScene
## Kit de ataques cuerpo a cuerpo.
@export var boss_profile: BossProfileData
## Esquirlas al vencerlo.
@export var reward_shards: int = 1000
## Segundos de la presentación (grito) antes de que empiece a pelear.
@export var intro_seconds: float = 2.2
## Animación de la presentación (vacío = la de ataque del jefe).
@export var intro_animation: String = ""

@export_group("Zona")
## Escena de la zona (BunkerZone).
@export var zone_scene: PackedScene
## Texto del letrero de la fachada y de la puerta del final del pasillo.
@export var facade_sign_text: String = "K-9"
@export var door_label_text: String = ""
## Textura opcional del letrero de la fachada (sustituye al texto).
@export var facade_sign_texture: Texture2D

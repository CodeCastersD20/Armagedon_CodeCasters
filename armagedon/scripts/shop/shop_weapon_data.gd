class_name ShopWeaponData
extends Resource
## Datos de un arma ofrecida en la tienda del Mercante Anónimo (#75, #81).

enum WeaponSlot {
	FUEGO,
	MELEE,
}

@export var id: StringName = &""
@export var nombre: String = ""
@export var slot: WeaponSlot = WeaponSlot.FUEGO
@export_multiline var efecto: String = ""

@export var precio_tienda: int = 200
@export var weight: float = 1.0  # Peso relativo en el sorteo de la tienda
@export var weapon_data: WeaponData
@export var weapon_scene: PackedScene
@export var display_model: PackedScene
@export var icon: Texture2D
@export var icon_disabled: Texture2D

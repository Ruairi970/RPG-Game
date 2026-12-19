class_name StructureDef
extends Resource
## A buildable depot project. Only a structure on a powered plot grants its field effect.

@export var id: String = ""
@export var display_name: String = ""
@export var cost: int = 3
## Effect id the expedition understands, such as "divert_patrol" or "reed_bridge".
@export var field_effect: String = ""
@export_multiline var description: String = ""

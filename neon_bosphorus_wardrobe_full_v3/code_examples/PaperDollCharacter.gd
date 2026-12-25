# PaperDollCharacter.gd (Godot 4 — v3 Slim Neckless + Runtime Eye Color Tinting)
extends CharacterBody2D

@onready var layers := {
	"hair_back": $Layers/HairBack,
	"body": $Layers/Body,
	"eyes_base": $Layers/EyesBase,
	"eyes_iris": $Layers/EyesIris,
	"mouth": $Layers/Mouth,
	"tights": $Layers/Tights,
	"footwear": $Layers/Footwear,
	"bottom": $Layers/Bottom,
	"top": $Layers/Top,
	"gloves": $Layers/Gloves,
	"accessory_body": $Layers/AccessoryBody,
	"hair_front": $Layers/HairFront,
	"headwear": $Layers/Headwear,
}

var current_dir: int = 0 # 0=down, 1=left, 2=right, 3=up

func equip_layer(slot: String, texture_path: String) -> void:
	if not layers.has(slot):
		return
	if texture_path == "":
		layers[slot].texture = null
		return
	var tex: Texture2D = load(texture_path)
	layers[slot].texture = tex
	layers[slot].hframes = 4
	layers[slot].frame = current_dir

func set_eye_color(hex_color: String) -> void:
	# Multiplies the white/greyscale iris mask sprite by any hex color
	layers["eyes_iris"].modulate = Color(hex_color)

func set_facing_direction(dir_index: int) -> void:
	current_dir = clamp(dir_index, 0, 3)
	var is_back := (current_dir == 3)
	for slot_name in layers.keys():
		var sprite: Sprite2D = layers[slot_name]
		if sprite.texture != null:
			sprite.frame = current_dir
	layers["eyes_base"].visible = not is_back
	layers["eyes_iris"].visible = not is_back
	layers["mouth"].visible = not is_back
	layers["hair_back"].z_index = 65 if is_back else 10

extends Node2D

# This makes a dropdown in the Inspector
@export_enum("Red", "Green", "Blue", "Yellow") var piece_color: String = "Red"
var home_position: Vector2        # Stores the original base position

@export var piece_texture: Texture2D:
	set(value):
		piece_texture = value
		if is_node_ready():
			%Sprite2D.texture = value

# Add this line near your other variables
var current_tile_index: int = 0
# This is the 'color' variable the Board script is looking for
var color: String:
	get:
		return piece_color

func _ready():
	home_position = self.position
	if piece_texture:
		%Sprite2D.texture = piece_texture

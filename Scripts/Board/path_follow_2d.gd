extends PathFollow2D

# This creates a slot in the Inspector to drag and drop an image
@export var piece_texture: Texture2D:
	set(value):
		piece_texture = value
		# This ensures the sprite updates even if we change it in the editor
		if is_node_ready():
			$Sprite2D.texture = value

func _ready():
	# Set the texture when the piece first appears
	if piece_texture:
		$Sprite2D.texture = piece_texture

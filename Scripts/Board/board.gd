extends Node2D

signal piece_selected(piece_ref)

var safe_tiles : Array = [0, 8, 13, 21, 26, 34, 39, 47]
var starting_pos_avail : Dictionary = {'Red' : [] , 'Blue' : [], 'Green' : [], 'Yellow' : []}

# Called when the node enters the scene tree for the first time.
func _ready():
	for piece in get_tree().get_nodes_in_group("pieces"):
		# We need to find the Area2D child that has the signal
		# Assuming your Area2D is named "Area2D" inside the piece
		var area = piece.find_child("Area2D") 
		if area:
			area.piece_clicked.connect(_on_piece_clicked)

func _on_piece_clicked(piece_ref):
	print("Got the event in board")
	piece_selected.emit(piece_ref) # Pass the message up to Level

# The Level calls this function back down
func move_piece_out(piece_ref: Node2D):
	# 1. Identify the correct path based on the piece color
	# Assuming your piece has a 'color' variable (e.g., "Red")
	var color = piece_ref.color
	
	var path_name = color + "Path2D"
	var target_path = get_node(path_name)
	#print(path_name, target_path)
	starting_pos_avail[color].append(piece_ref.position)
	
	if not target_path:
		print("Error: Could not find path ", path_name)
		return
	
	piece_ref.current_tile_index = 0 # Start at the first point
	
	# FIX: Convert local point to global coordinates
	var local_start = target_path.curve.get_point_position(0)
	var global_start = target_path.to_global(local_start) # This accounts for rotation of Path2d !
		
	# 3. Create the Tween
	var tween = create_tween()
	
	# Animate the piece from Base to Path Start
	# We use TRANS_BACK and EASE_OUT for a nice "hop" effect
	tween.tween_property(piece_ref, "global_position", global_start, 0.6)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
	
	# 4. Once the tween finishes, attach it to the PathFollow2D
	tween.finished.connect(func(): _attach_to_path(piece_ref, target_path))
	
func _attach_to_path(piece: Node2D, target_path: Path2D):
	# 1. Create a fresh follower on the board's path
	var follower = PathFollow2D.new()
	follower.loop = false
	follower.rotates = false
	# 2. Add the follower to the Path2D first
	target_path.add_child(follower)
	# 3. Reparent the piece into this new follower
	# This keeps the 'piece' script alive and its references intact
	piece.reparent(follower)
	
# We need a way to track which 'tile' the piece is on
# You can add this variable to your piece.gd script
# var current_tile_index: int = 0

func move_piece_forward(piece: Node2D, steps: int):
	var follower = piece.get_parent() as PathFollow2D
	if not follower: return
	
	var path_node = follower.get_parent() as Path2D
	var curve = path_node.curve
	var sprite = piece.get_node("Sprite2D") # Get sprite once outside the loop

	var main_tween = create_tween()

	for i in range(steps):
		piece.current_tile_index += 1

		if piece.current_tile_index >= curve.get_point_count():
			piece.current_tile_index = curve.get_point_count() - 1
			break

		var target_pos = curve.get_point_position(piece.current_tile_index)
		var target_offset = curve.get_closest_offset(target_pos)

		# --- STEP START ---
		# 1. Move Forward
		main_tween.tween_property(follower, "progress", target_offset, 0.2)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_IN_OUT)

		# 2. Hop Up (Runs at the same time as Move Forward)
		main_tween.parallel().tween_property(sprite, "position:y", -40, 0.1)\
			.set_trans(Tween.TRANS_QUAD)\
			.set_ease(Tween.EASE_OUT)
		
		# 3. Fall Down (Happens after the 'Hop Up' finishes)
		main_tween.tween_property(sprite, "position:y", 0, 0.1)\
			.set_trans(Tween.TRANS_QUAD)\
			.set_ease(Tween.EASE_IN)
		
		# 4. Small pause between tiles
		main_tween.tween_interval(0.05)
		# --- STEP END ---
		
	main_tween.finished.connect(func():
		check_for_collisions(piece)
		# Optional: update UI or signal Level that turn is truly over here
		print("Turn animation finished, collisions checked.")
	)

func send_back_to_base(piece: Node2D):
	# 1. Identify the PathFollow2D (it's the parent of the piece)
	var follower = piece.get_parent()

	# 2. Extract the piece from the path
	# We move it back to the Board or its original Pieces folder
	var color_folder = get_node(piece.color + "Pieces")
	piece.reparent(color_folder)

	# 3. Reset the piece's game data
	piece.current_tile_index = 0

	# 4. Animate the "defeat" fly-back
	var tween = create_tween()
	# Use the home_position we saved in the piece's _ready()
	tween.tween_property(piece, "position", piece.home_position, 0.6)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_IN_OUT)

	# 5. Clean up the now-empty PathFollow2D from the board
	follower.queue_free()
	
func check_for_collisions(moved_piece: Node2D):
	var moved_pos = moved_piece.global_position
	
	# 1. Identify all pieces at this specific global position
	var pieces_on_tile = []
	for p in get_tree().get_nodes_in_group("pieces"):
		# Check if the piece is on the board (has a PathFollow2D parent)
		if p.get_parent() is PathFollow2D:
			# Use a small distance threshold (10 pixels) to account for float math
			if p.global_position.distance_to(moved_pos) < 10:
				pieces_on_tile.append(p)

	# 2. Check if this is a safe tile
	# (You should define your safe_tiles indices based on your Path2D points)
	if moved_piece.current_tile_index in safe_tiles:
		print("Safe tile: Arranging stack.")
		arrange_stacked_pieces(pieces_on_tile)
		return

	# 3. If NOT safe, check for capture
	for other in pieces_on_tile:
		if other != moved_piece and other.color != moved_piece.color:
			send_back_to_base(other)
	
	# 4. After potential captures, arrange whatever is left
	# Re-scan or filter the list to arrange remaining friendly pieces
	var remaining = pieces_on_tile.filter(func(p): return is_instance_valid(p) and p.get_parent() is PathFollow2D)
	arrange_stacked_pieces(remaining)
	
func arrange_stacked_pieces(pieces: Array):
	var count = pieces.size()
	if count <= 1:
		# Reset the single piece to the center
		if count == 1:
			var sprite = pieces[0].get_node("Sprite2D")
			create_tween().tween_property(sprite, "position", Vector2.ZERO, 0.2)
		return

	# Define the "spread" distance
	var spread = 15.0 
	
	for i in range(count):
		var sprite = pieces[i].get_node("Sprite2D")
		var angle = i * (TAU / count) # TAU is 2*PI (full circle)
		
		# Calculate the new offset position
		var offset = Vector2(cos(angle), sin(angle)) * spread
		
		# Animate the pieces "fanning out"
		var tween = create_tween()
		tween.tween_property(sprite, "position", offset, 0.2)\
			.set_trans(Tween.TRANS_SINE)\
			.set_ease(Tween.EASE_OUT)
	
	
func _process(delta: float) -> void:
	pass

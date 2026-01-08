extends Node2D

var turns : Array = []
# Using @onready is the best way to get a reference to your UI nodes
@onready var dice_label: Label = %DiceRollNumbers
@onready var color_label: Label = %PlayerColorLabel

		
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Clear the label at the start
	MultiplayerManager.players_updated.connect(update_color_display)
	dice_label.text = "Dice Rolls: "
	
func update_color_display():
	var my_id = multiplayer.get_unique_id()
	# Check if the dictionary actually has our ID yet
	if MultiplayerManager.players.has(my_id):
		var my_color = MultiplayerManager.players[my_id]
		color_label.text = "You are: " + my_color
		# Optional: Change the label color to match
		color_label.modulate = Color(my_color.to_lower()) 
	else:
		color_label.text = "Assigning Color..."


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta: float) -> void:
	#pass


func _on_button_pressed() -> void:
	request_roll.rpc_id(1) # Send request specifically to Server (ID 1)

@rpc("any_peer", "call_local")
func request_roll():
	turns.clear()
	if not multiplayer.is_server(): return
	
	var dice_roll = randi_range(1, 6)
	
	print("Got a dice roll of: " + str(dice_roll))	
	turns.append(dice_roll)	
	
	while(dice_roll == 1 or dice_roll == 6):
		print("Got a dice roll of: " + str(dice_roll))
		dice_roll = randi_range(1, 6)		
		turns.append(dice_roll)	
	
	show_dice_results.rpc(turns)
	
@rpc("authority", "call_local")
func show_dice_results(new_turns : Array) -> void:
	turns = new_turns
	# This joins the array elements into a string separated by commas
	# e.g., "Dice Rolls: 6, 1, 4"
	dice_label.text = "Dice Rolls: " + ", ".join(new_turns)


func _on_board_piece_selected(piece_ref: Node2D) -> void:
	print("Came till here", turns, piece_ref)
	if turns.is_empty():
		return
	# 1. Find out what color THIS player is
	var my_id = multiplayer.get_unique_id()
	var my_color = MultiplayerManager.players.get(my_id)

	# 2. Check if it matches the piece
	if piece_ref.color != my_color:
		print("Not your piece! You are ", my_color, " but this is ", piece_ref.color)
		return
	# Convert the node to a path (e.g., "Board/RedPiece1")
	var piece_path = get_path_to(piece_ref)
	print(piece_path)
	request_move.rpc_id(1, piece_path)

@rpc("any_peer", "call_local")
func request_move(piece_ref_path : NodePath):
	if not multiplayer.is_server(): return
	
	# CHECK: Is this node already on a track?
	# If the piece_ref is the PathFollow2D itself:
	# Get ID of the client who called this RPC
	var sender_id = multiplayer.get_remote_sender_id()
	var sender_color = MultiplayerManager.players.get(sender_id)

	var piece_ref = get_node(piece_ref_path)

	# Verify color ownership on server
	if piece_ref.color != sender_color:
		print("Illegal move attempt by player ", sender_id)
		return
		
	print("Got Piece Ref : ", piece_ref, piece_ref.get_parent(), turns)
	if piece_ref.get_parent() is PathFollow2D:
		var move_value = turns.pop_front()
		# Tell everyone to update UI and move piece
		sync_game_state.rpc(turns, piece_ref_path, move_value, "forward")
	
	# OR: If piece_ref is still the original Node2D in the base folder
	else:
		if turns.has(6) or turns.has(1):
			var value = 6 if turns.has(6) else 1
			turns.erase(value)
			sync_game_state.rpc(turns, piece_ref_path, value, "out")
		else:
			print("Need 1 or 6 to exit base")

@rpc("authority", "call_local", "reliable")
func sync_game_state(new_turns: Array, piece_path: NodePath, move_value: int, action_type: String):
	# Update the local turns list on every machine
	turns = new_turns
	show_dice_results(turns)
	
	var piece_ref = get_node(piece_path)
	
	# Execute the visual movement
	if action_type == "forward":
		$Board.move_piece_forward(piece_ref, move_value)
	elif action_type == "out":
		$Board.move_piece_out(piece_ref)

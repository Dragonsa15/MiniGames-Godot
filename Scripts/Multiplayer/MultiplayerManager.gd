extends Node

var peer = ENetMultiplayerPeer.new()
const PORT = 42069
signal players_updated # Add this at the top

# Dictionary to store { peer_id : color_name }
var players = {} 


func host_game():
	peer.create_server(PORT, 4)
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_player_connected)
	# ADD THIS: Assign the host (ID 1) to Red immediately
	players[1] = "Red"
	sync_players(players) 
	print("Hosting as Red on: ", PORT)

func join_game(ip):
	peer.create_client(ip, PORT)
	multiplayer.multiplayer_peer = peer

func _on_player_connected(id):
	# The first person (Host) is usually Red, second is Blue, etc.
	var colors = ["Red", "Blue", "Green", "Yellow"]
	var assigned_color = colors[players.size()]
	players[id] = assigned_color
	
	# Tell everyone about the new player mapping
	sync_players.rpc(players)

@rpc("authority", "reliable")
func sync_players(new_dict):
	players = new_dict
	players_updated.emit()

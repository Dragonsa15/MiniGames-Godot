extends Control

@onready var ip_input: LineEdit = %LineEdit

func _ready() -> void:
	# Connect signals from your MultiplayerManager Autoload
	# This lets the UI know when to hide itself
	multiplayer.peer_connected.connect(_on_connected)

func _on_host_pressed() -> void:
	MultiplayerManager.host_game()
	# Optional: Hide UI immediately for host
	self.hide() 

func _on_join_pressed() -> void:
	var ip = ip_input.text
	if ip == "":
		ip = "127.0.0.1" # Default to localhost
	
	MultiplayerManager.join_game(ip)

func _on_connected(_id):
	# Hide the menu once we are successfully in a game
	self.hide()

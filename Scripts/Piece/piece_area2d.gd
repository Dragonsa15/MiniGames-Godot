extends Area2D
signal piece_clicked(piece_ref)	

func _on_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		print("Got the event in piece Area2D", event)
		print(owner)
		piece_clicked.emit(owner)
		

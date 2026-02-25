extends Button



func _on_button_down() -> void:
	get_parent().queue_free()

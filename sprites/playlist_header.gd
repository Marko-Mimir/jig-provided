extends PanelContainer
class_name Header

@export var nameLabel : RichTextLabel
@export var desc : RichTextLabel
@export var sep : HSeparator
@export var hbox : VBoxContainer

func set_properties(n : String, d : String):
	nameLabel.text = n
	desc.text = d

func add_child_to_hbox(child : Node):
	hbox.add_child(child)

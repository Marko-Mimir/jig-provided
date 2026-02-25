extends Control
class_name PlaylistSelector

@export var template : Button
@export var list : VBoxContainer

var PlayList : Dictionary [Button, int]

signal selected(PlaylistId : int)

func wipe() -> void:
	for x in PlayList.keys():
		if is_instance_valid(x):
			x.queue_free()
	PlayList = {}

func open() -> void:
	wipe()
	visible = true
	DbManager.db.query("SELECT * FROM playlists")
	for pl in DbManager.db.query_result:
		var p = template.duplicate()
		p.visible = true
		var regex = RegEx.new()
		regex.compile("\\[.*?\\]")
		var text_without_tags = regex.sub(pl["name"], "", true)
		p.text = text_without_tags
		list.add_child(p)
		p.button_down.connect(buttonDown.bind(p))
		PlayList.set(p, pl["id"])

func buttonDown(buttonObj : Button):
	selected.emit(PlayList.get(buttonObj))
	visible = false

func _on_template_button_down() -> void:
	visible = false

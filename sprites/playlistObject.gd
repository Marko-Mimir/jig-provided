extends contextObject
class_name playlistObject

@export var normal : StyleBoxTexture
@export var selected : StyleBoxTexture
@export var button : Button
@export var image : TextureRect
@export var playlistName : RichTextLabel
var id := -1

signal select(obj : playlistObject)
signal bubbleUp(condtion : bubbleCondition, args : Array)

enum bubbleCondition {PLAY, EDIT, DELETE}

func play() -> void:
	bubbleUp.emit(bubbleCondition.PLAY, [id])

func edit() -> void:
	bubbleUp.emit(bubbleCondition.EDIT, [id])

func delete() -> void:
	bubbleUp.emit(bubbleCondition.DELETE, [id])

func deselect() -> void:
	button.add_theme_stylebox_override("normal", normal)

func _ready() -> void:
	add_option("play", "Play playlist")
	add_option("edit", "Edit playlist")
	add_option("delete", "Delete Playlist")
	if id <= 0: options = {};
	button.pressed.connect(buttonPressed)
	button.mouse_entered.connect(grab_contex)

func set_text(alias : String, idnum : int, file_path : String = ""):
	playlistName.text = alias
	id = idnum
	if file_path != "" or file_path == null:
		if file_path.begins_with("res://"):
			image.texture = load(file_path)
			return
		var i = Image.new()
		i.load(file_path)
		image.texture = ImageTexture.create_from_image(i)

func buttonPressed() -> void:
	select.emit(self)
	button.add_theme_stylebox_override("normal", selected)

func highlight() -> void:
	button.add_theme_stylebox_override("normal", selected)

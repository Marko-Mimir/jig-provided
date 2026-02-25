extends contextObject
class_name SongContainer

@export var font : Font
@export var button : Button
@export var title : RichTextLabel
@export var duration : RichTextLabel
@export var description : RichTextLabel
@export var editDesc : LineEdit
@export var playBox : ColorRect

var song_id : int
var file_path : String

enum bubbleCondition {QUEUE, DESCRIPTION, ADD, FADE}

signal song_clicked(song_id : int, loop : bool)
signal bubbleUp(what : bubbleCondition, data : Array)

func play() -> void:
	song_clicked.emit(song_id, false)

func loop() -> void:
	song_clicked.emit(song_id, true)

func add_description() -> void:
	description.visible = false
	editDesc.text = description.text
	if editDesc.text == " ": editDesc.text = "";
	editDesc.visible = true
	editDesc.grab_focus()
	editDesc.caret_column = editDesc.text.length()

func queue() -> void:
	bubbleUp.emit(bubbleCondition.QUEUE, [song_id])

func add() -> void:
	bubbleUp.emit(bubbleCondition.ADD, [song_id])

func fade() -> void:
	bubbleUp.emit(bubbleCondition.FADE, [song_id])

func _ready() -> void:
	
	add_option("play", "Play song")
	add_option("loop", "Loop song")
	add_option("fade", "Fade into song")
	add_option("queue", "Add to queue")
	add_option("add", "Add to playlist")
	add_option("add_description", "Edit song description.")
	button.mouse_entered.connect(grab_contex)
	title.selection_enabled = false
	description.selection_enabled = false
	duration.selection_enabled = false

func set_song(song : Dictionary):
	song_id = song["id"]
	file_path = song["file_path"]
	title.text = song.get("title", "Unknown")
	duration.text = time_convert(song.get("duration", 0))
	description.text = song.get("description", "")


func debug_set_values(song_title : String, song_duration : int, song_desc : String):
	title.text = song_title
	duration.text = time_convert(song_duration)
	description.text = song_desc


func time_convert(time_in_sec : int) -> String:
	var seconds = time_in_sec%60
	var minutes = (time_in_sec/60)%60
	
	#returns a string with the format "HH:MM:SS"
	return "%02d:%02d" % [minutes, seconds]

func on_click() -> void:
	song_clicked.emit(song_id, false)
	ctx.visible = false

func start() -> void:
	playBox.visible = !playBox.visible

func submitDescription(new_text: String) -> void:
	editDesc.release_focus()
	editDesc.visible = false
	if new_text == "":
		new_text = " "
	description.text = new_text
	description.visible = true
	bubbleUp.emit(bubbleCondition.DESCRIPTION, [description.text, song_id])

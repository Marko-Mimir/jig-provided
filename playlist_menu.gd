extends Control
class_name playlistMenu

@export var list : VBoxContainer
@export var playlist : PackedScene
@export var songMenu : songControl
@export var playlistEditor : PlaylistManager

var plList : Dictionary[int, playlistObject]
var selected : playlistObject
var audio : AudioProcesser
var homeId := -1
var hasNew := false

func bubble(condition : playlistObject.bubbleCondition, args : Array):
	match condition:
		playlistObject.bubbleCondition.PLAY:
			audio.play_playlist(args[0])
		playlistObject.bubbleCondition.EDIT:
			select(args[0])
			DbManager.db.query_with_bindings("SELECT * FROM playlists WHERE id=?",[args[0]])
			playlistEditor.editId = args[0]
			playlistEditor.editing = true
			playlistEditor.editPlaylist(DbManager.db.query_result[0])
			songMenu.playlistId = -4
		playlistObject.bubbleCondition.DELETE:
			DbManager.delete_playlist(args[0])
			refresh()

func select(id : int):
	if selected:
		selected.deselect()
	selected = plList.get(id)
	print(plList)
	selected.highlight()

func add_pl(Name, id, path = "", s = false) -> playlistObject:
	var pl : playlistObject = playlist.instantiate()
	pl.set_text(Name, id, path)
	list.add_child(pl)
	pl.select.connect(buttonPressed)
	pl.bubbleUp.connect(bubble)
	if s:
		if selected:
			selected.deselect()
		selected = pl
		selected.highlight()
	return pl
	

func refresh() -> void:
	for pl in plList.values():
		if is_instance_valid(pl):
			pl.queue_free()
	DbManager.db.query("SELECT * FROM playlists")
	var res = DbManager.db.query_result
	for pl in res:
		var p : playlistObject = playlist.instantiate()
		p.set_text(pl["name"], pl["id"], pl.get("file_path", ""))
		p.select.connect(buttonPressed)
		list.add_child(p)
		plList.set(pl["id"], p)
		p.bubbleUp.connect(bubble)

func _ready() -> void:
	audio = get_node("%AudioProcesser")
	add_pl("Create Playlist", -4, "res://assets/playlistIcon/create.png")
	add_pl("Home", -3, "res://assets/playlistIcon/Home.png", true)
	
	
	DbManager.song_added.connect(newSongs)
	refresh()
	DbManager.db.query("SELECT * FROM songs WHERE description=' '")
	if !DbManager.db.query_result.is_empty():
		list.move_child(add_pl("Backlog", -1, "res://assets/playlistIcon/Backlog.png"),2)

func newSongs(_name : String, _id : int):
	if hasNew: return
	list.move_child(add_pl("New", -2, "res://assets/playlistIcon/new.png"),2)
	hasNew = true

func buttonPressed(obj : playlistObject):
	ctx.visible = false
	if selected == obj : return;
	songMenu.playlistId = obj.id
	if selected != null:
		selected.deselect()
	selected = obj

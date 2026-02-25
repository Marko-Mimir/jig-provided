extends Control
class_name songControl

@export var where : VBoxContainer
@export var scroll : ScrollContainer
@export var header : PackedScene
@export var songScene : PackedScene
@export var playlistEditor : PlaylistManager
@export var selector : PlaylistSelector
var songObjects : Dictionary[int,SongContainer]
var audio : AudioProcesser
var addToPl : int = -1


# HOME MENU, DISPLAYS ALL SONGS ALPHABETICALLY
#NEW SONGS, NEW SONGS ADDED DURRING RUNTIME, ADDED DYNAMICALLY, FROM MANAGER DB FIND NEW MUSIC
#BACKLOG, ANY SONG WITHOUT A DESCRIPTION

var selected := {'id'=-1,'pl'=-5,'last'=-1}
var playlistId := -3:
	set(value):
		scroll.set_deferred("scroll_vertical", 0)
		if value != playlistId:
			playlistId = value
			refreshSongs()
			return
		playlistId = value

func playlistAdd(playlist : int) -> void:
	var res = DbManager.add_song_into_playlist(playlist, addToPl)
	if !res:
		print("ERROR CAUGH. PUSH MESSAGE?")

func _ready() -> void:
	selector.selected.connect(playlistAdd)
	audio = get_node("%AudioProcesser")
	audio.songChanged.connect(playSong)
	DbManager.song_added.connect(newSongs)
	DbManager.song_removed.connect(newSongs)
	refreshSongs()

func playSong(id : int, plId : int, lastId : int):
	selected["id"] = id
	selected["pl"] = plId
	selected["last"] = lastId
	if playlistId == plId or plId == -5:
		if lastId != -1:
			if songObjects.has(lastId):
				songObjects.get(lastId).playBox.visible = false
		if songObjects.has(id):
			songObjects.get(id).playBox.visible = true

func newSongs(_name : String, _id : int):
	refreshSongs()

func wipeList():
	songObjects = {}
	for child in where.get_children():
		child.queue_free()

func songClicked(song_id : int, loop : bool):
	if loop:
		audio.loopSong(song_id)
	else:
		audio.play_playlist(playlistId, song_id)

func add_header(n, d):
	var head : Header = header.instantiate()
	head.set_properties(n,d)
	where.add_child(head)

func refreshSongs():
	playlistEditor.visible = false
	wipeList()
	var songList : Array[Dictionary] = []
	match playlistId:
		-4: #CreateNewPlaylist
			playlistEditor.makePlaylist()
			return
		-3: #Home
			DbManager.db.query("SELECT * FROM songs")
			songList = DbManager.db.query_result
			add_header("Home", "Home is where the music lies.")
		-2: #New
			DbManager.db.query_with_bindings("SELECT * FROM songs WHERE created_at >= ?", [DbManager.startDatetime])
			songList = DbManager.db.query_result
			add_header("New", "[wave]Shiney and new!")
		-1: #Backlog
			DbManager.db.query("SELECT * FROM songs WHERE description = ' '")
			add_header("Backlog", "The playlist songs without description call home.")
			songList = DbManager.db.query_result
		_: #Anything Else
			songList = DbManager.get_playlist_songs(playlistId)
			DbManager.db.query_with_bindings("SELECT * FROM playlists WHERE id = ?", [playlistId])
			var pl : Dictionary = DbManager.db.query_result[0]
			add_header(pl["name"], pl["description"])
	
	if songList.is_empty():
		var head : Header = header.instantiate()
		head.set_properties("[bgcolor=#5c1919]There are no songs to play :c", "")
		var but : Button = Button.new()
		but.text = "Open song folder"
		but.pressed.connect(DbManager.open_song_folder)
		head.add_child_to_hbox(but)
		head.sep.visible = false
		head.desc.visible = false
		where.add_child(head)
	for song in songList:
		var s : SongContainer = songScene.instantiate()
		s.set_song(song)
		where.add_child(s)
		s.song_clicked.connect(songClicked)
		s.bubbleUp.connect(bubble)
		
		songObjects.set(song["id"], s)
	
	if playlistId == selected["pl"] or selected["pl"] == -5:
		var lastId = selected["last"]
		var id = selected["id"]
		if lastId != -1:
			if songObjects.has(lastId):
				songObjects.get(lastId).playBox.visible = false
		if songObjects.has(id):
			songObjects.get(id).playBox.visible = true

func bubble(condition : SongContainer.bubbleCondition, data : Array):
	pass
	match condition:
		SongContainer.bubbleCondition.QUEUE:
			audio.add_next(data[0])
		SongContainer.bubbleCondition.ADD:
			selector.open()
			addToPl = data[0]
		SongContainer.bubbleCondition.DESCRIPTION:
			DbManager.db.query_with_bindings("UPDATE songs SET description = ? WHERE id = ?", data)
		SongContainer.bubbleCondition.FADE:
			audio.fade_into(data[0])

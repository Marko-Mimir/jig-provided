extends Node
class_name DatabaseManager


@export var fileDialog : FileDialog

var db : SQLite
var musicPath : String
var lastDir : PackedStringArray = PackedStringArray([])
var startDatetime 

signal song_added(title : String, id : int)
signal song_removed(title : String, id : int)

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_validate_old_music()
		_search_for_new_music()
		

#On refocus handle validating if old music still exists.
func _validate_old_music():
	var dir := DirAccess.open(musicPath)
	if dir == null: printerr("Could not open music folder."); return
	var cur := dir.get_files()
	if cur == lastDir:
		return
	var prev_set :={}
	for v in lastDir:
		prev_set[v] = true
	
	var invalid := PackedStringArray()
	for v in prev_set:
		if not cur.has(v):
			invalid.append(v)
	for file : String in invalid:
		var path = dir.get_current_dir()+"/"+file
		remove_song("file_path", path)
		await get_tree().process_frame
#On refocus handle searching for new music.
func _search_for_new_music():
	var dir := DirAccess.open(musicPath)
	if dir == null: printerr("Could not open music folder."); return
	var cur := dir.get_files()
	if cur == lastDir:
		return
	
	#sort out new items.
	var prev_set :={}
	for v in lastDir:
		prev_set[v] = true
	var new := PackedStringArray()
	for v in cur:
		if not prev_set.has(v):
			new.append(v)
	
	for file : String in new:
		var path = dir.get_current_dir()+"/"+file
		add_song(file.get_basename(), get_audio_duration(path), path)
		await get_tree().process_frame
	lastDir = cur

func get_audio_duration(path : String) -> int:
	if not FileAccess.file_exists(path):
		print("PATH INVALID!")
		return 0
	
	var stream := AudioStreamMP3.new()
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null: return 0;
	
	stream.data = file.get_buffer(file.get_length())
	
	return int(stream.get_length())

func _ready() -> void:
	startDatetime = Time.get_datetime_string_from_system(true)
	startDatetime = startDatetime.replace("T", " ")
	db = SQLite.new()
	DirAccess.make_dir_absolute("user://music")
	if OS.has_feature("debug"):
		db.path = "res://"
		musicPath = "user://music/"
	else:
		db.path = str(OS.get_executable_path()).get_base_dir()
		musicPath = str(OS.get_executable_path()).get_base_dir() + "/music"
	db.open_db()
	
	_create_tables()
	
	db.query("SELECT DISTINCT title FROM songs")
	for val in db.query_result:
		lastDir.append(val["title"]+".mp3")
	_validate_old_music()
	_search_for_new_music()

func _create_tables() -> void:
	db.query("""
		CREATE TABLE IF NOT EXISTS playlists (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			name TEXT NOT NULL,
			description TEXT,
			file_path TEXT,
			created_at TEXT DEFAULT CURRENT_TIMESTAMP
		);
	""")
	
	db.query("""
		CREATE TABLE IF NOT EXISTS songs (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			title TEXT NOT NULL,
			description TEXT,
			duration INTEGER,
			file_path TEXT NOT NULL,
			created_at TEXT DEFAULT CURRENT_TIMESTAMP
		);
	""")
	
	db.query("""
		CREATE TABLE IF NOT EXISTS playlist_songs (
			playlist_id INTEGER NOT NULL,
			song_id INTEGER NOT NULL,
			position INTEGER NOT NULL,
			PRIMARY KEY (playlist_id, song_id)
		)
	""")

func remove_song(query : String, value):
	var q = " songs WHERE "+query
	db.query_with_bindings("DELETE FROM"+q+"=?", [str(value)])
	#I dont actully need the data in the signal but i dont wanna remove it.
	song_removed.emit("", 0)

func add_song(title : String, duration : int, file_path : String, description : String = " ")-> void:
	db.query_with_bindings(
		"INSERT INTO songs (title, description, duration, file_path) VALUES (?,?,?,?)",
		[title, description, duration, file_path]
	)
	song_added.emit(title, db.last_insert_rowid)

func create_playlist(plName : String, description : String, file_path : String = "res://assets/playlist.png")-> void:
	db.query_with_bindings(
		"INSERT INTO playlists (name, description, file_path) VALUES (?, ?,?)",
		[plName, description, file_path]
	)

func open_song_folder()->void:
	OS.shell_open(ProjectSettings.globalize_path(musicPath))

func delete_playlist(playlist_id:int)->void:
	db.query_with_bindings("DELETE FROM playlists WHERE id=?", [playlist_id])

func add_song_into_playlist(playlist_id:int, song_id:int, order:int = 0)->bool:
	if order == 0:
		db.query("SELECT position FROM playlist_songs")
		var sort = db.query_result
		if !db.query_result.is_empty():
			sort.sort_custom(func(a,b)->int: return a["position"] > b["position"])
			order = sort[0]["position"]+1
		else:
			order = 1
	
	return db.query_with_bindings(
		"INSERT INTO playlist_songs (playlist_id, song_id, position) VALUES (?, ?, ?)",
		[playlist_id, song_id, order]
	)
	

# EXAMPLE STRUCTURE
#[ !!!Duration is in seconds!!!
#	{"id"=1, "title":"Takedown", "description":"fun pop", "duration":"183", "file_path":"res://music/test.mp3", "position": 1},
#	{"id"=5, "title":"Bring Me To Life", "description":"", "duration":"253", file_path":"res://music/test2.mp3", "position": 2}
#]
func get_playlist_songs(playlist_id : int) -> Array[Dictionary]:
	db.query_with_bindings("""
		SELECT
			s.id,
			s.title,
			s.description,
			s.duration,
			s.file_path,
			ps.position
		FROM playlist_songs ps
		JOIN songs s ON s.id = ps.song_id
		WHERE ps.playlist_id = ?
		ORDER BY ps.position
	""", [playlist_id])
	
	return db.query_result

func move_song(playlist_id : int, song_id : int, new_position: int):
	db.query_with_bindings(
		"UPDATE playlist_songs SET position = ? WHERE playlist_id = ? AND song_id = ?",
		[new_position, playlist_id, song_id]
	)

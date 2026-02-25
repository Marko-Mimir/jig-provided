extends Node2D
class_name AudioProcesser

# Audio processer needs a Queue, use controls, have loop songs allowed.

@export var songStream : AudioStreamPlayer
@export var nextSongStream : AudioStreamPlayer
@export var shuffle : CheckBox
@export var loop : CheckBox
@export var play : CheckBox
@export var songName : RichTextLabel
@export var timeline : HSlider
@export var crossfade : CheckBox
@export var durration : RichTextLabel
@export var current : RichTextLabel
@export var volume : HSlider

var crossfadeTime := 10.0
var lastid := -1
var isDragging := false
var backlog : Array[Dictionary] = []
var currentPlaylist : int = 0
var currentSongs : Array[Dictionary] = []
var currentSong : Dictionary = {}
var nextSong : Dictionary = {}
var currentQueue : Array[Dictionary] = []
var isCrossfading := false
var crossfadeTween : Tween

signal songChanged(id : int, playlistInt : int, lastId : int)

func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("pause"):
		play.button_pressed = !play.button_pressed
		pausePlay()

func _fade_in_current_on_play() -> void:
	# Fade in the currently playing songStream if crossfade is enabled
	if !crossfade or !crossfade.button_pressed:
		return
	if !songStream or !songStream.playing:
		return

	# Kill any existing tween (don’t fight crossfade tween)
	if crossfadeTween:
		crossfadeTween.kill()
		crossfadeTween = null

	var target_db := _get_target_volume_db()
	var fade_in_time := minf(1.25, crossfadeTime) # quick fade-in on play

	songStream.volume_db = -80.0
	crossfadeTween = create_tween()
	crossfadeTween.set_trans(Tween.TRANS_SINE)
	crossfadeTween.set_ease(Tween.EASE_IN_OUT)
	crossfadeTween.tween_property(songStream, "volume_db", target_db, fade_in_time)

func _ready() -> void:
	songStream.finished.connect(_on_song_finished)
	nextSongStream.finished.connect(_on_next_song_finished)

	# Optional: keep volume consistent if user drags slider
	if volume:
		volume.value_changed.connect(_on_volume_changed)

	_apply_target_volume_to_players()


# -------------------------
# Volume helpers
# -------------------------

func _get_target_volume_db() -> float:
	# volume.value is linear 0..2; convert to dB for AudioStreamPlayer.volume_db
	# Clamp to avoid -INF from 0
	var lin := 0.0001
	if volume:
		lin = clampf(volume.value, 0.0001, 2.0)
	return linear_to_db(lin)

func _apply_target_volume_to_players() -> void:
	var target_db := _get_target_volume_db()

	# While crossfading, current player might be intentionally fading out,
	# so we only force volume on the "active" player when NOT crossfading.
	if !isCrossfading and songStream:
		songStream.volume_db = target_db

	# If next is just idle (not playing), keep it at target too.
	# If it's actively crossfading, its tween controls the volume.
	if nextSongStream and !isCrossfading and !nextSongStream.playing:
		nextSongStream.volume_db = target_db

func _on_volume_changed(_v: float) -> void:
	# If not crossfading, just set current stream.
	# If crossfading, nudge the "top" level by scaling both players:
	# - Keep their relative fade positions by shifting both by the same delta.
	var target_db := _get_target_volume_db()

	if !isCrossfading:
		songStream.volume_db = target_db
		return

	# Crossfade in progress:
	# shift both volumes by same amount relative to a baseline of 0 dB target
	# so your fade curve stays intact but overall loudness changes.
	var baseline_db := 0.0
	var delta := target_db - baseline_db
	songStream.volume_db += delta
	nextSongStream.volume_db += delta


# -------------------------
# Playlist / queue
# -------------------------

func play_playlist(playlistId: int, songId : int = 0) -> void:
	currentSongs = []
	currentPlaylist = playlistId

	match playlistId:
		-3: # Home
			DbManager.db.query("SELECT * FROM songs")
			currentSongs = DbManager.db.query_result
		-2: # New
			DbManager.db.query_with_bindings("SELECT * FROM songs WHERE created_at >= ?", [DbManager.startDatetime])
			currentSongs = DbManager.db.query_result
		-1: # Backlog
			DbManager.db.query("SELECT * FROM songs WHERE description = ' '")
			currentSongs = DbManager.db.query_result
		_: # Anything else
			currentSongs = DbManager.get_playlist_songs(playlistId)

	currentQueue = currentSongs.duplicate_deep()
	if shuffle.button_pressed:
		currentQueue.shuffle()

	# Only insert a specific song if requested
	if songId != 0:
		DbManager.db.query_with_bindings("SELECT * FROM songs WHERE id = ?", [songId])
		if DbManager.db.query_result.size() > 0:
			currentQueue.insert(0, DbManager.db.query_result[0])

	if currentQueue.is_empty():
		play.button_pressed = false
		return

	currentSong = currentQueue.pop_front()
	playSong(currentSong)

func refresh_queue() -> void:
	currentQueue = currentSongs.duplicate_deep()
	if shuffle.button_pressed:
		currentQueue.shuffle()

	if loop.button_pressed:
		backlog.insert(0, currentSong)
		if currentQueue.is_empty():
			return
		currentSong = currentQueue.pop_front()
		playSong(currentSong)
		return

	play.button_pressed = false

func add_queue() -> void:
	# Properly refill currentQueue (append array contents, not nest arrays)
	var new_queue := currentSongs.duplicate_deep()
	if shuffle.button_pressed:
		new_queue.shuffle()
	currentQueue.append_array(new_queue)

func add_next(songId : int) -> void:
	DbManager.db.query_with_bindings("SELECT * FROM songs WHERE id = ?", [songId])
	if DbManager.db.query_result.size() > 0:
		currentQueue.insert(0, DbManager.db.query_result[0])

func add_backlog(song : Dictionary) -> void:
	backlog.insert(0, song)
	if backlog.size() > 10:
		backlog.pop_back()


# -------------------------
# Song load/play
# -------------------------

func importSong(path) -> AudioStreamMP3:
	var stream := AudioStreamMP3.new()
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null

	stream.data = file.get_buffer(file.get_length())
	return stream

func loopSong(songId : int) -> void:
	currentPlaylist = -5
	currentSongs = []
	loop.button_pressed = true

	DbManager.db.query_with_bindings("SELECT * FROM songs WHERE id = ?", [songId])
	if DbManager.db.query_result.is_empty():
		return

	currentSongs.insert(0, DbManager.db.query_result[0])
	currentQueue = currentSongs.duplicate_deep()

	currentSong = currentQueue.pop_front()
	playSong(currentSong)

func playSong(song : Dictionary) -> void:
	# Cancel any crossfade in progress cleanly
	_cancel_crossfade()

	var stream := importSong(song.get("file_path", ""))
	if stream == null:
		return

	songStream.stream = stream
	songStream.play()

	songName.text = song.get("title", "")
	durration.text = time_convert(int(song.get("duration", 0)))

	timeline.max_value = songStream.stream.get_length()
	timeline.value = 0.0

	# If crossfade is enabled, fade-in on play. Otherwise set volume instantly.
	if crossfade and crossfade.button_pressed:
		_fade_in_current_on_play()
	else:
		songStream.volume_db = _get_target_volume_db()

	songChanged.emit(int(song.get("id", -1)), currentPlaylist, lastid)
	lastid = int(song.get("id", -1))
	play.button_pressed = true


func time_convert(time_in_sec : int) -> String:
	var seconds = time_in_sec % 60
	var minutes = (time_in_sec / 60) % 60
	return "%02d:%02d" % [minutes, seconds]


# -------------------------
# Crossfade
# -------------------------

func fade_into(songId : int) -> void:
	DbManager.db.query_with_bindings("SELECT * FROM songs WHERE id = ?", [songId])
	if DbManager.db.query_result.is_empty():
		return

	currentQueue.insert(0, DbManager.db.query_result[0])

	if play.button_pressed == false:
		play.button_pressed = true

	start_crossfade()

func start_crossfade() -> void:
	if isCrossfading or currentQueue.is_empty():
		return

	# Ensure we have something after popping
	if currentQueue.size() == 1:
		add_queue()
	if currentQueue.is_empty():
		return

	isCrossfading = true

	nextSong = currentQueue.pop_front()

	var next_stream := importSong(nextSong.get("file_path", ""))
	if next_stream == null:
		isCrossfading = false
		return

	nextSongStream.stream = next_stream

	# Start next at silence
	nextSongStream.volume_db = -80.0
	nextSongStream.play()

	# Kill old tween
	if crossfadeTween:
		crossfadeTween.kill()
		crossfadeTween = null

	# Crossfade target level comes from slider
	var target_db := _get_target_volume_db()

	# True overlap: both tweens run in parallel
	crossfadeTween = create_tween()
	crossfadeTween.set_trans(Tween.TRANS_SINE)
	crossfadeTween.set_ease(Tween.EASE_IN_OUT)
	crossfadeTween.set_parallel(true)

	crossfadeTween.tween_property(nextSongStream, "volume_db", target_db, crossfadeTime)
	crossfadeTween.tween_property(songStream, "volume_db", -80.0, crossfadeTime)

	crossfadeTween.set_parallel(false)
	crossfadeTween.tween_callback(Callable(self, "_on_crossfade_complete"))

func _on_crossfade_complete() -> void:
	# Old player should be fully faded out now
	songStream.stop()
	songStream.stream = null

	# Swap players
	var temp = songStream
	songStream = nextSongStream
	nextSongStream = temp

	# Reset the now-idle "next" player
	nextSongStream.stop()
	nextSongStream.stream = null
	nextSongStream.volume_db = _get_target_volume_db()

	# Update current song info/UI
	currentSong = nextSong
	songName.text = currentSong.get("title", "")
	durration.text = time_convert(int(currentSong.get("duration", 0)))

	if songStream.stream != null:
		timeline.max_value = songStream.stream.get_length()
	timeline.value = 0.0

	songChanged.emit(int(currentSong.get("id", -1)), currentPlaylist, lastid)
	lastid = int(currentSong.get("id", -1))

	isCrossfading = false
	crossfadeTween = null

func _cancel_crossfade() -> void:
	if crossfadeTween:
		crossfadeTween.kill()
		crossfadeTween = null

	isCrossfading = false

	# Stop/prep next player
	if nextSongStream:
		nextSongStream.stop()
		nextSongStream.stream = null
		nextSongStream.volume_db = _get_target_volume_db()

	# Ensure current is at target if playing
	if songStream and songStream.playing:
		songStream.volume_db = _get_target_volume_db()


# -------------------------
# Process / timeline
# -------------------------

func _process(_delta: float) -> void:
	if songStream.playing and !isDragging:
		timeline.value = songStream.get_playback_position()
		current.text = time_convert(int(timeline.value))

		# Trigger crossfade near the end
		if crossfade.button_pressed and !isCrossfading and !currentQueue.is_empty():
			if timeline.value + crossfadeTime >= float(currentSong.get("duration", 0)):
				start_crossfade()


# -------------------------
# Playback controls
# -------------------------

func _on_song_finished() -> void:
	# If not crossfading, handle normally
	if !isCrossfading:
		music_finished()

func _on_next_song_finished() -> void:
	# If the current song (post-crossfade) ends, go next normally
	if currentQueue.is_empty():
		refresh_queue()
		return

	add_backlog(currentSong)
	currentSong = currentQueue.pop_front()
	playSong(currentSong)

func music_finished() -> void:
	if currentQueue.is_empty():
		refresh_queue()
		return

	add_backlog(currentSong)
	currentSong = currentQueue.pop_front()
	playSong(currentSong)

func skipBack() -> void:
	_cancel_crossfade()

	if backlog.is_empty():
		songStream.play(0)
		return

	if songStream.get_playback_position() > 10.0:
		songStream.play(0)
		return

	currentSongs.insert(0, currentSong)
	currentSong = backlog.pop_front()
	playSong(currentSong)

func skipForward() -> void:
	_cancel_crossfade()

	songStream.stream = null
	nextSongStream.stream = null

	if currentQueue.is_empty():
		refresh_queue()
		return

	add_backlog(currentSong)
	currentSong = currentQueue.pop_front()
	playSong(currentSong)

func pausePlay() -> void:
	songStream.stream_paused = !songStream.stream_paused
	if isCrossfading:
		nextSongStream.stream_paused = songStream.stream_paused

func dragStart() -> void:
	isDragging = true

func _on_time_drag_ended(value_changed: bool) -> void:
	if value_changed:
		songStream.play(timeline.value)
	isDragging = false

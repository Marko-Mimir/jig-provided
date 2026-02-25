extends VBoxContainer
class_name PlaybackCatagory

@export var head : CheckBox
## The ammount of Playback Effects that can play at once in this catagory.
@export_range(1,10) var maxConcurrency : int = 1
## Effect : Effect, the first is the currently selected one, sencond is the conflict. Ex Light rain : Heavy Rain
@export var conflicts : Dictionary[PlaybackEffect, PlaybackEffect]
@export var volume : HSlider
var allEffects : Array[PlaybackEffect]
var selectedEffects : Array[PlaybackEffect]
var streams : Dictionary[PlaybackEffect, AudioStreamPlayer]

func _ready() -> void:
	head.pressed.connect(collapse)
	volume.value_changed.connect(volChange)
	var c = get_children()
	for child in c:
		if child is PlaybackEffect:
			allEffects.append(child)
			if not child.button_down.is_connected(addEffect.bind(child)):
				child.button_down.connect(addEffect.bind(child))

func volChange(val : float)-> void:
	for stream in streams.values():
		stream.volume_db = linear_to_db(clampf(val, 0.0001, 2.0))

func collapse()->void:
	if head.button_pressed:
		visible = false
	else:
		visible = true

func dropEffect(pfx : PlaybackEffect):
	var res : AudioStreamPlayer = streams.get(pfx)
	var fade_out_music := create_tween()
	fade_out_music.tween_property(res, "volume_db", linear_to_db(0.0001), 5.0)
	fade_out_music.finished.connect(killStream.bind(res))
	streams.erase(pfx)

func killStream(res : AudioStreamPlayer):
	print('yerp')
	if res != null:
		res.playing = false
		res.queue_free()

func startEffect(pfx : PlaybackEffect):
	var player = AudioStreamPlayer.new()
	player.stream = pfx.audio
	streams.set(pfx, player)
	var fade_in_music := create_tween()
	fade_in_music.tween_property(player, "volume_db", linear_to_db(volume.value), 1.0).from(linear_to_db(0.0001))
	add_child(player)
	player.play()

func addEffect(pfx : PlaybackEffect):
	if pfx in conflicts.values():
		print('mb conflict')
		var offending : Array[PlaybackEffect] = []
		for key in conflicts.keys():
			if conflicts[key] == pfx:
				offending.append(key)
		for off in offending:
			if off in selectedEffects:
				var gone = selectedEffects.pop_at(selectedEffects.find(off))
				gone.select()
				dropEffect(gone)
				break
	pfx.select()
	if pfx.isSelected:
		selectedEffects.append(pfx)
		startEffect(pfx)
		if maxConcurrency < len(selectedEffects):
			var gone = selectedEffects.pop_front()
			gone.select()
			dropEffect(gone)
	else:
		selectedEffects.erase(pfx)
		dropEffect(pfx)
	print(pfx)

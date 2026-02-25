extends VBoxContainer

@export var left : VBoxContainer
@export var right : VBoxContainer
@export var volume : HSlider

var active : Array[AudioStreamPlayer]

func _ready() -> void:
	for child in left.get_children():
		if child is SoundEffect:
			child.button_down.connect(select.bind(child))
	for child in right.get_children():
		if child is SoundEffect:
			child.button_down.connect(select.bind(child))

func select(sfx : SoundEffect):
	var s := AudioStreamPlayer.new()
	s.stream = sfx.audio
	var fade_in_music := create_tween()
	fade_in_music.tween_property(s, "volume_db", linear_to_db(volume.value), 1.0).from(linear_to_db(0.0001))
	add_child(s)
	s.play()
	active.append(s)
	s.finished.connect(kill.bind(s))

func kill(s : AudioStreamPlayer):
	active.erase(s)
	s.queue_free()


func _on_env_vol_value_changed(value: float) -> void:
	for s in active:
		s.volume_db = linear_to_db(clampf(value, 0.0001, 2.0))

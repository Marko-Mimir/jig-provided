extends Control

@export var animationPlayer : AnimationPlayer
@export var soundButton : Button
@export var presetButton : Button
@export var presetMenu : Control
@export var soundmenu : Control

var soundPanel : PanelContainer
var presetPanel : PanelContainer

var state : states = states.NONE
enum states {SOUNDBOARD, PLAYBACKPRESET, NONE}

var onCamera : bool = false:
	set(value):
		if value:
			animationPlayer.play("in")
		else:
			animationPlayer.play("out")
			_menu_closed()
		onCamera = value

func _ready() -> void:
	soundButton.pressed.connect(soundboard_pressed)
	presetButton.pressed.connect(PlaybackPreset_pressed)
	soundPanel = soundButton.get_parent()
	presetPanel = presetButton.get_parent()

func _menu_closed() -> void:
	presetPanel.position.x = 360
	soundPanel.position.x = 360
	state = states.NONE

func soundboard_pressed() -> void:
	if state == states.PLAYBACKPRESET:
		presetPanel.position.x = 360
		soundPanel.position.x = 346
		soundmenu.visible = true
		presetMenu.visible = false
		state = states.SOUNDBOARD
		return
	soundmenu.visible = true
	presetMenu.visible = false
	soundPanel.position.x = 346
	state = states.SOUNDBOARD
	onCamera = !onCamera


func PlaybackPreset_pressed() -> void:
	if state == states.SOUNDBOARD:
		presetPanel.position.x = 346
		soundPanel.position.x = 360
		state = states.PLAYBACKPRESET
		soundmenu.visible = false
		presetMenu.visible = true
		return
	soundmenu.visible = false
	presetMenu.visible = true
	presetPanel.position.x = 346
	state = states.PLAYBACKPRESET
	onCamera = !onCamera

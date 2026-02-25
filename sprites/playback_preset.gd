extends Button
class_name PlaybackEffect

var isSelected : bool = false
var usedColor = Color("4ec63b")
@export var audio : AudioStream

func select() -> void:
	print('select')
	if isSelected:
		modulate = Color.WHITE
		isSelected = false
	else:
		modulate = usedColor
		isSelected = true

extends Control
class_name ContextMenu

@export var exampleButton : Button
@export var list : VBoxContainer

var contextObject

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			global_position = get_global_mouse_position()
			setOptions()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			visible = false

func wipeList():
	for child in list.get_children():
		child.queue_free()

func setOptions():
	if contextObject == null: return
	wipeList()
	var ctx : Dictionary[String,Callable] = contextObject.get_context()
	var ctrl = contextObject.get_global_rect()
	var point = get_global_mouse_position()
	if !ctrl.has_point(point): visible = false; return;
	if ctx.is_empty(): 
		visible = false; return;
	visible = true
	for option in ctx:
		var b = exampleButton.duplicate()
		b.text = option
		b.visible = true
		b.button_down.connect(triggerContext.bind(ctx[option]))
		list.add_child(b)

func triggerContext(c : Callable):
	visible = false
	c.call()

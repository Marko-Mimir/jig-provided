extends PanelContainer
class_name contextObject

var options : Dictionary[String,Callable] 

func grab_contex():
	ctx.contextObject = self

func get_context() -> Dictionary[String,Callable]:
	return options

func add_option(functionName : String, OptionName : String):
	var c = Callable(self, functionName)
	options.set(OptionName, c)

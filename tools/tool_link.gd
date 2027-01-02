class_name ToolLink
extends RefCounted
## How a tool that runs as a scene asks the Godot editor it was started from for what only the editor can do: import a file, or show something in the
## Inspector. The other end is addons/model_override/tool_bridge.gd, which plugin.gd adds. Started any other way, there is nobody to ask: is_there() says so.

const STR_NAME: String = "model_override"
## How long the editor gets to import a file.
const INT_WAIT_MS: int = 120000

static var _bolListens: bool = false
static var _arrImported: Array[String] = []


## For a tool that is the scene being run: its name, and all of it in view however small the window is, as Godot can show it inside the editor.
static func set_up_window(winTool: Window, strTitle: String) -> void:
	winTool.title = strTitle
	winTool.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	winTool.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	winTool.content_scale_size = Vector2i(1500, 850)


static func is_there() -> bool:
	return EngineDebugger.is_active()


## Has Godot import a file in the project, and waits until it has.
static func import(strPath: String, treAll: SceneTree) -> void:
	if not is_there():
		return
	if not _bolListens:
		_bolListens = true
		EngineDebugger.register_message_capture(STR_NAME, _on_message)
	_arrImported.erase(strPath)
	EngineDebugger.send_message(STR_NAME + ":import", [strPath])
	var intUntil: int = Time.get_ticks_msec() + INT_WAIT_MS
	while not strPath in _arrImported and Time.get_ticks_msec() < intUntil:
		await treAll.process_frame


## Tells it that files were written or taken away, so that it shows them.
static func changed() -> void:
	if is_there():
		EngineDebugger.send_message(STR_NAME + ":changed", [])


static func inspect(strPath: String) -> void:
	if is_there():
		EngineDebugger.send_message(STR_NAME + ":inspect", [strPath])


static func _on_message(strWhat: String, arrData: Array) -> bool:
	if strWhat != "imported":
		return false
	_arrImported.append(str(arrData[0]))
	return true


## Runs another scene of the project in a window of its own, beside the tool.
static func run_scene(strScene: String) -> void:
	OS.create_process(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), strScene])

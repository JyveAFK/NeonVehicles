@tool
extends EditorPlugin
## Adds the Models dock, and the editor's end of the tools that run as scenes (tool_bridge.gd). Whenever the editor opens with the plugin on, it also makes sure
## that res://user_assets is in the project's .gitignore, so your own files never go to GitHub; brings along what is in the old folder, res://user_models
## (move_old_folder.gd); and makes the folders that are missing when there are none. When the game is exported, it adds the .cfg files it needs (export_files.gd).

const SCR_DOCK := preload("res://addons/model_override/dock/model_override_dock.gd")
const SCR_EXPORT := preload("res://addons/model_override/export_files.gd")
const SCR_BRIDGE := preload("res://addons/model_override/tool_bridge.gd")
const SCR_MOVE := preload("res://addons/model_override/move_old_folder.gd")

var _dckModels: EditorDock = null
var _expFiles: EditorExportPlugin = null
var _dbgBridge: EditorDebuggerPlugin = null


func _enter_tree() -> void:
	_set_up_folder()
	_dckModels = SCR_DOCK.new()
	add_dock(_dckModels)
	_expFiles = SCR_EXPORT.new()
	add_export_plugin(_expFiles)
	_dbgBridge = SCR_BRIDGE.new()
	add_debugger_plugin(_dbgBridge)


func _exit_tree() -> void:
	if _dckModels != null:
		remove_dock(_dckModels)
		_dckModels.queue_free()
		_dckModels = null
	if _expFiles != null:
		remove_export_plugin(_expFiles)
		_expFiles = null
	if _dbgBridge != null:
		remove_debugger_plugin(_dbgBridge)
		_dbgBridge = null


func _set_up_folder() -> void:
	# First of all, so that nothing of yours is ever in a folder that Git sees.
	if not SCR_DOCK.is_gitignored():
		SCR_DOCK.add_to_gitignore()
		print("ModelOverride: added /user_assets/ to .gitignore.")
		if not SCR_DOCK.is_gitignored():
			push_warning("ModelOverride: .gitignore can't be written, so no folder for your own files is made.")
			return
	# Godot is still reading the project, and doesn't like files to come and go meanwhile.
	var efsAll: EditorFileSystem = EditorInterface.get_resource_filesystem()
	await get_tree().process_frame
	while efsAll.is_scanning() or efsAll.is_importing():
		await get_tree().process_frame
	var bolNew: bool = false
	if SCR_MOVE.is_needed():
		var pckSaid: PackedStringArray = SCR_MOVE.run()
		for strLine: String in pckSaid:
			print("ModelOverride: ", strLine)
		EditorInterface.get_editor_toaster().push_toast(pckSaid[-1], EditorToaster.SEVERITY_INFO if not SCR_MOVE.is_needed() else EditorToaster.SEVERITY_WARNING)
		ModelOverride.read_again()
		bolNew = true
	if not ModelOverride.is_using_other_folder() and not DirAccess.dir_exists_absolute(ModelOverride.STR_DEFAULT_FOLDER):
		ModelOverride.make_folders()
		print("ModelOverride: made %s for your own models, pictures and sounds." % ModelOverride.STR_DEFAULT_FOLDER)
		bolNew = true
	if bolNew:
		efsAll.scan()

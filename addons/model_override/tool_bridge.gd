@tool
extends EditorDebuggerPlugin
## The editor's end of ToolLink: does for the tools that run as scenes (tools/characters, tools/audio) what only the editor can. Nothing asks it anything when
## there is no tools folder.

const STR_NAME: String = "model_override"
const INT_WAIT_MS: int = 120000


func _has_capture(strPrefix: String) -> bool:
	return strPrefix == STR_NAME


func _capture(strMessage: String, arrData: Array, intSession: int) -> bool:
	match strMessage:
		STR_NAME + ":import":
			_import(str(arrData[0]), intSession)
		STR_NAME + ":changed":
			EditorInterface.get_resource_filesystem().scan()
			ModelOverride.read_again()
		STR_NAME + ":inspect":
			_inspect(str(arrData[0]))
		_:
			return false
	return true


func _import(strPath: String, intSession: int) -> void:
	var efsAll: EditorFileSystem = EditorInterface.get_resource_filesystem()
	var treAll: SceneTree = Engine.get_main_loop() as SceneTree
	var intUntil: int = Time.get_ticks_msec() + INT_WAIT_MS
	while efsAll.is_scanning() and Time.get_ticks_msec() < intUntil:
		await treAll.process_frame
	if efsAll.get_file_type(strPath) != "" and FileAccess.file_exists(strPath + ".import"):
		efsAll.reimport_files(PackedStringArray([strPath]))
	else:
		var arrDone: Array[bool] = []
		var cbDone: Callable = func(_pckFiles: PackedStringArray) -> void: arrDone.append(true)
		efsAll.resources_reimported.connect(cbDone, CONNECT_ONE_SHOT)
		efsAll.scan()
		await treAll.process_frame
		while Time.get_ticks_msec() < intUntil:
			# The file is there before Godot is done with it, so it has to have said so as well.
			if not efsAll.is_scanning() and (not arrDone.is_empty() or not FileAccess.file_exists(strPath + ".import")) and (ResourceLoader.exists(strPath) or _failed(strPath)):
				break
			await treAll.create_timer(0.05).timeout
		if efsAll.resources_reimported.is_connected(cbDone):
			efsAll.resources_reimported.disconnect(cbDone)
	var ssnFrom: EditorDebuggerSession = get_session(intSession)
	if ssnFrom != null and ssnFrom.is_active():
		ssnFrom.send_message(STR_NAME + ":imported", [strPath])


## Godot writes that down beside the file.
func _failed(strPath: String) -> bool:
	return FileAccess.file_exists(strPath + ".import") and FileAccess.get_file_as_string(strPath + ".import").contains("valid=false")


func _inspect(strPath: String) -> void:
	# A file that the tool has just made isn't known here yet.
	EditorInterface.get_resource_filesystem().update_file(strPath)
	var resShown: Resource = ResourceLoader.load(strPath)
	if resShown != null:
		EditorInterface.inspect_object(resShown)
		EditorInterface.get_base_control().get_window().grab_focus()

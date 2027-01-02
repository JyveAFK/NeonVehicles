@tool
extends EditorExportPlugin
## Puts the .cfg files that ModelOverride and SoundOverride read into every exported game, as Godot leaves those out by default: res://model_placeholders.cfg, without
## which everything made from code is missing, and your own model_map.cfg and sounds.cfg in user_assets, without which your models and sounds are
## there but not as you set them.
##
## Drop it in: you don't; plugin.gd adds it while the plugin is enabled. What the export preset's own filters already take in or leave out is left to them.


func _get_name() -> String:
	return "ModelOverride"


func _export_begin(_strFeatures: PackedStringArray, _bolDebug: bool, _strPath: String, _intFlags: int) -> void:
	var arrFiles: Array[String] = [ModelOverride.STR_PLACEHOLDERS_PATH]
	if ModelOverride.is_folder_in_project():
		for strPack: String in ModelOverride.get_packs():
			arrFiles.append(ModelOverride.get_map_path(strPack))
			arrFiles.append(ModelOverride.pack_folder(strPack).path_join("audio").path_join(SoundOverride.STR_FILE))
	for strFile: String in arrFiles:
		if FileAccess.file_exists(strFile) and not _in_preset_filters(strFile):
			add_file(strFile, FileAccess.get_file_as_bytes(strFile), false)


## Does one of the preset's filters for files and folders, to export or to leave out, already match the file?
func _in_preset_filters(strFile: String) -> bool:
	var objPreset: EditorExportPreset = get_export_preset()
	if objPreset == null:
		return false
	for strPart: String in (objPreset.get_include_filter() + "," + objPreset.get_exclude_filter()).split(",", false):
		var strFilter: String = strPart.strip_edges()
		if strFile.matchn(strFilter) or strFile.trim_prefix("res://").matchn(strFilter):
			return true
	return false

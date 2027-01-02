@tool
extends RefCounted
## Brings your files from the old folder, res://user_models, to res://user_assets with its packs (ModelOverride). plugin.gd runs it when the editor opens and
## the old folder is still in use. It only copies: the old folder stays just as it was, as a spare, with a .gdignore in it so that Godot leaves it alone.
## That file also marks it as done. Stopped halfway, it goes on the next time.
##
##   scenes/<id>...            <pack of the id>/scenes/<id>...
##   characters/<name>/...     <pack of the character>/meshes/<name>/...
##   shared_sheet/...          bubble_city/images/shared_sheet/...
##   meshes/, materials/       the same in the game's own pack
##   anything else             the game's own pack: with models in it to meshes, with sounds to audio, with pictures to images, the rest to materials
##   model_map.cfg             one in each pack, with the ids that are in it
##
## Paths to the old folder inside scenes, resources and import settings are changed to the new places.

const STR_OLD: String = "res://user_models"
const STR_DONE: String = ".gdignore"
const STR_MAP: String = "model_map.cfg"
const STR_SHEET_PACK: String = "bubble_city"
## What is written in these is text.
const ARR_TEXT: Array[String] = ["tscn", "tres", "import", "cfg", "gdshader", "gdshaderinc", "gd"]
const ARR_BINARY: Array[String] = ["scn", "res", "material", "mesh"]
const DIC_KINDS: Dictionary[String, Array] = {"meshes": ["glb", "gltf", "fbx", "obj", "blend", "mesh"], "audio": ["ogg", "wav", "mp3"],
	"images": ["png", "jpg", "jpeg", "webp", "tga", "dds", "exr", "hdr", "svg"]}


static func is_needed(strOld: String = STR_OLD) -> bool:
	return DirAccess.dir_exists_absolute(strOld) and not FileAccess.file_exists(strOld.path_join(STR_DONE)) and not _files_in(strOld, "").is_empty()


## Copies everything. What it did, a line for each thing worth knowing; the last one says how it went.
static func run(strOld: String = STR_OLD, strNew: String = ModelOverride.STR_DEFAULT_FOLDER) -> PackedStringArray:
	var pckSaid: PackedStringArray = []
	var pckFiles: PackedStringArray = _files_in(strOld, "")
	var dicPlaces: Dictionary[String, String] = places(pckFiles)
	var intFailed: int = 0
	for strFile: String in pckFiles:
		if strFile == STR_MAP:
			continue
		var strTo: String = strNew.path_join(dicPlaces[strFile])
		var pckWhat: PackedByteArray = []
		var bolText: bool = strFile.get_extension().to_lower() in ARR_TEXT
		if bolText:
			pckWhat = _with_new_paths(FileAccess.get_file_as_string(strOld.path_join(strFile)), dicPlaces, strOld, strNew).to_utf8_buffer()
		if FileAccess.file_exists(strTo):
			var bolSame: bool = FileAccess.get_file_as_bytes(strTo) == pckWhat if bolText else FileAccess.get_sha256(strTo) == FileAccess.get_sha256(strOld.path_join(strFile))
			if not bolSame and strFile.get_extension() != "import": # Godot rewrites those itself.
				pckSaid.append("%s was there already and is another one, so it is left as it is. The old one: %s" % [strTo, strOld.path_join(strFile)])
			continue
		if not _copy(strOld.path_join(strFile), strTo, pckWhat, bolText):
			intFailed += 1
			pckSaid.append("%s could not be copied to %s" % [strOld.path_join(strFile), strTo])
	# Godot finds files by their ids first, and the ids go along: they stand for the new files from here on.
	for strFile: String in pckFiles:
		var strNow: String = strNew.path_join(dicPlaces[strFile])
		var intId: int = ResourceLoader.get_resource_uid(strNow) if strFile.get_extension() != "import" and FileAccess.file_exists(strNow) else ResourceUID.INVALID_ID
		if intId != ResourceUID.INVALID_ID and ResourceUID.has_id(intId):
			ResourceUID.set_id(intId, strNow)
	var dicMended: Dictionary[String, bool] = {}
	for strFile: String in pckFiles:
		if not _mend(strFile, dicPlaces, strOld, strNew, dicMended):
			pckSaid.append("%s still points at files in the old folder. Before you delete that, open and save it in Godot with the new ones picked." % strNew.path_join(dicPlaces[strFile]))
	intFailed += _split_map(strOld, strNew, dicPlaces, pckSaid)
	if intFailed > 0:
		pckSaid.append("%d files could not be copied. Nothing is lost: they are still in %s, and it is tried again the next time the project is opened." % [intFailed, strOld])
		return pckSaid
	var filDone: FileAccess = FileAccess.open(strOld.path_join(STR_DONE), FileAccess.WRITE)
	if filDone != null:
		filDone.close()
	pckSaid.append("Your %d files are copied from %s to %s. The old folder is as it was, and Godot no longer looks at it: delete it once all looks right." % [pckFiles.size(), strOld, strNew])
	return pckSaid


## Old path -> new path, both from the folder's own top.
static func places(pckFiles: PackedStringArray) -> Dictionary[String, String]:
	var dicOut: Dictionary[String, String] = {}
	var dicNames: Dictionary[String, String] = {} # How the folders in characters/ are called -> id.
	for strId: String in CharacterList.read():
		dicNames[strId.replace("/", "_")] = strId
	for strFile: String in pckFiles:
		var strTop: String = strFile.get_slice("/", 0) if strFile.contains("/") else ""
		var strRest: String = strFile.trim_prefix(strTop + "/") if strTop != "" else strFile
		match strTop:
			"scenes":
				dicOut[strFile] = AssetPack.folder_for_model(strRest).path_join(strFile)
			"characters":
				dicOut[strFile] = AssetPack.folder_for_model(dicNames.get(strRest.get_slice("/", 0), "")).path_join("meshes").path_join(strRest)
			"shared_sheet":
				dicOut[strFile] = STR_SHEET_PACK.path_join("images").path_join(strFile)
			"meshes", "materials", "images", "audio":
				dicOut[strFile] = AssetPack.folder_for_model(strRest if strTop == "meshes" else "").path_join(strFile)
			_:
				dicOut[strFile] = AssetPack.own_folder().path_join(_kind_of(strTop, strFile, pckFiles)).path_join(strFile)
	return dicOut


## Files that lie together may need each other, so a whole folder goes by what is in it. A file's import settings go with it.
static func _kind_of(strTop: String, strFile: String, pckFiles: PackedStringArray) -> String:
	for strKind: String in DIC_KINDS:
		for strOther: String in pckFiles:
			var bolWith: bool = strOther.begins_with(strTop + "/") if strTop != "" else strOther == strFile.trim_suffix(".import")
			if bolWith and strOther.get_extension().to_lower() in DIC_KINDS[strKind]:
				return strKind
	return "scenes" if strFile.get_extension() in ["tscn", "scn"] else "materials"


static func _files_in(strFolder: String, strInside: String) -> PackedStringArray:
	var pckOut: PackedStringArray = []
	var dirHere: DirAccess = DirAccess.open(strFolder.path_join(strInside) if strInside != "" else strFolder)
	if dirHere == null:
		return pckOut
	for strFile: String in dirHere.get_files():
		if strFile != STR_DONE:
			pckOut.append(strInside.path_join(strFile))
	for strDir: String in dirHere.get_directories():
		pckOut.append_array(_files_in(strFolder, strInside.path_join(strDir)))
	return pckOut


static func _with_new_paths(strText: String, dicPlaces: Dictionary[String, String], strOld: String, strNew: String) -> String:
	var strStart: String = strOld + "/"
	var strOut: String = ""
	var intDone: int = 0
	var intAt: int = strText.find(strStart)
	while intAt >= 0:
		# Up to the quote that ends it, as names can have anything else in them.
		var intEnd: int = strText.find("\"", intAt)
		if intEnd < 0:
			break
		var strFile: String = strText.substr(intAt, intEnd - intAt).trim_prefix(strStart)
		strOut += strText.substr(intDone, intAt - intDone)
		strOut += strNew.path_join(dicPlaces[strFile]) if dicPlaces.has(strFile) else strStart + strFile
		intDone = intEnd
		intAt = strText.find(strStart, intEnd)
	return strOut + strText.substr(intDone)


## Under another name first, so that a file with the right name is always whole.
static func _copy(strFrom: String, strTo: String, pckWhat: PackedByteArray, bolText: bool) -> bool:
	var strPart: String = strTo + ".part"
	DirAccess.make_dir_recursive_absolute(strTo.get_base_dir())
	if bolText:
		var filPart: FileAccess = FileAccess.open(strPart, FileAccess.WRITE)
		if filPart == null or not filPart.store_buffer(pckWhat):
			return false
		filPart.close()
	elif DirAccess.copy_absolute(strFrom, strPart) != OK or FileAccess.get_sha256(strPart) != FileAccess.get_sha256(strFrom):
		return false
	return DirAccess.rename_absolute(strPart, strTo) == OK


## Resources that aren't text: loaded with the new files in the place of the old ones, and saved again. Those it uses go first. Whether it is all right now.
static func _mend(strFile: String, dicPlaces: Dictionary[String, String], strOld: String, strNew: String, dicMended: Dictionary[String, bool]) -> bool:
	if not strFile.get_extension().to_lower() in ARR_BINARY or dicMended.has(strFile):
		return dicMended.get(strFile, true)
	dicMended[strFile] = true
	var strHere: String = strNew.path_join(dicPlaces[strFile])
	var arrUsed: Array[Resource] = []
	var arrPaths: Array[String] = []
	var bolGood: bool = true
	for strUsed: String in ResourceLoader.get_dependencies(strHere):
		var strPath: String = strUsed.get_slice("::", strUsed.get_slice_count("::") - 1)
		var strInside: String = strPath.trim_prefix(strOld + "/")
		if strInside == strPath:
			continue
		var resUsed: Resource = null
		if dicPlaces.has(strInside) and _mend(strInside, dicPlaces, strOld, strNew, dicMended):
			resUsed = ResourceLoader.load(strNew.path_join(dicPlaces[strInside]), "", ResourceLoader.CACHE_MODE_REPLACE)
		if resUsed == null:
			bolGood = false
			continue
		resUsed.take_over_path(strPath)
		arrUsed.append(resUsed)
		arrPaths.append(strNew.path_join(dicPlaces[strInside]))
	var resHere: Resource = ResourceLoader.load(strHere, "", ResourceLoader.CACHE_MODE_IGNORE) if not arrUsed.is_empty() else null
	for intI: int in range(arrUsed.size()):
		arrUsed[intI].take_over_path(arrPaths[intI])
	if not arrUsed.is_empty():
		bolGood = bolGood and resHere != null and ResourceSaver.save(resHere, strHere) == OK
	dicMended[strFile] = bolGood
	return bolGood


## How many maps could not be written.
static func _split_map(strOld: String, strNew: String, dicPlaces: Dictionary[String, String], pckSaid: PackedStringArray) -> int:
	var cfgOld: ConfigFile = ConfigFile.new()
	if not FileAccess.file_exists(strOld.path_join(STR_MAP)):
		return 0
	if cfgOld.load(strOld.path_join(STR_MAP)) != OK:
		pckSaid.append("%s can't be read, so what was set in the Models dock is not taken along." % strOld.path_join(STR_MAP))
		return 0
	var dicNew: Dictionary[String, ConfigFile] = {}
	for strId: String in cfgOld.get_sections():
		var strPack: String = AssetPack.folder_for_model(strId)
		if not dicNew.has(strPack):
			dicNew[strPack] = ConfigFile.new()
			if FileAccess.file_exists(strNew.path_join(strPack).path_join(STR_MAP)):
				dicNew[strPack].load(strNew.path_join(strPack).path_join(STR_MAP))
		if dicNew[strPack].has_section(strId):
			continue
		for strKey: String in cfgOld.get_section_keys(strId):
			var varValue: Variant = cfgOld.get_value(strId, strKey)
			if strKey in ["scene", "particles", "material"]:
				var strFile: String = str(varValue).trim_prefix(strOld + "/")
				if dicPlaces.has(strFile):
					# From the pack it is in, or whole if the file went to another one.
					varValue = dicPlaces[strFile].trim_prefix(strPack + "/") if dicPlaces[strFile].begins_with(strPack + "/") else strNew.path_join(dicPlaces[strFile])
			dicNew[strPack].set_value(strId, strKey, varValue)
	var intFailed: int = 0
	for strPack: String in dicNew:
		DirAccess.make_dir_recursive_absolute(strNew.path_join(strPack))
		if dicNew[strPack].save(strNew.path_join(strPack).path_join(STR_MAP)) != OK:
			intFailed += 1
			pckSaid.append("%s could not be written" % strNew.path_join(strPack).path_join(STR_MAP))
	return intFailed

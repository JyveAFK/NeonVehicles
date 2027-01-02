@tool
class_name AssetPack
extends Resource
## What a part of a game (the city, the vehicles, the game itself) has that you can replace with something of your own, and which folder in user_assets
## yours are in. Each part has one at res://<its folder>/asset_pack.tres, committed with it, so it goes along when that folder is copied into another
## project; your folder user_assets/<strFolder>/ can then be copied there too, and everything in it is used at once.
##
## Without any, all goes to a folder named after the project (own_folder()).

const STR_FILE: String = "asset_pack.tres"

## The folder in user_assets, such as bubble_city.
@export var strFolder: String = ""
## What the tools call it.
@export var strName: String = ""
## How the ids of its models start, such as "street/", or whole ids.
@export var arrModels: Array[String] = []

@export_group("Sounds")
## Where its placeholder sounds are. Each file there is a sound that can be replaced, and its id is its path in this folder without the extension.
@export_dir var strSounds: String = ""
## The groups they are listed in: name -> ids. What is in none is listed last.
@export var dicGroups: Dictionary[String, Array] = {}
## When each is heard, in a few words, by id.
@export var dicNotes: Dictionary[String, String] = {}
## The ids of those that go on and on.
@export var arrLoops: Array[String] = []

static var _arrAll: Array[AssetPack] = []
static var _bolLooked: bool = false


## Every part of this project that has one.
static func all() -> Array[AssetPack]:
	if _bolLooked and not Engine.is_editor_hint(): # In the editor they come and go.
		return _arrAll
	_bolLooked = true
	_arrAll = []
	for strDir: String in DirAccess.get_directories_at("res://"):
		var strPath: String = "res://".path_join(strDir).path_join(STR_FILE)
		if not strDir.begins_with(".") and ResourceLoader.exists(strPath):
			var resPack: AssetPack = load(strPath) as AssetPack
			if resPack != null and resPack.strFolder != "":
				_arrAll.append(resPack)
	return _arrAll


## The folder for what is the project's own: its name, as in tactical_drow for "Tactical Drow".
static func own_folder() -> String:
	var strOut: String = str(ProjectSettings.get_setting("application/config/name", "")).to_snake_case().validate_filename()
	return strOut if strOut != "" else "game"


## The folder for the model with this id: that of the part whose ids start like it, the longest match, or else the project's own.
static func folder_for_model(strId: String) -> String:
	var strOut: String = own_folder()
	var intBest: int = 0
	for resPack: AssetPack in all():
		for strStart: String in resPack.arrModels:
			if strStart.length() > intBest and strId.begins_with(strStart):
				intBest = strStart.length()
				strOut = resPack.strFolder
	return strOut


## The one that a placeholder sound belongs to, or null.
static func for_sound(strPath: String) -> AssetPack:
	for resPack: AssetPack in all():
		if resPack.strSounds != "" and strPath.begins_with(resPack.strSounds.trim_suffix("/") + "/"):
			return resPack
	return null


func sound_id(strPath: String) -> String:
	return strPath.trim_prefix(strSounds.trim_suffix("/") + "/").get_basename()


## Id -> placeholder file, for all its sounds.
func sounds() -> Dictionary[String, String]:
	var dicOut: Dictionary[String, String] = {}
	if strSounds != "":
		_add_sounds(strSounds, dicOut)
	return dicOut


func _add_sounds(strIn: String, dicOut: Dictionary[String, String]) -> void:
	for strFile: String in DirAccess.get_files_at(strIn):
		var strReal: String = strFile.trim_suffix(".import").trim_suffix(".remap")
		if strReal.get_extension().to_lower() in ["wav", "ogg", "mp3"]:
			dicOut[sound_id(strIn.path_join(strReal))] = strIn.path_join(strReal)
	for strDir: String in DirAccess.get_directories_at(strIn):
		_add_sounds(strIn.path_join(strDir), dicOut)

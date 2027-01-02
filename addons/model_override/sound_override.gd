class_name SoundOverride
extends RefCounted
## Swaps placeholder sounds for your own, as ModelOverride does for models. The game asks for a sound by its placeholder's path and gets an AudioStream to
## put on any player: yours if you have one, or else the placeholder. Static, no autoload; put in by the Audio tool (tools/audio/audio.tscn) or by hand:
##
##   nodShot.stream = SoundOverride.get_sound("res://game/sound/shot.wav")
##   nodHum.stream = SoundOverride.get_loop("res://game/sound/hum.wav")     one that goes on and on
##
## Yours are in user_assets/<pack>/audio/, .ogg or .wav, found by name. For the sound "shot" (AssetPack.sound_id()):
##   shot.ogg                  the one
##   shot_1.ogg, shot_2.ogg    or several: another one each time it plays
##   shot/anything.ogg         or all that are in a folder of its name
## Volume, pitch and what is switched off are in user_assets/<pack>/audio/sounds.cfg, a section for each sound that has something set:
##   volume=-3.0     louder or softer, dB                  pitch_min=0.95, pitch_max=1.05    each time somewhere between the two
##   original=true   the placeholder, though there are files of yours       off=PackedStringArray("shot_2.ogg")    files not to use

const STR_FILE: String = "sounds.cfg"
const ARR_EXTENSIONS: Array[String] = ["ogg", "wav"]
const DIC_DEFAULTS: Dictionary[String, Variant] = {"volume": 0.0, "pitch_min": 1.0, "pitch_max": 1.0, "original": false, "off": []}

## Pack -> its sounds.cfg, and pack -> id -> your files. Looked for once; read_again() forgets them.
static var _dicSet: Dictionary[String, ConfigFile] = {}
static var _dicFiles: Dictionary[String, Dictionary] = {}
## Placeholder path -> what get_sound() gave.
static var _dicMade: Dictionary[String, AudioStream] = {}


## The sound to play instead of a placeholder.
static func get_sound(strPlaceholder: String) -> AudioStream:
	if not _dicMade.has(strPlaceholder):
		_dicMade[strPlaceholder] = _make(strPlaceholder)
	return _dicMade[strPlaceholder]


## The same for one that goes on and on. With several files or a range of pitches, each call picks: one call for each player.
static func get_loop(strPlaceholder: String) -> AudioStream:
	var resPack: AssetPack = AssetPack.for_sound(strPlaceholder)
	var dicHow: Dictionary[String, Variant] = settings(resPack, resPack.sound_id(strPlaceholder)) if resPack != null else DIC_DEFAULTS
	var arrStreams: Array[AudioStream] = _streams(strPlaceholder, resPack, dicHow)
	if arrStreams.is_empty():
		return null
	return _louder(looped(at_pitch(arrStreams.pick_random(), randf_range(dicHow["pitch_min"], dicHow["pitch_max"]))), dicHow["volume"])


## For a sound that is set in a resource: the one to play instead of it. One with no file of its own stays as it is.
static func instead_of(sndPlaceholder: AudioStream) -> AudioStream:
	return get_sound(sndPlaceholder.resource_path) if _is_file(sndPlaceholder) else sndPlaceholder


static func loop_instead_of(sndPlaceholder: AudioStream) -> AudioStream:
	return get_loop(sndPlaceholder.resource_path) if _is_file(sndPlaceholder) else looped(sndPlaceholder)


## After files or settings changed while the game runs. Players that have a sound already keep it.
static func read_again() -> void:
	_dicSet.clear()
	_dicFiles.clear()
	_dicMade.clear()


# ------------------------------------------------------------------ what is set

static func audio_folder(resPack: AssetPack) -> String:
	return ModelOverride.pack_folder(resPack.strFolder).path_join("audio")


## All that can be set for a sound, with the defaults for what isn't.
static func settings(resPack: AssetPack, strId: String) -> Dictionary[String, Variant]:
	var cfgSet: ConfigFile = _settings_of(resPack)
	var dicOut: Dictionary[String, Variant] = DIC_DEFAULTS.duplicate(true)
	for strKey: String in DIC_DEFAULTS:
		dicOut[strKey] = cfgSet.get_value(strId, strKey, dicOut[strKey])
	dicOut["pitch_min"] = clampf(float(dicOut["pitch_min"]), 0.1, 8.0)
	dicOut["pitch_max"] = clampf(float(dicOut["pitch_max"]), dicOut["pitch_min"], 8.0)
	return dicOut


## Sets one of them and writes the file. What is at its default isn't written.
static func set_setting(resPack: AssetPack, strId: String, strKey: String, varValue: Variant) -> Error:
	var cfgSet: ConfigFile = _settings_of(resPack)
	if varValue == DIC_DEFAULTS[strKey]:
		if cfgSet.has_section_key(strId, strKey):
			cfgSet.erase_section_key(strId, strKey)
	else:
		cfgSet.set_value(strId, strKey, varValue)
	_dicMade.clear()
	DirAccess.make_dir_recursive_absolute(audio_folder(resPack))
	return cfgSet.save(audio_folder(resPack).path_join(STR_FILE))


## Your files for a sound, those switched off included.
static func files(resPack: AssetPack, strId: String) -> Array[String]:
	if not _dicFiles.has(resPack.strFolder):
		_dicFiles[resPack.strFolder] = _find_files(resPack)
	var arrOut: Array[String] = []
	arrOut.assign(_dicFiles[resPack.strFolder].get(strId, []))
	return arrOut


## Whether a sound in the game is one of yours.
static func has_own(resPack: AssetPack, strId: String) -> bool:
	return not _used(files(resPack, strId), resPack, settings(resPack, strId)).is_empty()


static func _settings_of(resPack: AssetPack) -> ConfigFile:
	if not _dicSet.has(resPack.strFolder):
		var cfgNew: ConfigFile = ConfigFile.new()
		var strPath: String = audio_folder(resPack).path_join(STR_FILE)
		if FileAccess.file_exists(strPath) and cfgNew.load(strPath) != OK:
			push_warning("SoundOverride: %s can't be read, so your volumes and pitches are not used." % strPath)
		_dicSet[resPack.strFolder] = cfgNew
	return _dicSet[resPack.strFolder]


static func _find_files(resPack: AssetPack) -> Dictionary:
	var dicSounds: Dictionary[String, String] = resPack.sounds()
	var pckThere: PackedStringArray = []
	_list(audio_folder(resPack), "", pckThere)
	pckThere.sort()
	var dicOut: Dictionary[String, Array] = {}
	for strFile: String in pckThere:
		var strId: String = _id_of(strFile, dicSounds)
		if strId != "":
			dicOut.get_or_add(strId, []).append(audio_folder(resPack).path_join(strFile))
	return dicOut


## Which sound a file of yours is for, by its path in the audio folder; "" for none.
static func _id_of(strFile: String, dicSounds: Dictionary[String, String]) -> String:
	var strPlain: String = strFile.get_basename()
	if dicSounds.has(strPlain):
		return strPlain
	var strNumber: String = strPlain.get_slice("_", strPlain.get_slice_count("_") - 1)
	if strNumber.is_valid_int() and dicSounds.has(strPlain.trim_suffix("_" + strNumber)):
		return strPlain.trim_suffix("_" + strNumber)
	return strFile.get_base_dir() if dicSounds.has(strFile.get_base_dir()) else ""


static func _list(strFolder: String, strInside: String, pckOut: PackedStringArray) -> void:
	var strHere: String = strFolder.path_join(strInside) if strInside != "" else strFolder
	if not DirAccess.dir_exists_absolute(strHere):
		return
	for strFile: String in DirAccess.get_files_at(strHere):
		var strReal: String = strInside.path_join(strFile.trim_suffix(".import").trim_suffix(".remap")) # An exported game has only those.
		if strReal.get_extension().to_lower() in ARR_EXTENSIONS and not strReal in pckOut:
			pckOut.append(strReal)
	for strDir: String in DirAccess.get_directories_at(strHere):
		_list(strFolder, strInside.path_join(strDir), pckOut)


# ------------------------------------------------------------------ making them

static func _is_file(sndIn: AudioStream) -> bool:
	return sndIn != null and sndIn.resource_path != "" and not sndIn.resource_path.contains("::")


static func _used(arrFiles: Array[String], resPack: AssetPack, dicHow: Dictionary[String, Variant]) -> Array[String]:
	if bool(dicHow["original"]) or not ModelOverride.is_enabled():
		return []
	return arrFiles.filter(func(strFile: String) -> bool: return not strFile.trim_prefix(audio_folder(resPack) + "/") in dicHow["off"])


static func _streams(strPlaceholder: String, resPack: AssetPack, dicHow: Dictionary[String, Variant]) -> Array[AudioStream]:
	var arrOut: Array[AudioStream] = []
	if resPack != null:
		for strFile: String in _used(files(resPack, resPack.sound_id(strPlaceholder)), resPack, dicHow):
			var sndOwn: AudioStream = load_file(strFile)
			if sndOwn != null:
				arrOut.append(sndOwn)
			else:
				push_warning("SoundOverride: %s can't be read, so it is left out." % strFile)
	if arrOut.is_empty():
		var sndOriginal: AudioStream = load(strPlaceholder) as AudioStream
		if sndOriginal != null:
			arrOut.append(sndOriginal)
	return arrOut


static func _make(strPlaceholder: String) -> AudioStream:
	var resPack: AssetPack = AssetPack.for_sound(strPlaceholder)
	if resPack == null:
		return load(strPlaceholder) as AudioStream
	var dicHow: Dictionary[String, Variant] = settings(resPack, resPack.sound_id(strPlaceholder))
	return mixed(_streams(strPlaceholder, resPack, dicHow), dicHow)


## One stream that plays one of these each time, at the volume and within the pitches set.
static func mixed(arrStreams: Array[AudioStream], dicHow: Dictionary[String, Variant]) -> AudioStream:
	var fltLow: float = dicHow["pitch_min"]
	var fltHigh: float = dicHow["pitch_max"]
	if arrStreams.is_empty():
		return null
	# Godot's randomizer goes as far up as down, so what it goes up and down from is the middle of the two.
	var fltMiddle: float = sqrt(fltLow * fltHigh)
	if arrStreams.size() == 1 and is_equal_approx(fltLow, fltHigh):
		return _louder(at_pitch(arrStreams[0], fltMiddle), dicHow["volume"])
	var sndOut: AudioStreamRandomizer = AudioStreamRandomizer.new()
	sndOut.random_pitch = maxf(sqrt(fltHigh / fltLow), 1.0)
	sndOut.random_volume_offset_db = 0.0
	for sndOne: AudioStream in arrStreams:
		sndOut.add_stream(-1, _louder(at_pitch(sndOne, fltMiddle), dicHow["volume"]))
	return sndOut


## The file itself if it is there, as Godot may not have imported it yet; an exported game has only what was imported.
static func load_file(strPath: String) -> AudioStream:
	if not FileAccess.file_exists(strPath):
		return load(strPath) as AudioStream if ResourceLoader.exists(strPath) else null
	if strPath.get_extension().to_lower() == "ogg":
		return AudioStreamOggVorbis.load_from_file(strPath)
	return AudioStreamWAV.load_from_file(strPath)


## The same sound, higher or lower: as if it had been recorded at another speed.
static func at_pitch(sndIn: AudioStream, fltPitch: float) -> AudioStream:
	if is_equal_approx(fltPitch, 1.0):
		return sndIn
	if sndIn is AudioStreamWAV:
		var sndWav: AudioStreamWAV = sndIn.duplicate() as AudioStreamWAV
		sndWav.mix_rate = roundi(float(sndWav.mix_rate) * fltPitch)
		return sndWav
	if sndIn is AudioStreamOggVorbis:
		var sndOgg: AudioStreamOggVorbis = sndIn.duplicate() as AudioStreamOggVorbis
		sndOgg.packet_sequence = sndOgg.packet_sequence.duplicate() as OggPacketSequence
		sndOgg.packet_sequence.sampling_rate *= fltPitch
		return sndOgg
	return sndIn


## The same sound, going round and round, whatever its import says.
static func looped(sndIn: AudioStream) -> AudioStream:
	var sndOut: AudioStream = sndIn.duplicate() as AudioStream
	if sndOut is AudioStreamWAV:
		var sndWav: AudioStreamWAV = sndOut as AudioStreamWAV
		if sndWav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			sndWav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sndWav.loop_begin = 0
			sndWav.loop_end = roundi(sndWav.get_length() * float(sndWav.mix_rate))
	elif sndOut is AudioStreamOggVorbis:
		(sndOut as AudioStreamOggVorbis).loop = true
	elif sndOut is AudioStreamMP3:
		(sndOut as AudioStreamMP3).loop = true
	return sndOut


static func _louder(sndIn: AudioStream, fltDb: float) -> AudioStream:
	if is_zero_approx(fltDb):
		return sndIn
	var sndOut: AudioStreamSynchronized = AudioStreamSynchronized.new()
	sndOut.stream_count = 1
	sndOut.set_sync_stream(0, sndIn)
	sndOut.set_sync_stream_volume(0, fltDb)
	return sndOut

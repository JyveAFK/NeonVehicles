class_name AudioTool
extends HSplitContainer
## The Audio tool: open tools/audio/audio.tscn and run it (F6). On the left every placeholder sound of the project, by part (AssetPack) and group; on the right
## the one picked: hear it, put files of your own in its place, and set how loud and how high they are. All is saved at once, in user_assets/<pack>/audio/,
## and the game uses it the next time it starts. What it does with them: SoundOverride.

const STR_FILTER: String = "*.ogg,*.wav;Sounds"
const COL_YOURS: Color = Color(0.5, 0.9, 0.55)
const COL_NOTE: Color = Color(0.7, 0.8, 1.0)
const COL_PROBLEM: Color = Color(1.0, 0.7, 0.3)
const COL_PLAIN: Color = Color(1.0, 1.0, 1.0, 0.6)
## How long a slider has to rest before it is saved.
const FLT_REST: float = 0.25
const INT_LABEL_WIDE: int = 130

var treAll: Tree
var lneFind: LineEdit
var chkLeft: CheckBox
var lblCount: Label
var lblTitle: Label
var lblNote: Label
var lblSaid: Label
var vbxForm: VBoxContainer
var nodPlayer: AudioStreamPlayer
var fdlPick: FileDialog
var tmrSave: Timer
## The sound picked.
var resPicked: AssetPack = null
var strPicked: String = ""
## What a slider was moved to and isn't saved yet: setting -> value.
var dicWaiting: Dictionary[String, float] = {}
var _bolFilling: bool = false


func _init() -> void:
	name = "AudioTool"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_make_list())
	add_child(_make_side())
	nodPlayer = AudioStreamPlayer.new()
	add_child(nodPlayer)
	fdlPick = FileDialog.new()
	fdlPick.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	fdlPick.access = FileDialog.ACCESS_FILESYSTEM
	fdlPick.use_native_dialog = true
	fdlPick.filters = PackedStringArray([STR_FILTER])
	fdlPick.files_selected.connect(add_files)
	add_child(fdlPick)
	tmrSave = Timer.new()
	tmrSave.one_shot = true
	tmrSave.wait_time = FLT_REST
	tmrSave.timeout.connect(save_waiting)
	add_child(tmrSave)


func _ready() -> void:
	get_window().files_dropped.connect(add_files)
	if get_tree().current_scene != null and get_tree().current_scene.is_ancestor_of(self):
		ToolLink.set_up_window(get_window(), "Audio")
	refresh()


func _notification(intWhat: int) -> void:
	if intWhat == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		refresh() # Files may have been put in by hand.
	elif intWhat == NOTIFICATION_WM_CLOSE_REQUEST or intWhat == NOTIFICATION_EXIT_TREE:
		save_waiting()


func _make_list() -> Control:
	var vbxOut: VBoxContainer = VBoxContainer.new()
	vbxOut.custom_minimum_size = Vector2(460, 0)
	lneFind = LineEdit.new()
	lneFind.placeholder_text = "Find a sound"
	lneFind.clear_button_enabled = true
	lneFind.text_changed.connect(func(_strNew: String) -> void: _fill_list())
	vbxOut.add_child(lneFind)
	var hbxTop: HBoxContainer = HBoxContainer.new()
	vbxOut.add_child(hbxTop)
	chkLeft = CheckBox.new()
	chkLeft.text = "Only those still to replace"
	chkLeft.toggled.connect(func(_bolOn: bool) -> void: _fill_list())
	hbxTop.add_child(chkLeft)
	lblCount = Label.new()
	lblCount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lblCount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hbxTop.add_child(lblCount)
	treAll = Tree.new()
	treAll.columns = 2
	treAll.hide_root = true
	treAll.column_titles_visible = true
	treAll.set_column_title(0, "The game has")
	treAll.set_column_title(1, "State")
	treAll.set_column_expand(1, false)
	treAll.set_column_custom_minimum_width(1, 140)
	treAll.select_mode = Tree.SELECT_ROW
	treAll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	treAll.item_selected.connect(_on_selected)
	treAll.item_activated.connect(func() -> void:
		if strPicked != "":
			play_as_game())
	vbxOut.add_child(treAll)
	return vbxOut


func _make_side() -> Control:
	var vbxOut: VBoxContainer = VBoxContainer.new()
	vbxOut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lblTitle = Label.new()
	lblTitle.add_theme_font_size_override("font_size", 20)
	vbxOut.add_child(lblTitle)
	lblNote = _text("", COL_NOTE)
	vbxOut.add_child(lblNote)
	var scrForm: ScrollContainer = ScrollContainer.new()
	scrForm.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scrForm.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbxOut.add_child(scrForm)
	vbxForm = VBoxContainer.new()
	vbxForm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbxForm.add_theme_constant_override("separation", 10)
	scrForm.add_child(vbxForm)
	lblSaid = _text("", COL_NOTE)
	vbxOut.add_child(lblSaid)
	return vbxOut


# ---------------------------------------------------------------- the list

## Looks at the folders again and shows what is there.
func refresh() -> void:
	save_waiting()
	SoundOverride.read_again()
	_fill_list()
	fill_form()


func _fill_list() -> void:
	_bolFilling = true
	treAll.clear()
	var tritRoot: TreeItem = treAll.create_item()
	var intAll: int = 0
	var intYours: int = 0
	var tritPicked: TreeItem = null
	for resPack: AssetPack in AssetPack.all():
		var dicSounds: Dictionary[String, String] = resPack.sounds()
		if dicSounds.is_empty():
			continue
		var tritPack: TreeItem = _heading(tritRoot, resPack.strName if resPack.strName != "" else resPack.strFolder)
		var dicGroups: Dictionary[String, Array] = groups(resPack, dicSounds)
		for strGroup: String in dicGroups:
			var tritGroup: TreeItem = null
			for strId: String in dicGroups[strGroup]:
				intAll += 1
				var bolOwn: bool = SoundOverride.has_own(resPack, strId)
				intYours += int(bolOwn)
				if (chkLeft.button_pressed and bolOwn) or not _is_wanted(resPack, strId, strGroup):
					continue
				if tritGroup == null:
					tritGroup = _heading(tritPack, strGroup)
				var tritOne: TreeItem = treAll.create_item(tritGroup)
				tritOne.set_metadata(0, [resPack, strId])
				tritOne.set_text(0, name_of(strId))
				tritOne.set_tooltip_text(0, "%s\n%s" % [resPack.dicNotes.get(strId, ""), dicSounds[strId]])
				var arrState: Array = state_of(resPack, strId)
				tritOne.set_text(1, arrState[0])
				tritOne.set_custom_color(1, arrState[1])
				if resPack == resPicked and strId == strPicked:
					tritPicked = tritOne
		if tritPack.get_child_count() == 0:
			tritPack.free()
	if tritPicked != null:
		tritPicked.select(0)
		treAll.scroll_to_item(tritPicked)
	lblCount.text = "%d of %d are yours" % [intYours, intAll]
	_bolFilling = false


func _heading(tritOver: TreeItem, strText: String) -> TreeItem:
	var tritOut: TreeItem = treAll.create_item(tritOver)
	tritOut.set_text(0, strText)
	tritOut.set_selectable(0, false)
	tritOut.set_selectable(1, false)
	tritOut.set_custom_color(0, COL_NOTE)
	return tritOut


func _is_wanted(resPack: AssetPack, strId: String, strGroup: String) -> bool:
	var strFind: String = lneFind.text.strip_edges().to_lower()
	return strFind == "" or ("%s %s %s %s" % [strId, name_of(strId), strGroup, resPack.dicNotes.get(strId, "")]).to_lower().contains(strFind)


## Group -> ids, as the pack has them, and last those that are in none.
static func groups(resPack: AssetPack, dicSounds: Dictionary[String, String]) -> Dictionary[String, Array]:
	var dicOut: Dictionary[String, Array] = {}
	var arrRest: Array[String] = dicSounds.keys()
	for strGroup: String in resPack.dicGroups:
		for strId: String in resPack.dicGroups[strGroup]:
			if strId in arrRest:
				dicOut.get_or_add(strGroup, []).append(strId)
				arrRest.erase(strId)
	arrRest.sort()
	if not arrRest.is_empty():
		dicOut["Other" if not dicOut.is_empty() else "Sounds"] = arrRest
	return dicOut


static func name_of(strId: String) -> String:
	return strId.get_file().replace("_", " ").capitalize()


## How it is with a sound, in a word or two, and the colour for it.
static func state_of(resPack: AssetPack, strId: String) -> Array:
	var dicHow: Dictionary[String, Variant] = SoundOverride.settings(resPack, strId)
	var intFiles: int = SoundOverride.files(resPack, strId).size()
	if intFiles > 0 and not SoundOverride.has_own(resPack, strId):
		return ["yours, switched off", COL_PROBLEM]
	if intFiles > 0:
		return ["yours" if intFiles == 1 else "yours, %d files" % intFiles, COL_YOURS]
	if dicHow["volume"] != 0.0 or dicHow["pitch_min"] != 1.0 or dicHow["pitch_max"] != 1.0:
		return ["placeholder, changed", COL_NOTE]
	return ["placeholder", COL_PLAIN]


func _on_selected() -> void:
	if _bolFilling:
		return
	var varWhich: Variant = treAll.get_selected().get_metadata(0)
	if varWhich is Array:
		pick(varWhich[0], varWhich[1])


func pick(resPack: AssetPack, strId: String) -> void:
	save_waiting()
	nodPlayer.stop()
	resPicked = resPack
	strPicked = strId
	say("")
	fill_form.call_deferred() # Not while the list is still busy with the click.


func say(strWhat: String, colWhat: Color = COL_NOTE) -> void:
	lblSaid.text = strWhat
	lblSaid.modulate = colWhat


# ---------------------------------------------------------------- the one picked

func placeholder() -> String:
	return resPicked.sounds().get(strPicked, "")


func fill_form() -> void:
	for nodOld: Node in vbxForm.get_children():
		vbxForm.remove_child(nodOld)
		nodOld.queue_free()
	if strPicked == "":
		lblTitle.text = "Pick a sound"
		lblNote.text = "A double click plays it." if treAll.get_root() != null and treAll.get_root().get_child_count() > 0 else "No part of this project has a list of sounds (asset_pack.tres, see ModelOverride's README)."
		return
	var dicHow: Dictionary[String, Variant] = SoundOverride.settings(resPicked, strPicked)
	lblTitle.text = name_of(strPicked)
	lblNote.text = str(resPicked.dicNotes.get(strPicked, "")) + ("  Goes on and on." if is_loop() else "")
	var hbxPlay: HBoxContainer = HBoxContainer.new()
	vbxForm.add_child(hbxPlay)
	hbxPlay.add_child(_button("Play as in the game", "With your files, volume and pitch: another one each time.", play_as_game))
	hbxPlay.add_child(_button("Play the placeholder", placeholder(), func() -> void: _play(load(placeholder()) as AudioStream)))
	hbxPlay.add_child(_button("Stop", "", func() -> void: nodPlayer.stop()))
	_fill_files(dicHow)
	_fill_sliders(dicHow)


func is_loop() -> bool:
	return strPicked in resPicked.arrLoops


func _fill_files(dicHow: Dictionary[String, Variant]) -> void:
	vbxForm.add_child(HSeparator.new())
	var arrFiles: Array[String] = SoundOverride.files(resPicked, strPicked)
	vbxForm.add_child(_text("Your files" if not arrFiles.is_empty() else "None of your own yet.", Color.WHITE))
	for strFile: String in arrFiles:
		var strShort: String = strFile.trim_prefix(SoundOverride.audio_folder(resPicked) + "/")
		var hbxRow: HBoxContainer = HBoxContainer.new()
		vbxForm.add_child(hbxRow)
		var chkUsed: CheckBox = CheckBox.new()
		chkUsed.text = strShort.get_file()
		chkUsed.tooltip_text = strFile + "\nOff: it stays, but isn't used."
		chkUsed.clip_text = true
		chkUsed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chkUsed.button_pressed = not strShort in dicHow["off"]
		chkUsed.toggled.connect(func(bolOn: bool) -> void: use_file(strShort, bolOn))
		hbxRow.add_child(chkUsed)
		hbxRow.add_child(_button("Play", "Just this file.", func() -> void: _play(SoundOverride.load_file(strFile))))
		hbxRow.add_child(_button("Take away", "To the computer's bin.", func() -> void: take_away(strFile)))
	var hbxMore: HBoxContainer = HBoxContainer.new()
	vbxForm.add_child(hbxMore)
	hbxMore.add_child(_button("Add files…", ".ogg or .wav, one or several, from anywhere: they are copied into user_assets. Or drop them on this window.", func() -> void: fdlPick.popup_centered_ratio(0.6)))
	hbxMore.add_child(_button("Open the folder", "Where they are. Files put there by hand are used too.", func() -> void:
		DirAccess.make_dir_recursive_absolute(SoundOverride.audio_folder(resPicked))
		OS.shell_open(ProjectSettings.globalize_path(SoundOverride.audio_folder(resPicked)))))
	if not arrFiles.is_empty():
		var chkOriginal: CheckBox = CheckBox.new()
		chkOriginal.text = "Use the placeholder all the same"
		chkOriginal.button_pressed = dicHow["original"]
		chkOriginal.toggled.connect(func(bolOn: bool) -> void: _set_now("original", bolOn))
		vbxForm.add_child(chkOriginal)
	if arrFiles.size() > 1:
		vbxForm.add_child(_text("One of them is picked each time it starts." if is_loop() else "Another one of them is picked each time it plays.", COL_NOTE))


func _fill_sliders(dicHow: Dictionary[String, Variant]) -> void:
	vbxForm.add_child(HSeparator.new())
	_slider("Volume, dB", "0 is as the file is.", -24.0, 12.0, 0.5, dicHow["volume"], func(fltNew: float) -> void: _set_soon("volume", fltNew))
	var arrPitch: Array[HSlider] = []
	arrPitch.append(_slider("Lowest pitch", "1 is as the file is. Each time it plays, it is somewhere between the two.", 0.5, 2.0, 0.01, dicHow["pitch_min"], func(fltNew: float) -> void:
		_set_soon("pitch_min", fltNew)
		if arrPitch[1].value < fltNew: # One pushes the other along.
			arrPitch[1].value = fltNew))
	arrPitch.append(_slider("Highest pitch", "1 is as the file is. Each time it plays, it is somewhere between the two.", 0.5, 2.0, 0.01, dicHow["pitch_max"], func(fltNew: float) -> void:
		_set_soon("pitch_max", fltNew)
		if arrPitch[0].value > fltNew:
			arrPitch[0].value = fltNew))
	var hbxBack: HBoxContainer = HBoxContainer.new()
	vbxForm.add_child(hbxBack)
	hbxBack.add_child(_button("A little different each time", "Pitch from 0.95 to 1.05.", func() -> void:
		arrPitch[0].value = 0.95
		arrPitch[1].value = 1.05))
	hbxBack.add_child(_button("Volume and pitch back to normal", "", func() -> void:
		for strKey: String in ["volume", "pitch_min", "pitch_max"]:
			_set_soon(strKey, SoundOverride.DIC_DEFAULTS[strKey])
		save_waiting()
		fill_form.call_deferred()))


func _slider(strLabel: String, strTip: String, fltLeast: float, fltMost: float, fltStep: float, fltNow: float, cbSet: Callable) -> HSlider:
	var hbxRow: HBoxContainer = HBoxContainer.new()
	vbxForm.add_child(hbxRow)
	var lblRow: Label = Label.new()
	lblRow.text = strLabel
	lblRow.custom_minimum_size = Vector2(INT_LABEL_WIDE, 0)
	hbxRow.add_child(lblRow)
	var sldOut: HSlider = HSlider.new()
	sldOut.min_value = fltLeast
	sldOut.max_value = fltMost
	sldOut.step = fltStep
	sldOut.value = fltNow
	sldOut.tooltip_text = strTip
	sldOut.scrollable = false # The wheel is for the form.
	sldOut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sldOut.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbxRow.add_child(sldOut)
	var spnNumber: SpinBox = SpinBox.new()
	sldOut.share(spnNumber) # The same number, to type.
	hbxRow.add_child(spnNumber)
	sldOut.value_changed.connect(cbSet)
	return sldOut


# ---------------------------------------------------------------- hearing it

func play_as_game() -> void:
	save_waiting()
	_play(SoundOverride.get_loop(placeholder()) if is_loop() else SoundOverride.get_sound(placeholder()))


func _play(sndWhat: AudioStream) -> void:
	if sndWhat == null:
		say("That file can't be read.", COL_PROBLEM)
		return
	nodPlayer.stream = sndWhat
	nodPlayer.play()


# ---------------------------------------------------------------- changing it

func _set_soon(strKey: String, fltNew: float) -> void:
	dicWaiting[strKey] = fltNew
	tmrSave.start()


func save_waiting() -> void:
	tmrSave.stop()
	if dicWaiting.is_empty() or strPicked == "":
		return
	for strKey: String in dicWaiting:
		_write(strKey, dicWaiting[strKey])
	dicWaiting.clear()
	_fill_list()


func _write(strKey: String, varValue: Variant) -> void:
	var intError: Error = SoundOverride.set_setting(resPicked, strPicked, strKey, varValue)
	if intError != OK:
		say("That can't be saved in %s: %s" % [SoundOverride.audio_folder(resPicked), error_string(intError)], COL_PROBLEM)


func _set_now(strKey: String, varValue: Variant) -> void:
	_write(strKey, varValue)
	_fill_list()
	fill_form.call_deferred()


## Whether one of your files is used. strShort: from the audio folder.
func use_file(strShort: String, bolOn: bool) -> void:
	var arrOff: Array = Array(SoundOverride.settings(resPicked, strPicked)["off"])
	arrOff.erase(strShort)
	if not bolOn:
		arrOff.append(strShort)
	_set_now("off", arrOff)


## Copies files in for the sound picked, from anywhere.
func add_files(pckFiles: PackedStringArray) -> void:
	if strPicked == "":
		say("Pick the sound they are for first.", COL_PROBLEM)
		return
	var strTo: String = SoundOverride.audio_folder(resPicked).path_join(strPicked)
	var pckBad: PackedStringArray = []
	var intAdded: int = 0
	for strFile: String in pckFiles:
		if not strFile.get_extension().to_lower() in SoundOverride.ARR_EXTENSIONS or SoundOverride.load_file(strFile) == null:
			pckBad.append(strFile.get_file())
			continue
		DirAccess.make_dir_recursive_absolute(strTo)
		var strNew: String = strTo.path_join(strFile.get_file())
		var intSame: int = 1
		while FileAccess.file_exists(strNew) and FileAccess.get_sha256(strNew) != FileAccess.get_sha256(strFile):
			intSame += 1
			strNew = strTo.path_join("%s_%d.%s" % [strFile.get_file().get_basename(), intSame, strFile.get_extension()])
		if FileAccess.file_exists(strNew) or DirAccess.copy_absolute(strFile, strNew) == OK:
			intAdded += 1
		else:
			pckBad.append(strFile.get_file())
	refresh()
	ToolLink.changed()
	if not pckBad.is_empty():
		say("Not added, as they can't be read as .ogg (Vorbis) or .wav: %s" % ", ".join(pckBad), COL_PROBLEM)
	elif intAdded > 0:
		say("Added. The game uses %s from now on." % ("it" if intAdded == 1 else "them"), COL_YOURS)


func take_away(strFile: String) -> void:
	nodPlayer.stop()
	if OS.move_to_trash(ProjectSettings.globalize_path(strFile)) != OK:
		say("%s can't be moved to the bin. Delete it in the folder, or switch it off here." % strFile.get_file(), COL_PROBLEM)
		return
	if FileAccess.file_exists(strFile + ".import"):
		DirAccess.remove_absolute(strFile + ".import")
	use_file(strFile.trim_prefix(SoundOverride.audio_folder(resPicked) + "/"), true)
	refresh()
	ToolLink.changed()
	say("%s is in the computer's bin." % strFile.get_file())


# ---------------------------------------------------------------- pieces

func _text(strText: String, colText: Color) -> Label:
	var lblOut: Label = Label.new()
	lblOut.text = strText
	lblOut.modulate = colText
	lblOut.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lblOut


func _button(strText: String, strTip: String, cbPressed: Callable) -> Button:
	var btnOut: Button = Button.new()
	btnOut.text = strText
	btnOut.tooltip_text = strTip
	btnOut.pressed.connect(cbPressed)
	return btnOut

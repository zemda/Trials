extends MenuPage

const SHOWN := 10
const RANK_WIDTH := 28.0
## a new board holds one entry that is no time
const NO_TIME := 999000.0
## the boards to pick from open no higher than the page
const PICK_SIZE := Vector2i(236, 180)

var _fetch_count := 0

@onready var _option: OptionButton = $VBoxContainer/Board/Option
@onready var _entries: GridContainer = $VBoxContainer/Body/Entries
@onready var _message: Label = $VBoxContainer/Body/Message
@onready var _refresh_button: Button = $Footer/RefreshButton


func _ready() -> void:
	super()
	_option.item_selected.connect(_load.unbind(1))
	_refresh_button.pressed.connect(_load)
	_option.get_popup().max_size = PICK_SIZE


func open() -> void:
	_option.clear()
	for board: Dictionary in LeaderboardManager.get_all_leaderboards():
		_option.add_item(board.name)
	super()
	_option.grab_focus()
	_load()


func show_entries(entries: Array[TaloLeaderboardEntry], own: TaloLeaderboardEntry) -> void:
	var times := entries.filter(func(entry: TaloLeaderboardEntry) -> bool: return entry.score < NO_TIME).slice(0, SHOWN)
	if times.is_empty():
		say("No entries found. Be the first to complete!")
		return
	_clear()
	var me := Talo.current_alias.identifier if Talo.current_alias != null else ""
	_add_row("Rank", "Player", "Time", &"CaptionLabel")
	for entry: TaloLeaderboardEntry in times:
		var player := entry.player_alias.identifier
		_add_entry(entry, Nickname.from_id(player), &"HighlightLabel" if player == me else &"Label")
	if own != null and own.position >= SHOWN and me != "":
		_add_entry(own, Nickname.from_id(me) + " (You)", &"HighlightLabel")


func say(words: String) -> void:
	_clear()
	_message.text = words


func _load() -> void:
	_fetch_count += 1
	var fetch := _fetch_count
	var board: String = LeaderboardManager.get_all_leaderboards()[_option.selected].id
	say("Loading leaderboard data...")
	if Talo.identity_check() != OK:
		say("Not signed in. Check the network and restart the game.")
		return
	var found := await Talo.leaderboards.get_entries(board, 0)
	if fetch != _fetch_count:
		return
	if found == null:
		say("Could not load the leaderboard. Try Refresh.")
		return
	var own := await Talo.leaderboards.get_entries_for_current_player(board, 0)
	if fetch == _fetch_count:
		show_entries(found.entries, own.entries[0] if own != null and not own.entries.is_empty() else null)


func _clear() -> void:
	_message.text = ""
	for child in _entries.get_children():
		_entries.remove_child(child)
		child.queue_free()


func _add_entry(entry: TaloLeaderboardEntry, player: String, look: StringName) -> void:
	_add_row("#%d" % (entry.position + 1), player, TimeFormat.best(entry.score), look)


func _add_row(rank: String, player: String, time: String, look: StringName) -> void:
	for words: String in [rank, player, time]:
		var label := Label.new()
		label.theme_type_variation = look
		label.text = words
		_entries.add_child(label)
	var row := _entries.get_children().slice(-3)
	row[0].custom_minimum_size.x = RANK_WIDTH
	row[1].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row[2].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

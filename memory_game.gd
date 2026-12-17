extends Control

## Seconds counted down between rounds; zero skips the numbers.
@export_range(0, 30, 1) var countdown_seconds: int = 3

const Results = preload("res://session_results.gd")
var results := Results.new("memory-squares")

const Visuals = preload("res://memory_style.gd")

const HIGH_SCORES_PATH := "user://high_scores.cfg"

const COLORS: Array[Color] = [
	Color("e85d75"), Color("4d9de0"), Color("e9b949"), Color("59b887")
]

@onready var squares: Array[Button] = [%Red, %Blue, %Yellow, %Green]
@onready var status: Label = %Status
@onready var start_round_button: Button = %StartRound
@onready var stats: Label = %Stats
@onready var high_scores_label: Label = %HighScores
@onready var name_dialog: ConfirmationDialog = %NameDialog
@onready var player_name: LineEdit = %PlayerName
@onready var feedback_flash: ColorRect = %FeedbackFlash
@onready var sound_player: AudioStreamPlayer = %SoundPlayer
@onready var mute_button: Button = %Mute

var square_sounds: Array[AudioStreamWAV] = []
var success_sound: AudioStreamWAV
var error_sound: AudioStreamWAV
var muted: bool = false
var feedback_tween: Tween

var sequence: Array[int] = []
var input_index: int = 0
var accepting_input: bool = false
var score: int = 0
var round_number: int = 0
var sequence_length: int = 2
var streak: int = 0
var playback_id: int = 0
var high_scores: Array[Dictionary] = []
var pending_score: int = 0
var pending_action: String = ""
var score_recorded: bool = false


var cover := preload("res://presentation/panel.gd").new()

const UI = preload("res://play/kit.gd")
var dashboard: Control
var sequence_bar: Control

func _ready() -> void:
	get_tree().auto_accept_quit = false
	name_dialog.confirmed.connect(_save_named_score)
	name_dialog.canceled.connect(_complete_end_game)
	player_name.text_submitted.connect(func(_text: String):
		name_dialog.hide()
		_save_named_score()
	)
	_prepare_sounds()
	mute_button.pressed.connect(_toggle_mute)
	_load_high_scores()
	Visuals.apply(self)
	var content := $Center/Content
	dashboard = UI.layer(content,58,0)
	sequence_bar = UI.layer(content,34,1)
	$Center/Content/Grid.draw.connect(_console)
	status.add_theme_font_size_override("font_size",15)
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for action in $Center/Content/Actions.get_children():
		action.add_theme_font_size_override("font_size",14)
	for index in range(squares.size()):
		squares[index].pressed.connect(_on_square_pressed.bind(index))
	start_round_button.pressed.connect(_on_start_pressed)
	%RestartGame.pressed.connect(_restart_game)
	_reset_game()
	cover.setup(self, "Memory Squares", "Watch the squares light up. Select them in the same order.", ["Watch","Remember","Repeat"], _on_start_pressed, [], false, "Scores & sound")


func _restart_game() -> void:
	_end_game("restart")


func _reset_game() -> void:
	_workspace(false)
	UI.clear_feedback(status)
	results.reset()
	_clear_feedback()
	score_recorded = false
	score = 0
	round_number = 0
	sequence_length = 2
	streak = 0
	# Invalidate any playback still waiting on a timer.
	playback_id += 1
	accepting_input = false
	input_index = 0
	sequence.clear()
	_set_squares_enabled(false)
	for square in squares:
		Visuals.light(square, false, true)
	_update_stats()
	status.text = "Press Start Round when you are ready."
	start_round_button.disabled = false
	start_round_button.grab_focus()


func _update_stats() -> void:
	UI.metrics(dashboard,[[UI.LOGO,"Round",round_number],[UI.SCORE,"Points",score],[UI.HIT,"Correct",results.correct],[UI.MISS,"Errors",results.incorrect]])
	stats.text = "Score: %d   Round: %d   Sequence length: %d" % [score, round_number, sequence_length]


func _on_start_pressed() -> void:
	if not start_round_button.disabled:
		_start_round()


func _start_round() -> void:
	cover.close()
	UI.clear_feedback(status)
	_workspace(true)
	UI.rail(sequence_bar,0,sequence_length,"Watch")
	playback_id += 1
	var current_playback := playback_id
	round_number += 1
	_update_stats()
	accepting_input = false
	input_index = 0
	start_round_button.disabled = true
	_set_squares_enabled(false)
	for square in squares:
		Visuals.light(square, false, true)
	sequence.clear()
	sequence.append(randi_range(0, 3))
	# Avoid adjacent repeats so every highlight is easy to distinguish.
	for step in range(1, sequence_length):
		sequence.append((sequence[-1] + randi_range(1, 3)) % 4)
	status.text = "Watch the %d highlights..." % sequence_length
	await get_tree().create_timer(0.7).timeout
	if current_playback != playback_id:
		return
	var position_in_sequence := 0
	for index in sequence:
		position_in_sequence += 1
		UI.rail(sequence_bar,position_in_sequence,sequence_length,"Watch")
		Visuals.light(squares[index], true)
		_play_sound(square_sounds[index])
		await get_tree().create_timer(0.65).timeout
		if current_playback != playback_id:
			return
		Visuals.light(squares[index], false)
		await get_tree().create_timer(0.3).timeout
		if current_playback != playback_id:
			return
	status.text = "Your turn! Repeat the %d squares in order." % sequence_length
	_set_squares_enabled(true)
	UI.rail(sequence_bar,0,sequence_length,"Repeat")
	accepting_input = true


func _on_square_pressed(index: int) -> void:
	if not accepting_input:
		return
	if index != sequence[input_index]:
		_finish_round(false)
		return
	input_index += 1
	UI.rail(sequence_bar,input_index,sequence_length,"Repeat")
	if input_index == sequence.size():
		_finish_round(true)
	else:
		status.text = "Good! Click square %d of %d." % [input_index + 1, sequence.size()]


func _finish_round(success: bool) -> void:
	results.round_finished(success)
	accepting_input = false
	_set_squares_enabled(false)
	if success:
		score += 10
		streak += 1
		if streak == 3:
			sequence_length += 1
			streak = 0
			status.text = "Correct! +10 points. Longer sequence next round!"
		else:
			status.text = "Correct! +10 points. Streak: %d/3." % streak
	else:
		streak = 0
		status.text = "Incorrect! Try another round."
	UI.feedback(status,success)
	_show_result_feedback(success)
	_update_stats()
	_countdown_to_next_round()


func _countdown_to_next_round() -> void:
	var current_playback := playback_id
	# Keep the round result visible before starting the countdown.
	await get_tree().create_timer(0.8).timeout
	if current_playback != playback_id:
		return
	UI.clear_feedback(status)
	for remaining in range(countdown_seconds, 0, -1):
		status.text = str(remaining)
		await get_tree().create_timer(1.0).timeout
		if current_playback != playback_id:
			return
	status.text = "Go!"
	await get_tree().create_timer(0.4).timeout
	if current_playback != playback_id:
		return
	_start_round()


func _set_squares_enabled(enabled: bool) -> void:
	for square in squares:
		square.disabled = not enabled


func _exit_tree() -> void:
	_clear_feedback()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_end_game("quit")


func _end_game(action: String) -> void:
	if not pending_action.is_empty():
		if action == "quit":
			pending_action = action
		return
	pending_action = action
	results.finish_memory(score, {"round_number": round_number, "sequence_length": sequence_length, "streak": streak})
	_clear_feedback()
	# Stop playback/countdowns while the completed game's name is entered.
	playback_id += 1
	accepting_input = false
	_set_squares_enabled(false)
	start_round_button.disabled = true
	for square in squares:
		Visuals.light(square, false, true)
	var qualifies := score > 0 and (high_scores.size() < 3 or score > int(high_scores[-1]["score"]))
	if not score_recorded and qualifies:
		score_recorded = true
		pending_score = score
		player_name.clear()
		name_dialog.popup_centered()
		player_name.grab_focus()
	else:
		_complete_end_game()


func _save_named_score() -> void:
	if pending_score <= 0 or pending_action.is_empty():
		return
	var entered_name := player_name.text.strip_edges()
	if entered_name.is_empty():
		entered_name = "Player"
	high_scores.append({"name": entered_name, "score": pending_score})
	_sort_high_scores()
	_update_high_scores()
	var save := ConfigFile.new()
	save.set_value("scores", "top_three", high_scores)
	if save.save(HIGH_SCORES_PATH) != OK:
		push_warning("Could not save high scores.")
	_complete_end_game()


func _complete_end_game() -> void:
	if pending_action.is_empty():
		return
	var action := pending_action
	pending_action = ""
	pending_score = 0
	name_dialog.hide()
	if action == "quit":
		get_tree().quit()
	else:
		cover.summary(results.correct,results.incorrect,score)
		_reset_game()
		cover.launch.grab_focus()


func _sort_high_scores() -> void:
	high_scores.sort_custom(func(a: Dictionary, b: Dictionary): return a["score"] > b["score"])
	if high_scores.size() > 3:
		high_scores.resize(3)


func _load_high_scores() -> void:
	var save := ConfigFile.new()
	high_scores.clear()
	if save.load(HIGH_SCORES_PATH) == OK:
		var saved_scores: Variant = save.get_value("scores", "top_three", [])
		if saved_scores is Array:
			for value in saved_scores:
				# Preserve scores saved before player names were introduced.
				if value is int and value > 0:
					high_scores.append({"name": "Player", "score": value})
				elif value is Dictionary and value.get("score") is int and value["score"] > 0 and value.get("name") is String:
					var saved_name: String = value["name"].strip_edges().left(24)
					high_scores.append({"name": saved_name if not saved_name.is_empty() else "Player", "score": value["score"]})
	_sort_high_scores()
	_update_high_scores()


func _update_high_scores() -> void:
	high_scores_label.text = "TOP 3 HIGH SCORES"
	for rank in range(3):
		var row := get_node("Center/Content/HighScoresPanel/Padding/Leaderboard/Rows/Name%d" % rank) as Label
		var points := get_node("Center/Content/HighScoresPanel/Padding/Leaderboard/Rows/Points%d" % rank) as Label
		row.text = str(high_scores[rank]["name"]) if rank < high_scores.size() else "—"
		row.tooltip_text = row.text
		points.text = str(high_scores[rank]["score"]) if rank < high_scores.size() else "—"


func _prepare_sounds() -> void:
	for frequency in [261.63, 329.63, 392.0, 523.25]:
		square_sounds.append(_make_tone([frequency], 0.16))
	success_sound = _make_tone([523.25, 659.25, 783.99], 0.10)
	error_sound = _make_tone([293.66, 246.94], 0.13)


func _make_tone(frequencies: Array, note_seconds: float) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var samples_per_note := int(SAMPLE_RATE * note_seconds)
	var pcm := PackedByteArray()
	pcm.resize(samples_per_note * frequencies.size() * 2)
	for note in range(frequencies.size()):
		for sample in range(samples_per_note):
			var time := float(sample) / SAMPLE_RATE
			# Soft attack and release avoid clicks at each note boundary.
			var envelope := minf(time / 0.012, 1.0) * minf((note_seconds - time) / 0.04, 1.0)
			var wave := sin(TAU * float(frequencies[note]) * time)
			pcm.encode_s16((note * samples_per_note + sample) * 2, int(wave * envelope * 0.45 * 32767))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = SAMPLE_RATE
	sound.stereo = false
	sound.data = pcm
	return sound


func _play_sound(sound: AudioStreamWAV) -> void:
	if not muted:
		sound_player.stream = sound
		sound_player.play()


func _toggle_mute() -> void:
	muted = not muted
	mute_button.text = "Unmute" if muted else "Mute"
	Visuals.update_mute_icon(mute_button, muted)
	if muted:
		sound_player.stop()


func _show_result_feedback(success: bool) -> void:
	_clear_feedback()
	feedback_flash.color = Color("59b887") if success else Color("e85d75")
	feedback_tween = create_tween()
	feedback_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	feedback_tween.tween_property(feedback_flash, "modulate:a", 0.12, 0.08)
	feedback_tween.tween_property(feedback_flash, "modulate:a", 0.0, 0.42)
	_play_sound(success_sound if success else error_sound)


func _clear_feedback() -> void:
	if feedback_tween and feedback_tween.is_valid():
		feedback_tween.kill()
	feedback_flash.modulate.a = 0.0
	sound_player.stop()


func _workspace(active: bool):
	for node in [$Center/Content/Instructions,stats,start_round_button,$Center/Content/HighScoresPanel]:
		node.visible = not active
	$Center/Content/Title.visible = not active
	dashboard.visible = active
	sequence_bar.visible = active
	$Center/Content/Actions.alignment = BoxContainer.ALIGNMENT_CENTER
	$Center/Content.add_theme_constant_override("separation",19 if active else 8)
	$Center/Content/Grid.queue_redraw()

func _console():
	if not dashboard.visible: return
	var grid: GridContainer = $Center/Content/Grid
	grid.draw_style_box(UI.box(Color("1d3445"),UI.LINE,28,8),Rect2(Vector2.ZERO,grid.size).grow(13))
	var mid := grid.size/2
	for side in [-1,1]:
		var x: float = mid.x + side*(mid.x+41)
		grid.draw_line(Vector2(x,40),Vector2(x,grid.size.y-40),UI.LINE,1)
		for y in [-1,1]:
			grid.draw_circle(Vector2(x,mid.y+y*110),4,UI.LINE)
	grid.draw_circle(mid,4,UI.MUTED)

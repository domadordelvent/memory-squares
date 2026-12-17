extends RefCounted
const PLAY_ICON = preload("res://icons/play.svg")
const RESTART_ICON = preload("res://icons/restart.svg")
const SPEAKER_ICON = preload("res://icons/speaker.svg")
const MUTED_ICON = preload("res://icons/speaker-muted.svg")

## Presentation only: theme, square surfaces, and lighting transitions.

static func surface(fill: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box


static func apply(game: Control) -> void:
	var theme := Theme.new()
	theme.default_font = preload("res://presentation/DejaVuSans.ttf")
	theme.default_font_size = 11
	theme.set_constant("h_separation", "Button", 8)
	theme.set_constant("icon_max_width", "Button", 18)
	theme.set_color("font_color", "Label", Color("e4ebf3"))
	var normal := surface(Color("334657"), Color("526779"))
	var hover := surface(Color("40576b"), Color("7894aa"))
	var pressed := surface(Color("293c4d"), Color("8aa9c0"))
	var disabled := surface(Color("2b3b4a"), Color("3d5061"))
	var focus := surface(Color(0, 0, 0, 0), Color("a8c8df"))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box: StyleBoxFlat = {"normal": normal, "hover": hover, "pressed": pressed, "disabled": disabled, "focus": focus}[state]
		theme.set_stylebox(state, "Button", box)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(state, "Button", Color("edf3f8"))
	theme.set_color("font_disabled_color", "Button", Color("8295a5"))
	var panel := surface(Color("263847"), Color("3d5263"), 12)
	panel.content_margin_top = 2
	panel.content_margin_bottom = 2
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_stylebox("normal", "LineEdit", surface(Color("223340"), Color("526779")))
	theme.set_stylebox("focus", "LineEdit", focus)
	theme.set_color("font_color", "LineEdit", Color("edf3f8"))
	game.start_round_button.icon = PLAY_ICON
	game.get_node("%RestartGame").icon = RESTART_ICON
	update_mute_icon(game.mute_button, game.muted)
	game.theme = theme
	game.name_dialog.theme = theme
	game.stats.add_theme_stylebox_override("normal", surface(Color("293d4d"), Color("405869"), 10))
	for index in range(game.squares.size()):
		var square: Button = game.squares[index]
		var color: Color = game.COLORS[index]
		var base := surface(color, color.lightened(0.18), 16)
		base.shadow_color = Color(0.05, 0.10, 0.15, 0.20)
		base.shadow_size = 5
		base.shadow_offset = Vector2(0, 3)
		var highlighted := surface(color.lightened(0.10), color.lightened(0.40), 16)
		var down := surface(color.darkened(0.08), color.lightened(0.25), 16)
		square.add_theme_stylebox_override("normal", base)
		square.add_theme_stylebox_override("disabled", base)
		square.add_theme_stylebox_override("hover", highlighted)
		square.add_theme_stylebox_override("pressed", down)


static func light(square: Button, lit: bool, immediate: bool = false) -> void:
	var previous: Tween = square.get_meta("light_tween") if square.has_meta("light_tween") else null
	if previous and previous.is_valid():
		previous.kill()
	var target := Color(1.45, 1.45, 1.45) if lit else Color.WHITE
	if immediate:
		square.modulate = target
		return
	var tween := square.create_tween()
	square.set_meta("light_tween", tween)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(square, "modulate", target, 0.09 if lit else 0.12)


static func update_mute_icon(button: Button, is_muted: bool) -> void:
	button.icon = MUTED_ICON if is_muted else SPEAKER_ICON

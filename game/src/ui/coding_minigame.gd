extends CanvasLayer
## Coding Sprint v2 — "Flow-State Terminal" (ported from docs/design/minigames/coding_sprint_v2.md).
## Phase 1: Ghost-text typing (2 absurd dev lines) + optional Mochi keyboard interrupt (+$25).
## Phase 2: Final timed `git push` bar (10x DEV gold +$60, SHIPPED cyan +$35, HOTFIX miss = 35% kill-fee).
## Enforces anti-spam station cooldown & Coding Skill XP progression (Option B approved by Dilay).

const ActivityRes = preload("res://src/resources/activity_resource.gd")

const FREELANCE_GIGS: Array[Dictionary] = [
	{
		"ticket": "TICKET #104: client says 'make the logo pop'",
		"lines": ["print(\"hello world\")", "if vibes == \"mid\": vibes = \"neon\""],
		"push_cmd": "$ git push --force origin main",
	},
	{
		"ticket": "PR #44: rename 'data' -> 'data2' (0 tests)",
		"lines": ["print(\"fixed bug\") # trust me", "LGTM! squash merge"],
		"push_cmd": "$ npm run ship-and-pray",
	},
	{
		"ticket": "TICKET #207: center a div before sunrise",
		"lines": ["display: please-center;", "print(\"works on my machine\")"],
		"push_cmd": "$ git push --no-verify origin main",
	},
]

const AI_GIGS: Array[Dictionary] = [
	{
		"ticket": "KAAN: 'add AI to the navbar before pitch'",
		"lines": ["title = \"App (AI-Powered)\"", "sleep(3) # feels enterprise"],
		"push_cmd": "$ python neural_core_v4.py --demo",
	},
	{
		"ticket": "PR #404: replace if-statement with LLM prompt",
		"lines": ["ask_llm(\"what is 2 + 2?\")", "LGTM! scales to 1B users"],
		"push_cmd": "$ git commit -m \"final tweaks lol\"",
	},
	{
		"ticket": "DEMO DAY: VC staring at your terminal...",
		"lines": ["hardcoded_backup = True", "print(\"calibrating neon tensors\")"],
		"push_cmd": "$ deploy --friday-23:58",
	},
]

const BAR_WIDTH: float = 340.0

enum Phase { IDLE, TYPING, PUSH, RECEIPT }

var active: bool = false
var phase: Phase = Phase.IDLE
var current_activity: ActivityRes = null
var gig_data: Dictionary = {}
var line_index: int = 0
var typed_len: int = 0
var typos: int = 0
var typo_flash: float = 0.0
var any_key_mode: bool = true # Cozier default; toggle [F2] for Exact typing

var mochi_available: bool = false
var mochi_bonus: int = 0
var push_bonus: int = 0
var last_failed: bool = false

var cursor_t: float = 0.0
var cursor_dir: float = 1.0
var cursor_speed: float = 1.05
var cyan_width: float = 0.24
var gold_width: float = 0.075
var jitter_amp: float = 0.0

var panel: PanelContainer
var panel_style: StyleBoxFlat
var title_label: Label
var ticket_label: Label
var code_label: RichTextLabel
var mochi_banner: Label
var bar_container: Control
var cyan_zone: ColorRect
var gold_zone: ColorRect
var cursor_rect: ColorRect
var feedback_label: Label
var hint_label: Label


func _ready() -> void:
	layer = 18
	_build_ui()
	panel.visible = false
	EventBus.coding_minigame_requested.connect(_start_sprint)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	panel = PanelContainer.new()
	panel.position = Vector2(130, 72)
	panel.custom_minimum_size = Vector2(380, 214)
	panel.size = Vector2(380, 214)
	panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.05, 0.06, 0.13, 0.97)
	panel_style.border_color = Color(0.37, 0.95, 0.70, 0.95)
	panel_style.set_border_width_all(2)
	panel_style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)

	title_label = Label.new()
	title_label.text = "> FLOW-STATE TERMINAL"
	title_label.add_theme_font_size_override("font_size", 11)
	title_label.add_theme_color_override("font_color", Color(0.37, 0.95, 0.70))
	col.add_child(title_label)

	ticket_label = Label.new()
	ticket_label.add_theme_font_size_override("font_size", 9)
	ticket_label.add_theme_color_override("font_color", Color(0.75, 0.82, 0.96))
	col.add_child(ticket_label)

	code_label = RichTextLabel.new()
	code_label.bbcode_enabled = true
	code_label.fit_content = false
	code_label.scroll_active = false
	code_label.custom_minimum_size = Vector2(356, 46)
	code_label.add_theme_font_size_override("normal_font_size", 12)
	col.add_child(code_label)

	mochi_banner = Label.new()
	mochi_banner.text = "MOCHI ON KEYBOARD: \"asdfghjkl;;\"  [E] Commit (+$25)"
	mochi_banner.add_theme_font_size_override("font_size", 9)
	mochi_banner.add_theme_color_override("font_color", Color(1.0, 0.82, 0.40))
	mochi_banner.visible = false
	col.add_child(mochi_banner)

	bar_container = Control.new()
	bar_container.custom_minimum_size = Vector2(BAR_WIDTH, 24)
	bar_container.size = Vector2(BAR_WIDTH, 24)
	col.add_child(bar_container)

	var bar_bg := ColorRect.new()
	bar_bg.size = Vector2(BAR_WIDTH, 24)
	bar_bg.color = Color(0.11, 0.13, 0.24, 1.0)
	bar_container.add_child(bar_bg)

	cyan_zone = ColorRect.new()
	cyan_zone.color = Color(0.28, 0.96, 1.0, 0.45)
	bar_container.add_child(cyan_zone)

	gold_zone = ColorRect.new()
	gold_zone.color = Color(1.0, 0.88, 0.40, 0.85)
	bar_container.add_child(gold_zone)

	cursor_rect = ColorRect.new()
	cursor_rect.size = Vector2(6, 24)
	cursor_rect.color = Color(1.0, 0.30, 0.70, 1.0)
	bar_container.add_child(cursor_rect)

	feedback_label = Label.new()
	feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_label.add_theme_font_size_override("font_size", 9)
	feedback_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	col.add_child(feedback_label)

	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 8)
	hint_label.add_theme_color_override("font_color", Color(0.65, 0.72, 0.88))
	col.add_child(hint_label)


func _start_sprint(activity: ActivityRes) -> void:
	if activity == null or active or GameState.input_mode != GameState.InputMode.EXPLORE:
		return
	if GameState.coding_cooldown_remaining_mins > 0:
		EventBus.toast_requested.emit(
			"Brain cooldown: wait %d game min before coding again!" % GameState.coding_cooldown_remaining_mins,
			Color(1.0, 0.77, 0.36)
		)
		return
	if GameState.energy < activity.energy_cost:
		EventBus.toast_requested.emit(
			"Too tired (%d/%d EN)! Rest or grab food." % [GameState.energy, activity.energy_cost],
			Color(1.0, 0.35, 0.45)
		)
		return

	current_activity = activity
	var pool: Array[Dictionary] = AI_GIGS if String(activity.id) == "ai_prototype_gig" else FREELANCE_GIGS
	gig_data = pool[randi() % pool.size()]
	line_index = 0
	typed_len = 0
	typos = 0
	typo_flash = 0.0
	mochi_available = false
	mochi_bonus = 0
	push_bonus = 0
	last_failed = false
	active = true
	phase = Phase.TYPING

	var skill_lv: int = GameState.get_coding_skill_level()
	var skill_bonus: float = float(skill_lv - 1) * 0.025
	if GameState.energy < 30:
		cyan_width = 0.19 + skill_bonus
		gold_width = 0.055 + skill_bonus * 0.4
		cursor_speed = maxf(0.85, 1.25 - float(skill_lv - 1) * 0.05)
		jitter_amp = 0.012
	else:
		cyan_width = 0.24 + skill_bonus
		gold_width = 0.075 + skill_bonus * 0.4
		cursor_speed = maxf(0.80, 1.05 - float(skill_lv - 1) * 0.05)
		jitter_amp = 0.0

	panel_style.border_color = Color(0.37, 0.95, 0.70, 0.95)
	title_label.text = "> %s  •  SKILL LV.%d" % [activity.display_name.to_upper(), skill_lv]
	ticket_label.text = String(gig_data["ticket"])
	bar_container.visible = false
	mochi_banner.visible = false
	feedback_label.text = "Type the ghost code line to ship!  (Low EN = shaky bar)"
	hint_label.text = "Mode: %s [F2]   [ESC] Cancel (free)" % ("Any Key" if any_key_mode else "Exact")
	cursor_t = 0.0
	cursor_dir = 1.0
	panel.visible = true
	GameState.set_input_mode(GameState.InputMode.CODING)
	_layout_push_zones()
	_refresh_code_display()


func _layout_push_zones() -> void:
	var cw: float = clampf(cyan_width, 0.14, 0.48) * BAR_WIDTH
	var gw: float = clampf(gold_width, 0.04, 0.18) * BAR_WIDTH
	cyan_zone.position = Vector2((BAR_WIDTH - cw) * 0.5, 0.0)
	cyan_zone.size = Vector2(cw, 24.0)
	gold_zone.position = Vector2((BAR_WIDTH - gw) * 0.5, 0.0)
	gold_zone.size = Vector2(gw, 24.0)


func _refresh_code_display() -> void:
	var lines: Array = Array(gig_data.get("lines", ["print(\"hi\")"]))
	var target: String = String(lines[line_index])
	var typed: String = target.substr(0, typed_len)
	var caret_char: String = target.substr(typed_len, 1) if typed_len < target.length() else " "
	var rest: String = target.substr(typed_len + 1) if typed_len + 1 < target.length() else ""
	var caret_col: String = "#ff4d6d" if typo_flash > 0.0 else "#ff4db2"
	code_label.text = "[color=#5ef2b3]%s[/color][bgcolor=%s][color=#0d0f21]%s[/color][/bgcolor][color=#a5bce660]%s[/color]" % [
		typed, caret_col, caret_char, rest
	]


func _process(delta: float) -> void:
	if not active:
		return
	if typo_flash > 0.0:
		typo_flash = maxf(0.0, typo_flash - delta)
		if phase == Phase.TYPING:
			_refresh_code_display()
	if phase == Phase.PUSH:
		cursor_t += cursor_dir * cursor_speed * delta
		if cursor_t >= 1.0:
			cursor_t = 1.0
			cursor_dir = -1.0
		elif cursor_t <= 0.0:
			cursor_t = 0.0
			cursor_dir = 1.0
		var j: float = randf_range(-jitter_amp, jitter_amp) if jitter_amp > 0.0 else 0.0
		var visual_t: float = clampf(cursor_t + j, 0.0, 1.0)
		cursor_rect.position.x = visual_t * (BAR_WIDTH - cursor_rect.size.x)


func _unhandled_input(event: InputEvent) -> void:
	if not active or GameState.input_mode != GameState.InputMode.CODING:
		return
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if key_event.keycode == KEY_ESCAPE:
		_close_minigame()
		get_viewport().set_input_as_handled()
		return

	if phase == Phase.RECEIPT:
		if key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER:
			_close_minigame()
			get_viewport().set_input_as_handled()
		return

	if key_event.keycode == KEY_F2 and phase == Phase.TYPING:
		any_key_mode = not any_key_mode
		hint_label.text = "Mode: %s [F2]   [ESC] Cancel (free)" % ("Any Key" if any_key_mode else "Exact")
		get_viewport().set_input_as_handled()
		return

	if mochi_available and key_event.keycode == KEY_E:
		mochi_available = false
		mochi_bonus = 25
		mochi_banner.visible = false
		feedback_label.text = "Mochi committed purr-fect code! +$25 bonus!"
		get_viewport().set_input_as_handled()
		return

	if phase == Phase.TYPING:
		if key_event.unicode >= 32 and key_event.unicode <= 126:
			_handle_typing_char(char(key_event.unicode))
			get_viewport().set_input_as_handled()
	elif phase == Phase.PUSH:
		if key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER:
			_submit_commit()
			get_viewport().set_input_as_handled()


func _handle_typing_char(ch: String) -> void:
	var lines: Array = Array(gig_data.get("lines", ["print(\"hi\")"]))
	var target: String = String(lines[line_index])
	if typed_len >= target.length():
		return
	var expected: String = target.substr(typed_len, 1)
	if any_key_mode or ch == expected:
		typed_len += 1
		if typed_len >= target.length():
			if line_index + 1 < lines.size():
				line_index += 1
				typed_len = 0
				if randf() < 0.42:
					mochi_available = true
					mochi_banner.visible = true
			else:
				_enter_push_phase()
		_refresh_code_display()
	else:
		typos += 1
		typo_flash = 0.16
		_refresh_code_display()


func _enter_push_phase() -> void:
	phase = Phase.PUSH
	bar_container.visible = true
	mochi_banner.visible = false
	mochi_available = false
	code_label.text = "[color=#47f5ff]%s[/color]" % String(gig_data.get("push_cmd", "$ git push"))
	feedback_label.text = "Hit [SPACE] in CYAN (+$35) or GOLD (+$60)! Miss = 35%% kill-fee."
	hint_label.text = "[SPACE] Deploy to prod!   [ESC] Cancel (free)"


func _submit_commit() -> void:
	var dist_from_center: float = absf(cursor_t - 0.5)
	var half_gold: float = gold_width * 0.5
	var half_cyan: float = cyan_width * 0.5
	var clean_bonus: int = 25 if typos == 0 else 0
	var flow_bonus: int = 0
	var verdict: String = ""

	if dist_from_center <= half_gold:
		push_bonus = 60
		flow_bonus = 50 if typos == 0 else 0
		last_failed = false
		verdict = "10x DEV! CI turned green. Nobody knows why."
		panel_style.border_color = Color(1.0, 0.88, 0.40, 1.0)
	elif dist_from_center <= half_cyan:
		push_bonus = 35
		flow_bonus = 50 if typos == 0 else 0
		last_failed = false
		verdict = "SHIPPED! Works on my machine."
		panel_style.border_color = Color(0.28, 0.96, 1.0, 1.0)
	else:
		push_bonus = 0
		last_failed = true
		verdict = "HOTFIX / FAIL! Pushed to main. 35%% kill-fee only."
		panel_style.border_color = Color(1.0, 0.30, 0.42, 1.0)

	var total_bonus: int = 0 if last_failed else (push_bonus + clean_bonus + mochi_bonus + flow_bonus)
	var paid: int = GameState.complete_coding_sprint_v2(current_activity, total_bonus, last_failed)

	phase = Phase.RECEIPT
	bar_container.visible = false
	var cd_mins: int = GameState.coding_cooldown_remaining_mins
	code_label.text = "[color=#5ef2b3]%s[/color]\nPaid: [color=#ffe066]$%d[/color]  •  Cooldown: %d game min" % [
		verdict, paid, cd_mins
	]
	feedback_label.text = "Skill Lv.%d (XP %d)  •  Typos: %d  •  Bonus: $%d" % [
		GameState.get_coding_skill_level(), GameState.coding_skill_xp, typos, total_bonus
	]
	hint_label.text = "[SPACE / ENTER / ESC] Close receipt"


func _close_minigame() -> void:
	active = false
	phase = Phase.IDLE
	panel.visible = false
	current_activity = null
	if GameState.input_mode == GameState.InputMode.CODING:
		GameState.set_input_mode(GameState.InputMode.EXPLORE)

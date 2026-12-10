extends Node2D

const VIEW_W := 540.0
const VIEW_H := 960.0

const POT_POSITIONS: Array[Vector2] = [
	Vector2(178, 404), Vector2(362, 404),
	Vector2(178, 544), Vector2(362, 544),
	Vector2(178, 684), Vector2(362, 684),
]

const CONVEYOR_Y: Array[float] = [404.0, 544.0, 684.0]
const ING_KEY_HINTS := {
	"meat": "Q",
	"veg": "A",
	"fruit": "Z",
	"water": "P",
	"sugar": "L",
	"spices": "<",
}

var _sfx: RetroSfx
var _robs: RobsChef
var _score_store: ScoreStore
var _pots: Array[PotStation] = []
var _ing_buttons: Dictionary = {}
var _ing_icon_rects: Dictionary = {}
var _ing_textures: Dictionary = {}
var _ing_textures_classic: Dictionary = {}
var _ing_textures_series: Dictionary = {}
var _recipe_mode: String = Recipes.MODE_ALL
var _tex_heart_full: Texture2D
var _tex_heart_empty: Texture2D

# Progi wydanych dan dla kolejnych poziomow:
# Poz.1=0 (2 pal.), Poz.2=5 (3 pal.), Poz.3=20 (4 pal.), Poz.4=40 (5 pal.), Poz.5=70 (6 pal.), Poz.6=100 (Mistrz!)
const LEVEL_THRESHOLDS: Array[int] = [0, 5, 20, 40, 70, 100]
const SERVE_DEADLINE := 10.0
const WRONG_INGREDIENTS_PER_HEART := 10

# Game state
var _playing: bool = false
var _waiting_first_input: bool = false
var _elapsed_play_time: float = 0.0
var _serve_countdown: float = SERVE_DEADLINE
var _last_tick_sec: int = 10
var _wrong_ingredients: int = 0
var _hearts_lost_total: int = 0
var _hearts_gained_total: int = 0
var _pots_burnt_total: int = 0
var _cooked_counts: Dictionary = {}
var _cooked_order: Array[String] = []
var _last_crew_id: String = ""
var _score: int = 0
var _best_score: int = 0
var _dishes_served: int = 0
var _combo: int = 0
var _bonus_streak: int = 0
var _bonus_mode: bool = false
var _bonus_dish_idx: int = 0
var _bonus_step_idx: int = 0
var _bonus_points_earned: int = 0
var _bonus_banner_timer: float = 0.0
var _bonus_input_lock: float = 0.0
var _level: int = 1
var _lives: int = 3
var _max_lives: int = 3
var _selected_pot: int = 0
var _next_recipe: Dictionary = {}
var _spawn_timer: float = 0.0
var _alarm_cooldown: float = 0.0
var _conveyor_scroll: float = 0.0
var _screen_shake: float = 0.0

# Drag & drop ingredient state
var _dragging_ing: String = ""
var _drag_sprite: Sprite2D
var _drag_start_pos: Vector2 = Vector2.ZERO
var _is_dragging: bool = false

# Flying ingredient & floating text layers
var _fx_layer: Node2D
var _ui_layer: CanvasLayer

# HUD references
var _header_title: Label
var _recipe_name_label: Label
var _recipe_steps_box: HBoxContainer
var _recipe_pot_icon: TextureRect
var _score_label: Label
var _level_label: Label
var _level_bar_fill: ColorRect
var _hearts_box: HBoxContainer
var _next_label: Label
var _combo_label: Label
var _countdown_label: Label
var _countdown_bar_fill: ColorRect
var _left_cab_top: Label
var _left_cab_val: Label
var _right_cab_plus: Label
var _right_cab_minus: Label
var _status_label: Label
var _bonus_banner: PanelContainer
var _bonus_banner_title: Label
var _bonus_banner_sub: Label
var _bonus_banner_hint: Label
var _serve_btn: Button
var _trash_btn: Button
var _pause_btn: Button
var _mute_btn: Button
var _mus_btn: Button
var _overlays: GameOverlays


func _ready() -> void:
	randomize()
	for ing_id in Recipes.INGREDIENTS.keys():
		_ing_textures_classic[ing_id] = load(Recipes.INGREDIENTS[ing_id]["icon"])
		_ing_textures_series[ing_id] = load(Recipes.INGREDIENTS[ing_id]["series_icon"])
	_tex_heart_full = _make_pixel_heart(true)
	_tex_heart_empty = _make_pixel_heart(false)

	_sfx = RetroSfx.new()
	add_child(_sfx)

	_score_store = ScoreStore.new()
	_score_store.load_records()
	_best_score = _score_store.get_best_score()
	_recipe_mode = _score_store.get_preferred_mode()
	_ing_textures = _ing_textures_series.duplicate() if _recipe_mode == Recipes.MODE_SERIES else _ing_textures_classic.duplicate()

	_build_world()
	_build_ui()
	_apply_recipe_mode_visuals()
	_sync_unlocked_burners()
	_show_start_overlay()


func _build_world() -> void:
	# 6 Burner Pot Stations
	for i in 6:
		var pot := PotStation.new()
		pot.pot_index = i
		pot.position = POT_POSITIONS[i]
		pot.pot_tapped.connect(_on_pot_tapped)
		pot.pot_became_ready.connect(_on_pot_ready)
		pot.pot_started_burning.connect(_on_pot_burning)
		pot.pot_burnt.connect(_on_pot_burnt)
		add_child(pot)
		_pots.append(pot)

	# Robs McWovich right in the center aisle!
	_robs = RobsChef.new()
	_robs.home_position = Vector2(270, 540)
	_robs.target_position = Vector2(270, 540)
	_robs.position = Vector2(270, 540)
	add_child(_robs)

	# FX layer for flying ingredients and floating popups
	_fx_layer = Node2D.new()
	add_child(_fx_layer)

	# Drag preview icon
	_drag_sprite = Sprite2D.new()
	_drag_sprite.visible = false
	_drag_sprite.scale = Vector2(1.35, 1.35)
	_drag_sprite.z_index = 50
	_fx_layer.add_child(_drag_sprite)


func _build_ui() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(root)

	# 1. Top title bar (ECHO3 steel header)
	var header := Panel.new()
	header.position = Vector2(0, 0)
	header.size = Vector2(VIEW_W, 42)
	header.add_theme_stylebox_override("panel", _make_box(Color("#2c3c4f"), Color("#16202c"), 2, 0))
	root.add_child(header)

	_pause_btn = Button.new()
	_pause_btn.text = "II"
	_pause_btn.position = Vector2(8, 6)
	_pause_btn.size = Vector2(46, 30)
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pause_btn.add_theme_font_size_override("font_size", 13)
	_pause_btn.add_theme_stylebox_override("normal", _make_box(Color("#3d536b"), Color("#1b2633"), 2, 4))
	_pause_btn.add_theme_stylebox_override("hover", _make_box(Color("#4c6682"), Color("#1b2633"), 2, 4))
	_pause_btn.pressed.connect(_on_pause_pressed)
	header.add_child(_pause_btn)

	_header_title = Label.new()
	_header_title.text = "KUCHNIA ROBSA • ECHO3"
	_header_title.position = Vector2(60, 8)
	_header_title.size = Vector2(364, 26)
	_header_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_title.add_theme_font_size_override("font_size", 17)
	_header_title.add_theme_color_override("font_color", Color("#f8f9fa"))
	header.add_child(_header_title)

	_mus_btn = Button.new()
	_mus_btn.text = "MUS"
	_mus_btn.position = Vector2(432, 6)
	_mus_btn.size = Vector2(48, 30)
	_mus_btn.focus_mode = Control.FOCUS_NONE
	_mus_btn.add_theme_font_size_override("font_size", 11)
	_mus_btn.add_theme_stylebox_override("normal", _make_box(Color("#3d536b"), Color("#1b2633"), 2, 4))
	_mus_btn.add_theme_stylebox_override("hover", _make_box(Color("#4c6682"), Color("#1b2633"), 2, 4))
	_mus_btn.pressed.connect(_on_toggle_music)
	header.add_child(_mus_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "SFX"
	_mute_btn.position = Vector2(484, 6)
	_mute_btn.size = Vector2(48, 30)
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.add_theme_font_size_override("font_size", 11)
	_mute_btn.add_theme_stylebox_override("normal", _make_box(Color("#3d536b"), Color("#1b2633"), 2, 4))
	_mute_btn.add_theme_stylebox_override("hover", _make_box(Color("#4c6682"), Color("#1b2633"), 2, 4))
	_mute_btn.pressed.connect(_on_toggle_mute)
	header.add_child(_mute_btn)

	# 2. Main HUD panel (Recipe Card + Score/Level/Hearts)
	var hud_bg := Panel.new()
	hud_bg.position = Vector2(0, 42)
	hud_bg.size = Vector2(VIEW_W, 124)
	hud_bg.add_theme_stylebox_override("panel", _make_box(Color("#3b4d63"), Color("#1b2633"), 2, 0))
	root.add_child(hud_bg)

	# Parchment Recipe Card (left)
	var recipe_card := Panel.new()
	recipe_card.position = Vector2(10, 50)
	recipe_card.size = Vector2(362, 108)
	recipe_card.add_theme_stylebox_override("panel", _make_box(Color("#f4ebd0"), Color("#4b3e2a"), 3, 6))
	root.add_child(recipe_card)

	_recipe_pot_icon = TextureRect.new()
	_recipe_pot_icon.texture = load("res://assets/sprites/pot_ready.png")
	_recipe_pot_icon.position = Vector2(8, 22)
	_recipe_pot_icon.size = Vector2(64, 64)
	_recipe_pot_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_recipe_pot_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	recipe_card.add_child(_recipe_pot_icon)

	_recipe_name_label = Label.new()
	_recipe_name_label.text = "GULASZ Z REAKTORA"
	_recipe_name_label.position = Vector2(76, 8)
	_recipe_name_label.size = Vector2(278, 26)
	_recipe_name_label.add_theme_font_size_override("font_size", 15)
	_recipe_name_label.add_theme_color_override("font_color", Color("#222b38"))
	recipe_card.add_child(_recipe_name_label)

	_recipe_steps_box = HBoxContainer.new()
	_recipe_steps_box.position = Vector2(76, 40)
	_recipe_steps_box.size = Vector2(278, 56)
	_recipe_steps_box.add_theme_constant_override("separation", 4)
	recipe_card.add_child(_recipe_steps_box)

	# Right stats box (Score, Level, Hearts)
	var stats_box := Panel.new()
	stats_box.position = Vector2(380, 50)
	stats_box.size = Vector2(150, 108)
	stats_box.add_theme_stylebox_override("panel", _make_box(Color("#243140"), Color("#16202c"), 2, 6))
	root.add_child(stats_box)

	_score_label = Label.new()
	_score_label.text = "WYNIK: 00000"
	_score_label.position = Vector2(8, 8)
	_score_label.size = Vector2(134, 22)
	_score_label.add_theme_font_size_override("font_size", 14)
	_score_label.add_theme_color_override("font_color", Color("#ffd43b"))
	stats_box.add_child(_score_label)

	_level_label = Label.new()
	_level_label.text = "POZIOM 1 (2/6)"
	_level_label.position = Vector2(8, 34)
	_level_label.size = Vector2(134, 20)
	_level_label.add_theme_font_size_override("font_size", 12)
	_level_label.add_theme_color_override("font_color", Color("#d8e4f0"))
	stats_box.add_child(_level_label)

	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(8, 56)
	bar_bg.size = Vector2(134, 10)
	bar_bg.color = Color("#121a24")
	stats_box.add_child(bar_bg)

	_level_bar_fill = ColorRect.new()
	_level_bar_fill.position = Vector2(1, 1)
	_level_bar_fill.size = Vector2(0, 8)
	_level_bar_fill.color = Color("#f59f00")
	bar_bg.add_child(_level_bar_fill)

	_hearts_box = HBoxContainer.new()
	_hearts_box.position = Vector2(8, 72)
	_hearts_box.size = Vector2(134, 28)
	_hearts_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_hearts_box.add_theme_constant_override("separation", 6)
	stats_box.add_child(_hearts_box)

	# 3. NEXT dish ticker strip
	var next_bar := Panel.new()
	next_bar.position = Vector2(10, 170)
	next_bar.size = Vector2(VIEW_W - 20, 34)
	next_bar.add_theme_stylebox_override("panel", _make_box(Color("#e8eef5"), Color("#2c3c4f"), 2, 5))
	root.add_child(next_bar)

	_next_label = Label.new()
	_next_label.text = "NASTĘPNE: KOMPOT ZE ŚRUBEK"
	_next_label.position = Vector2(10, 6)
	_next_label.size = Vector2(360, 22)
	_next_label.add_theme_font_size_override("font_size", 13)
	_next_label.add_theme_color_override("font_color", Color("#1e293b"))
	next_bar.add_child(_next_label)

	_combo_label = Label.new()
	_combo_label.text = ""
	_combo_label.position = Vector2(380, 6)
	_combo_label.size = Vector2(130, 22)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.add_theme_font_size_override("font_size", 13)
	_combo_label.add_theme_color_override("font_color", Color("#d9480f"))
	next_bar.add_child(_combo_label)

	# 3b. Digital 10s order countdown display inside the ECHO3 screen between the two cabinets!
	_countdown_label = Label.new()
	_countdown_label.text = "CZAS: 10.0s"
	_countdown_label.position = Vector2(188, 222)
	_countdown_label.size = Vector2(164, 24)
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_label.add_theme_font_size_override("font_size", 16)
	_countdown_label.add_theme_color_override("font_color", Color("#63e6be"))
	_countdown_label.add_theme_color_override("font_outline_color", Color("#0f172a"))
	_countdown_label.add_theme_constant_override("outline_size", 3)
	_countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_countdown_label)

	var cd_bg := ColorRect.new()
	cd_bg.position = Vector2(192, 248)
	cd_bg.size = Vector2(156, 8)
	cd_bg.color = Color("#131c26")
	cd_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cd_bg)

	_countdown_bar_fill = ColorRect.new()
	_countdown_bar_fill.position = Vector2(1, 1)
	_countdown_bar_fill.size = Vector2(154, 6)
	_countdown_bar_fill.color = Color("#63e6be")
	_countdown_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cd_bg.add_child(_countdown_bar_fill)

	# 3c. Left cabinet counter: current wrong ingredients & how many left until -1 heart
	var left_cab := Panel.new()
	left_cab.position = Vector2(22, 218)
	left_cab.size = Vector2(120, 50)
	left_cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_cab.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.19, 0.25, 0.92), Color("#3d2817"), 2, 5))
	root.add_child(left_cab)

	_left_cab_top = Label.new()
	_left_cab_top.text = "BŁĘDY: 0/10"
	_left_cab_top.position = Vector2(4, 3)
	_left_cab_top.size = Vector2(112, 18)
	_left_cab_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left_cab_top.add_theme_font_size_override("font_size", 11)
	_left_cab_top.add_theme_color_override("font_color", Color("#cbd5e1"))
	_left_cab_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_cab.add_child(_left_cab_top)

	_left_cab_val = Label.new()
	_left_cab_val.text = "ZOSTAŁO: 10"
	_left_cab_val.position = Vector2(4, 22)
	_left_cab_val.size = Vector2(112, 24)
	_left_cab_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left_cab_val.add_theme_font_size_override("font_size", 14)
	_left_cab_val.add_theme_color_override("font_color", Color("#f8f9fa"))
	_left_cab_val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_cab.add_child(_left_cab_val)

	# 3d. Right cabinet counter: total hearts gained (+) and lost (-)
	var right_cab := Panel.new()
	right_cab.position = Vector2(398, 218)
	right_cab.size = Vector2(120, 50)
	right_cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_cab.add_theme_stylebox_override("panel", _make_box(Color(0.14, 0.19, 0.25, 0.92), Color("#3d2817"), 2, 5))
	root.add_child(right_cab)

	var rc_header := HBoxContainer.new()
	rc_header.position = Vector2(4, 3)
	rc_header.size = Vector2(112, 18)
	rc_header.alignment = BoxContainer.ALIGNMENT_CENTER
	rc_header.add_theme_constant_override("separation", 4)
	rc_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_cab.add_child(rc_header)

	var rc_icon := TextureRect.new()
	rc_icon.texture = _tex_heart_full
	rc_icon.custom_minimum_size = Vector2(14, 13)
	rc_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rc_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rc_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rc_header.add_child(rc_icon)

	var rc_title := Label.new()
	rc_title.text = "SERCA"
	rc_title.add_theme_font_size_override("font_size", 11)
	rc_title.add_theme_color_override("font_color", Color("#cbd5e1"))
	rc_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rc_header.add_child(rc_title)

	var rc_vals := HBoxContainer.new()
	rc_vals.position = Vector2(4, 22)
	rc_vals.size = Vector2(112, 24)
	rc_vals.alignment = BoxContainer.ALIGNMENT_CENTER
	rc_vals.add_theme_constant_override("separation", 8)
	rc_vals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_cab.add_child(rc_vals)

	_right_cab_plus = Label.new()
	_right_cab_plus.text = "+0"
	_right_cab_plus.add_theme_font_size_override("font_size", 16)
	_right_cab_plus.add_theme_color_override("font_color", Color("#69db7c"))
	_right_cab_plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rc_vals.add_child(_right_cab_plus)

	var rc_sep := Label.new()
	rc_sep.text = "/"
	rc_sep.add_theme_font_size_override("font_size", 14)
	rc_sep.add_theme_color_override("font_color", Color("#64748b"))
	rc_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rc_vals.add_child(rc_sep)

	_right_cab_minus = Label.new()
	_right_cab_minus.text = "-0"
	_right_cab_minus.add_theme_font_size_override("font_size", 16)
	_right_cab_minus.add_theme_color_override("font_color", Color("#ff6b6b"))
	_right_cab_minus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rc_vals.add_child(_right_cab_minus)

	# 4. Left & Right Conveyor Ingredient Buttons
	for i in 3:
		_create_ingredient_button(root, Recipes.LEFT_ORDER[i], Vector2(8, CONVEYOR_Y[i] - 48), true)
		_create_ingredient_button(root, Recipes.RIGHT_ORDER[i], Vector2(442, CONVEYOR_Y[i] - 48), false)

	# 5. Status banner below the stove
	var status_panel := Panel.new()
	status_panel.position = Vector2(72, 796)
	status_panel.size = Vector2(VIEW_W - 144, 46)
	status_panel.add_theme_stylebox_override("panel", _make_box(Color("#263445"), Color("#141d26"), 2, 6))
	root.add_child(status_panel)

	_status_label = Label.new()
	_status_label.text = "WYBIERZ SKŁADNIK LUB PRZECIĄGNIJ NA GARNEK!"
	_status_label.position = Vector2(6, 6)
	_status_label.size = Vector2(VIEW_W - 156, 34)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color("#f1f5f9"))
	status_panel.add_child(_status_label)

	# 6. Bottom Thumb Action Bar: WYRZUĆ & PODAWAJ!
	var bottom_bar := Panel.new()
	bottom_bar.position = Vector2(0, 858)
	bottom_bar.size = Vector2(VIEW_W, 102)
	bottom_bar.add_theme_stylebox_override("panel", _make_box(Color("#2c3c4f"), Color("#16202c"), 2, 0))
	root.add_child(bottom_bar)

	_trash_btn = Button.new()
	_trash_btn.text = "WYRZUĆ / OPRÓŻNIJ"
	_trash_btn.position = Vector2(14, 16)
	_trash_btn.size = Vector2(226, 68)
	_trash_btn.focus_mode = Control.FOCUS_NONE
	_trash_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_trash_btn.add_theme_font_size_override("font_size", 16)
	_trash_btn.add_theme_color_override("font_color", Color("#f8f9fa"))
	_trash_btn.add_theme_stylebox_override("normal", _make_box(Color("#5c6f82"), Color("#1e2936"), 3, 8))
	_trash_btn.add_theme_stylebox_override("hover", _make_box(Color("#6f8499"), Color("#1e2936"), 3, 8))
	_trash_btn.add_theme_stylebox_override("pressed", _make_box(Color("#475766"), Color("#1e2936"), 3, 8))
	_trash_btn.pressed.connect(_on_trash_pressed)
	bottom_bar.add_child(_trash_btn)

	_serve_btn = Button.new()
	_serve_btn.text = "PODAWAJ!"
	_serve_btn.position = Vector2(252, 16)
	_serve_btn.size = Vector2(274, 68)
	_serve_btn.focus_mode = Control.FOCUS_NONE
	_serve_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_serve_btn.add_theme_font_size_override("font_size", 22)
	_serve_btn.add_theme_color_override("font_color", Color("#ffffff"))
	_serve_btn.add_theme_stylebox_override("normal", _make_box(Color("#40a84c"), Color("#184f20"), 3, 8))
	_serve_btn.add_theme_stylebox_override("hover", _make_box(Color("#4fc25c"), Color("#184f20"), 3, 8))
	_serve_btn.add_theme_stylebox_override("pressed", _make_box(Color("#2f873a"), Color("#184f20"), 3, 8))
	_serve_btn.pressed.connect(_on_serve_pressed)
	bottom_bar.add_child(_serve_btn)

	# 6b. Big dramatic PERFEKCYJNY OBIAD / BONUS banner (sits above kitchen, below full-screen overlays)
	_bonus_banner = PanelContainer.new()
	_bonus_banner.position = Vector2(18, 360)
	_bonus_banner.size = Vector2(VIEW_W - 36, 178)
	_bonus_banner.visible = false
	_bonus_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bb_sb := _make_box(Color(0.12, 0.16, 0.24, 0.96), Color("#ffd43b"), 4, 14)
	bb_sb.content_margin_left = 14
	bb_sb.content_margin_right = 14
	bb_sb.content_margin_top = 12
	bb_sb.content_margin_bottom = 12
	_bonus_banner.add_theme_stylebox_override("panel", bb_sb)
	root.add_child(_bonus_banner)

	var bb_vbox := VBoxContainer.new()
	bb_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bb_vbox.add_theme_constant_override("separation", 6)
	bb_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bonus_banner.add_child(bb_vbox)

	_bonus_banner_title = Label.new()
	_bonus_banner_title.text = "PERFEKCYJNY OBIAD!"
	_bonus_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_banner_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bonus_banner_title.add_theme_font_size_override("font_size", 32)
	_bonus_banner_title.add_theme_color_override("font_color", Color("#ffd43b"))
	_bonus_banner_title.add_theme_color_override("font_outline_color", Color("#0a0f16"))
	_bonus_banner_title.add_theme_constant_override("outline_size", 5)
	_bonus_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bb_vbox.add_child(_bonus_banner_title)

	_bonus_banner_sub = Label.new()
	_bonus_banner_sub.text = "WYKONAJ DANIE POPISOWE ROBSA!"
	_bonus_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_banner_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bonus_banner_sub.add_theme_font_size_override("font_size", 18)
	_bonus_banner_sub.add_theme_color_override("font_color", Color("#f06449"))
	_bonus_banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bb_vbox.add_child(_bonus_banner_sub)

	_bonus_banner_hint = Label.new()
	_bonus_banner_hint.text = "4 dania pod rząd • 1 błąd kończy bonus (bez utraty serc!)"
	_bonus_banner_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_banner_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bonus_banner_hint.add_theme_font_size_override("font_size", 13)
	_bonus_banner_hint.add_theme_color_override("font_color", Color("#63e6be"))
	_bonus_banner_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bb_vbox.add_child(_bonus_banner_hint)

	# 7. Full-screen Overlays (Start, Pause, Level Up Crew Comm, Game Over Summary, Recipe Cookbook, High Scores)
	_overlays = GameOverlays.new()
	_overlays.setup(_ing_textures, _tex_heart_full, _score_store, _recipe_mode)
	_overlays.start_requested.connect(_start_new_game)
	_overlays.resume_level_requested.connect(_resume_after_level_up)
	_overlays.resume_pause_requested.connect(_resume_from_pause)
	_overlays.resume_bonus_requested.connect(_resume_from_bonus_summary)
	_overlays.restart_requested.connect(_start_new_game)
	_overlays.recipe_mode_changed.connect(_on_recipe_mode_changed)
	root.add_child(_overlays)


func _create_ingredient_button(parent: Control, ing_id: String, pos: Vector2, _is_left: bool) -> void:
	var info := Recipes.get_ingredient(ing_id)
	var btn := Button.new()
	btn.position = pos
	btn.size = Vector2(90, 96)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", _make_box(info["bg"], info["color"], 3, 8))
	btn.add_theme_stylebox_override("hover", _make_box(Color("#ffffff"), info["color"], 3, 8))
	btn.add_theme_stylebox_override("pressed", _make_box(info["color"], Color("#1b2430"), 3, 8))
	parent.add_child(btn)

	# Colored tag label at top
	var lbl := Label.new()
	lbl.text = str(info["short"])
	lbl.position = Vector2(2, 4)
	lbl.size = Vector2(86, 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color("#1b2430"))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(lbl)

	# Crisp ingredient icon
	var icon := TextureRect.new()
	icon.texture = _ing_textures[ing_id]
	icon.position = Vector2(19, 26)
	icon.size = Vector2(52, 52)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon)

	# Subtle keyboard shortcut hint in corner
	var key_lbl := Label.new()
	key_lbl.text = "[%s]" % str(ING_KEY_HINTS.get(ing_id, ""))
	key_lbl.position = Vector2(62, 76)
	key_lbl.size = Vector2(24, 16)
	key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	key_lbl.add_theme_font_size_override("font_size", 10)
	key_lbl.add_theme_color_override("font_color", Color("#334155"))
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(key_lbl)

	# Support BOTH quick tap AND drag-and-drop onto any pot!
	btn.gui_input.connect(func(event: InputEvent) -> void: _on_ingredient_gui_input(ing_id, event))
	_ing_buttons[ing_id] = btn
	_ing_icon_rects[ing_id] = icon


func _default_header_text() -> String:
	return "KUCHNIA ROBSA • SERIAL (40)" if _recipe_mode == Recipes.MODE_SERIES else "KUCHNIA ROBSA • ECHO3"


func _default_header_color() -> Color:
	return Color("#5eead4") if _recipe_mode == Recipes.MODE_SERIES else Color("#f8f9fa")


func _on_recipe_mode_changed(new_mode: String) -> void:
	_recipe_mode = Recipes.MODE_SERIES if new_mode == Recipes.MODE_SERIES else Recipes.MODE_ALL
	if _score_store != null:
		_score_store.set_preferred_mode(_recipe_mode)
	_apply_recipe_mode_visuals()


func _apply_recipe_mode_visuals() -> void:
	_ing_textures = _ing_textures_series.duplicate() if _recipe_mode == Recipes.MODE_SERIES else _ing_textures_classic.duplicate()
	for ing_id in _ing_icon_rects.keys():
		var rect: TextureRect = _ing_icon_rects[ing_id]
		if rect != null:
			rect.texture = _ing_textures[ing_id]
	for pot in _pots:
		pot.set_ingredient_textures(_ing_textures)
	if _overlays != null:
		_overlays.set_recipe_mode(_recipe_mode, _ing_textures)
	if _header_title != null and not _bonus_mode:
		_header_title.text = _default_header_text()
		_header_title.add_theme_color_override("font_color", _default_header_color())


func _on_ingredient_gui_input(ing_id: String, event: InputEvent) -> void:
	if not _playing:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging_ing = ing_id
			_drag_start_pos = get_viewport().get_mouse_position()
			_is_dragging = false
		else:
			if _dragging_ing == ing_id:
				var drop_pos := get_viewport().get_mouse_position()
				_drag_sprite.visible = false
				if _is_dragging:
					if _bonus_mode:
						_handle_bonus_ingredient(ing_id)
					else:
						var target_idx := _find_pot_at_point(drop_pos)
						if target_idx >= 0:
							_select_pot(target_idx)
							_apply_ingredient_to_pot(ing_id, target_idx)
				else:
					# Quick tap!
					if _bonus_mode:
						_handle_bonus_ingredient(ing_id)
					else:
						_apply_ingredient_smart(ing_id)
				_dragging_ing = ""
				_is_dragging = false


func _input(event: InputEvent) -> void:
	if not _playing:
		if _overlays.visible and event is InputEventKey and event.pressed and not event.echo:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is LineEdit:
				return
			if event.keycode == KEY_ESCAPE and _overlays.get_mode() == "pause":
				_resume_from_pause()
			elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				_overlays.trigger_primary_action()
		return

	# Track drag movement anywhere on screen
	if _dragging_ing != "":
		if event is InputEventMouseMotion:
			var mp := get_viewport().get_mouse_position()
			if mp.distance_to(_drag_start_pos) > 14.0:
				_is_dragging = true
				_drag_sprite.texture = _ing_textures[_dragging_ing]
				_drag_sprite.visible = true
				_drag_sprite.position = mp
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			var drop_pos := get_viewport().get_mouse_position()
			var ing := _dragging_ing
			_dragging_ing = ""
			_drag_sprite.visible = false
			if _is_dragging:
				_is_dragging = false
				if _bonus_mode:
					_handle_bonus_ingredient(ing)
				else:
					var target_idx := _find_pot_at_point(drop_pos)
					if target_idx >= 0:
						_select_pot(target_idx)
						_apply_ingredient_to_pot(ing, target_idx)
			else:
				if _bonus_mode:
					_handle_bonus_ingredient(ing)
				else:
					_apply_ingredient_smart(ing)

	# Helpful desktop keyboard shortcuts
	if event is InputEventKey and event.pressed and not event.echo:
		if _bonus_mode:
			match event.keycode:
				KEY_ESCAPE: _on_pause_pressed()
				KEY_Q: _handle_bonus_ingredient("meat")
				KEY_A: _handle_bonus_ingredient("veg")
				KEY_Z: _handle_bonus_ingredient("fruit")
				KEY_P: _handle_bonus_ingredient("water")
				KEY_L: _handle_bonus_ingredient("sugar")
				KEY_COMMA, KEY_LESS: _handle_bonus_ingredient("spices")
			return
		match event.keycode:
			KEY_ESCAPE: _on_pause_pressed()
			KEY_1: _on_pot_tapped(0)
			KEY_2: _on_pot_tapped(1)
			KEY_3: _on_pot_tapped(2)
			KEY_4: _on_pot_tapped(3)
			KEY_5: _on_pot_tapped(4)
			KEY_6: _on_pot_tapped(5)
			KEY_Q: _apply_ingredient_smart("meat")
			KEY_A: _apply_ingredient_smart("veg")
			KEY_Z: _apply_ingredient_smart("fruit")
			KEY_P: _apply_ingredient_smart("water")
			KEY_L: _apply_ingredient_smart("sugar")
			KEY_COMMA, KEY_LESS: _apply_ingredient_smart("spices")
			KEY_SPACE: _on_serve_pressed()
			KEY_BACKSPACE: _on_trash_pressed()


func _collect_run_stats() -> Dictionary:
	return {
		"recipe_mode": _recipe_mode,
		"score": _score,
		"best_score": maxi(_best_score, _score),
		"level": _level,
		"burners": _max_active_pots(),
		"dishes_served": _dishes_served,
		"hearts_gained": _hearts_gained_total,
		"hearts_lost": _hearts_lost_total,
		"pots_burnt": _pots_burnt_total,
		"wrong_ingredients": _wrong_ingredients,
	}


func _on_pause_pressed() -> void:
	if not _playing:
		return
	_playing = false
	_dragging_ing = ""
	_is_dragging = false
	_drag_sprite.visible = false
	_set_all_pots_paused(true)
	_sfx.pause_music()
	_sfx.set_burning_count(0)
	_overlays.show_pause(_collect_run_stats(), _cooked_counts, _cooked_order)


func _resume_from_pause() -> void:
	_overlays.hide_overlay()
	_set_all_pots_paused(_bonus_mode or _waiting_first_input)
	_playing = true
	_sfx.resume_music()


func _resume_from_bonus_summary() -> void:
	_overlays.hide_overlay()
	_waiting_first_input = true
	_reset_serve_countdown()
	_set_all_pots_paused(true)
	_playing = true
	_select_next_active_pot()
	_update_hud()
	_status_label.text = "KLIKNIJ PIERWSZY SKŁADNIK, ABY URUCHOMIĆ CZAS!"
	_sfx.resume_music()


func _show_start_overlay() -> void:
	_playing = false
	_set_all_pots_paused(true)
	_sfx.stop_music()
	_sfx.set_burning_count(0)
	_overlays.show_start(_cooked_counts, _cooked_order)


func _show_level_up_overlay() -> void:
	_playing = false
	_set_all_pots_paused(true)
	_sfx.stop_music()
	_sfx.set_burning_count(0)
	_sfx.play("levelup")

	var burners := _max_active_pots()
	var crew := Recipes.pick_random_crew_message(_last_crew_id)
	_last_crew_id = str(crew["id"])

	var unlock_summary := ""
	match _level:
		2: unlock_summary = "ODBLOKOWANO 3. PALNIK! • Dłuższe przepisy (4 składniki)"
		3: unlock_summary = "ODBLOKOWANO 4. PALNIK! • Jeszcze dłuższe przepisy (5 składników)"
		4: unlock_summary = "ODBLOKOWANO 5. PALNIK! • Mistrzowskie przepisy (6 składników)"
		5: unlock_summary = "PEŁNA MOC! ODBLOKOWANO 6. PALNIK! (6/6)"
		6: unlock_summary = "100 DAŃ NA STATKU ECHO3! • POZIOM MISTRZOWSKI 6!"
		_: unlock_summary = "POZIOM MISTRZOWSKI %d • PEŁNE 6/6 PALNIKÓW!" % _level

	_overlays.show_level_up(_level, burners, int(_current_serve_deadline()), _dishes_served, _score, crew, unlock_summary)


func _resume_after_level_up() -> void:
	_overlays.hide_overlay()
	_elapsed_play_time = 0.0
	_waiting_first_input = true
	_reset_serve_countdown()
	_spawn_timer = 0.35
	_playing = true

	_robs.reset_to_home()
	_sync_unlocked_burners()
	for pot in _pots:
		pot.clear_pot()
		pot.paused = true

	_next_recipe = Recipes.pick_recipe(_level, "", _recipe_mode)
	var initial_orders := mini(_max_active_pots(), 3)
	for i in initial_orders:
		_spawn_order_into_pot(i)
	_select_pot(0)
	_update_hud()
	_status_label.text = "KLIKNIJ PIERWSZY SKŁADNIK, ABY URUCHOMIĆ CZAS!"
	_sfx.set_burning_count(0)
	var base_bpm := 116.0 + float(mini(_level - 1, 5)) * 4.0
	_sfx.start_music(base_bpm)


func _show_game_over_overlay() -> void:
	_playing = false
	_set_all_pots_paused(true)
	_sfx.stop_music()
	_sfx.set_burning_count(0)
	var stats := _collect_run_stats()
	var saved_rec := _score_store.add_run(stats)
	var rank := _score_store.get_rank_of_record(int(saved_rec.get("id", -1)))
	_best_score = maxi(_best_score, _score_store.get_best_score())
	stats["best_score"] = _best_score
	_overlays.show_game_over(stats, _cooked_counts, _cooked_order, saved_rec, rank)


func _start_new_game() -> void:
	_overlays.hide_overlay()
	_elapsed_play_time = 0.0
	_score = 0
	_dishes_served = 0
	_wrong_ingredients = 0
	_hearts_lost_total = 0
	_hearts_gained_total = 0
	_pots_burnt_total = 0
	_cooked_counts.clear()
	_cooked_order.clear()
	_combo = 0
	_bonus_streak = 0
	_bonus_mode = false
	_bonus_dish_idx = 0
	_bonus_step_idx = 0
	_bonus_points_earned = 0
	_bonus_banner_timer = 0.0
	_bonus_input_lock = 0.0
	_bonus_banner.visible = false
	_header_title.text = _default_header_text()
	_header_title.add_theme_color_override("font_color", _default_header_color())
	_level = 1
	_lives = _max_lives
	_spawn_timer = 0.4
	_waiting_first_input = true
	_reset_serve_countdown()
	_playing = true

	_robs.reset_to_home()
	_sync_unlocked_burners()
	for pot in _pots:
		pot.clear_pot()
		pot.paused = true

	_next_recipe = Recipes.pick_recipe(_level, "", _recipe_mode)
	# Level 1 starts with 2 active burners (#1 and #2); timers start on FIRST ingredient click!
	_spawn_order_into_pot(0)
	_spawn_order_into_pot(1)
	_select_pot(0)
	_update_hud()
	_status_label.text = "KLIKNIJ PIERWSZY SKŁADNIK, ABY URUCHOMIĆ CZAS!"
	_sfx.set_burning_count(0)
	_sfx.start_music(116.0)
	_sfx.play("levelup")


func _set_all_pots_paused(is_paused: bool) -> void:
	for pot in _pots:
		pot.paused = is_paused


func _sync_unlocked_burners() -> void:
	var unlocked_count := _max_active_pots()
	for i in 6:
		# Burner 0,1 -> level 1; burner 2 -> level 2; burner 3 -> level 3; burner 4 -> level 4; burner 5 -> level 5
		var req_level := maxi(1, i)
		_pots[i].set_unlocked(i < unlocked_count, req_level)


func _max_active_pots() -> int:
	# Level 1 (0): 2, Level 2 (5): 3, Level 3 (20): 4, Level 4 (40): 5, Level 5+ (70+): 6!
	return clampi(_level + 1, 2, 6)


func _calc_level_for_dishes(dishes: int) -> int:
	var lvl := 1
	for i in range(1, LEVEL_THRESHOLDS.size()):
		if dishes >= LEVEL_THRESHOLDS[i]:
			lvl = i + 1
	if dishes >= LEVEL_THRESHOLDS[LEVEL_THRESHOLDS.size() - 1] + 35:
		lvl = LEVEL_THRESHOLDS.size() + int(floor(float(dishes - LEVEL_THRESHOLDS[LEVEL_THRESHOLDS.size() - 1]) / 35.0))
	return lvl


func _get_level_bounds(lvl: int) -> Vector2i:
	# Returns Vector2i(start_dishes, next_level_dishes)
	var idx := lvl - 1
	if idx < LEVEL_THRESHOLDS.size() - 1:
		return Vector2i(LEVEL_THRESHOLDS[idx], LEVEL_THRESHOLDS[idx + 1])
	var extra := idx - (LEVEL_THRESHOLDS.size() - 1)
	var base := LEVEL_THRESHOLDS[LEVEL_THRESHOLDS.size() - 1] + extra * 35
	return Vector2i(base, base + 35)


func _process(delta: float) -> void:
	_conveyor_scroll = fmod(_conveyor_scroll + delta * 36.0, 24.0)
	if _screen_shake > 0.0:
		_screen_shake = maxf(0.0, _screen_shake - delta * 2.5)
		position = Vector2(randf_range(-5.0, 5.0), randf_range(-4.0, 4.0)) * _screen_shake
	else:
		position = Vector2.ZERO

	queue_redraw()

	if not _playing:
		return

	if _bonus_banner_timer > 0.0:
		_bonus_banner_timer = maxf(0.0, _bonus_banner_timer - delta)
		if _bonus_banner_timer <= 0.0:
			_bonus_banner.visible = false

	if _bonus_input_lock > 0.0:
		_bonus_input_lock = maxf(0.0, _bonus_input_lock - delta)

	if _bonus_mode:
		_robs.is_panicking = false
		_sfx.set_burning_count(0)
		var fever_bpm := 134.0 + minf(36.0, _elapsed_play_time * 0.25) + float(_level - 1) * 4.5
		_sfx.set_music_bpm(fever_bpm)
		_serve_btn.modulate = Color(0.65, 0.7, 0.75)
		return

	if _waiting_first_input:
		_update_countdown_display()
		return

	_elapsed_play_time += delta

	# 10-second countdown to serve the next dish (missing it costs 1 heart!)
	_serve_countdown = maxf(0.0, _serve_countdown - delta)
	_update_countdown_display()
	var ceil_sec := int(ceil(_serve_countdown))
	if ceil_sec < _last_tick_sec:
		_last_tick_sec = ceil_sec
		if ceil_sec >= 1 and ceil_sec <= 3:
			_sfx.play("tick")
	if _serve_countdown <= 0.0:
		_on_serve_timeout()
		if not _playing:
			return

	# Check burning & ready pots -> Robs panics + fire crackle loop + periodic alarm beep
	var burning_count := 0
	var any_ready := false
	var active_count := 0
	for pot in _pots:
		if pot.is_active():
			active_count += 1
		if pot.state == PotStation.State.BURNING:
			burning_count += 1
		if pot.can_serve():
			any_ready = true

	var any_burning := burning_count > 0
	_robs.is_panicking = any_burning
	_sfx.set_burning_count(burning_count)

	# 8-bit soundtrack tempo slowly builds with play time + level (+ urgency kick during fire!)
	var target_bpm := 116.0 + minf(42.0, _elapsed_play_time * 0.28) + float(_level - 1) * 4.5
	if any_burning:
		target_bpm += 10.0
	_sfx.set_music_bpm(target_bpm)

	if any_burning:
		_alarm_cooldown -= delta
		if _alarm_cooldown <= 0.0:
			_alarm_cooldown = 1.6
			_sfx.play("alarm")
	else:
		_alarm_cooldown = 0.0

	# Pulse SERVE button when any dish is ready!
	if any_ready:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01)
		_serve_btn.modulate = Color(1.0, 1.0 + pulse * 0.15, 1.0)
	else:
		_serve_btn.modulate = Color(0.82, 0.86, 0.88)

	# Spawn new orders ONLY on unlocked idle burners
	if active_count < _max_active_pots():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = maxf(1.0, 2.5 - float(_level - 1) * 0.22)
			var free_indices: Array[int] = []
			for i in 6:
				if _pots[i].unlocked and _pots[i].state == PotStation.State.IDLE:
					free_indices.append(i)
			if not free_indices.is_empty():
				var idx := free_indices[randi() % free_indices.size()]
				_spawn_order_into_pot(idx)
				if not _pots[_selected_pot].is_active():
					_select_pot(idx)
				_update_hud()


func _spawn_order_into_pot(pot_idx: int) -> void:
	var dish := _next_recipe.duplicate(true)
	if dish.is_empty():
		dish = Recipes.pick_recipe(_level, "", _recipe_mode)
	_pots[pot_idx].assign_recipe(dish, _level)
	_next_recipe = Recipes.pick_recipe(_level, str(dish["name"]), _recipe_mode)
	_update_hud()


func _select_pot(pot_idx: int) -> void:
	_selected_pot = clampi(pot_idx, 0, 5)
	for i in 6:
		_pots[i].set_selected(i == _selected_pot)
	_update_hud()


func _on_pot_tapped(pot_idx: int) -> void:
	if not _playing or _bonus_mode:
		return
	var pot: PotStation = _pots[pot_idx]
	if not pot.unlocked:
		return
	_select_pot(pot_idx)
	_robs.dash_to_pot(pot.position, pot_idx)

	# Direct tap interactions make mobile play super fast!
	if pot.can_serve():
		_serve_pot(pot_idx)
	elif pot.state == PotStation.State.BURNT:
		_empty_pot(pot_idx)
	elif pot.state == PotStation.State.BURNING:
		if pot.stir_to_cool():
			_sfx.play("extinguish")
			_spawn_popup(pot.position + Vector2(0, -35), "ZAMIESZANE!", Color("#74c0fc"))
			_update_hud()


func _apply_ingredient_smart(ing_id: String) -> void:
	# 1. If currently selected pot wants this ingredient (or is burning & ing is water), use it!
	var sel_pot: PotStation = _pots[_selected_pot]
	if sel_pot.get_needed_ingredient() == ing_id or (sel_pot.state == PotStation.State.BURNING and ing_id == "water"):
		_apply_ingredient_to_pot(ing_id, _selected_pot)
		return

	# 2. Otherwise check if another active pot specifically needs this ingredient (prioritize hottest/burning!)
	var best_idx := -1
	var best_heat := -1.0
	for i in 6:
		var p: PotStation = _pots[i]
		if not p.unlocked:
			continue
		if p.get_needed_ingredient() == ing_id or (p.state == PotStation.State.BURNING and ing_id == "water"):
			if p.heat > best_heat:
				best_heat = p.heat
				best_idx = i
	if best_idx >= 0:
		_select_pot(best_idx)
		_apply_ingredient_to_pot(ing_id, best_idx)
		return

	# 3. Otherwise apply to selected pot (gives clear "ZŁY SKŁADNIK!" feedback if cooking)
	_apply_ingredient_to_pot(ing_id, _selected_pot)


func _apply_ingredient_to_pot(ing_id: String, pot_idx: int) -> void:
	var pot: PotStation = _pots[pot_idx]
	if not pot.unlocked:
		return
	if _waiting_first_input:
		_waiting_first_input = false
		_set_all_pots_paused(false)
		_update_countdown_display()
	_robs.dash_to_pot(pot.position, pot_idx)

	var res := pot.try_add_ingredient(ing_id)
	match str(res["result"]):
		"added":
			_sfx.play("plop")
			_spawn_flying_ingredient(ing_id, pot.position)
			var info := Recipes.get_ingredient(ing_id)
			_spawn_popup(pot.position + Vector2(0, -32), "+ " + str(info["short"]), Color("#a9e34b"))
		"extinguished":
			_sfx.play("extinguish")
			_spawn_flying_ingredient(ing_id, pot.position)
			_spawn_popup(pot.position + Vector2(0, -32), "UGASZONE!", Color("#4dabf7"))
		"wrong":
			_wrong_ingredients += 1
			_combo = 0
			_bonus_streak = 0
			var misses_in_cycle := _wrong_ingredients % WRONG_INGREDIENTS_PER_HEART
			if misses_in_cycle == 0:
				_lose_heart(
					pot.position + Vector2(0, -34),
					"10 BŁĘDÓW! -1",
					"10 NIETRAFIONYCH SKŁADNIKÓW! STRACONO SERCE!",
					0.9
				)
				return
			else:
				_sfx.play("wrong")
				_screen_shake = 0.45
				_spawn_popup(pot.position + Vector2(0, -32), "ZŁY! (%d/10)" % misses_in_cycle, Color("#ff6b6b"))
				_status_label.text = "ZŁY SKŁADNIK! ZOSTAŁO %d DO UTRATY SERCA" % (WRONG_INGREDIENTS_PER_HEART - misses_in_cycle)
		_:
			if pot.can_serve():
				_spawn_popup(pot.position + Vector2(0, -32), "KLIKNIJ PODAWAJ!", Color("#ffd43b"))
			elif pot.state == PotStation.State.BURNT:
				_spawn_popup(pot.position + Vector2(0, -32), "OPRÓŻNIJ GARNEK!", Color("#ff8787"))

	_update_hud()


func _on_serve_pressed() -> void:
	if not _playing or _bonus_mode:
		return
	# Prefer selected pot if ready, else serve the hottest ready pot!
	if _pots[_selected_pot].can_serve():
		_serve_pot(_selected_pot)
		return
	var best_idx := -1
	var best_heat := -1.0
	for i in 6:
		if _pots[i].can_serve() and _pots[i].heat > best_heat:
			best_heat = _pots[i].heat
			best_idx = i
	if best_idx >= 0:
		_select_pot(best_idx)
		_serve_pot(best_idx)
	else:
		_sfx.play("wrong")
		_status_label.text = "ŻADNE DANIE NIE JEST JESZCZE GOTOWE!"


func _serve_pot(pot_idx: int) -> void:
	var pot: PotStation = _pots[pot_idx]
	if not pot.can_serve():
		return
	if _waiting_first_input:
		_waiting_first_input = false
		_set_all_pots_paused(false)
	var dish_id := str(pot.recipe.get("id", ""))
	var dish_name := str(pot.recipe.get("name", "DANIE"))
	var base_pts := int(pot.recipe.get("points", 120))
	_combo += 1
	_bonus_streak += 1
	var bonus := (_combo - 1) * 25
	var total := base_pts + bonus
	_score += total
	_dishes_served += 1
	if dish_id != "":
		if not _cooked_counts.has(dish_id):
			_cooked_order.append(dish_id)
			_cooked_counts[dish_id] = 1
		else:
			_cooked_counts[dish_id] = int(_cooked_counts[dish_id]) + 1
	_reset_serve_countdown()

	_robs.dash_to_pot(pot.position, pot_idx)
	_robs.celebrate()
	_sfx.play("serve")
	_spawn_popup(pot.position + Vector2(0, -40), "+%d PKT!" % total, Color("#69db7c"))
	_status_label.text = "WYDANO: %s (+%d PKT)!" % [dish_name, total]

	pot.clear_pot()

	# Bonus +1 heart on every 10-combo streak when missing a heart!
	if _combo > 0 and _combo % 10 == 0 and _lives < _max_lives:
		_gain_heart(pot.position + Vector2(0, -64), "COMBO x%d! +1 SERCE!" % _combo)

	# Level progression at 5, 20, 40, 70, 100 served dishes -> pause, message, music reset, unlock next burner!
	var new_level := _calc_level_for_dishes(_dishes_served)
	if new_level > _level:
		_level = new_level
		# Bonus +1 heart on Level Up if missing a heart!
		if _lives < _max_lives:
			_gain_heart(Vector2(458, 276), "AWANS! +1 SERCE!")
		_update_hud()
		_show_level_up_overlay()
		return

	# Trigger DANIE POPISOWE ROBSA whenever combo streak exceeds 5 (6+ in a row)!
	if _bonus_streak > 5:
		_start_bonus_mode()
		return

	_select_next_active_pot()
	_update_hud()


func _start_bonus_mode() -> void:
	_bonus_mode = true
	_bonus_dish_idx = 0
	_bonus_step_idx = 0
	_bonus_points_earned = 0
	_bonus_input_lock = 0.55
	_set_all_pots_paused(true)
	_sfx.set_burning_count(0)
	_sfx.play("bonus_start")

	_header_title.text = "★ DANIE POPISOWE ROBSA ★"
	_header_title.add_theme_color_override("font_color", Color("#ffd43b"))

	_show_bonus_banner(
		"PERFEKCYJNY OBIAD!",
		"WYKONAJ DANIE POPISOWE ROBSA!",
		"4 dania pod rząd (Q→A→Z, Z→A→Q, P→L→<, <→L→P)\n1 pomyłka kończy bonus — bez utraty serc!",
		2.0
	)
	_robs.reset_to_home()
	_robs.celebrate()
	_update_hud()


func _show_bonus_banner(title_txt: String, sub_txt: String, hint_txt: String, duration: float) -> void:
	_bonus_banner_title.text = title_txt
	_bonus_banner_sub.text = sub_txt
	_bonus_banner_hint.text = hint_txt
	_bonus_banner.visible = true
	_bonus_banner_timer = duration


func _handle_bonus_ingredient(ing_id: String) -> void:
	if not _bonus_mode or _bonus_input_lock > 0.0:
		return
	# Hide intro banner immediately on first deliberate input so fast players aren't blocked
	if _bonus_banner.visible:
		_bonus_banner.visible = false
		_bonus_banner_timer = 0.0

	var dish: Dictionary = Recipes.BONUS_DISHES[_bonus_dish_idx]
	var steps: Array = dish["steps"]
	var expected: String = str(steps[_bonus_step_idx])
	var target_pot_idx := _bonus_dish_idx % 4
	var target_pos: Vector2 = POT_POSITIONS[target_pot_idx]

	_robs.dash_to_pot(target_pos, target_pot_idx)

	if ing_id == expected:
		_sfx.play("plop")
		_spawn_flying_ingredient(ing_id, target_pos)
		var info := Recipes.get_ingredient(ing_id)
		_spawn_popup(target_pos + Vector2(0, -32), "★ " + str(info["short"]), Color("#ffd43b"))
		_bonus_step_idx += 1

		if _bonus_step_idx >= steps.size():
			# Completed one of the 4 signature dishes!
			var pts := int(dish["points"])
			_score += pts
			_bonus_points_earned += pts
			var dish_id := str(dish["id"])
			if not _cooked_counts.has(dish_id):
				_cooked_order.append(dish_id)
				_cooked_counts[dish_id] = 1
			else:
				_cooked_counts[dish_id] = int(_cooked_counts[dish_id]) + 1

			_robs.celebrate()
			_sfx.play("serve")
			_spawn_popup(Vector2(270, 340), "★ %s +%d PKT! ★" % [str(dish["name"]), pts], Color("#69db7c"))

			_bonus_dish_idx += 1
			_bonus_step_idx = 0

			if _bonus_dish_idx >= Recipes.BONUS_DISHES.size():
				# ALL 4 BONUS DISHES COMPLETED PERFECTLY!
				var grand_bonus := 400
				_score += grand_bonus
				_bonus_points_earned += grand_bonus
				_end_bonus_mode(true)
				return
		_update_hud()
	else:
		# Any single wrong ingredient ends bonus immediately — NO heart lost, keep earned bonus points!
		_end_bonus_mode(false)


func _end_bonus_mode(completed_all: bool) -> void:
	var dishes_done := _bonus_dish_idx
	_bonus_mode = false
	_bonus_streak = 0
	_playing = false
	_bonus_banner.visible = false
	_bonus_banner_timer = 0.0
	_header_title.text = _default_header_text()
	_header_title.add_theme_color_override("font_color", _default_header_color())
	_set_all_pots_paused(true)
	_sfx.pause_music()
	_sfx.set_burning_count(0)

	if completed_all:
		_sfx.play("bonus_win")
		_robs.celebrate()
	else:
		_sfx.play("bonus_fail")
		_screen_shake = 0.35

	_update_hud()
	_overlays.show_bonus_summary(completed_all, dishes_done, _bonus_points_earned, _score)


func _on_trash_pressed() -> void:
	if not _playing or _bonus_mode:
		return
	# Prioritize any BURNT pot, else clear selected pot
	for i in 6:
		if _pots[i].state == PotStation.State.BURNT:
			_empty_pot(i)
			return
	if _pots[_selected_pot].is_active():
		_empty_pot(_selected_pot)


func _empty_pot(pot_idx: int) -> void:
	var pot: PotStation = _pots[pot_idx]
	_robs.dash_to_pot(pot.position, pot_idx)
	_sfx.play("trash")
	_spawn_popup(pot.position + Vector2(0, -32), "OPRÓŻNIONO!", Color("#adb5bd"))
	pot.clear_pot()
	_select_next_active_pot()
	_update_hud()


func _select_next_active_pot() -> void:
	for i in 6:
		if _pots[i].is_active():
			_select_pot(i)
			return


func _on_pot_ready(pot_idx: int) -> void:
	_sfx.play("ready")
	_spawn_popup(_pots[pot_idx].position + Vector2(0, -36), "GOTOWE!", Color("#51cf66"))
	_update_hud()


func _on_pot_burning(pot_idx: int) -> void:
	_sfx.play("alarm")
	_screen_shake = 0.5
	_spawn_popup(_pots[pot_idx].position + Vector2(0, -36), "PALI SIĘ!", Color("#ff6b6b"))
	_update_hud()


func _on_pot_burnt(pot_idx: int) -> void:
	_pots_burnt_total += 1
	_lose_heart(
		_pots[pot_idx].position + Vector2(0, -38),
		"SPALONE! -1",
		"SPALONY GARNEK #%d! OPRÓŻNIJ GO!" % (pot_idx + 1),
		0.9
	)


func _lose_heart(popup_pos: Vector2, popup_text: String, status_text: String, shake: float) -> void:
	_sfx.play("burn")
	_robs.react_fail()
	_combo = 0
	_bonus_streak = 0
	_lives = maxi(0, _lives - 1)
	_hearts_lost_total += 1
	_screen_shake = shake
	_spawn_popup(popup_pos, popup_text, Color("#ff4d4f"))
	_status_label.text = status_text
	_update_hud()
	if _lives <= 0:
		_show_game_over_overlay()


func _gain_heart(popup_pos: Vector2, popup_text: String) -> void:
	if _lives >= _max_lives:
		return
	_lives = mini(_max_lives, _lives + 1)
	_hearts_gained_total += 1
	_spawn_popup(popup_pos, popup_text, Color("#69db7c"))
	_update_hud()


func _current_serve_deadline() -> float:
	# Level 1 -> 10s, Level 2 -> 9s, Level 3 -> 8s, Level 4 -> 7s, Level 5 -> 6s, Level 6+ -> 5s
	return maxf(5.0, SERVE_DEADLINE - float(_level - 1))


func _reset_serve_countdown() -> void:
	var limit := _current_serve_deadline()
	_serve_countdown = limit
	_last_tick_sec = int(limit)
	_update_countdown_display()


func _update_countdown_display() -> void:
	if _countdown_label == null or _countdown_bar_fill == null:
		return
	var limit := _current_serve_deadline()
	if _waiting_first_input:
		_countdown_label.text = "START: %04.1fs" % _serve_countdown
		_countdown_bar_fill.size.x = 154.0
		_countdown_label.add_theme_color_override("font_color", Color("#63e6be"))
		_countdown_bar_fill.color = Color("#63e6be")
		return
	_countdown_label.text = "CZAS: %04.1fs" % _serve_countdown
	var frac := clampf(_serve_countdown / limit, 0.0, 1.0)
	_countdown_bar_fill.size.x = 154.0 * frac
	var col := Color("#63e6be")
	if _serve_countdown <= minf(3.0, limit * 0.45):
		var blink := fmod(Time.get_ticks_msec() * 0.008, 1.0) > 0.35
		col = Color("#ff4d4f") if blink else Color("#ffd43b")
	elif _serve_countdown <= limit * 0.6:
		col = Color("#ffd43b")
	_countdown_label.add_theme_color_override("font_color", col)
	_countdown_bar_fill.color = col


func _on_serve_timeout() -> void:
	var limit_sec := int(_current_serve_deadline())
	_reset_serve_countdown()
	_lose_heart(
		Vector2(270, 278),
		"CZAS MINĄŁ! -1",
		"ZAŁOGA GŁODNA! NIE WYDANO DANIA W %ds (-1 SERCE)" % limit_sec,
		0.85
	)


func _on_toggle_mute() -> void:
	_sfx.set_all_muted(not _sfx.muted)
	_mute_btn.text = "OFF" if _sfx.muted else "SFX"


func _on_toggle_music() -> void:
	_sfx.music_muted = not _sfx.music_muted
	_mus_btn.text = "M-0" if _sfx.music_muted else "MUS"


func _find_pot_at_point(point: Vector2) -> int:
	var best := -1
	var best_dist := 78.0
	for i in 6:
		if not _pots[i].unlocked:
			continue
		var d := point.distance_to(POT_POSITIONS[i])
		if d < best_dist:
			best_dist = d
			best = i
	return best


func _spawn_flying_ingredient(ing_id: String, target_pos: Vector2) -> void:
	var btn: Button = _ing_buttons.get(ing_id)
	var start_pos := Vector2(52, 544) if btn == null else btn.position + btn.size * 0.5
	var sp := Sprite2D.new()
	sp.texture = _ing_textures[ing_id]
	sp.position = start_pos
	sp.scale = Vector2(1.15, 1.15)
	_fx_layer.add_child(sp)

	var mid := (start_pos + target_pos) * 0.5 + Vector2(0, -55)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var a := start_pos.lerp(mid, t)
		var b := mid.lerp(target_pos, t)
		sp.position = a.lerp(b, t)
		sp.rotation = t * TAU
		sp.scale = Vector2.ONE * lerpf(1.15, 0.55, t)
	, 0.0, 1.0, 0.24)
	tw.tween_callback(sp.queue_free)


func _spawn_popup(pos: Vector2, text: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos - Vector2(85, 14)
	lbl.size = Vector2(170, 28)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#0d131a"))
	lbl.add_theme_constant_override("outline_size", 4)
	_fx_layer.add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 42.0, 0.75).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.75).set_delay(0.2)
	tw.chain().tween_callback(lbl.queue_free)


func _update_hud() -> void:
	_score_label.text = "WYNIK: %05d" % _score
	var bounds := _get_level_bounds(_level)
	_level_label.text = "POZ.%d (%d/6) %d/%d" % [_level, _max_active_pots(), _dishes_served, bounds.y]
	var span := maxi(1, bounds.y - bounds.x)
	var lvl_prog := clampf(float(_dishes_served - bounds.x) / float(span), 0.0, 1.0)
	_level_bar_fill.size.x = 132.0 * lvl_prog

	# Pixel-art hearts (TextureRect — never broken by Windows color emoji font!)
	for c in _hearts_box.get_children():
		c.queue_free()
	for i in _max_lives:
		var h := TextureRect.new()
		h.texture = _tex_heart_full if i < _lives else _tex_heart_empty
		h.custom_minimum_size = Vector2(26, 24)
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		h.modulate = Color.WHITE if i < _lives else Color(1, 1, 1, 0.55)
		_hearts_box.add_child(h)

	# Update left cabinet (wrong ingredients countdown) & right cabinet (hearts +/- totals)
	var cur_misses := _wrong_ingredients % WRONG_INGREDIENTS_PER_HEART
	var left_to_penalty := WRONG_INGREDIENTS_PER_HEART - cur_misses
	if _left_cab_top != null and _left_cab_val != null:
		_left_cab_top.text = "BŁĘDY: %d/%d" % [cur_misses, WRONG_INGREDIENTS_PER_HEART]
		_left_cab_val.text = "ZOSTAŁO: %d" % left_to_penalty
		var miss_col := Color("#f8f9fa")
		if left_to_penalty <= 2:
			miss_col = Color("#ff6b6b")
		elif left_to_penalty <= 4:
			miss_col = Color("#ffd43b")
		_left_cab_val.add_theme_color_override("font_color", miss_col)

	if _right_cab_plus != null and _right_cab_minus != null:
		_right_cab_plus.text = "+%d" % _hearts_gained_total
		_right_cab_minus.text = "-%d" % _hearts_lost_total

	# Next dish & combo (or active DANIE POPISOWE ROBSA HUD!)
	if _bonus_mode and _bonus_dish_idx < Recipes.BONUS_DISHES.size():
		var bdish: Dictionary = Recipes.BONUS_DISHES[_bonus_dish_idx]
		_next_label.text = "★ POPISOWE %d/4 • KOLEJNOŚĆ: %s" % [_bonus_dish_idx + 1, str(bdish.get("keys_hint", ""))]
		_combo_label.text = "BONUS +%d" % _bonus_points_earned

		# Display BONUS progress in the LCD screen between cabinets
		if _countdown_label != null and _countdown_bar_fill != null:
			_countdown_label.text = "BONUS: %d/4" % (_bonus_dish_idx + 1)
			_countdown_label.add_theme_color_override("font_color", Color("#ffd43b"))
			_countdown_bar_fill.size.x = 154.0 * (float(_bonus_dish_idx) / float(Recipes.BONUS_DISHES.size()))
			_countdown_bar_fill.color = Color("#ffd43b")

		# Recipe card displays the active bonus dish & its 3 sequential steps
		for c in _recipe_steps_box.get_children():
			c.queue_free()
		_recipe_name_label.text = "★ %d/4 %s" % [_bonus_dish_idx + 1, str(bdish["name"])]
		var bsteps: Array = bdish["steps"]
		_recipe_steps_box.add_theme_constant_override("separation", 8)
		for i in bsteps.size():
			var ing_id := str(bsteps[i])
			var slot := PanelContainer.new()
			slot.custom_minimum_size = Vector2(48, 48)
			var is_done := i < _bonus_step_idx
			var is_next := i == _bonus_step_idx
			var bg := Color("#c6f6d5") if is_done else (Color("#fff3bf") if is_next else Color("#efe5c8"))
			var border := Color("#2f9e44") if is_done else (Color("#f06449") if is_next else Color("#b8a88a"))
			slot.add_theme_stylebox_override("panel", _make_box(bg, border, 3 if is_next else 2, 6))

			var tex := TextureRect.new()
			tex.texture = _ing_textures[ing_id]
			tex.custom_minimum_size = Vector2(36, 36)
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.modulate = Color(1, 1, 1, 0.45) if is_done else Color.WHITE
			slot.add_child(tex)
			_recipe_steps_box.add_child(slot)

			if i < bsteps.size() - 1:
				var arr := Label.new()
				arr.text = "→"
				arr.add_theme_font_size_override("font_size", 16)
				arr.add_theme_color_override("font_color", Color("#9a3412"))
				arr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				_recipe_steps_box.add_child(arr)

		var next_ing := str(bsteps[_bonus_step_idx])
		_status_label.text = "★ DANIE POPISOWE %d/4 — WCIŚNIJ: %s (%s) ★" % [
			_bonus_dish_idx + 1,
			str(Recipes.get_ingredient(next_ing)["name"]),
			str(bdish.get("keys_hint", ""))
		]
		return

	if not _next_recipe.is_empty():
		_next_label.text = "NASTĘPNE: %s" % str(_next_recipe["name"])
	_combo_label.text = ("COMBO x%d!" % _combo) if _combo >= 2 else ""

	# Active selected pot recipe card (auto-sizes slots so 5-6 step recipes fit cleanly!)
	var pot: PotStation = _pots[_selected_pot]
	for c in _recipe_steps_box.get_children():
		c.queue_free()

	if pot.is_active() and not pot.recipe.is_empty():
		_recipe_name_label.text = "#%d %s" % [_selected_pot + 1, str(pot.recipe["name"])]
		var steps: Array = pot.recipe.get("steps", [])
		var count := steps.size()
		var slot_px := 44 if count <= 4 else (37 if count == 5 else 32)
		var icon_px := slot_px - 8
		_recipe_steps_box.add_theme_constant_override("separation", 4 if count <= 4 else 2)
		for i in count:
			var ing_id := str(steps[i])
			var slot := PanelContainer.new()
			slot.custom_minimum_size = Vector2(slot_px, slot_px)
			var is_done := i < pot.step_index
			var is_next := i == pot.step_index and (pot.state == PotStation.State.COOKING or (pot.state == PotStation.State.BURNING and pot.pre_burn_state == PotStation.State.COOKING))
			var bg := Color("#c6f6d5") if is_done else (Color("#fff3bf") if is_next else Color("#efe5c8"))
			var border := Color("#2f9e44") if is_done else (Color("#f08c00") if is_next else Color("#b8a88a"))
			slot.add_theme_stylebox_override("panel", _make_box(bg, border, 2, 5))

			var tex := TextureRect.new()
			tex.texture = _ing_textures[ing_id]
			tex.custom_minimum_size = Vector2(icon_px, icon_px)
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.modulate = Color(1, 1, 1, 0.45) if is_done else Color.WHITE
			slot.add_child(tex)
			_recipe_steps_box.add_child(slot)

			if i < count - 1:
				var arr := Label.new()
				arr.text = "→"
				arr.add_theme_font_size_override("font_size", 14 if count <= 4 else 11)
				arr.add_theme_color_override("font_color", Color("#6c584c"))
				arr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				_recipe_steps_box.add_child(arr)

		match pot.state:
			PotStation.State.READY:
				_status_label.text = "PALNIK #%d GOTOWY! KLIKNIJ PODAWAJ!" % (_selected_pot + 1)
			PotStation.State.BURNING:
				_status_label.text = "ALARM! PALNIK #%d SIĘ PALI — WODA LUB KLIK!" % (_selected_pot + 1)
			PotStation.State.BURNT:
				_status_label.text = "SPALONE! KLIKNIJ GARNEK LUB WYRZUĆ!"
			_:
				var need := pot.get_needed_ingredient()
				if need != "":
					_status_label.text = "PALNIK #%d POTRZEBUJE: %s" % [_selected_pot + 1, str(Recipes.get_ingredient(need)["name"])]
	else:
		_recipe_name_label.text = "WOLNY PALNIK #%d" % (_selected_pot + 1)


func _draw() -> void:
	# 1. Warm retro kitchen tile floor (faithful to the mockup!)
	var floor_rect := Rect2(0, 204, VIEW_W, 656)
	draw_rect(floor_rect, Color("#ece0c6"))
	var tile := 36.0
	var grid_col := Color("#dccba8")
	var x := 0.0
	while x <= VIEW_W:
		draw_line(Vector2(x, 204), Vector2(x, 860), grid_col, 1.5)
		x += tile
	var y := 204.0
	while y <= 860.0:
		draw_line(Vector2(0, y), Vector2(VIEW_W, y), grid_col, 1.5)
		y += tile

	# 2. Wooden cabinets along back wall of ECHO3 galley
	draw_rect(Rect2(0, 204, VIEW_W, 74), Color("#d7c5a1"))
	draw_line(Vector2(0, 278), Vector2(VIEW_W, 278), Color("#9e8b6a"), 3.0)
	_draw_cabinet(Rect2(16, 212, 132, 62))
	_draw_cabinet(Rect2(392, 212, 132, 62))
	# Ship porthole / ECHO3 badge between cabinets
	draw_rect(Rect2(182, 218, 176, 48), Color("#2c3c4f"))
	draw_rect(Rect2(182, 218, 176, 48), Color("#151e29"), false, 3.0)
	draw_rect(Rect2(190, 226, 160, 32), Color("#3c5673"))

	# 3. Left & Right animated conveyor belts
	_draw_conveyor(Rect2(0, 286, 102, 488))
	_draw_conveyor(Rect2(438, 286, 102, 488))

	# 4. Central steel 6-burner stove island
	var island := Rect2(114, 314, 312, 466)
	draw_rect(Rect2(island.position + Vector2(0, 8), island.size), Color(0, 0, 0, 0.2))
	draw_rect(island, Color("#e8dcc0") if _bonus_mode else Color("#cfd8e3"))
	var border_col := Color("#ffd43b") if (_bonus_mode and fmod(Time.get_ticks_msec() * 0.008, 1.0) > 0.4) else (Color("#f06449") if _bonus_mode else Color("#334155"))
	draw_rect(island, border_col, false, 6.0 if _bonus_mode else 4.0)
	# Front steel control skirt at bottom of stove
	draw_rect(Rect2(114, 744, 312, 36), Color("#8c9eb3"))
	draw_rect(Rect2(114, 744, 312, 36), Color("#334155"), false, 3.0)
	# 6 Burner control knobs
	for k in 6:
		var kx := 148.0 + float(k) * 48.0
		var col := Color("#e03131") if (_pots.size() == 6 and _pots[k].state == PotStation.State.BURNING) else Color("#475569")
		draw_circle(Vector2(kx, 762), 9.0, Color("#1e293b"))
		draw_circle(Vector2(kx, 762), 6.5, col)

	# Exhaust grates top & bottom of center aisle
	_draw_grate(Rect2(242, 344, 56, 72))
	_draw_grate(Rect2(242, 650, 56, 72))

	# Directional arrows from conveyors toward stove
	for i in 3:
		var cy := CONVEYOR_Y[i]
		var l_col: Color = Recipes.get_ingredient(Recipes.LEFT_ORDER[i])["color"]
		var r_col: Color = Recipes.get_ingredient(Recipes.RIGHT_ORDER[i])["color"]
		draw_colored_polygon(PackedVector2Array([Vector2(100, cy - 8), Vector2(112, cy), Vector2(100, cy + 8)]), l_col)
		draw_colored_polygon(PackedVector2Array([Vector2(440, cy - 8), Vector2(428, cy), Vector2(440, cy + 8)]), r_col)


func _draw_cabinet(rect: Rect2) -> void:
	draw_rect(rect, Color("#b68652"))
	draw_rect(rect, Color("#5c3d22"), false, 3.0)
	var mid_x := rect.position.x + rect.size.x * 0.5
	draw_line(Vector2(mid_x, rect.position.y + 4), Vector2(mid_x, rect.end.y - 4), Color("#5c3d22"), 2.0)
	draw_rect(Rect2(mid_x - 12, rect.position.y + 24, 5, 14), Color("#e9d8a6"))
	draw_rect(Rect2(mid_x + 7, rect.position.y + 24, 5, 14), Color("#e9d8a6"))


func _draw_conveyor(rect: Rect2) -> void:
	draw_rect(rect, Color("#3a4654"))
	draw_rect(rect, Color("#1a222c"), false, 3.0)
	var sy := rect.position.y + _conveyor_scroll
	while sy < rect.end.y - 6.0:
		draw_line(Vector2(rect.position.x + 6, sy), Vector2(rect.end.x - 6, sy), Color("#556578"), 3.0)
		sy += 24.0


func _draw_grate(rect: Rect2) -> void:
	draw_rect(rect, Color("#475569"))
	draw_rect(rect, Color("#1e293b"), false, 2.0)
	var gy := rect.position.y + 8.0
	while gy < rect.end.y - 4.0:
		draw_line(Vector2(rect.position.x + 6, gy), Vector2(rect.end.x - 6, gy), Color("#1e293b"), 3.0)
		gy += 10.0


func _make_pixel_heart(filled: bool) -> ImageTexture:
	# 13x12 crisp 8-bit pixel-art heart (O=outline, F=fill, S=shine, D=shade)
	var rows: Array[String] = [
		"..OOO...OOO..",
		".OFFFO.OFFFO.",
		"OFSFFFOFFFFDO",
		"OFSFFFFFFFFDO",
		"OFFFFFFFFFFDO",
		"OFFFFFFFFFFDO",
		".OFFFFFFFFDO.",
		"..OFFFFFFDO..",
		"...OFFFFDO...",
		"....OFFDO....",
		".....ODO.....",
		"......O......",
	]
	var img := Image.create(13, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col_outline := Color("#161c24")
	var col_fill := Color("#e63946") if filled else Color("#3b4754")
	var col_shade := Color("#b51d29") if filled else Color("#28323d")
	var col_shine := Color("#ff9aa2") if filled else Color("#4f5d6b")
	for y in rows.size():
		var r := rows[y]
		for x in r.length():
			match r[x]:
				"O": img.set_pixel(x, y, col_outline)
				"F": img.set_pixel(x, y, col_fill)
				"D": img.set_pixel(x, y, col_shade)
				"S": img.set_pixel(x, y, col_shine)
	return ImageTexture.create_from_image(img)


func _make_box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb

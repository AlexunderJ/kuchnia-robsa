class_name PotStation
extends Node2D

signal pot_tapped(pot_index: int)
signal pot_became_ready(pot_index: int)
signal pot_started_burning(pot_index: int)
signal pot_burnt(pot_index: int)

enum State {
	IDLE,
	COOKING,
	SIMMERING,
	READY,
	BURNING,
	BURNT,
}

var pot_index: int = 0
var state: State = State.IDLE
var recipe: Dictionary = {}
var step_index: int = 0
var selected: bool = false
var unlocked: bool = true
var unlock_level: int = 1
var paused: bool = false

var simmer_progress: float = 0.0
var simmer_duration: float = 2.2
var heat: float = 0.0 # 0.0 -> 1.0 (0.68 = burning, 1.0 = burnt)
var heat_rate: float = 0.045
var pre_burn_state: State = State.COOKING

var _tex_empty: Texture2D
var _tex_water: Texture2D
var _tex_cooking: Texture2D
var _tex_ready: Texture2D
var _tex_burning: Texture2D
var _tex_burnt: Texture2D
var _ing_textures: Dictionary = {}

var _pot_sprite: Sprite2D
var _selection_ring: ColorRect
var _lock_label: Label
var _bubble: PanelContainer
var _bubble_icon: TextureRect
var _bubble_label: Label
var _progress_bg: ColorRect
var _progress_fill: ColorRect
var _hit_button: Button

var _anim_time: float = 0.0
var _shake_timer: float = 0.0
var _pulse_tween: Tween


func _ready() -> void:
	_tex_empty = load("res://assets/sprites/pot_empty.png")
	_tex_water = load("res://assets/sprites/pot_water.png")
	_tex_cooking = load("res://assets/sprites/pot_cooking.png")
	_tex_ready = load("res://assets/sprites/pot_ready.png")
	_tex_burning = load("res://assets/sprites/pot_burning.png")
	_tex_burnt = load("res://assets/sprites/pot_burnt.png")
	for ing_id in Recipes.INGREDIENTS.keys():
		_ing_textures[ing_id] = load(Recipes.INGREDIENTS[ing_id]["icon"])

	_build_visuals()
	_refresh_visuals()


func set_ingredient_textures(tex_map: Dictionary) -> void:
	_ing_textures = tex_map.duplicate()
	if is_node_ready():
		_refresh_visuals()


func _build_visuals() -> void:
	# Subtle selection highlight under burner
	_selection_ring = ColorRect.new()
	_selection_ring.position = Vector2(-56, -42)
	_selection_ring.size = Vector2(112, 92)
	_selection_ring.color = Color(1.0, 0.85, 0.25, 0.28)
	_selection_ring.visible = false
	add_child(_selection_ring)

	# Pot sprite (84x88 pixel art scaled crisply x1.25)
	_pot_sprite = Sprite2D.new()
	_pot_sprite.texture = _tex_empty
	_pot_sprite.scale = Vector2(1.22, 1.22)
	_pot_sprite.position = Vector2(0, 4)
	add_child(_pot_sprite)

	# Progress / burn bar beneath the burner
	_progress_bg = ColorRect.new()
	_progress_bg.position = Vector2(-42, 52)
	_progress_bg.size = Vector2(84, 8)
	_progress_bg.color = Color("#1b2430")
	_progress_bg.visible = false
	add_child(_progress_bg)

	_progress_fill = ColorRect.new()
	_progress_fill.position = Vector2(1, 1)
	_progress_fill.size = Vector2(0, 6)
	_progress_fill.color = Color("#48c774")
	_progress_bg.add_child(_progress_fill)

	# Floating status bubble above pot
	_bubble = PanelContainer.new()
	_bubble.position = Vector2(-58, -74)
	_bubble.custom_minimum_size = Vector2(116, 28)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bubble)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 4)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(hbox)

	_bubble_icon = TextureRect.new()
	_bubble_icon.custom_minimum_size = Vector2(20, 20)
	_bubble_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bubble_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bubble_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_bubble_icon)

	_bubble_label = Label.new()
	_bubble_label.add_theme_font_size_override("font_size", 11)
	_bubble_label.add_theme_color_override("font_color", Color("#1b2430"))
	_bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bubble_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bubble_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_bubble_label)

	# Large forgiving touch/click button covering the pot + bubble
	_hit_button = Button.new()
	_hit_button.position = Vector2(-58, -68)
	_hit_button.size = Vector2(116, 128)
	_hit_button.flat = true
	_hit_button.focus_mode = Control.FOCUS_NONE
	_hit_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_style := StyleBoxEmpty.new()
	_hit_button.add_theme_stylebox_override("normal", empty_style)
	_hit_button.add_theme_stylebox_override("hover", empty_style)
	_hit_button.add_theme_stylebox_override("pressed", empty_style)
	_hit_button.pressed.connect(func() -> void: pot_tapped.emit(pot_index))
	add_child(_hit_button)

	# Badge shown when burner is still locked for a higher level
	_lock_label = Label.new()
	_lock_label.position = Vector2(-46, -6)
	_lock_label.size = Vector2(92, 24)
	_lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lock_label.add_theme_font_size_override("font_size", 12)
	_lock_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	_lock_label.add_theme_color_override("font_outline_color", Color("#0f172a"))
	_lock_label.add_theme_constant_override("outline_size", 4)
	_lock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock_label.visible = false
	add_child(_lock_label)


func set_unlocked(is_unlocked: bool, req_level: int = 1) -> void:
	unlocked = is_unlocked
	unlock_level = req_level
	if not unlocked:
		clear_pot()
		selected = false
		_selection_ring.visible = false
		_pot_sprite.modulate = Color(0.42, 0.48, 0.56, 0.52)
		_hit_button.disabled = true
		_lock_label.text = "POZIOM %d" % unlock_level
		_lock_label.visible = true
	else:
		_pot_sprite.modulate = Color.WHITE
		_hit_button.disabled = false
		_lock_label.visible = false
	queue_redraw()


func assign_recipe(new_recipe: Dictionary, level: int) -> void:
	recipe = new_recipe.duplicate(true)
	step_index = 0
	simmer_progress = 0.0
	simmer_duration = maxf(1.3, 2.3 - float(level - 1) * 0.14)
	heat = 0.0
	heat_rate = minf(0.095, 0.036 + float(level - 1) * 0.008)
	state = State.COOKING
	pre_burn_state = State.COOKING
	_bounce_pot()
	_refresh_visuals()


func clear_pot() -> void:
	recipe = {}
	step_index = 0
	simmer_progress = 0.0
	heat = 0.0
	state = State.IDLE
	pre_burn_state = State.IDLE
	_refresh_visuals()


func set_selected(is_sel: bool) -> void:
	selected = is_sel
	_selection_ring.visible = selected
	queue_redraw()


func get_needed_ingredient() -> String:
	if state == State.COOKING or (state == State.BURNING and pre_burn_state == State.COOKING):
		var steps: Array = recipe.get("steps", [])
		if step_index < steps.size():
			return str(steps[step_index])
	return ""


func is_active() -> bool:
	return state != State.IDLE


func try_add_ingredient(ing_id: String) -> Dictionary:
	# Returns {"result": "added"|"extinguished"|"wrong"|"ignored"}
	if state == State.IDLE or state == State.BURNT or state == State.SIMMERING or state == State.READY:
		return {"result": "ignored"}

	# Water can ALWAYS calm a burning pot even if not the next ingredient!
	if state == State.BURNING and ing_id == "water" and get_needed_ingredient() != "water":
		heat = 0.25
		state = pre_burn_state
		_bounce_pot()
		_refresh_visuals()
		return {"result": "extinguished"}

	var needed := get_needed_ingredient()
	if needed == "":
		return {"result": "ignored"}

	if ing_id == needed:
		step_index += 1
		# Adding correct ingredient cools down danger slightly
		heat = maxf(0.0, heat - 0.32)
		if state == State.BURNING:
			state = State.COOKING
		var steps: Array = recipe.get("steps", [])
		if step_index >= steps.size():
			state = State.SIMMERING
			simmer_progress = 0.0
		_bounce_pot()
		_refresh_visuals()
		return {"result": "added"}
	else:
		# Wrong ingredient spikes heat!
		heat = minf(0.95, heat + 0.16)
		_shake_timer = 0.25
		_refresh_visuals()
		return {"result": "wrong"}


func stir_to_cool() -> bool:
	# Tapping a burning pot mid-cook or simmering stirs it to buy time!
	if state == State.BURNING and pre_burn_state != State.READY:
		heat = maxf(0.28, heat - 0.35)
		state = pre_burn_state
		_bounce_pot()
		_refresh_visuals()
		return true
	return false


func can_serve() -> bool:
	return state == State.READY or (state == State.BURNING and pre_burn_state == State.READY)


func _process(delta: float) -> void:
	_anim_time += delta

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		_pot_sprite.position = Vector2(randf_range(-4.0, 4.0), 4.0 + randf_range(-2.0, 2.0))
	elif state == State.BURNING:
		_pot_sprite.position = Vector2(sin(_anim_time * 38.0) * 2.5, 4.0)
	else:
		_pot_sprite.position = Vector2(0.0, 4.0)

	# Gentle bob on bubble
	if _bubble.visible:
		_bubble.position.y = -74.0 + sin(_anim_time * 4.2 + float(pot_index)) * 2.0

	if paused or not unlocked or state == State.IDLE or state == State.BURNT:
		return

	match state:
		State.COOKING:
			# Heat builds faster once at least 1 ingredient is in the pot
			var mult := 0.55 if step_index == 0 else 1.0
			heat += heat_rate * mult * delta
			if heat >= 0.68:
				pre_burn_state = State.COOKING
				state = State.BURNING
				pot_started_burning.emit(pot_index)
				_refresh_visuals()
		State.SIMMERING:
			simmer_progress += delta / simmer_duration
			if simmer_progress >= 1.0:
				simmer_progress = 1.0
				state = State.READY
				heat = 0.15
				_bounce_pot()
				pot_became_ready.emit(pot_index)
				_refresh_visuals()
		State.READY:
			heat += heat_rate * 1.15 * delta
			if heat >= 0.68:
				pre_burn_state = State.READY
				state = State.BURNING
				pot_started_burning.emit(pot_index)
				_refresh_visuals()
		State.BURNING:
			heat += heat_rate * 1.25 * delta
			if heat >= 1.0:
				heat = 1.0
				state = State.BURNT
				_shake_timer = 0.4
				pot_burnt.emit(pot_index)
				_refresh_visuals()

	_update_progress_bar()


func _update_progress_bar() -> void:
	if state == State.IDLE or state == State.BURNT:
		_progress_bg.visible = false
		return
	_progress_bg.visible = true
	if state == State.SIMMERING:
		_progress_fill.size.x = 82.0 * clampf(simmer_progress, 0.0, 1.0)
		_progress_fill.color = Color("#48c774")
	else:
		_progress_fill.size.x = 82.0 * clampf(heat, 0.0, 1.0)
		if state == State.BURNING:
			_progress_fill.color = Color("#ff3b30") if fmod(_anim_time * 8.0, 1.0) > 0.4 else Color("#ff9f0a")
		elif heat > 0.45:
			_progress_fill.color = Color("#ff9f0a")
		elif state == State.READY:
			_progress_fill.color = Color("#48c774")
		else:
			_progress_fill.color = Color("#58a6ff")


func _refresh_visuals() -> void:
	match state:
		State.IDLE:
			_pot_sprite.texture = _tex_empty
			_bubble.visible = false
		State.COOKING:
			if step_index == 0:
				_pot_sprite.texture = _tex_empty
			elif step_index == 1 and str(recipe["steps"][0]) == "water":
				_pot_sprite.texture = _tex_water
			else:
				_pot_sprite.texture = _tex_cooking
			_show_ingredient_bubble(get_needed_ingredient())
		State.SIMMERING:
			_pot_sprite.texture = _tex_cooking
			_show_text_bubble("BULGOCZE...", Color("#fff4d2"), Color("#8a5a00"), Color("#e09f4c"))
		State.READY:
			_pot_sprite.texture = _tex_ready
			_show_text_bubble("GOTOWE!", Color("#d8f7d9"), Color("#17692c"), Color("#38a14c"))
		State.BURNING:
			_pot_sprite.texture = _tex_burning
			var txt := "PALI! PODAJ!" if pre_burn_state == State.READY else "PALI SIĘ!"
			_show_text_bubble(txt, Color("#c92a2a"), Color("#ffffff"), Color("#ff9f1c"))
		State.BURNT:
			_pot_sprite.texture = _tex_burnt
			_show_text_bubble("SPALONE!", Color("#2b2d38"), Color("#ff6b6b"), Color("#6c757d"))

	_update_progress_bar()
	queue_redraw()


func _show_ingredient_bubble(ing_id: String) -> void:
	if ing_id == "":
		_bubble.visible = false
		return
	var info := Recipes.get_ingredient(ing_id)
	_bubble.visible = true
	_bubble_icon.visible = true
	_bubble_icon.texture = _ing_textures.get(ing_id)
	_bubble_label.text = str(info["short"])
	_bubble_label.add_theme_color_override("font_color", Color("#1b2430"))
	_apply_bubble_style(Color("#f7f9fc"), info["color"])


func _show_text_bubble(text: String, bg: Color, fg: Color, border: Color) -> void:
	_bubble.visible = true
	_bubble_icon.visible = false
	_bubble_label.text = text
	_bubble_label.add_theme_color_override("font_color", fg)
	_apply_bubble_style(bg, border)


func _apply_bubble_style(bg: Color, border: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	_bubble.add_theme_stylebox_override("panel", sb)


func _bounce_pot() -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pot_sprite.scale = Vector2(1.38, 1.08)
	_pulse_tween = create_tween()
	_pulse_tween.tween_property(_pot_sprite, "scale", Vector2(1.22, 1.22), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	if selected:
		draw_rect(Rect2(-56, -42, 112, 92), Color("#ffd43b"), false, 3.0)
	# Small step dots showing recipe progress inside this pot
	if state == State.COOKING or state == State.SIMMERING or state == State.READY or state == State.BURNING:
		var steps: Array = recipe.get("steps", [])
		var total := steps.size()
		if total > 0:
			var spacing := 12.0
			var start_x := -float(total - 1) * spacing * 0.5
			for i in total:
				var cx := start_x + float(i) * spacing
				var c := Color("#48c774") if i < step_index else Color("#3c4a5d")
				draw_circle(Vector2(cx, 66), 3.5, c)

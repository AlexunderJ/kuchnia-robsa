class_name GameOverlays
extends Control

signal start_requested()
signal resume_level_requested()
signal resume_pause_requested()
signal resume_bonus_requested()
signal restart_requested()
signal record_renamed(record_id: int, new_name: String)
signal recipe_mode_changed(new_mode: String)

const ROBS_CORAL := Color("#f06449")
const ROBS_CORAL_BORDER := Color("#ff8a6b")
const GOLD := Color("#ffd43b")
const SILVER := Color("#cbd5e1")
const BRONZE := Color("#e08e45")

var _mode: String = "hidden" # hidden | start | pause | level_up | bonus_summary | game_over | cookbook | leaderboard
var _return_mode: String = "start"
var _ing_textures: Dictionary = {}
var _tex_heart_full: Texture2D
var _tex_robs_win: Texture2D
var _tex_robs_fail: Texture2D
var _score_store: ScoreStore
var _recipe_mode: String = Recipes.MODE_ALL

# Full-screen container
var _bg: ColorRect
var _margin: MarginContainer
var _root_vbox: VBoxContainer

# Cached run data so returning from Cookbook / Leaderboard restores Game Over / Pause seamlessly
var _last_summary: Dictionary = {}
var _last_cooked_counts: Dictionary = {}
var _last_cooked_order: Array[String] = []
var _last_record_id: int = -1
var _last_record_rank: int = 0
var _cookbook_tab: String = "run" # "run" | "all"
var _leaderboard_tab: String = "top" # "top" | "history"
var _editing_leaderboard_id: int = -1


func setup(ing_textures: Dictionary, tex_heart_full: Texture2D, score_store: ScoreStore = null, recipe_mode: String = Recipes.MODE_ALL) -> void:
	_ing_textures = ing_textures.duplicate()
	_tex_heart_full = tex_heart_full
	_score_store = score_store
	_recipe_mode = recipe_mode
	_tex_robs_win = load("res://assets/sprites/robs_win_3.png")
	_tex_robs_fail = load("res://assets/sprites/robs_fail_2.png")

	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.color = Color("#131c27")
	add_child(_bg)

	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.add_theme_constant_override("margin_left", 20)
	_margin.add_theme_constant_override("margin_right", 20)
	_margin.add_theme_constant_override("margin_top", 20)
	_margin.add_theme_constant_override("margin_bottom", 20)
	add_child(_margin)

	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_theme_constant_override("separation", 12)
	_margin.add_child(_root_vbox)


func get_mode() -> String:
	return _mode


func set_recipe_mode(new_mode: String, active_textures: Dictionary) -> void:
	_recipe_mode = Recipes.MODE_SERIES if new_mode == Recipes.MODE_SERIES else Recipes.MODE_ALL
	_ing_textures = active_textures.duplicate()


func hide_overlay() -> void:
	_mode = "hidden"
	_editing_leaderboard_id = -1
	visible = false


func trigger_primary_action() -> void:
	match _mode:
		"start":
			start_requested.emit()
		"level_up":
			resume_level_requested.emit()
		"pause":
			resume_pause_requested.emit()
		"bonus_summary":
			resume_bonus_requested.emit()
		"game_over":
			restart_requested.emit()


func show_start(cooked_counts: Dictionary, cooked_order: Array[String]) -> void:
	_last_cooked_counts = cooked_counts.duplicate()
	_last_cooked_order = cooked_order.duplicate()
	_mode = "start"
	_editing_leaderboard_id = -1
	visible = true
	_clear_content()

	# Top title
	_add_title("KUCHNIA ROBSA", GOLD, 30)
	_add_subtitle("KAMBUZ STATKU KOSMICZNEGO ECHO3", Color("#94a3b8"), 13)

	# Robs portrait
	_add_center_image(_tex_robs_win, Vector2(116, 116))

	# Clean framed rules card (flexible space so it never clips!)
	var info_card := _make_card(Color("#1f2d3d"), Color("#3b526b"), 2, 10)
	info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(info_card)

	var scroll := _add_scroll_vbox(info_card, 10)
	_add_body(scroll, "Robs McWovich — 6-macek kucharz i mechanik na statku ECHO3! Gotuj na 6 palnikach jednocześnie, zanim załoga zgłodnieje lub garnki staną w płomieniach.", Color("#f1f5f9"), 14, HORIZONTAL_ALIGNMENT_CENTER)
	_add_body(scroll, "• Startujesz na 2 palnikach — kolejne odblokujesz po 5, 20, 40, 70 i 100 wydanych daniach.\n• Wybierz garnek i dorzucaj składniki z taśm (dotyk, przeciągnięcie lub klawisze Q/A/Z i P/L/<).\n• Kliknij GOTOWY garnek lub PODAWAJ (Spacja), zanim skończy się czas!\n• Gdy garnek PALI SIĘ — mieszaj kliknięciem albo lej WODĘ.\n• Co 10 nietrafionych składników tracisz serce!", Color("#cbd5e1"), 12, HORIZONTAL_ALIGNMENT_LEFT)

	# Recipe Mode Picker + live 8-bit ingredient icon preview!
	_add_mode_picker_card("start", true)

	# Bottom buttons
	var play_btn := _make_button(
		"ODPAL PALNIKI! (%s)" % ("SERIAL 40" if _recipe_mode == Recipes.MODE_SERIES else "WSZYSTKIE 61"),
		Color("#38a14c"),
		Color("#184f20"),
		20,
		60
	)
	play_btn.pressed.connect(func() -> void: start_requested.emit())
	_root_vbox.add_child(play_btn)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 10)
	_root_vbox.add_child(sub_row)

	var total_games := _score_store.get_total_games() if _score_store != null else 0
	var rec_label := "★ REKORDY (%d)" % total_games if total_games > 0 else "★ REKORDY (TOP 10)"
	var records_btn := _make_button(rec_label, Color("#2f4966"), GOLD, 14, 48)
	records_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	records_btn.pressed.connect(func() -> void: show_leaderboard("start", "top"))
	sub_row.add_child(records_btn)

	var book_count := Recipes.get_series_count() if _recipe_mode == Recipes.MODE_SERIES else Recipes.get_all_cookbook_dishes(Recipes.MODE_ALL).size()
	var book_btn := _make_button("PRZEPISY (%d)" % book_count, Color("#33475e"), Color("#1b2633"), 14, 48)
	book_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_btn.pressed.connect(func() -> void: show_cookbook("start", "series" if _recipe_mode == Recipes.MODE_SERIES else "all"))
	sub_row.add_child(book_btn)


func show_pause(stats: Dictionary, cooked_counts: Dictionary, cooked_order: Array[String]) -> void:
	_last_summary = stats.duplicate(true)
	_last_cooked_counts = cooked_counts.duplicate()
	_last_cooked_order = cooked_order.duplicate()
	_mode = "pause"
	_editing_leaderboard_id = -1
	visible = true
	_clear_content()

	_add_title("PAUZA", GOLD, 34)
	var mode_txt := "TYLKO Z SERIALU (40)" if _recipe_mode == Recipes.MODE_SERIES else "WSZYSTKIE PRZEPISY (61)"
	_add_subtitle("PALNIKI WSTRZYMANE • TRYB: %s" % mode_txt, Color("#94a3b8"), 13)

	_add_center_image(_tex_robs_win, Vector2(128, 128))

	# Current run stats card
	var card := _make_card(Color("#1f2d3d"), Color("#3b526b"), 2, 10)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(card)
	var box := _add_card_vbox(card, 10)
	_add_stat_row(box, "AKTUALNY WYNIK", "%d PKT" % int(stats.get("score", 0)), ROBS_CORAL, 20)
	_add_stat_row(box, "POZIOM / PALNIKI", "Poziom %d (%d/6)" % [int(stats.get("level", 1)), int(stats.get("burners", 2))], Color("#f8f9fa"), 16)
	_add_stat_row(box, "WYDANE DANIA", "%d" % int(stats.get("dishes_served", 0)), Color("#69db7c"), 16)
	_add_stat_row(box, "SERDUSZKA (+ / -)", "+%d  /  -%d" % [int(stats.get("hearts_gained", 0)), int(stats.get("hearts_lost", 0))], GOLD, 16)
	_add_stat_row(box, "SPALONE GARNKI", "%d" % int(stats.get("pots_burnt", 0)), Color("#ff8787"), 16)
	_add_stat_row(box, "NIETRAFIONE SKŁADNIKI", "%d" % int(stats.get("wrong_ingredients", 0)), Color("#cbd5e1"), 16)

	var resume_btn := _make_button("WZNÓW GRĘ", Color("#38a14c"), Color("#184f20"), 22, 62)
	resume_btn.pressed.connect(func() -> void: resume_pause_requested.emit())
	_root_vbox.add_child(resume_btn)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 10)
	_root_vbox.add_child(sub_row)

	var records_btn := _make_button("★ TABELA REKORDÓW", Color("#2f4966"), GOLD, 14, 50)
	records_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	records_btn.pressed.connect(func() -> void: show_leaderboard("pause", "top"))
	sub_row.add_child(records_btn)

	var book_btn := _make_button("PRZEPISY (%d)" % _last_cooked_order.size(), Color("#33475e"), Color("#1b2633"), 14, 50)
	book_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_btn.pressed.connect(func() -> void: show_cookbook("pause", "run" if not _last_cooked_order.is_empty() else ("series" if _recipe_mode == Recipes.MODE_SERIES else "all")))
	sub_row.add_child(book_btn)

	var restart_btn := _make_button("ZACZNIJ OD NOWA", Color("#9c4221"), Color("#521d0c"), 16, 48)
	restart_btn.pressed.connect(func() -> void: restart_requested.emit())
	_root_vbox.add_child(restart_btn)


func show_level_up(level: int, burners: int, deadline_sec: int, dishes_served: int, score: int, crew: Dictionary, unlock_summary: String) -> void:
	_mode = "level_up"
	_editing_leaderboard_id = -1
	visible = true
	_clear_content()

	_add_title("POZIOM %d!" % level, GOLD, 34)
	_add_subtitle("TRANSMISJA Z POKŁADU ECHO3", Color("#63e6be"), 14)

	# 8-bit Crewmate Portrait + Nameplate
	var portrait_tex: Texture2D = load(str(crew.get("portrait", "res://assets/sprites/crew_anker_8bit.png")))
	_add_center_image(portrait_tex, Vector2(180, 180))

	var name_lbl := Label.new()
	name_lbl.text = "%s — %s" % [str(crew.get("name", "ZAŁOGA")), str(crew.get("role", "ECHO3"))]
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", GOLD)
	_root_vbox.add_child(name_lbl)

	# Crew quote bubble card
	var quote_card := _make_card(Color("#f4ebd0"), Color("#c0842a"), 3, 10)
	_root_vbox.add_child(quote_card)
	var qbox := _add_card_vbox(quote_card, 6)
	_add_body(qbox, "„%s”" % str(crew.get("quote", "Świetnie gotujesz, zrób tego więcej!")), Color("#1e293b"), 17, HORIZONTAL_ALIGNMENT_CENTER)

	# Unlock details card
	var details_card := _make_card(Color("#1f2d3d"), Color("#3b526b"), 2, 10)
	details_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(details_card)
	var dbox := _add_card_vbox(details_card, 8)
	_add_body(dbox, unlock_summary, Color("#63e6be"), 16, HORIZONTAL_ALIGNMENT_CENTER)
	_add_stat_row(dbox, "AKTYWNE PALNIKI", "%d / 6" % burners, GOLD, 16)
	_add_stat_row(dbox, "CZAS NA WYDANIE DANIA", "%d sek." % deadline_sec, Color("#f8f9fa"), 16)
	_add_stat_row(dbox, "WYDANE DANIA / WYNIK", "%d dań • %d PKT" % [dishes_served, score], ROBS_CORAL, 15)
	_add_body(dbox, "Reset muzyki 8-bit — tempo startuje od nowa!", Color("#94a3b8"), 13, HORIZONTAL_ALIGNMENT_CENTER)

	var next_btn := _make_button("GRAMY DALEJ! (%d/6 PALNIKÓW)" % burners, Color("#38a14c"), Color("#184f20"), 20, 66)
	next_btn.pressed.connect(func() -> void: resume_level_requested.emit())
	_root_vbox.add_child(next_btn)


func show_bonus_summary(completed_all: bool, dishes_done: int, bonus_points: int, total_score: int) -> void:
	_mode = "bonus_summary"
	_editing_leaderboard_id = -1
	visible = true
	_clear_content()

	if completed_all:
		_add_title("MISTRZ POPISOWY!", GOLD, 32)
		_add_subtitle("DANIE POPISOWE ROBSA • 4/4 PERFEKCYJNIE!", Color("#63e6be"), 14)
		_add_center_image(_tex_robs_win, Vector2(156, 156))
	else:
		_add_title("KONIEC BONUSU!", ROBS_CORAL, 32)
		_add_subtitle("DANIE POPISOWE ROBSA • PODSUMOWANIE", Color("#cbd5e1"), 14)
		_add_center_image(_tex_robs_win, Vector2(144, 144))

	# Highlighted bonus points card in Robs' coral/gold
	var pts_card := _make_card(Color("#271d24"), GOLD if completed_all else ROBS_CORAL, 3, 12)
	_root_vbox.add_child(pts_card)
	var pbox := _add_card_vbox(pts_card, 4)

	var cap := Label.new()
	cap.text = "ZDOBYTE PUNKTY BONUSU"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_size_override("font_size", 13)
	cap.add_theme_color_override("font_color", Color("#fde68a"))
	pbox.add_child(cap)

	var big := Label.new()
	big.text = "+%d PKT" % bonus_points
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.add_theme_font_size_override("font_size", 44)
	big.add_theme_color_override("font_color", GOLD if completed_all else ROBS_CORAL)
	big.add_theme_color_override("font_outline_color", Color("#140d10"))
	big.add_theme_constant_override("outline_size", 6)
	pbox.add_child(big)

	# Details card
	var info := _make_card(Color("#1f2d3d"), Color("#3b526b"), 2, 10)
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(info)
	var ibox := _add_card_vbox(info, 10)

	if completed_all:
		_add_body(ibox, "Wszystkie 4 dania popisowe (Q→A→Z, Z→A→Q, P→L→<, <→L→P) wykonane bezbłędnie!\nDoliczono +400 PKT premii finałowej!", Color("#63e6be"), 15, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_add_body(ibox, "Pomyłka w składniku zakończyła serię bonusową.\nNie straciłeś żadnego serduszka — wszystkie zdobyte punkty zostają w Twoim wyniku!", Color("#f1f5f9"), 15, HORIZONTAL_ALIGNMENT_CENTER)

	_add_stat_row(ibox, "UKOŃCZONE DANIA POPISOWE", "%d / 4" % dishes_done, GOLD, 17)
	_add_stat_row(ibox, "ŁĄCZNY WYNIK PARTII", "%d PKT" % total_score, ROBS_CORAL, 18)
	_add_stat_row(ibox, "STRACONE SERDUSZKA", "0 (BEZPIECZNY BONUS!)", Color("#69db7c"), 15)

	var back_btn := _make_button("WRACAM DO GOTOWANIA!", Color("#38a14c"), Color("#184f20"), 20, 66)
	back_btn.pressed.connect(func() -> void: resume_bonus_requested.emit())
	_root_vbox.add_child(back_btn)


func show_game_over(stats: Dictionary, cooked_counts: Dictionary, cooked_order: Array[String], record: Dictionary = {}, rank: int = 0) -> void:
	_last_summary = stats.duplicate(true)
	_last_cooked_counts = cooked_counts.duplicate()
	_last_cooked_order = cooked_order.duplicate()
	if not record.is_empty():
		_last_record_id = int(record.get("id", -1))
	if rank > 0:
		_last_record_rank = rank
	_mode = "game_over"
	_editing_leaderboard_id = -1
	visible = true
	_clear_content()

	var cur_rec := record
	if cur_rec.is_empty() and _last_record_id > 0 and _score_store != null:
		cur_rec = _score_store.get_record_by_id(_last_record_id)
	var cur_rank := _last_record_rank
	if cur_rank <= 0 and _last_record_id > 0 and _score_store != null:
		cur_rank = _score_store.get_rank_of_record(_last_record_id)
		_last_record_rank = cur_rank

	_add_title("KONIEC ZMIANY!", Color("#ff6b6b"), 28)
	_add_subtitle("ZAŁOGA ECHO3 DZWONI PO GAŚNICĘ!", Color("#cbd5e1"), 12)

	_add_center_image(_tex_robs_fail, Vector2(92, 92))

	# HERO CORAL SCORE CARD
	var is_top10 := cur_rank >= 1 and cur_rank <= ScoreStore.TOP_LIMIT
	var score_card := _make_card(Color("#271d24"), GOLD if cur_rank == 1 else ROBS_CORAL, 3, 12)
	_root_vbox.add_child(score_card)
	var sbox := _add_card_vbox(score_card, 3)

	var sc_cap := Label.new()
	sc_cap.text = "OSTATECZNY WYNIK"
	sc_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_cap.add_theme_font_size_override("font_size", 12)
	sc_cap.add_theme_color_override("font_color", Color("#fca5a5"))
	sbox.add_child(sc_cap)

	var sc_big := Label.new()
	sc_big.text = "%d PKT" % int(stats.get("score", 0))
	sc_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_big.add_theme_font_size_override("font_size", 42)
	sc_big.add_theme_color_override("font_color", GOLD if cur_rank == 1 else ROBS_CORAL)
	sc_big.add_theme_color_override("font_outline_color", Color("#140d10"))
	sc_big.add_theme_constant_override("outline_size", 6)
	sbox.add_child(sc_big)

	var sc_best := Label.new()
	if cur_rank == 1:
		sc_best.text = "★ NOWY REKORD #1 W TABELI! ★"
		sc_best.add_theme_color_override("font_color", GOLD)
	elif is_top10:
		sc_best.text = "★ NOWY WYNIK W TOP 10 (#%d) • REKORD: %d PKT ★" % [cur_rank, int(stats.get("best_score", 0))]
		sc_best.add_theme_color_override("font_color", GOLD)
	else:
		var suffix := " • MIEJSCE #%d" % cur_rank if cur_rank > 0 else ""
		sc_best.text = "NAJLEPSZY REKORD: %d PKT%s" % [int(stats.get("best_score", 0)), suffix]
		sc_best.add_theme_color_override("font_color", Color("#fde68a"))
	sc_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_best.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sc_best.add_theme_font_size_override("font_size", 13)
	sbox.add_child(sc_best)

	# RECORD NAMING CARD (optional custom name; defaults to current date!)
	if not cur_rec.is_empty() and _score_store != null:
		_add_game_over_rename_card(cur_rec, is_top10)

	# Detailed full-stats card (all parameters!)
	var stats_card := _make_card(Color("#1f2d3d"), Color("#3b526b"), 2, 10)
	stats_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(stats_card)
	var st_scroll := _add_scroll_vbox(stats_card, 6)

	_add_stat_row(st_scroll, "OSIĄGNIĘTY POZIOM", "Poziom %d" % int(stats.get("level", 1)), GOLD, 15)
	_add_stat_row(st_scroll, "WYDANE DANIA", "%d" % int(stats.get("dishes_served", 0)), Color("#63e6be"), 15)
	_add_stat_row(st_scroll, "SERDUSZKA ZDOBYTE (+)", "+%d" % int(stats.get("hearts_gained", 0)), Color("#69db7c"), 16)
	_add_stat_row(st_scroll, "SERDUSZKA STRACONE (-)", "-%d" % int(stats.get("hearts_lost", 0)), Color("#ff6b6b"), 16)
	_add_stat_row(st_scroll, "SPALONE GARNKI", "%d" % int(stats.get("pots_burnt", 0)), Color("#ffa94d"), 16)
	_add_stat_row(st_scroll, "NIETRAFIONE SKŁADNIKI", "%d" % int(stats.get("wrong_ingredients", 0)), Color("#e2e8f0"), 15)

	# Compact recipe mode toggle right before next run
	_add_mode_picker_card("game_over", false)

	# Bottom buttons (guaranteed never overlapped by text!)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 10)
	_root_vbox.add_child(action_row)

	var records_btn := _make_button("★ TABELA REKORDÓW", Color("#2f4966"), GOLD, 14, 48)
	records_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	records_btn.pressed.connect(func() -> void: show_leaderboard("game_over", "top"))
	action_row.add_child(records_btn)

	var cooked_unique := _last_cooked_order.size()
	var list_btn := _make_button("DANIA I PRZEPISY (%d)" % cooked_unique, Color("#33475e"), Color("#1b2633"), 13, 48)
	list_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_btn.pressed.connect(func() -> void: show_cookbook("game_over", "run" if cooked_unique > 0 else ("series" if _recipe_mode == Recipes.MODE_SERIES else "all")))
	action_row.add_child(list_btn)

	var retry_btn := _make_button("GOTUJ PONOWNIE!", Color("#38a14c"), Color("#184f20"), 20, 56)
	retry_btn.pressed.connect(func() -> void: restart_requested.emit())
	_root_vbox.add_child(retry_btn)


func _add_game_over_rename_card(rec: Dictionary, is_top10: bool) -> void:
	var rec_id := int(rec.get("id", -1))
	var rec_date := str(rec.get("date", ""))
	var custom_name := str(rec.get("name", ""))
	var display_name := ScoreStore.get_display_name(rec)

	var card := _make_card(
		Color("#212f42") if is_top10 else Color("#1c2736"),
		GOLD if is_top10 else Color("#4a627d"),
		2,
		10
	)
	_root_vbox.add_child(card)
	var box := _add_card_vbox(card, 6)

	var cap_row := HBoxContainer.new()
	box.add_child(cap_row)

	var cap := Label.new()
	cap.text = "NAZWA REKORDU (BEZ NAZWY = DATA)" if is_top10 else "NAZWA GRY W HISTORII (BEZ NAZWY = DATA)"
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.add_theme_font_size_override("font_size", 11)
	cap.add_theme_color_override("font_color", GOLD if is_top10 else Color("#94a3b8"))
	cap_row.add_child(cap)

	var status_lbl := Label.new()
	status_lbl.text = "ZAPISANO"
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.add_theme_color_override("font_color", Color("#69db7c"))
	cap_row.add_child(status_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)

	if OS.has_feature("web"):
		# On mobile & web browsers, window.prompt opens the native phone keyboard reliably with Polish letters!
		var name_btn := Button.new()
		name_btn.text = display_name
		name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_btn.custom_minimum_size = Vector2(0, 40)
		name_btn.focus_mode = Control.FOCUS_NONE
		name_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		name_btn.add_theme_font_size_override("font_size", 14)
		name_btn.add_theme_color_override("font_color", Color("#ffffff") if custom_name != "" else Color("#cbd5e1"))
		var nb_sb := _make_box(Color("#121a24"), Color("#4a627d"), 2, 8)
		nb_sb.content_margin_left = 10
		nb_sb.content_margin_right = 10
		name_btn.add_theme_stylebox_override("normal", nb_sb)
		name_btn.add_theme_stylebox_override("hover", nb_sb)
		name_btn.add_theme_stylebox_override("pressed", nb_sb)
		row.add_child(name_btn)

		var edit_btn := _make_button("ZMIEŃ NAZWĘ", ROBS_CORAL, Color("#7c2d12"), 13, 40)
		edit_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		edit_btn.custom_minimum_size = Vector2(126, 40)
		row.add_child(edit_btn)

		var open_web_prompt := func() -> void:
			var fresh := _score_store.get_record_by_id(rec_id)
			var cur_val := str(fresh.get("name", ""))
			var prompted := _prompt_web_record_name(cur_val, rec_date)
			if prompted["confirmed"]:
				var updated := _score_store.rename_record(rec_id, str(prompted["value"]))
				if not updated.is_empty():
					var disp := ScoreStore.get_display_name(updated)
					name_btn.text = disp
					name_btn.add_theme_color_override("font_color", Color("#ffffff") if ScoreStore.has_custom_name(updated) else Color("#cbd5e1"))
					status_lbl.text = "ZMIENIONO!"
					status_lbl.add_theme_color_override("font_color", GOLD)
					record_renamed.emit(rec_id, disp)

		name_btn.pressed.connect(open_web_prompt)
		edit_btn.pressed.connect(open_web_prompt)
	else:
		# On desktop native, inline LineEdit with instant Enter/Save/blur persistence
		var edit := LineEdit.new()
		edit.text = custom_name
		edit.placeholder_text = rec_date
		edit.max_length = ScoreStore.MAX_NAME_LEN
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.custom_minimum_size = Vector2(0, 40)
		edit.add_theme_font_size_override("font_size", 14)
		edit.add_theme_color_override("font_color", Color("#ffffff"))
		edit.add_theme_color_override("font_placeholder_color", Color("#94a3b8"))
		var le_sb := _make_box(Color("#121a24"), Color("#4a627d"), 2, 8)
		le_sb.content_margin_left = 10
		le_sb.content_margin_right = 10
		var le_focus := _make_box(Color("#121a24"), GOLD, 2, 8)
		le_focus.content_margin_left = 10
		le_focus.content_margin_right = 10
		edit.add_theme_stylebox_override("normal", le_sb)
		edit.add_theme_stylebox_override("focus", le_focus)
		row.add_child(edit)

		var save_btn := _make_button("ZAPISZ", ROBS_CORAL, Color("#7c2d12"), 13, 40)
		save_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		save_btn.custom_minimum_size = Vector2(88, 40)
		row.add_child(save_btn)

		var commit_name := func() -> void:
			var updated := _score_store.rename_record(rec_id, edit.text)
			if not updated.is_empty():
				var disp := ScoreStore.get_display_name(updated)
				edit.text = str(updated.get("name", ""))
				status_lbl.text = "ZAPISANO!"
				status_lbl.add_theme_color_override("font_color", GOLD)
				edit.release_focus()
				record_renamed.emit(rec_id, disp)

		save_btn.pressed.connect(commit_name)
		edit.text_submitted.connect(func(_t: String) -> void: commit_name.call())
		edit.focus_exited.connect(func() -> void:
			var updated := _score_store.rename_record(rec_id, edit.text)
			if not updated.is_empty():
				record_renamed.emit(rec_id, ScoreStore.get_display_name(updated))
		)


func show_leaderboard(return_to: String, tab: String = "top") -> void:
	_return_mode = return_to
	_leaderboard_tab = tab
	_mode = "leaderboard"
	visible = true
	_clear_content()

	var total_games := _score_store.get_total_games() if _score_store != null else 0
	var best_score := _score_store.get_best_score() if _score_store != null else 0

	_add_title("★ TABELA REKORDÓW ★", GOLD, 26)
	_add_subtitle("ZAPAMIĘTANE GRY: %d • NAJLEPSZY WYNIK: %d PKT" % [total_games, best_score], Color("#94a3b8"), 13)

	# Tab switcher: TOP 10 REKORDÓW vs WSZYSTKIE GRY
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	_root_vbox.add_child(tabs)

	var top_tab_btn := _make_button(
		"★ TOP 10 REKORDÓW",
		ROBS_CORAL if _leaderboard_tab == "top" else Color("#28384a"),
		GOLD if _leaderboard_tab == "top" else Color("#1b2633"),
		13, 44
	)
	top_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_tab_btn.pressed.connect(func() -> void:
		_editing_leaderboard_id = -1
		show_leaderboard(_return_mode, "top")
	)
	tabs.add_child(top_tab_btn)

	var hist_tab_btn := _make_button(
		"WSZYSTKIE GRY (%d)" % total_games,
		ROBS_CORAL if _leaderboard_tab == "history" else Color("#28384a"),
		GOLD if _leaderboard_tab == "history" else Color("#1b2633"),
		13, 44
	)
	hist_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hist_tab_btn.pressed.connect(func() -> void:
		_editing_leaderboard_id = -1
		show_leaderboard(_return_mode, "history")
	)
	tabs.add_child(hist_tab_btn)

	# Scrollable records list
	var list_panel := _make_card(Color("#192431"), Color("#33475e"), 2, 10)
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(list_panel)

	var list_vbox := _add_scroll_vbox(list_panel, 10)

	var items: Array[Dictionary] = []
	if _score_store != null:
		if _leaderboard_tab == "top":
			items = _score_store.get_top_records(ScoreStore.TOP_LIMIT)
		else:
			items = _score_store.get_recent_records(200)

	if items.is_empty():
		_add_body(list_vbox, "Brak zapisanych gier na tym urządzeniu.\nZakończ pierwszą zmianę w kuchni Robsa — każda gra jest zapamiętywana automatycznie, a 10 najlepszych wyników trafia tutaj!", Color("#cbd5e1"), 15, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		for rec in items:
			_add_leaderboard_card(list_vbox, rec)

	var back_btn := _make_button("← POWRÓT", Color("#475b70"), Color("#1b2633"), 18, 54)
	back_btn.pressed.connect(_on_subscreen_back)
	_root_vbox.add_child(back_btn)


func _add_leaderboard_card(parent: VBoxContainer, rec: Dictionary) -> void:
	var rec_id := int(rec.get("id", -1))
	var rank := int(rec.get("rank", 0))
	var is_current := rec_id == _last_record_id and _return_mode == "game_over"
	var display_name := ScoreStore.get_display_name(rec)
	var has_custom := ScoreStore.has_custom_name(rec)
	var rec_date := str(rec.get("date", ""))

	var bg := Color("#1f2d3d")
	var border := Color("#3b526b")
	var rank_col := Color("#94a3b8")
	var border_w := 2

	if rank == 1:
		bg = Color("#2a2417")
		border = GOLD
		rank_col = GOLD
		border_w = 3
	elif rank == 2:
		bg = Color("#212b38")
		border = SILVER
		rank_col = SILVER
		border_w = 2
	elif rank == 3:
		bg = Color("#27201a")
		border = BRONZE
		rank_col = BRONZE
		border_w = 2

	if is_current:
		border = ROBS_CORAL if rank != 1 else GOLD
		border_w = 3

	var card := _make_card(bg, border, border_w, 10)
	parent.add_child(card)
	var vbox := _add_card_vbox(card, 6)

	# Top row: Rank + Name (+ optional date below) + Score + Rename button
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	vbox.add_child(top)

	var rank_lbl := Label.new()
	rank_lbl.text = "#%d" % rank if rank > 0 else "—"
	rank_lbl.custom_minimum_size = Vector2(34, 0)
	rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rank_lbl.add_theme_font_size_override("font_size", 18 if rank <= 3 else 15)
	rank_lbl.add_theme_color_override("font_color", rank_col)
	top.add_child(rank_lbl)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 1)
	top.add_child(title_col)

	var rec_mode := str(rec.get("recipe_mode", Recipes.MODE_ALL))
	var mode_badge := " [SERIAL]" if rec_mode == Recipes.MODE_SERIES else ""

	var name_lbl := Label.new()
	name_lbl.text = display_name + mode_badge + ("  [NOWY]" if is_current else "")
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", GOLD if rank == 1 else Color("#f8fafc"))
	title_col.add_child(name_lbl)

	if has_custom:
		var date_lbl := Label.new()
		date_lbl.text = rec_date
		date_lbl.add_theme_font_size_override("font_size", 11)
		date_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
		title_col.add_child(date_lbl)

	var score_lbl := Label.new()
	score_lbl.text = "%d PKT" % int(rec.get("score", 0))
	score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_lbl.add_theme_font_size_override("font_size", 17)
	score_lbl.add_theme_color_override("font_color", GOLD if rank == 1 else ROBS_CORAL)
	top.add_child(score_lbl)

	var edit_btn := _make_button("ZMIEŃ", Color("#33475e"), Color("#1b2633"), 11, 28)
	edit_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	edit_btn.custom_minimum_size = Vector2(56, 28)
	edit_btn.pressed.connect(func() -> void: _on_leaderboard_rename_pressed(rec_id, str(rec.get("name", "")), rec_date))
	top.add_child(edit_btn)

	# Inline editor for desktop when editing this specific card
	if not OS.has_feature("web") and _editing_leaderboard_id == rec_id:
		var edit_row := HBoxContainer.new()
		edit_row.add_theme_constant_override("separation", 6)
		vbox.add_child(edit_row)

		var le := LineEdit.new()
		le.text = str(rec.get("name", ""))
		le.placeholder_text = rec_date
		le.max_length = ScoreStore.MAX_NAME_LEN
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		le.custom_minimum_size = Vector2(0, 34)
		le.add_theme_font_size_override("font_size", 13)
		le.add_theme_color_override("font_color", Color("#ffffff"))
		le.add_theme_color_override("font_placeholder_color", Color("#94a3b8"))
		var sb := _make_box(Color("#121a24"), GOLD, 2, 6)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		le.add_theme_stylebox_override("normal", sb)
		le.add_theme_stylebox_override("focus", sb)
		edit_row.add_child(le)

		var ok_btn := _make_button("OK", Color("#38a14c"), Color("#184f20"), 12, 34)
		ok_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		ok_btn.custom_minimum_size = Vector2(54, 34)
		edit_row.add_child(ok_btn)

		var apply_edit := func() -> void:
			if _score_store != null:
				var updated := _score_store.rename_record(rec_id, le.text)
				if not updated.is_empty():
					record_renamed.emit(rec_id, ScoreStore.get_display_name(updated))
			_editing_leaderboard_id = -1
			show_leaderboard(_return_mode, _leaderboard_tab)

		ok_btn.pressed.connect(apply_edit)
		le.text_submitted.connect(func(_t: String) -> void: apply_edit.call())
		le.call_deferred("grab_focus")

	# Thin divider
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(1, 1, 1, 0.1)
	vbox.add_child(sep)

	# Full Game Over parameters grid (2 compact rows — every stat preserved!)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	vbox.add_child(row1)
	_add_mini_stat(row1, "POZIOM: %d" % int(rec.get("level", 1)), GOLD)
	_add_mini_stat(row1, "DANIA: %d" % int(rec.get("dishes_served", 0)), Color("#63e6be"))
	_add_mini_stat(row1, "SERCA: +%d / -%d" % [int(rec.get("hearts_gained", 0)), int(rec.get("hearts_lost", 0))], Color("#69db7c"))

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	vbox.add_child(row2)
	_add_mini_stat(row2, "SPALONE GARNKI: %d" % int(rec.get("pots_burnt", 0)), Color("#ffa94d"))
	_add_mini_stat(row2, "NIETRAFIONE SKŁ.: %d" % int(rec.get("wrong_ingredients", 0)), Color("#cbd5e1"))


func _add_mini_stat(parent: HBoxContainer, text: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", col)
	parent.add_child(lbl)


func _on_leaderboard_rename_pressed(rec_id: int, current_custom: String, rec_date: String) -> void:
	if _score_store == null:
		return
	if OS.has_feature("web"):
		var prompted := _prompt_web_record_name(current_custom, rec_date)
		if prompted["confirmed"]:
			var updated := _score_store.rename_record(rec_id, str(prompted["value"]))
			if not updated.is_empty():
				record_renamed.emit(rec_id, ScoreStore.get_display_name(updated))
			show_leaderboard(_return_mode, _leaderboard_tab)
	else:
		_editing_leaderboard_id = -1 if _editing_leaderboard_id == rec_id else rec_id
		show_leaderboard(_return_mode, _leaderboard_tab)


func _prompt_web_record_name(current_custom: String, rec_date: String) -> Dictionary:
	if not OS.has_feature("web") or not ClassDB.class_exists("JavaScriptBridge"):
		return {"confirmed": false, "value": current_custom}
	var msg := JSON.stringify("Nazwa rekordu (zostaw puste, aby użyć daty: %s):" % rec_date)
	var def_val := JSON.stringify(current_custom)
	var js := "(function(){var r = window.prompt(%s, %s); return r === null ? '__CANCEL__' : String(r);})()" % [msg, def_val]
	var res: Variant = JavaScriptBridge.eval(js, true)
	if res == null or str(res) == "__CANCEL__":
		return {"confirmed": false, "value": current_custom}
	return {"confirmed": true, "value": str(res)}


func show_cookbook(return_to: String, tab: String = "run") -> void:
	_return_mode = return_to
	_cookbook_tab = tab
	_mode = "cookbook"
	_editing_leaderboard_id = -1
	visible = true
	_clear_content()

	_add_title("KSIĘGA PRZEPISÓW ECHO3", GOLD, 24)

	# Tab switcher: WYKONANE W PARTII vs TYLKO SERIAL (40) vs WSZYSTKIE
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	_root_vbox.add_child(tabs)

	var run_tab_btn := _make_button(
		"W PARTII (%d)" % _last_cooked_order.size(),
		ROBS_CORAL if _cookbook_tab == "run" else Color("#28384a"),
		GOLD if _cookbook_tab == "run" else Color("#1b2633"),
		12, 42
	)
	run_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run_tab_btn.pressed.connect(func() -> void: show_cookbook(_return_mode, "run"))
	tabs.add_child(run_tab_btn)

	var series_tab_btn := _make_button(
		"★ SERIAL (%d)" % Recipes.get_series_count(),
		ROBS_CORAL if _cookbook_tab == "series" else Color("#28384a"),
		GOLD if _cookbook_tab == "series" else Color("#1b2633"),
		12, 42
	)
	series_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	series_tab_btn.pressed.connect(func() -> void: show_cookbook(_return_mode, "series"))
	tabs.add_child(series_tab_btn)

	var all_dishes := Recipes.get_all_cookbook_dishes(Recipes.MODE_ALL)
	var all_tab_btn := _make_button(
		"WSZYSTKIE (%d)" % all_dishes.size(),
		ROBS_CORAL if _cookbook_tab == "all" else Color("#28384a"),
		GOLD if _cookbook_tab == "all" else Color("#1b2633"),
		12, 42
	)
	all_tab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all_tab_btn.pressed.connect(func() -> void: show_cookbook(_return_mode, "all"))
	tabs.add_child(all_tab_btn)

	# Scrollable list of dish cards
	var list_panel := _make_card(Color("#192431"), Color("#33475e"), 2, 10)
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(list_panel)

	var list_vbox := _add_scroll_vbox(list_panel, 10)

	if _cookbook_tab == "run":
		if _last_cooked_order.is_empty():
			_add_body(list_vbox, "W tej partii nie wydano jeszcze żadnego dania.\nPrzełącz zakładkę na „★ SERIAL (40)” lub „WSZYSTKIE”, aby przejrzeć wszystkie receptury Robsa!", Color("#cbd5e1"), 15, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			for dish_id in _last_cooked_order:
				var dish := Recipes.get_dish_by_id(dish_id)
				if not dish.is_empty():
					var cnt := int(_last_cooked_counts.get(dish_id, 1))
					_add_recipe_card(list_vbox, dish, cnt)
	elif _cookbook_tab == "series":
		for dish in Recipes.SERIES_DISHES:
			var cnt := int(_last_cooked_counts.get(str(dish["id"]), 0))
			_add_recipe_card(list_vbox, dish, cnt)
	else:
		for dish in all_dishes:
			var cnt := int(_last_cooked_counts.get(str(dish["id"]), 0))
			_add_recipe_card(list_vbox, dish, cnt)

	# Back button
	var back_btn := _make_button("← POWRÓT", Color("#475b70"), Color("#1b2633"), 18, 56)
	back_btn.pressed.connect(_on_subscreen_back)
	_root_vbox.add_child(back_btn)


func _on_subscreen_back() -> void:
	_editing_leaderboard_id = -1
	match _return_mode:
		"game_over":
			var rec := _score_store.get_record_by_id(_last_record_id) if (_score_store != null and _last_record_id > 0) else {}
			show_game_over(_last_summary, _last_cooked_counts, _last_cooked_order, rec, _last_record_rank)
		"pause":
			show_pause(_last_summary, _last_cooked_counts, _last_cooked_order)
		_:
			show_start(_last_cooked_counts, _last_cooked_order)


func _add_recipe_card(parent: VBoxContainer, dish: Dictionary, cooked_count: int) -> void:
	var is_bonus := bool(dish.get("bonus", false))
	var is_series := str(dish.get("source", "")) == "series"
	var ep := str(dish.get("episode", ""))
	var card := _make_card(
		Color("#fff6d6") if is_bonus else (Color("#eef8f4") if is_series else Color("#f4ebd0")),
		Color("#e09f00") if is_bonus else (Color("#2b8a78") if is_series else Color("#6b563c")),
		3 if is_bonus else 2,
		8
	)
	parent.add_child(card)
	var vbox := _add_card_vbox(card, 6)

	# Header line: Dish name + count/tier badge
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vbox.add_child(top)

	var name_lbl := Label.new()
	var prefix := "★ " if is_bonus else ("[%s] " % ep if ep != "" else "")
	name_lbl.text = prefix + str(dish["name"])
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color("#7c2d12") if is_bonus else (Color("#0f3d36") if is_series else Color("#1e293b")))
	top.add_child(name_lbl)

	var badge := Label.new()
	if cooked_count > 0:
		badge.text = ("★ POPISOWE ×%d" % cooked_count) if is_bonus else ("WYKONANO ×%d" % cooked_count)
		badge.add_theme_color_override("font_color", Color("#b45309") if is_bonus else Color("#166534"))
	elif is_bonus:
		badge.text = "★ BONUS • %d PKT" % int(dish["points"])
		badge.add_theme_color_override("font_color", Color("#b45309"))
	elif is_series:
		badge.text = "SERIAL • POZ.%d • %d" % [int(dish["tier"]), int(dish["points"])]
		badge.add_theme_color_override("font_color", Color("#0f766e"))
	else:
		badge.text = "POZ. %d • %d PKT" % [int(dish["tier"]), int(dish["points"])]
		badge.add_theme_color_override("font_color", Color("#9a3412"))
	badge.add_theme_font_size_override("font_size", 11)
	top.add_child(badge)

	# Funny ECHO3 description
	var desc := Label.new()
	desc.text = str(dish.get("desc", ""))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", Color("#475569"))
	vbox.add_child(desc)

	# Ingredient icons sequence strip
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 4)
	vbox.add_child(strip)

	var steps: Array = dish.get("steps", [])
	for i in steps.size():
		var ing_id := str(steps[i])
		var info := Recipes.get_ingredient(ing_id)
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(36, 36)
		slot.add_theme_stylebox_override("panel", _make_box(info["bg"], info["color"], 2, 5))

		var tex := TextureRect.new()
		tex.texture = _ing_textures.get(ing_id)
		tex.custom_minimum_size = Vector2(28, 28)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.add_child(tex)
		strip.add_child(slot)

		if i < steps.size() - 1:
			var arr := Label.new()
			arr.text = "→"
			arr.add_theme_font_size_override("font_size", 13)
			arr.add_theme_color_override("font_color", Color("#6c584c"))
			arr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			strip.add_child(arr)


func _add_mode_picker_card(screen: String, show_preview: bool) -> void:
	var is_series := _recipe_mode == Recipes.MODE_SERIES
	var card := _make_card(
		Color("#1b2e33") if is_series else Color("#1c2838"),
		Color("#2dd4bf") if is_series else Color("#3b526b"),
		2,
		10
	)
	_root_vbox.add_child(card)
	var box := _add_card_vbox(card, 6)

	var cap := Label.new()
	cap.text = "TRYB PRZEPISÓW (WYBIERZ PRZED GRĄ):"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_size_override("font_size", 11)
	cap.add_theme_color_override("font_color", Color("#5eead4") if is_series else Color("#94a3b8"))
	box.add_child(cap)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	box.add_child(btn_row)

	var series_btn := _make_button(
		"★ TYLKO Z SERIALU (%d)" % Recipes.get_series_count(),
		ROBS_CORAL if is_series else Color("#28384a"),
		GOLD if is_series else Color("#1b2633"),
		12,
		40 if show_preview else 36
	)
	series_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	series_btn.pressed.connect(func() -> void: _on_mode_button_pressed(Recipes.MODE_SERIES, screen))
	btn_row.add_child(series_btn)

	var all_btn := _make_button(
		"WSZYSTKIE PRZEPISY (%d)" % Recipes.get_total_count(),
		ROBS_CORAL if not is_series else Color("#28384a"),
		GOLD if not is_series else Color("#1b2633"),
		12,
		40 if show_preview else 36
	)
	all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all_btn.pressed.connect(func() -> void: _on_mode_button_pressed(Recipes.MODE_ALL, screen))
	btn_row.add_child(all_btn)

	if show_preview:
		# Show live strip of the 6 active 8-bit ingredient icons!
		var preview_center := CenterContainer.new()
		box.add_child(preview_center)

		var icon_strip := HBoxContainer.new()
		icon_strip.add_theme_constant_override("separation", 6)
		preview_center.add_child(icon_strip)

		var all_ings: Array[String] = []
		for ing_id in Recipes.LEFT_ORDER:
			all_ings.append(ing_id)
		for ing_id in Recipes.RIGHT_ORDER:
			all_ings.append(ing_id)

		for ing_id in all_ings:
			var info := Recipes.get_ingredient(ing_id)
			var slot := PanelContainer.new()
			slot.custom_minimum_size = Vector2(36, 36)
			slot.add_theme_stylebox_override("panel", _make_box(info["bg"], info["color"], 2, 6))
			var tex := TextureRect.new()
			tex.texture = _ing_textures.get(ing_id)
			tex.custom_minimum_size = Vector2(28, 28)
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			slot.add_child(tex)
			icon_strip.add_child(slot)

		var hint := Label.new()
		if is_series:
			hint.text = "★ 40 potraw Robsa z serialu ECHO3 + NOWE 8-bitowe ikony składników!"
			hint.add_theme_color_override("font_color", GOLD)
		else:
			hint.text = "Komplet: 40 potraw z serialu ECHO3 + 21 klasycznych przepisów gry."
			hint.add_theme_color_override("font_color", Color("#cbd5e1"))
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", 11)
		box.add_child(hint)


func _on_mode_button_pressed(new_mode: String, screen: String) -> void:
	if _recipe_mode == new_mode:
		return
	_recipe_mode = new_mode
	recipe_mode_changed.emit(new_mode)
	if screen == "game_over":
		var rec := _score_store.get_record_by_id(_last_record_id) if (_score_store != null and _last_record_id > 0) else {}
		show_game_over(_last_summary, _last_cooked_counts, _last_cooked_order, rec, _last_record_rank)
	else:
		show_start(_last_cooked_counts, _last_cooked_order)


func _clear_content() -> void:
	for c in _root_vbox.get_children():
		c.queue_free()


func _add_title(text: String, col: Color, font_size: int) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#0a0f16"))
	lbl.add_theme_constant_override("outline_size", 4)
	_root_vbox.add_child(lbl)


func _add_subtitle(text: String, col: Color, font_size: int) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	_root_vbox.add_child(lbl)


func _add_center_image(tex: Texture2D, sz: Vector2) -> void:
	var center := CenterContainer.new()
	_root_vbox.add_child(center)
	var tex_rect := TextureRect.new()
	tex_rect.texture = tex
	tex_rect.custom_minimum_size = sz
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	center.add_child(tex_rect)


func _add_body(parent: Control, text: String, col: Color, font_size: int, align: HorizontalAlignment) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	parent.add_child(lbl)


func _add_stat_row(parent: Control, label_text: String, value_text: String, val_col: Color, font_size: int) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)

	var left := Label.new()
	left.text = label_text
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_font_size_override("font_size", font_size - 1)
	left.add_theme_color_override("font_color", Color("#cbd5e1"))
	row.add_child(left)

	var right := Label.new()
	right.text = value_text
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_theme_font_size_override("font_size", font_size)
	right.add_theme_color_override("font_color", val_col)
	row.add_child(right)


func _make_card(bg: Color, border: Color, border_w: int, radius: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := _make_box(bg, border, border_w, radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	return p


func _add_card_vbox(card: PanelContainer, sep: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", sep)
	card.add_child(v)
	return v


func _add_scroll_vbox(card: PanelContainer, sep: int) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(sc)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", sep)
	sc.add_child(v)
	return v


func _make_button(text: String, bg: Color, border: Color, font_size: int, min_h: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color("#ffffff"))
	b.add_theme_stylebox_override("normal", _make_box(bg, border, 3, 10))
	b.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.12), border, 3, 10))
	b.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.14), border, 3, 10))
	return b


func _make_box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb

class_name ScoreStore
extends RefCounted

const SAVE_PATH := "user://kuchnia_robsa_scores.json"
const WEB_STORAGE_KEY := "kuchnia_robsa_scores_v1"
const TOP_LIMIT := 10
const MAX_NAME_LEN := 28

var _records: Array[Dictionary] = []
var _next_id: int = 1
var _preferred_mode: String = Recipes.MODE_ALL


func load_records() -> void:
	_records.clear()
	_next_id = 1
	_preferred_mode = Recipes.MODE_ALL

	var raw_json := ""
	if OS.has_feature("web"):
		raw_json = _web_load_json()
	if raw_json == "":
		raw_json = _file_load_json()

	if raw_json == "":
		return

	var parsed: Variant = JSON.parse_string(raw_json)
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	var data: Dictionary = parsed
	var saved_mode := str(data.get("preferred_mode", Recipes.MODE_ALL))
	_preferred_mode = Recipes.MODE_SERIES if saved_mode == Recipes.MODE_SERIES else Recipes.MODE_ALL
	var raw_list: Variant = data.get("records", [])
	if typeof(raw_list) == TYPE_ARRAY:
		var max_seen_id := 0
		for item in raw_list:
			if typeof(item) == TYPE_DICTIONARY:
				var rec := _normalize_record(item)
				_records.append(rec)
				max_seen_id = maxi(max_seen_id, int(rec.get("id", 0)))
		_next_id = maxi(int(data.get("next_id", 1)), max_seen_id + 1)


func save_records() -> void:
	var payload := {
		"version": 1,
		"next_id": _next_id,
		"preferred_mode": _preferred_mode,
		"records": _records,
	}
	var json_str := JSON.stringify(payload)
	if OS.has_feature("web"):
		_web_save_json(json_str)
	_file_save_json(json_str)


func get_preferred_mode() -> String:
	return _preferred_mode


func set_preferred_mode(mode: String) -> void:
	_preferred_mode = Recipes.MODE_SERIES if mode == Recipes.MODE_SERIES else Recipes.MODE_ALL
	save_records()


func add_run(stats: Dictionary) -> Dictionary:
	var date_str := _format_now()
	var rec_id := _next_id
	_next_id += 1

	var rec := {
		"id": rec_id,
		"name": "", # Empty means display date_str by default
		"date": date_str,
		"timestamp": int(Time.get_unix_time_from_system()),
		"recipe_mode": str(stats.get("recipe_mode", Recipes.MODE_ALL)),
		"score": int(stats.get("score", 0)),
		"level": int(stats.get("level", 1)),
		"burners": int(stats.get("burners", 2)),
		"dishes_served": int(stats.get("dishes_served", 0)),
		"hearts_gained": int(stats.get("hearts_gained", 0)),
		"hearts_lost": int(stats.get("hearts_lost", 0)),
		"pots_burnt": int(stats.get("pots_burnt", 0)),
		"wrong_ingredients": int(stats.get("wrong_ingredients", 0)),
	}
	_records.append(rec)
	save_records()
	return rec.duplicate(true)


func rename_record(record_id: int, new_name: String) -> Dictionary:
	var clean := new_name.strip_edges()
	if clean.length() > MAX_NAME_LEN:
		clean = clean.substr(0, MAX_NAME_LEN).strip_edges()

	for i in _records.size():
		if int(_records[i].get("id", -1)) == record_id:
			var rec_date := str(_records[i].get("date", ""))
			# If user left it empty or typed the exact default date, keep custom name empty -> displays date
			_records[i]["name"] = "" if (clean == "" or clean == rec_date) else clean
			save_records()
			return _records[i].duplicate(true)
	return {}


func get_record_by_id(record_id: int) -> Dictionary:
	for rec in _records:
		if int(rec.get("id", -1)) == record_id:
			return rec.duplicate(true)
	return {}


func get_total_games() -> int:
	return _records.size()


func get_best_score() -> int:
	var best := 0
	for rec in _records:
		best = maxi(best, int(rec.get("score", 0)))
	return best


func get_top_records(limit: int = TOP_LIMIT) -> Array[Dictionary]:
	var sorted := _get_sorted_by_rank()
	var out: Array[Dictionary] = []
	var count := mini(limit, sorted.size())
	for i in count:
		var item: Dictionary = sorted[i].duplicate(true)
		item["rank"] = i + 1
		out.append(item)
	return out


func get_recent_records(limit: int = 100) -> Array[Dictionary]:
	var rank_map := _build_rank_map()
	var recent: Array[Dictionary] = []
	var start_idx := _records.size() - 1
	var added := 0
	for i in range(start_idx, -1, -1):
		var item: Dictionary = _records[i].duplicate(true)
		item["rank"] = int(rank_map.get(int(item.get("id", -1)), 0))
		recent.append(item)
		added += 1
		if limit > 0 and added >= limit:
			break
	return recent


func get_rank_of_record(record_id: int) -> int:
	var sorted := _get_sorted_by_rank()
	for i in sorted.size():
		if int(sorted[i].get("id", -1)) == record_id:
			return i + 1
	return 0


static func get_display_name(rec: Dictionary) -> String:
	var custom := str(rec.get("name", "")).strip_edges()
	if custom != "":
		return custom
	return str(rec.get("date", "—"))


static func has_custom_name(rec: Dictionary) -> bool:
	return str(rec.get("name", "")).strip_edges() != ""


func _get_sorted_by_rank() -> Array[Dictionary]:
	var arr: Array[Dictionary] = []
	for rec in _records:
		arr.append(rec)
	arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(a.get("score", 0))
		var sb := int(b.get("score", 0))
		if sa != sb:
			return sa > sb
		var da := int(a.get("dishes_served", 0))
		var db := int(b.get("dishes_served", 0))
		if da != db:
			return da > db
		var la := int(a.get("level", 1))
		var lb := int(b.get("level", 1))
		if la != lb:
			return la > lb
		return int(a.get("id", 0)) > int(b.get("id", 0))
	)
	return arr


func _build_rank_map() -> Dictionary:
	var sorted := _get_sorted_by_rank()
	var map := {}
	for i in sorted.size():
		map[int(sorted[i].get("id", -1))] = i + 1
	return map


func _normalize_record(item: Dictionary) -> Dictionary:
	return {
		"id": int(item.get("id", 0)),
		"name": str(item.get("name", "")).strip_edges(),
		"date": str(item.get("date", "")),
		"timestamp": int(item.get("timestamp", 0)),
		"recipe_mode": str(item.get("recipe_mode", Recipes.MODE_ALL)),
		"score": int(item.get("score", 0)),
		"level": int(item.get("level", 1)),
		"burners": int(item.get("burners", 2)),
		"dishes_served": int(item.get("dishes_served", 0)),
		"hearts_gained": int(item.get("hearts_gained", 0)),
		"hearts_lost": int(item.get("hearts_lost", 0)),
		"pots_burnt": int(item.get("pots_burnt", 0)),
		"wrong_ingredients": int(item.get("wrong_ingredients", 0)),
	}


func _format_now() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%02d.%02d.%04d %02d:%02d" % [
		int(dt.get("day", 1)),
		int(dt.get("month", 1)),
		int(dt.get("year", 2026)),
		int(dt.get("hour", 0)),
		int(dt.get("minute", 0)),
	]


func _file_load_json() -> String:
	if not FileAccess.file_exists(SAVE_PATH):
		return ""
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return ""
	var txt := f.get_as_text()
	f.close()
	return txt


func _file_save_json(json_str: String) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(json_str)
	f.close()


func _web_load_json() -> String:
	if not ClassDB.class_exists("JavaScriptBridge"):
		return ""
	var js := "(function(){try{return window.localStorage.getItem('%s') || '';}catch(e){return '';}})()" % WEB_STORAGE_KEY
	var res: Variant = JavaScriptBridge.eval(js, true)
	return str(res) if res != null else ""


func _web_save_json(json_str: String) -> void:
	if not ClassDB.class_exists("JavaScriptBridge"):
		return
	var escaped := JSON.stringify(json_str)
	var js := "(function(){try{window.localStorage.setItem('%s', %s);return true;}catch(e){return false;}})()" % [WEB_STORAGE_KEY, escaped]
	JavaScriptBridge.eval(js, true)

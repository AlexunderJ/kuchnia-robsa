class_name RobsChef
extends Node2D

var _frames: Dictionary = {}
var _sprite: Sprite2D
var _tentacle_lines: Array[Line2D] = []
var _tentacle_timers: Array[float] = []
var _tentacle_targets: Array[Vector2] = []

var home_position: Vector2 = Vector2(270, 540)
var target_position: Vector2 = Vector2(270, 540)
var _is_moving: bool = false
var _idle_return_timer: float = 0.0
var _face_left_at_target: bool = false

var _current_anim: String = "idle"
var _override_anim: String = ""
var _override_timer: float = 0.0
var _frame_idx: int = 0
var _frame_timer: float = 0.0
var is_panicking: bool = false


func _ready() -> void:
	_frames["idle"] = [
		load("res://assets/sprites/robs_idle_0.png"),
		load("res://assets/sprites/robs_idle_1.png"),
		load("res://assets/sprites/robs_idle_2.png"),
		load("res://assets/sprites/robs_idle_3.png"),
		load("res://assets/sprites/robs_idle_4.png"),
		load("res://assets/sprites/robs_idle_5.png"),
	]
	_frames["walk"] = [
		load("res://assets/sprites/robs_walk_0.png"),
		load("res://assets/sprites/robs_walk_1.png"),
		load("res://assets/sprites/robs_walk_2.png"),
		load("res://assets/sprites/robs_walk_3.png"),
	]
	_frames["panic"] = [
		load("res://assets/sprites/robs_panic_0.png"),
		load("res://assets/sprites/robs_panic_1.png"),
	]
	_frames["win"] = [
		load("res://assets/sprites/robs_win_0.png"),
		load("res://assets/sprites/robs_win_1.png"),
		load("res://assets/sprites/robs_win_2.png"),
		load("res://assets/sprites/robs_win_3.png"),
	]
	_frames["fail"] = [
		load("res://assets/sprites/robs_fail_0.png"),
		load("res://assets/sprites/robs_fail_1.png"),
		load("res://assets/sprites/robs_fail_2.png"),
	]

	# 6 dynamic reaching tentacles (drawn behind Robs)
	for i in 6:
		var line := Line2D.new()
		line.width = 7.0
		line.default_color = Color("#d95343")
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.visible = false
		add_child(line)
		_tentacle_lines.append(line)
		_tentacle_timers.append(0.0)
		_tentacle_targets.append(Vector2.ZERO)

	_sprite = Sprite2D.new()
	_sprite.texture = _frames["idle"][0]
	_sprite.scale = Vector2(1.45, 1.45)
	add_child(_sprite)


func dash_to_pot(pot_world_pos: Vector2, pot_idx: int) -> void:
	# Robs zips smoothly along the central aisle beside the pot and fires a tentacle
	var stand_x := 248.0 if pot_world_pos.x < 270.0 else 292.0
	var stand_y := clampf(pot_world_pos.y + 8.0, 412.0, 676.0)
	target_position = Vector2(stand_x, stand_y)
	_face_left_at_target = pot_world_pos.x < stand_x
	_idle_return_timer = 2.0

	if position.distance_to(target_position) > 2.0:
		_is_moving = true
	else:
		position = target_position
		_is_moving = false
		_sprite.flip_h = _face_left_at_target

	reach_tentacle(pot_idx % 6, pot_world_pos)


func reset_to_home() -> void:
	position = home_position
	target_position = home_position
	_is_moving = false
	_idle_return_timer = 0.0
	_override_timer = 0.0
	is_panicking = false
	_sprite.flip_h = false


func reach_tentacle(slot: int, world_target: Vector2) -> void:
	var idx := clampi(slot, 0, 5)
	_tentacle_targets[idx] = world_target
	_tentacle_timers[idx] = 0.28


func celebrate() -> void:
	_override_anim = "win"
	_override_timer = 0.7
	_frame_idx = 0


func react_fail() -> void:
	_override_anim = "fail"
	_override_timer = 0.9
	_frame_idx = 0


func _process(delta: float) -> void:
	if _is_moving:
		var diff := target_position - position
		var dist := diff.length()
		var step := 480.0 * delta
		if dist <= step + 1.5:
			position = target_position
			_is_moving = false
			_sprite.flip_h = _face_left_at_target
		else:
			position += diff.normalized() * step
			if absf(diff.x) > 4.0:
				_sprite.flip_h = diff.x < 0.0
	else:
		# Wait calmly at the pot; after idle timeout, walk back to center once cleanly
		if not is_panicking and _override_timer <= 0.0 and position.distance_to(home_position) > 4.0:
			_idle_return_timer -= delta
			if _idle_return_timer <= 0.0:
				target_position = home_position
				_face_left_at_target = false
				_is_moving = true

	# Choose animation state
	if _override_timer > 0.0:
		_override_timer -= delta
		_set_anim(_override_anim)
	elif is_panicking:
		_set_anim("panic")
	elif _is_moving:
		_set_anim("walk")
	else:
		_set_anim("idle")

	# Advance animation frame
	var fps := 10.0 if (_current_anim == "panic" or _current_anim == "walk") else 6.0
	_frame_timer += delta
	if _frame_timer >= 1.0 / fps:
		_frame_timer = 0.0
		var list: Array = _frames[_current_anim]
		_frame_idx = (_frame_idx + 1) % list.size()
		_sprite.texture = list[_frame_idx]

	# Update 6 reaching tentacles
	for i in 6:
		var line := _tentacle_lines[i]
		if _tentacle_timers[i] > 0.0:
			_tentacle_timers[i] -= delta
			line.visible = true
			var local_end := to_local(_tentacle_targets[i])
			var start := Vector2(-14.0 if local_end.x < 0 else 14.0, 2.0 + float(i - 2) * 3.0)
			var mid := (start + local_end) * 0.5 + Vector2(0, -18.0 + sin(_tentacle_timers[i] * 24.0 + float(i)) * 8.0)
			var extend := clampf(_tentacle_timers[i] / 0.12, 0.0, 1.0)
			var tip := start.lerp(local_end, extend)
			var pts := PackedVector2Array()
			for s in 8:
				var t := float(s) / 7.0
				var q0 := start.lerp(mid, t)
				var q1 := mid.lerp(tip, t)
				pts.append(q0.lerp(q1, t))
			line.points = pts
		else:
			line.visible = false


func _set_anim(anim_name: String) -> void:
	if _current_anim != anim_name:
		_current_anim = anim_name
		_frame_idx = 0
		_frame_timer = 0.0
		_sprite.texture = _frames[_current_anim][0]

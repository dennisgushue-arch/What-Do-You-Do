
extends Node3D

@onready var baseball = $Baseball
@onready var play_result: Label = $CanvasLayer/PlayResult
@onready var throw_button: Button = $CanvasLayer/Button
@onready var first_button: Button = $CanvasLayer/ThrowFirstButton
@onready var next_button: Button = $CanvasLayer/NextPlayButton


var out_at_second = false
var out_at_first = false
var attempted_second = false
var runner_arrived = false
var batter_arrived = false
var play_finished = false
var play_stage = 0
var starting_outs = 2
var scenario_index = 0
var has_runner_on_first = true

var runner_movement: Tween
var batter_movement: Tween


func _ready() -> void:
	scenario_index = int(get_tree().get_meta("scenario_index", 0))
	starting_outs = 2 if scenario_index == 0 else 0
	has_runner_on_first = scenario_index != 2

	play_result.set_anchors_preset(Control.PRESET_TOP_LEFT)
	play_result.position = Vector2(30, 40)
	play_result.size = Vector2(600, 70)
	play_result.visible = true
	play_result.add_theme_font_size_override("font_size", 28)

	first_button.text = "THROW TO FIRST"
	throw_button.text = "THROW TO SECOND"

	first_button.add_theme_font_size_override("font_size", 32)
	throw_button.add_theme_font_size_override("font_size", 32)
	next_button.add_theme_font_size_override("font_size", 32)

	first_button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	first_button.anchor_right = 0.5
	first_button.offset_left = 10
	first_button.offset_right = -5
	first_button.offset_top = -150
	first_button.offset_bottom = -20

	throw_button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	throw_button.anchor_left = 0.5
	throw_button.offset_left = 5
	throw_button.offset_right = -10
	throw_button.offset_top = -150
	throw_button.offset_bottom = -20

	first_button.disabled = true
	throw_button.disabled = true

	next_button.text = "NEXT PLAY"
	next_button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	next_button.offset_left = 10
	next_button.offset_right = -10
	next_button.offset_top = -150
	next_button.offset_bottom = -20
	next_button.disabled = false
	next_button.hide()

	if next_button.pressed.is_connected(_on_first_button_pressed):
		next_button.pressed.disconnect(_on_first_button_pressed)

	if next_button.pressed.is_connected(_on_button_pressed):
		next_button.pressed.disconnect(_on_button_pressed)

	if not next_button.pressed.is_connected(_on_next_play_pressed):
		next_button.pressed.connect(_on_next_play_pressed)

	if first_button.pressed.is_connected(_on_button_pressed):
		first_button.pressed.disconnect(_on_button_pressed)

	if not first_button.pressed.is_connected(_on_first_button_pressed):
		first_button.pressed.connect(_on_first_button_pressed)

	if not throw_button.pressed.is_connected(_on_button_pressed):
		throw_button.pressed.connect(_on_button_pressed)

	$Camera3D.rotation_degrees = Vector3(-8, -135, 0)

	baseball.position = Vector3(0, 0.2, 9)
	baseball.scale = Vector3(0.3,0.3,0.3)


	$RunnerOnFirst.visible = has_runner_on_first

	if has_runner_on_first:
		play_result.text = str(starting_outs) + " OUTS | RUNNER ON FIRST"
	else:
		play_result.text = str(starting_outs) + " OUTS | BASES EMPTY"

	await get_tree().create_timer(3.0).timeout

	play_result.text = "GROUND BALL TO THIRD!"

	var third_base_movement = create_tween()
	third_base_movement.tween_property($ThirdBaseman, "position", Vector3(-9.5, 0, 0.5), 1.8)

	var movement = create_tween()
	movement.tween_property(baseball, "position", Vector3(-9, 0.2, 0.5), 2.0)
	movement.tween_callback(_ball_reached_third)

	if has_runner_on_first:
		runner_movement = create_tween()
		runner_movement.tween_property($RunnerOnFirst, "position", Vector3(0, 0, -10), 3.8)
		runner_movement.finished.connect(_on_runner_reached_second)
	else:
		runner_arrived = true

	batter_movement = create_tween()
	batter_movement.tween_property($BatterRunner, "position", Vector3(10, 0, 0), 4.5)
	batter_movement.finished.connect(_on_batter_reached_first)

	var cover_movement = create_tween()
	cover_movement.tween_property($SecondBaseman, "position", Vector3(0, 0, -10), 1.8)

	var first_base_cover = create_tween()
	first_base_cover.tween_property($FirstBaseman, "position", Vector3(10, 0, 0), 2.2)


func _ball_reached_third() -> void:
	baseball.position = $ThirdBaseman.position + Vector3(0.5, 1.2, 0)

	play_stage = 1
	throw_button.disabled = false
	first_button.disabled = false

	play_result.text = "BALL FIELDED! WHAT DO YOU DO?"


func _on_runner_reached_second() -> void:
	runner_arrived = true
	_check_for_automatic_finish()


func _on_batter_reached_first() -> void:
	batter_arrived = true
	_check_for_automatic_finish()


func _check_for_automatic_finish() -> void:
	if play_finished:
		return

	if play_stage != 1 and play_stage != 2:
		return

	if not batter_arrived:
		return

	if not runner_arrived and not out_at_second:
		return

	if not has_runner_on_first:
		if attempted_second:
			_finish_play(
				"SAFE AT FIRST!",
				"With the bases empty, there is no force out at second. Throw directly to first."
			)
		else:
			_finish_play(
				"SAFE AT FIRST!",
				"Make your throw before the batter reaches first base."
			)
		return

	if out_at_second:
		_finish_play(
			"OUT AT SECOND! SAFE AT FIRST!",
			"You secured the lead runner. A quicker relay might have completed a double play."
		)
	else:
		_finish_play(
			"BOTH RUNNERS SAFE!",
			"Make your decision before the ball is hit. Waiting too long allows the runners to reach their bases."
		)


func _on_button_pressed() -> void:
	if play_stage != 1 or play_finished:
		return

	attempted_second = true

	first_button.disabled = true
	throw_button.disabled = true
	play_stage = 0

	var throw_animation = create_tween()
	throw_animation.tween_property(baseball, "position", Vector3(0, 1.2, -10), 1.0)
	throw_animation.parallel().tween_property($Camera3D, "rotation_degrees:y", -45.0, 0.7)
	throw_animation.tween_callback(_check_second_base_timing)


func _on_first_button_pressed() -> void:
	if play_finished:
		return

	if play_stage != 1 and play_stage != 2:
		return

	var throw_time = 1.2

	if play_stage == 2:
		throw_time = 0.8

	first_button.disabled = true
	throw_button.disabled = true
	play_stage = 0

	var throw_animation = create_tween()
	throw_animation.tween_property(baseball, "position", Vector3(10, 1.2, 0), throw_time)
	throw_animation.parallel().tween_property($Camera3D, "rotation_degrees:y", -90.0, 0.8)
	throw_animation.tween_callback(_check_first_base_timing)


func _check_second_base_timing() -> void:
	var second_base = Vector3(0, 0, -10)
	if not has_runner_on_first:
		play_result.text = "NO FORCE OUT AT SECOND!"
		play_stage = 2
		first_button.disabled = false
		_check_for_automatic_finish()
		return

	var runner_distance = $RunnerOnFirst.position.distance_to(second_base)
	var fielder_distance = $SecondBaseman.position.distance_to(second_base)

	if fielder_distance > 0.75:
		_finish_when_runners_resolved(
			"NO FIELDER COVERING SECOND!",
			"Make sure a teammate is covering the base before throwing."
		)
		return

	elif runner_distance <= 0.35:
		play_result.text = "SAFE AT SECOND!"

	else:
		out_at_second = true
		play_result.text = "OUT AT SECOND!"
		$RunnerOnFirst.visible = false

		if runner_movement != null and runner_movement.is_valid():
			runner_movement.kill()

		if starting_outs == 2:
			_finish_play(
				"THIRD OUT! INNING OVER!",
				"Great decision! With two outs, one force out ends the inning.",
				true
			)
			return

	play_stage = 2
	first_button.disabled = false

	_check_for_automatic_finish()


func _check_first_base_timing() -> void:
	var first_base = Vector3(10, 0, 0)

	var batter_distance = $BatterRunner.position.distance_to(first_base)
	var fielder_distance = $FirstBaseman.position.distance_to(first_base)

	var result = ""
	var coach_tip = ""

	if fielder_distance > 0.75:
		result = "NO FIELDER COVERING FIRST!"
		coach_tip = "Make sure a teammate is covering the base before throwing."

	elif batter_distance <= 0.35:
		if not has_runner_on_first:
			result = "SAFE AT FIRST!"
			if attempted_second:
				coach_tip = "With the bases empty, there is no force out at second. Throw directly to first."
			else:
				coach_tip = "Make your throw before the batter reaches first base."
		elif out_at_second:
			result = "OUT AT SECOND! SAFE AT FIRST!"
			coach_tip = "You secured one out. A quicker relay might have completed a double play."
		else:
			result = "BOTH RUNNERS SAFE!"
			coach_tip = "Make your decision before the ball is hit. Every second counts!"

	else:
		out_at_first = true
		$BatterRunner.visible = false

		if batter_movement != null and batter_movement.is_valid():
			batter_movement.kill()

		if starting_outs == 2:
			_finish_play(
				"THIRD OUT! INNING OVER!",
				"Great job! You secured the final out of the inning.",
				true
			)
			return

		elif not has_runner_on_first:
			result = "OUT AT FIRST!"
			if attempted_second:
				coach_tip = "Good recovery! Next time, throw directly to first."
			else:
				coach_tip = "Excellent decision! With the bases empty, first base is the correct play."

		elif out_at_second:
			result = "DOUBLE PLAY!"
			coach_tip = "Excellent decision! You recorded two outs on one play."

			if starting_outs == 1:
				_finish_play(
					"DOUBLE PLAY! INNING OVER!",
					coach_tip,
					true
				)
				return

		elif attempted_second:
			result = "OUT AT FIRST! SAFE AT SECOND!"
			coach_tip = "Good recovery! You secured an out after missing the force at second."

		else:
			result = "OUT AT FIRST! SAFE AT SECOND!"
			coach_tip = "Good job securing an out. Consider whether a double play was possible."

	_finish_when_runners_resolved(result, coach_tip)


func _finish_when_runners_resolved(result: String, coach_tip: String) -> void:
	play_stage = 0
	first_button.disabled = true
	throw_button.disabled = true

	if has_runner_on_first and not out_at_second and not runner_arrived:
		await runner_movement.finished

	if not out_at_first and not batter_arrived:
		await batter_movement.finished

	_finish_play(result, coach_tip)


func _finish_play(result: String, coach_tip: String, inning_over: bool = false) -> void:
	if play_finished:
		return

	play_finished = true
	play_stage = 0

	first_button.disabled = true
	throw_button.disabled = true

	if inning_over:
		if runner_movement != null and runner_movement.is_valid():
			runner_movement.kill()

		if batter_movement != null and batter_movement.is_valid():
			batter_movement.kill()

	play_result.set_anchors_preset(Control.PRESET_TOP_WIDE)
	play_result.offset_left = 30
	play_result.offset_right = -30
	play_result.offset_top = 40
	play_result.offset_bottom = 220
	play_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	play_result.text = result + "\n\nCOACH'S CORNER\n" + coach_tip

	first_button.hide()
	throw_button.hide()
	next_button.show()


func _on_next_play_pressed() -> void:
	var next_scenario = (scenario_index + 1) % 3
	get_tree().set_meta("scenario_index", next_scenario)
	get_tree().reload_current_scene()

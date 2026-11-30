
extends Node3D

@onready var baseball = $Baseball
@onready var play_result: Label = $CanvasLayer/PlayResult
@onready var throw_button: Button = $CanvasLayer/Button
@onready var first_button: Button = $CanvasLayer/ThrowFirstButton
@onready var next_button: Button = $CanvasLayer/NextPlayButton

var out_at_second = false
var play_stage = 0


func _ready() -> void:
	play_result.set_anchors_preset(Control.PRESET_TOP_LEFT)
	play_result.position = Vector2(30, 40)
	play_result.size = Vector2(600, 70)
	play_result.visible = true
	play_result.text = "GROUND BALL TO THIRD!"
	play_result.add_theme_font_size_override("font_size", 28)

	first_button.text = "THROW TO FIRST"
	throw_button.text = "THROW TO SECOND"

	first_button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	first_button.anchor_right = 0.5
	first_button.offset_left = 10
	first_button.offset_right = -5
	first_button.offset_top = -90
	first_button.offset_bottom = -20

	throw_button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	throw_button.anchor_left = 0.5
	throw_button.offset_left = 5
	throw_button.offset_right = -10
	throw_button.offset_top = -90
	throw_button.offset_bottom = -20

	first_button.disabled = true
	throw_button.disabled = true
	next_button.text = "NEXT PLAY"
	next_button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	next_button.offset_left = 10
	next_button.offset_right = -10
	next_button.offset_top = -90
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

	var third_base_movement = create_tween()
	third_base_movement.tween_property($ThirdBaseman, "position", Vector3(-9.5, 0, 0.5), 1.8)

	var movement = create_tween()
	movement.tween_property(baseball, "position", Vector3(-9, 0.2, 0.5), 2.0)
	movement.tween_callback(_ball_reached_third)

	var runner_movement = create_tween()
	runner_movement.tween_property($RunnerOnFirst, "position", Vector3(0, 0, -10), 3.8)

	var batter_movement = create_tween()
	batter_movement.tween_property($BatterRunner, "position", Vector3(10, 0, 0), 4.5)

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


func _on_button_pressed() -> void:
	if play_stage != 1:
		return

	first_button.disabled = true
	throw_button.disabled = true
	play_stage = 0

	var throw_animation = create_tween()
	throw_animation.tween_property(baseball, "position", Vector3(0, 1.2, -10), 1.0)
	throw_animation.parallel().tween_property($Camera3D, "rotation_degrees:y", -45.0, 0.7)
	throw_animation.tween_callback(_check_second_base_timing)


func _on_first_button_pressed() -> void:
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

	var runner_distance = $RunnerOnFirst.position.distance_to(second_base)
	var fielder_distance = $SecondBaseman.position.distance_to(second_base)

	if fielder_distance > 0.75:
		play_result.text = "NO FIELDER COVERING SECOND!"
		return

	elif runner_distance <= 0.35:
		play_result.text = "SAFE AT SECOND!"

	else:
		out_at_second = true
		play_result.text = "OUT AT SECOND!"
		$RunnerOnFirst.visible = false

	play_stage = 2
	first_button.disabled = false



func _check_first_base_timing() -> void:
	var first_base = Vector3(10, 0, 0)

	var batter_distance = $BatterRunner.position.distance_to(first_base)
	var fielder_distance = $FirstBaseman.position.distance_to(first_base)

	var coach_tip = ""

	if fielder_distance > 0.75:
		play_result.text = "NO FIELDER COVERING FIRST!"
		coach_tip = "Always make sure a teammate is covering the base before throwing."

	elif batter_distance <= 0.35:
		play_result.text = "SAFE AT FIRST!"

		if out_at_second:
			coach_tip = "You got the lead runner! A quicker relay could turn a double play."
		else:
			coach_tip = "Know where you want to throw before the ball is hit. Every second counts!"

	else:
		$BatterRunner.visible = false

		if out_at_second:
			play_result.text = "DOUBLE PLAY!"
			coach_tip = "Excellent decision! You used the force at second to create two outs."
		else:
			play_result.text = "OUT AT FIRST!"
			coach_tip = "Good job securing an out. Always consider whether a double play is possible."

	first_button.disabled = true
	throw_button.disabled = true
	play_stage = 0

	play_result.set_anchors_preset(Control.PRESET_TOP_WIDE)
	play_result.offset_left = 30
	play_result.offset_right = -30
	play_result.offset_top = 40
	play_result.offset_bottom = 220
	play_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	
	play_result.text += "\n\nCOACH'S CORNER\n" + coach_tip

	first_button.hide()
	throw_button.hide()
	next_button.show()


func _on_next_play_pressed() -> void:
	get_tree().reload_current_scene()

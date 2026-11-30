
extends Node3D

@onready var baseball = $Baseball
@onready var play_result: Label = $CanvasLayer/PlayResult

var out_at_second = false


func _ready():

	play_result.set_anchors_preset(Control.PRESET_TOP_LEFT)
	play_result.position = Vector2(30, 40)
	play_result.size = Vector2(600, 70)
	play_result.visible = true
	play_result.text = "TEST MESSAGE"
	play_result.add_theme_font_size_override("font_size", 28)
	
	$Camera3D.rotation_degrees = Vector3(-8.0, -135.0, 0.0)

	# Start the baseball near home plate.
	baseball.position = Vector3(0, 0.2, 9)

	# Move the baseball toward third base.
	var movement = create_tween()

	movement.tween_property(
		baseball,
		"position",
		Vector3(-9, 0.2, 0.5),
		2.0
	)

	movement.tween_interval(0.2)
	movement.tween_property($Camera3D, "rotation_degrees:y", -45.0, 0.7)

	var runner_movement = create_tween()
	runner_movement.tween_property($RunnerOnFirst, "position", Vector3(0, 0, -10), 3.8)
	
	var batter_movement = create_tween()
	batter_movement.tween_property($BatterRunner, "position", Vector3(10, 0, 0), 4.5)

	var cover_movement = create_tween()
	
	cover_movement.tween_property($SecondBaseman, "position", Vector3(0, 0, -10), 1.8)
	
	var first_base_cover = create_tween()
	first_base_cover.tween_property($FirstBaseman, "position", Vector3(10, 0, 0), 2.2)







	
	var second_base = Vector3(0, 0, -10)

	var runner_distance = $RunnerOnFirst.position.distance_to(second_base)
	var fielder_distance = $SecondBaseman.position.distance_to(second_base)

	if fielder_distance > 0.75:
		play_result.text = "NO FIELDER COVERING SECOND!"
	elif runner_distance <= 0.35:
		play_result.text = "SAFE AT SECOND!"
	else:
		play_result.text = "THROW BEAT RUNNER! CATCH NEEDED!"

func _on_button_pressed() -> void:
	# Wait until the ground ball reaches third base.
	if baseball.position.distance_to(Vector3(-9, 0.2, 0.5)) > 0.1:
		return

	# Prevent multiple throws.
	$CanvasLayer/Button.disabled = true

	# Throw the baseball to second base.
	var throw_animation = create_tween()
	throw_animation.tween_property(
		baseball,
		"position",
		Vector3(0, 0.2, -10),
		1.0
	)
	
	throw_animation.tween_callback(_check_second_base_timing)
	throw_animation.tween_interval(0.25)
	throw_animation.tween_property(baseball, "position", Vector3(10, 0.2, 0), 0.8)
	throw_animation.parallel().tween_property($Camera3D, "rotation_degrees:y", -90.0, 0.8)
	
	throw_animation.tween_callback(_check_first_base_timing)




func _check_second_base_timing() -> void:
	var second_base = Vector3(0, 0, -10)

	var runner_distance = $RunnerOnFirst.position.distance_to(second_base)
	var fielder_distance = $SecondBaseman.position.distance_to(second_base)

	if fielder_distance > 0.75:
		play_result.text = "NO FIELDER COVERING SECOND!"
	elif runner_distance <= 0.35:
		play_result.text = "SAFE AT SECOND!"
	
	
	else:
		out_at_second = true
		play_result.text = "OUT AT SECOND!"
		$RunnerOnFirst.visible = false

		
	
func _check_first_base_timing() -> void:
	var first_base = Vector3(10, 0, 0)

	var batter_distance = $BatterRunner.position.distance_to(first_base)
	var fielder_distance = $FirstBaseman.position.distance_to(first_base)

	if fielder_distance > 0.75:
		play_result.text = "NO FIELDER COVERING FIRST!"
	elif batter_distance <= 0.35:
		play_result.text = "SAFE AT FIRST!"
	else:
		play_result.text = "OUT AT FIRST!"
		$BatterRunner.visible = false
	

	

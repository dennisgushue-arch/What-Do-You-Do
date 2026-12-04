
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
	_load_player_progress()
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

	$Camera3D.position = Vector3(0, 14, 24)
	$Camera3D.fov = 65.0
	$Camera3D.look_at(to_global(Vector3(0, 0, -1)), Vector3.UP)

	baseball.position = Vector3(0, 0.2, 9)
	baseball.scale = Vector3(0.3,0.3,0.3)
	_setup_throw_rings()
	_setup_scoreboard()
	_setup_xp_panel()
	_setup_team_uniforms()


	$RunnerOnFirst.visible = has_runner_on_first

	if has_runner_on_first:
		play_result.text = str(starting_outs) + " OUTS | RUNNER ON FIRST"
	else:
		play_result.text = str(starting_outs) + " OUTS | BASES EMPTY"

	await _pre_pitch_countdown()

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
	batter_movement.tween_property($BatterRunner, "position", Vector3(10, 0, 0), 5.5)
	batter_movement.finished.connect(_on_batter_reached_first)

	var cover_movement = create_tween()
	cover_movement.tween_property($SecondBaseman, "position", Vector3(0, 0, -10.6), 1.8)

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

	if first_decision == "":
		first_decision = "second"

	first_button.disabled = true
	throw_button.disabled = true
	play_stage = 0

	var throw_animation = create_tween()
	throw_animation.tween_property(baseball, "position", Vector3(0, 1.2, -10), 1.0)

	throw_animation.tween_callback(_check_second_base_timing)




func _on_first_button_pressed() -> void:
	if play_finished:
		return

	if play_stage != 1 and play_stage != 2:
		return

	if first_decision == "":
		first_decision = "first"

	var throw_time = 1.2

	if play_stage == 2:
		throw_time = 0.8

	first_button.disabled = true
	throw_button.disabled = true
	play_stage = 0

	var throw_animation = create_tween()
	throw_animation.tween_property(baseball, "position", Vector3(10, 1.2, 0), throw_time)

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

	
	var earned_xp = _award_play_xp()

	play_result.text = result
	play_result.text += "\n+" + str(earned_xp) + " XP"
	play_result.text += " | LEVEL " + str(_player_level())
	play_result.text += " | TOTAL XP: " + str(player_xp)
	play_result.text += "\nCOACH'S CORNER\n" + coach_tip


	first_button.hide()
	throw_button.hide()
	next_button.show()


func _on_next_play_pressed() -> void:
	var next_scenario = (scenario_index + 1) % 3
	get_tree().set_meta("scenario_index", next_scenario)
	get_tree().reload_current_scene()
	
	
func _unhandled_input(event: InputEvent) -> void:
	if play_finished:
		return

	if play_stage != 1 and play_stage != 2:
		return

	var tap_position: Vector2

	if event is InputEventMouseButton:
		if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
			return
		tap_position = event.position

	elif event is InputEventScreenTouch:
		if not event.pressed:
			return
		tap_position = event.position

	else:
		return

	var camera: Camera3D = $Camera3D

	var first_base_position = Vector3(10, 0.15, 0)
	var second_base_position = Vector3(0, 0.15, -10)

	var first_distance: float = INF
	var second_distance: float = INF

	if not camera.is_position_behind(first_base_position):
		var first_screen = camera.unproject_position(first_base_position)
		first_distance = tap_position.distance_to(first_screen)

	if play_stage == 1:
		if not camera.is_position_behind(second_base_position):
			var second_screen = camera.unproject_position(second_base_position)
			second_distance = tap_position.distance_to(second_screen)

	var tap_radius = clampf(get_viewport().get_visible_rect().size.y * 0.08, 40.0, 90.0)

	if first_distance <= tap_radius and first_distance <= second_distance:
		_on_first_button_pressed()
		get_viewport().set_input_as_handled()

	elif second_distance <= tap_radius:
		_on_button_pressed()
		get_viewport().set_input_as_handled()
		
		
var first_throw_ring: MeshInstance3D
var second_throw_ring: MeshInstance3D


func _create_throw_ring(base_position: Vector3) -> MeshInstance3D:
	var ring = MeshInstance3D.new()
	var ring_mesh = TorusMesh.new()

	ring_mesh.inner_radius = 0.85
	ring_mesh.outer_radius = 1.15

	var ring_material = StandardMaterial3D.new()
	ring_material.albedo_color = Color(1.0, 0.85, 0.0)
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	ring.mesh = ring_mesh
	ring.material_override = ring_material

	add_child(ring)
	ring.position = base_position
	ring.visible = false

	return ring


func _setup_throw_rings() -> void:
	first_throw_ring = _create_throw_ring(Vector3(10, 0.3, 0))
	second_throw_ring = _create_throw_ring(Vector3(0, 0.3, -10))



func _process(_delta: float) -> void:
	_move_fielder(_delta)
	_update_scoreboard()
	$CanvasLayer/Button.hide()
	$CanvasLayer/ThrowFirstButton.hide()

	if first_throw_ring == null or second_throw_ring == null:
		return

	first_throw_ring.visible = not play_finished and (play_stage == 1 or play_stage == 2)
	second_throw_ring.visible = not play_finished and play_stage == 1
	
	
var scoreboard: Label


func _setup_scoreboard() -> void:
	scoreboard = Label.new()
	$CanvasLayer.add_child(scoreboard)

	scoreboard.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	scoreboard.offset_left = -300
	scoreboard.offset_right = -15
	scoreboard.offset_top = 15
	scoreboard.offset_bottom = 125

	scoreboard.add_theme_font_size_override("font_size", 24)
	scoreboard.add_theme_color_override("font_color", Color.WHITE)
	scoreboard.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel = StyleBoxFlat.new()
	panel.bg_color = Color(0.04, 0.09, 0.16, 0.95)
	panel.set_corner_radius_all(12)
	panel.set_content_margin_all(12)
	scoreboard.add_theme_stylebox_override("normal", panel)

	_update_scoreboard()


func _update_scoreboard() -> void:
	if scoreboard == null:
		return

	var total_outs = starting_outs

	if out_at_second:
		total_outs += 1

	if out_at_first:
		total_outs += 1

	var bases = ""

	if total_outs < 3:
		if has_runner_on_first and not out_at_second:
			if runner_arrived:
				bases += "2B "
			else:
				bases += "1B "

		if batter_arrived and not out_at_first:
			bases += "1B "

	if bases == "":
		bases = "EMPTY"

	scoreboard.text = "OUTS: " + str(mini(total_outs, 3))
	scoreboard.text += "\nBASES: " + bases
	scoreboard.text += "\nPOSITION: 3B"
	
	


func _pre_pitch_countdown() -> void:
	var situation = play_result.text
	play_stage = 0

	play_result.text = situation + "\nREAD THE SITUATION"

	var ready_button = Button.new()
	ready_button.text = "I'M READY - START PLAY"
	$CanvasLayer.add_child(ready_button)

	ready_button.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ready_button.offset_left = 20
	ready_button.offset_right = -20
	ready_button.offset_top = -120
	ready_button.offset_bottom = -20

	ready_button.add_theme_font_size_override("font_size", 32)

	await ready_button.pressed

	ready_button.hide()
	ready_button.queue_free()

	for count in range(3, 0, -1):
		play_result.text = situation + "\nGET READY: " + str(count)
		await get_tree().create_timer(1.0).timeout

	play_result.text = "PLAY!"
	await get_tree().create_timer(0.5).timeout
	
	
var manual_fielding = false
var fielding_active = false
var player_speed = 5.0


func _move_fielder(delta: float) -> void:
	if not manual_fielding or not fielding_active:
		return

	var direction = Vector3.ZERO

	if Input.is_physical_key_pressed(KEY_W):
		direction.z -= 1
	if Input.is_physical_key_pressed(KEY_S):
		direction.z += 1
	if Input.is_physical_key_pressed(KEY_A):
		direction.x -= 1
	if Input.is_physical_key_pressed(KEY_D):
		direction.x += 1

	if direction.length() > 0:
		$ThirdBaseman.position += direction.normalized() * player_speed * delta

		$ThirdBaseman.position.x = clampf($ThirdBaseman.position.x, -14.0, 14.0)
		$ThirdBaseman.position.z = clampf($ThirdBaseman.position.z, -14.0, 14.0)
		
		
var player_xp: int = 0
var first_decision: String = ""

const XP_PER_LEVEL = 500
const PROGRESS_FILE = "user://player_progress.cfg"


func _load_player_progress() -> void:
	var config = ConfigFile.new()

	if config.load(PROGRESS_FILE) == OK:
		player_xp = maxi(0, int(config.get_value("player", "xp", 0)))


func _save_player_progress() -> void:
	var config = ConfigFile.new()

	config.set_value("player", "xp", player_xp)

	var error = config.save(PROGRESS_FILE)

	if error != OK:
		push_warning("Unable to save player progress.")


func _player_level() -> int:
	return floori(float(player_xp) / XP_PER_LEVEL) + 1


func _award_play_xp() -> int:
	var earned_xp: int = 0

	if first_decision == "first":
		earned_xp = 100

	elif first_decision == "second" and has_runner_on_first:
		earned_xp = 100

	if out_at_first and out_at_second:
		earned_xp += 50

	player_xp += earned_xp
	_save_player_progress()
	_update_xp_panel()

	return earned_xp
	
	
var xp_level_label: Label
var xp_progress_bar: ProgressBar
var xp_reward_label: Label


func _setup_xp_panel() -> void:
	var panel = PanelContainer.new()
	$CanvasLayer.add_child(panel)

	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -300
	panel.offset_right = -15
	panel.offset_top = 140
	panel.offset_bottom = 265
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.09, 0.16, 0.95)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)

	var content = VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(content)

	xp_level_label = Label.new()
	xp_level_label.add_theme_font_size_override("font_size", 22)
	xp_level_label.add_theme_color_override("font_color", Color.GOLD)
	xp_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(xp_level_label)

	xp_progress_bar = ProgressBar.new()
	xp_progress_bar.max_value = XP_PER_LEVEL
	xp_progress_bar.show_percentage = false
	xp_progress_bar.custom_minimum_size = Vector2(0, 18)
	xp_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(xp_progress_bar)

	xp_reward_label = Label.new()
	xp_reward_label.add_theme_font_size_override("font_size", 16)
	xp_reward_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(xp_reward_label)

	_update_xp_panel()


func _update_xp_panel() -> void:
	if xp_level_label == null:
		return

	var level = _player_level()
	var current_xp = player_xp % XP_PER_LEVEL

	xp_level_label.text = "LEVEL " + str(level)
	xp_level_label.text += " | " + str(current_xp) + " / 500 XP"

	xp_progress_bar.value = current_xp

	if level == 1:
		xp_reward_label.text = "NEXT: ALTERNATE UNIFORM"
	elif level == 2:
		xp_reward_label.text = "UNLOCKED: ALTERNATE UNIFORM\nNEXT: CUSTOM CAP"
	elif level == 3:
		xp_reward_label.text = "UNLOCKED: CUSTOM CAP\nNEXT: CUSTOM GLOVE"
	elif level == 4:
		xp_reward_label.text = "UNLOCKED: CUSTOM GLOVE\nNEXT: RARE UNIFORM"
	else:
		xp_reward_label.text = "RARE UNIFORM UNLOCKED"
		
		
func _setup_team_uniforms() -> void:
	for runner in [$RunnerOnFirst, $BatterRunner]:
		var model = runner.get_node_or_null("BaseballPlayer")

		if model != null:
			_apply_offensive_uniform(model)


func _apply_offensive_uniform(node: Node) -> void:
	if str(node.name).begins_with("Glove_"):
		if node is Node3D:
			node.hide()
		return

	if node is MeshInstance3D:
		for surface in range(node.mesh.get_surface_count()) if node.mesh != null else []:
			var original = node.get_active_material(surface)

			if original is StandardMaterial3D:
				var color = original.albedo_color

				if color.b > color.r * 1.5 and color.b > color.g * 1.5:
					var red_material = original.duplicate()
					red_material.albedo_color = Color(0.8, 0.035, 0.06)

					node.set_surface_override_material(surface, red_material)

	for child in node.get_children():
		_apply_offensive_uniform(child)

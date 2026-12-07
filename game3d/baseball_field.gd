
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

	$Camera3D.position = Vector3(0, 24, 34)
	$Camera3D.fov = 75.0
	$Camera3D.look_at(to_global(Vector3(0, 0, -9)), Vector3.UP)

	baseball.position = Vector3(0, 0.2, 9)
	baseball.scale = Vector3(0.3,0.3,0.3)
	_setup_throw_rings()
	_setup_scoreboard()
	_setup_xp_panel()
	_setup_team_uniforms()
	_setup_animated_third_baseman()
	_setup_animated_runners()
	_setup_stadium_field()
	_setup_outfield_stadium()
	_setup_outfielders()
	_setup_battery()
	_setup_dugouts()
	_setup_stadium_seating()
	_setup_dugouts()
	_setup_stadium_seating()
	_setup_electronic_scoreboard()
	_setup_stadium_environment()
	

	$RunnerOnFirst.visible = has_runner_on_first

	if has_runner_on_first:
		play_result.text = str(starting_outs) + " OUTS | RUNNER ON FIRST"
	else:
		play_result.text = str(starting_outs) + " OUTS | BASES EMPTY"

	await _pre_pitch_countdown()

	
	play_result.text = "GROUND BALL TO THIRD!"
	_play_third_base_animation("Run_In_Place", true)

	var third_base_movement = create_tween()
	third_base_movement.tween_property($ThirdBaseman, "position", Vector3(-9.5, 0, 0.5), 1.8)

	var movement = create_tween()
	movement.tween_property(baseball, "position", Vector3(-9, 0.2, 0.5), 2.0)
	movement.tween_callback(_ball_reached_third)

	get_tree().create_timer(1.8).timeout.connect(
		func(): _play_third_base_animation("Field_Ground_Ball")
	)


	
	if has_runner_on_first:
		_start_runner_animation($RunnerOnFirst, Vector3(0, 0, -10))
		runner_movement = create_tween()
		runner_movement.tween_property($RunnerOnFirst, "position", Vector3(0, 0, -10), 3.8)
		runner_movement.finished.connect(_on_runner_reached_second)
	else:
		runner_arrived = true

	_start_runner_animation($BatterRunner, Vector3(10, 0, 0))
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
	_stop_runner_animation($RunnerOnFirst)
	runner_arrived = true
	_check_for_automatic_finish()


func _on_batter_reached_first() -> void:
	_stop_runner_animation($BatterRunner)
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

	
	var windup = _animate_third_base_throw(Vector3(0, 0, -10))

	var throw_animation = create_tween()
	throw_animation.tween_interval(windup)
	throw_animation.tween_property(baseball, "position", Vector3(0, 1.2, -10), 1.0 - windup)
	throw_animation.tween_callback(_check_second_base_timing)





func _on_first_button_pressed() -> void:
	if play_finished:
		return

	if play_stage != 1 and play_stage != 2:
		return

	if first_decision == "":
		first_decision = "first"

	
	var throw_time = 1.2
	var windup = 0.0

	if play_stage == 2:
		throw_time = 0.8
	else:
		windup = _animate_third_base_throw(Vector3(10, 0, 0))

	first_button.disabled = true
	throw_button.disabled = true
	play_stage = 0

	var throw_animation = create_tween()
	throw_animation.tween_interval(windup)
	throw_animation.tween_property(baseball, "position", Vector3(10, 1.2, 0), throw_time - windup)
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
	play_result.offset_right = -330
	play_result.add_theme_font_size_override("font_size", 22)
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
	_update_stadium_display()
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
	await _zoom_to_infield()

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
		
		
func _setup_stadium_field() -> void:
	var stadium = Node3D.new()
	stadium.name = "StadiumDetails"
	add_child(stadium)

	# Striped grass material
	var grass_shader = Shader.new()
	grass_shader.code = """
shader_type spatial;

varying float field_z;

uniform vec4 dark_grass : source_color =
	vec4(0.12, 0.40, 0.17, 1.0);

uniform vec4 light_grass : source_color =
	vec4(0.19, 0.53, 0.24, 1.0);

void vertex() {
	field_z = (MODEL_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	float stripe = mod(floor(field_z / 4.0), 2.0);
	ALBEDO = mix(dark_grass.rgb, light_grass.rgb, stripe);
	ROUGHNESS = 1.0;
}
"""

	var grass_material = ShaderMaterial.new()
	grass_material.shader = grass_shader
	$Grass.material_override = grass_material

	# Improved dirt infield
	var dirt_mesh = PlaneMesh.new()
	dirt_mesh.size = Vector2(16.8, 16.8)
	$DirtInfield.mesh = dirt_mesh

	var dirt_material = StandardMaterial3D.new()
	dirt_material.albedo_color = Color(0.64, 0.39, 0.22)
	dirt_material.roughness = 1.0

	$DirtInfield.material_override = dirt_material

	# Grass inside the baseball diamond
	var inner_grass = MeshInstance3D.new()
	var inner_mesh = PlaneMesh.new()
	inner_mesh.size = Vector2(10.6, 10.6)

	inner_grass.mesh = inner_mesh
	inner_grass.material_override = grass_material

	stadium.add_child(inner_grass)

	inner_grass.position = Vector3(0, 0.045, 0)
	inner_grass.rotation.y = deg_to_rad(45)

	# Dirt around home plate
	var home_dirt = MeshInstance3D.new()
	var home_mesh = CylinderMesh.new()

	home_mesh.top_radius = 2.5
	home_mesh.bottom_radius = 2.5
	home_mesh.height = 0.02
	home_mesh.radial_segments = 48

	home_dirt.mesh = home_mesh
	home_dirt.material_override = dirt_material

	stadium.add_child(home_dirt)
	home_dirt.position = Vector3(0, 0.03, 10)

	# White chalk material
	var chalk = StandardMaterial3D.new()
	chalk.albedo_color = Color(0.96, 0.96, 0.92)
	chalk.roughness = 1.0

	# First base foul line
	_stadium_chalk_line(
		stadium,
		Vector2(0, 10),
		Vector2(35, -25),
		0.09,
		chalk
	)

	# Third base foul line
	_stadium_chalk_line(
		stadium,
		Vector2(0, 10),
		Vector2(-35, -25),
		0.09,
		chalk
	)

	# Batter's boxes
	for center_x in [-1.35, 1.35]:
		var left: float = center_x - 0.58
		var right: float = center_x + 0.58

		_stadium_chalk_line(
			stadium, Vector2(left, 8.85),
			Vector2(left, 11.15), 0.07, chalk
		)

		_stadium_chalk_line(
			stadium, Vector2(right, 8.85),
			Vector2(right, 11.15), 0.07, chalk
		)

		_stadium_chalk_line(
			stadium, Vector2(left, 8.85),
			Vector2(right, 8.85), 0.07, chalk
		)

		_stadium_chalk_line(
			stadium, Vector2(left, 11.15),
			Vector2(right, 11.15), 0.07, chalk
		)

	# Pitching rubber
	var rubber = MeshInstance3D.new()
	var rubber_mesh = BoxMesh.new()

	rubber_mesh.size = Vector3(0.65, 0.04, 0.18)

	rubber.mesh = rubber_mesh
	rubber.material_override = chalk

	stadium.add_child(rubber)
	rubber.position = Vector3(0, 0.23, $PitchersMound.position.z)


func _stadium_chalk_line(
	parent: Node3D,
	start_point: Vector2,
	end_point: Vector2,
	line_width: float,
	mat: Material
) -> void:

	var line = MeshInstance3D.new()
	var line_mesh = BoxMesh.new()

	var direction = end_point - start_point
	var midpoint = (start_point + end_point) / 2.0

	line_mesh.size = Vector3(
		line_width,
		0.012,
		direction.length()
	)

	line.mesh = line_mesh
	line.material_override = mat

	parent.add_child(line)

	line.position = Vector3(
		midpoint.x, 0.07, midpoint.y
	)

	line.rotation.y = atan2(
		direction.x, direction.y
	)
	
	
func _setup_outfield_stadium() -> void:
	var stadium = $StadiumDetails

	var wall_material = StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.035, 0.19, 0.12)
	wall_material.roughness = 0.85

	var yellow_material = StandardMaterial3D.new()
	yellow_material.albedo_color = Color(0.98, 0.80, 0.08)

	var track_material = StandardMaterial3D.new()
	track_material.albedo_color = Color(0.49, 0.29, 0.16)
	track_material.roughness = 1.0

	var radius: float = 49.5
	var segments: int = 24
	var wall_height: float = 2.8

	# Build curved outfield wall
	for i in range(segments):
		var angle_a = lerpf(
			-PI / 4.0, PI / 4.0,
			float(i) / segments
		)

		var angle_b = lerpf(
			-PI / 4.0, PI / 4.0,
			float(i + 1) / segments
		)

		var point_a = Vector3(
			sin(angle_a) * radius,
			0,
			10 - cos(angle_a) * radius
		)

		var point_b = Vector3(
			sin(angle_b) * radius,
			0,
			10 - cos(angle_b) * radius
		)

		var direction = point_b - point_a
		var center = (point_a + point_b) / 2.0
		var length = direction.length()
		var rotation_y = atan2(direction.x, direction.z)

		# Green padded wall
		_stadium_box(
			stadium,
			Vector3(0.35, wall_height, length + 0.08),
			center + Vector3(0, wall_height / 2.0, 0),
			rotation_y,
			wall_material
		)

		# Yellow protective fence cap
		_stadium_box(
			stadium,
			Vector3(0.45, 0.15, length + 0.08),
			center + Vector3(0, wall_height + 0.075, 0),
			rotation_y,
			yellow_material
		)

		# Warning track
		var inward = (
			Vector3(0, 0, 10) - center
		).normalized()

		_stadium_box(
			stadium,
			Vector3(3.0, 0.025, length + 0.15),
			center + inward * 1.5 + Vector3(0, 0.025, 0),
			rotation_y,
			track_material
		)

	
	# Yellow foul poles
	for side in [-1, 1]:
		var pole = MeshInstance3D.new()
		var pole_mesh = CylinderMesh.new()

		pole_mesh.top_radius = 0.22
		pole_mesh.bottom_radius = 0.22
		pole_mesh.height = 10.0

		pole.mesh = pole_mesh
		pole.material_override = yellow_material

		stadium.add_child(pole)

		pole.position = Vector3(
			side * 35.0, 5.0, -25.0
		)


	# Decorative distance markers
	for angle in [-0.65, 0.0, 0.65]:
		var marker = Label3D.new()

		marker.text = "200"
		marker.font_size = 160
		marker.pixel_size = 0.008
		marker.modulate = Color.WHITE
		marker.outline_size = 5
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED

		stadium.add_child(marker)

		marker.position = Vector3(
			sin(angle) * 49.0,
			1.65,
			10 - cos(angle) * 49.0
		)


func _stadium_box(
	parent: Node3D,
	dimensions: Vector3,
	location: Vector3,
	rotation_y: float,
	mat: Material
) -> void:

	var object = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()

	box_mesh.size = dimensions

	object.mesh = box_mesh
	object.material_override = mat

	parent.add_child(object)

	object.position = location
	object.rotation.y = rotation_y
	
	
func _setup_outfielders() -> void:
	_create_outfielder(
		"LeftFielder",
		"LF",
		Vector3(-19, 0, -15)
	)

	_create_outfielder(
		"CenterFielder",
		"CF",
		Vector3(0, 0, -28)
	)

	_create_outfielder(
		"RightFielder",
		"RF",
		Vector3(19, 0, -15)
	)


func _create_outfielder(
	player_name: String,
	position_name: String,
	field_position: Vector3
) -> void:

	var player = Node3D.new()
	player.name = player_name

	add_child(player)
	player.position = field_position

	var model = preload("res://BaseballPlayer.glb").instantiate()

	player.add_child(model)

	model.position = Vector3.ZERO
	model.scale = Vector3(1.5, 1.5, 1.5)

	# Position identifier
	var position_label = Label3D.new()

	position_label.text = position_name
	position_label.font_size = 120
	position_label.pixel_size = 0.008
	position_label.modulate = Color.WHITE
	position_label.outline_size = 8

	position_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

	player.add_child(position_label)

	position_label.position = Vector3(0, 3.6, 0)
	
	
func _zoom_to_infield() -> void:
	var camera_tween = create_tween()

	camera_tween.set_trans(Tween.TRANS_SINE)
	camera_tween.set_ease(Tween.EASE_IN_OUT)

	camera_tween.tween_method(
		_update_infield_camera,
		0.0,
		1.0,
		0.8
	)

	await camera_tween.finished


func _update_infield_camera(amount: float) -> void:
	var wide_position = Vector3(0, 24, 34)
	var close_position = Vector3(0, 14, 24)

	var wide_target = Vector3(0, 0, -9)
	var close_target = Vector3(0, 0, -1)

	$Camera3D.position = wide_position.lerp(
		close_position, amount
	)

	$Camera3D.fov = lerpf(
		75.0, 65.0, amount
	)

	var target = wide_target.lerp(
		close_target, amount
	)

	$Camera3D.look_at(
		to_global(target), Vector3.UP
	)
	
	
func _setup_battery() -> void:
	_create_outfielder(
		"Pitcher",
		"P",
		Vector3(0, 0.21, $PitchersMound.position.z)
	)

	_create_outfielder(
		"Catcher",
		"C",
		Vector3(0, 0, 12.2)
	)

	$Catcher.rotation.y = PI
	var catcher_model = $Catcher.get_child(0) as Node3D
	catcher_model.scale = Vector3(1.5, 0.95, 1.5)
	$Catcher.get_child(1).position.y = 2.4
	
	
func _setup_dugouts() -> void:
	var stadium = $StadiumDetails

	var concrete = StandardMaterial3D.new()
	concrete.albedo_color = Color(0.48, 0.49, 0.51)

	var metal = StandardMaterial3D.new()
	metal.albedo_color = Color(0.12, 0.14, 0.17)

	var wood = StandardMaterial3D.new()
	wood.albedo_color = Color(0.48, 0.29, 0.14)

	for side in [-1, 1]:
		var dugout = Node3D.new()
		stadium.add_child(dugout)

		dugout.position = Vector3(side * 14.0, 0, 5)
		dugout.rotation.y = -side * PI / 4.0

		var team_material = StandardMaterial3D.new()

		if side == -1:
			team_material.albedo_color = Color(0.04, 0.20, 0.65)
		else:
			team_material.albedo_color = Color(0.70, 0.05, 0.08)

		# Concrete floor
		_stadium_box(
			dugout,
			Vector3(3.4, 0.18, 9),
			Vector3(0, 0.09, 0),
			0, concrete
		)

		# Back wall
		_stadium_box(
			dugout,
			Vector3(0.18, 2.5, 9),
			Vector3(side * 1.6, 1.25, 0),
			0, concrete
		)

		# Team-colored roof
		_stadium_box(
			dugout,
			Vector3(3.8, 0.18, 9.4),
			Vector3(0, 2.8, 0),
			0, team_material
		)

		# Roof support posts
		for post_z in [-4.2, 0.0, 4.2]:
			_stadium_box(
				dugout,
				Vector3(0.14, 2.8, 0.14),
				Vector3(-side * 1.6, 1.4, post_z),
				0, metal
			)

		# Player bench
		_stadium_box(
			dugout,
			Vector3(0.65, 0.12, 7.8),
			Vector3(side * 1.0, 0.65, 0),
			0, wood
		)

		# Bench supports
		for support_z in [-3.5, 0.0, 3.5]:
			_stadium_box(
				dugout,
				Vector3(0.5, 0.6, 0.15),
				Vector3(side * 1.0, 0.35, support_z),
				0, metal
			)
			
			
func _setup_stadium_seating() -> void:
	var stadium = $StadiumDetails

	var aluminum = StandardMaterial3D.new()
	aluminum.albedo_color = Color(0.62, 0.67, 0.72)
	aluminum.metallic = 0.25

	var support_material = StandardMaterial3D.new()
	support_material.albedo_color = Color(0.23, 0.26, 0.30)

	var light_material = StandardMaterial3D.new()
	light_material.albedo_color = Color(1, 0.96, 0.82)
	light_material.emission_enabled = true
	light_material.emission = Color(1, 0.96, 0.82)
	light_material.emission_energy_multiplier = 0.8

	# Bleachers behind both dugouts
	for side in [-1, 1]:
		var bleachers = Node3D.new()
		stadium.add_child(bleachers)

		bleachers.position = Vector3(
			side * 21.0, 0, 10
		)

		bleachers.rotation.y = -side * PI / 4.0

		for seat_row in range(6):
			var row_height = 0.65 + seat_row * 0.65
			var row_x = side * seat_row * 1.1
			

			# Raised seating platform
			_stadium_box(
				bleachers,
				Vector3(0.8, row_height, 12),
				Vector3(row_x, row_height / 2.0, 0),
				0, support_material
			)

			# Aluminum bench
			_stadium_box(
				bleachers,
				Vector3(0.65, 0.12, 12),
				Vector3(row_x, row_height + 0.15, 0),
				0, aluminum
			)

			# Bench backrest
			_stadium_box(
				bleachers,
				Vector3(0.12, 0.38, 12),
				Vector3(
					row_x + side * 0.3,
					row_height + 0.38,
					0
				),
				0, aluminum
			)

	# Four stadium light towers
	var tower_positions = [
		Vector3(-22, 0, -34),
		Vector3(22, 0, -34),
		Vector3(-18, 0, 14),
		Vector3(18, 0, 14)
	]
	

	for tower_position in tower_positions:
		var tower = Node3D.new()
		stadium.add_child(tower)

		tower.position = tower_position

		# Concrete foundation
		_stadium_box(
			tower,
			Vector3(1.4, 0.3, 1.4),
			Vector3(0, 0.15, 0),
			0, support_material
		)

		# Steel tower
		_stadium_box(
			tower,
			Vector3(0.35, 12, 0.35),
			Vector3(0, 6, 0),
			0, aluminum
		)

		# Light fixture housing
		_stadium_box(
			tower,
			Vector3(3.4, 1.5, 0.35),
			Vector3(0, 12, 0),
			0, support_material
		)

		# Individual floodlights
		for light_row in range(2):
			for light_column in range(4):
				_stadium_box(
					tower,
					Vector3(0.65, 0.55, 0.12),
					Vector3(
						-1.2 + light_column * 0.8,
						11.65 + light_row * 0.7,
						0.24
					),
					0, light_material
				)

		tower.look_at(
			to_global(Vector3(0, 0, 0)),
			Vector3.UP,
			true
		)
		
		
var stadium_display: Label3D


func _setup_electronic_scoreboard() -> void:
	var stadium = $StadiumDetails

	var frame_material = StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.08, 0.20, 0.13)

	var screen_material = StandardMaterial3D.new()
	screen_material.albedo_color = Color(0.015, 0.025, 0.02)

	var steel_material = StandardMaterial3D.new()
	steel_material.albedo_color = Color(0.25, 0.28, 0.30)

	# Scoreboard support columns
	for side in [-1, 1]:
		_stadium_box(
			stadium,
			Vector3(0.5, 7, 0.5),
			Vector3(side * 5.0, 3.5, -43),
			0, steel_material
		)

	# Outer scoreboard frame
	_stadium_box(
		stadium,
		Vector3(15, 7, 0.6),
		Vector3(0, 7.5, -43),
		0, frame_material
	)

	# Electronic screen
	_stadium_box(
		stadium,
		Vector3(14.3, 6.3, 0.15),
		Vector3(0, 7.5, -42.62),
		0, screen_material
	)

	# Game title
	var stadium_title = Label3D.new()
	stadium_title.text = "WHAT DO YOU DO?"
	stadium_title.font_size = 140
	stadium_title.pixel_size = 0.009
	stadium_title.modulate = Color.GOLD
	stadium_title.no_depth_test = false

	stadium.add_child(stadium_title)
	stadium_title.position = Vector3(0, 9.6, -42.48)

	# Live scoreboard information
	stadium_display = Label3D.new()
	stadium_display.font_size = 120
	stadium_display.pixel_size = 0.009
	stadium_display.modulate = Color.WHITE
	stadium_display.outline_size = 4

	stadium.add_child(stadium_display)
	stadium_display.position = Vector3(0, 7.1, -42.48)

	_update_stadium_display()


func _update_stadium_display() -> void:
	if stadium_display == null:
		return

	var total_outs = starting_outs

	if out_at_first:
		total_outs += 1

	if out_at_second:
		total_outs += 1

	total_outs = mini(total_outs, 3)

	var display_text = "OUTS: " + str(total_outs)
	display_text += "\nPOSITION: 3B"

	if total_outs == 3:
		display_text += "\nINNING OVER"

	if stadium_display.text != display_text:
		stadium_display.text = display_text
		
	
func _setup_stadium_environment() -> void:
	var stadium = $StadiumDetails

	# Blue sky
	var world = WorldEnvironment.new()
	var environment = Environment.new()

	var sky = Sky.new()
	var sky_material = ProceduralSkyMaterial.new()

	sky_material.sky_top_color = Color(0.16, 0.44, 0.85)
	sky_material.sky_horizon_color = Color(0.65, 0.82, 0.96)

	sky_material.ground_bottom_color = Color(0.28, 0.35, 0.25)
	sky_material.ground_horizon_color = Color(0.65, 0.82, 0.96)

	sky.sky_material = sky_material

	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.85, 0.90, 1.0)
	environment.ambient_light_energy = 0.45

	world.environment = environment
	add_child(world)

	# Surrounding ground
	var ground_material = StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.20, 0.35, 0.18)

	var surrounding_ground = MeshInstance3D.new()
	var ground_mesh = PlaneMesh.new()

	ground_mesh.size = Vector2(300, 300)

	surrounding_ground.mesh = ground_mesh
	surrounding_ground.material_override = ground_material

	stadium.add_child(surrounding_ground)
	surrounding_ground.position.y = -0.08

	# Distant mountains
	var mountain_material = StandardMaterial3D.new()
	mountain_material.albedo_color = Color(0.32, 0.43, 0.47)

	var rng = RandomNumberGenerator.new()
	rng.seed = 48

	for i in range(12):
		var mountain = MeshInstance3D.new()
		var mountain_mesh = SphereMesh.new()

		mountain.mesh = mountain_mesh
		mountain.material_override = mountain_material

		stadium.add_child(mountain)

		mountain.position = Vector3(
			-110 + i * 20,
			-3,
			-110
		)

		mountain.scale = Vector3(
			rng.randf_range(20, 32),
			rng.randf_range(15, 30),
			rng.randf_range(18, 28)
		)

	# Trees behind the outfield
	var trunk_material = StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.30, 0.17, 0.08)

	var leaf_material = StandardMaterial3D.new()
	leaf_material.albedo_color = Color(0.08, 0.32, 0.12)

	for i in range(18):
		var tree_x = -60.0 + i * 7.0
		var tree_z = rng.randf_range(-65, -52)

		_stadium_box(
			stadium,
			Vector3(0.45, 3.5, 0.45),
			Vector3(tree_x, 1.75, tree_z),
			0,
			trunk_material
		)

		var leaves = MeshInstance3D.new()
		var leaf_mesh = SphereMesh.new()

		leaf_mesh.radial_segments = 12
		leaf_mesh.rings = 6

		leaves.mesh = leaf_mesh
		leaves.material_override = leaf_material

		stadium.add_child(leaves)

		leaves.position = Vector3(
			tree_x, 4.5, tree_z
		)

		leaves.scale = Vector3(4, 6, 4)
		
		
var third_base_animator: AnimationPlayer


func _setup_animated_third_baseman() -> void:
	var old_model = $ThirdBaseman.get_node_or_null(
		"BaseballPlayer"
	) as Node3D

	if old_model == null:
		push_warning("Original player model not found.")
		return

	var animated_model = preload(
		"res://BaseballPlayer_Animated.glb"
	).instantiate() as Node3D

	animated_model.name = "AnimatedPlayer"

	$ThirdBaseman.add_child(animated_model)

	animated_model.transform = old_model.transform

	var animators = animated_model.find_children(
		"*", "AnimationPlayer", true, false
	)

	if animators.is_empty():
		push_warning("AnimationPlayer not found.")
		animated_model.queue_free()
		return

	third_base_animator = animators[0] as AnimationPlayer

	var required = [
		"Defensive_Ready",
		"Run_In_Place",
		"Field_Ground_Ball",
		"Throw_Overhand"
	]

	for animation_name in required:
		if not third_base_animator.has_animation(animation_name):
			push_warning("Missing animation: " + animation_name)
			third_base_animator = null
			animated_model.queue_free()
			return

	old_model.hide()

	_play_third_base_animation("Defensive_Ready", true)


func _play_third_base_animation(
	animation_name: String,
	looping: bool = false
) -> void:

	if third_base_animator == null:
		return

	if not third_base_animator.has_animation(animation_name):
		return

	var animation = third_base_animator.get_animation(
		animation_name
	)

	if looping:
		animation.loop_mode = Animation.LOOP_LINEAR
	else:
		animation.loop_mode = Animation.LOOP_NONE


	var animation_speed: float = 1.0

	if animation_name == "Field_Ground_Ball":
		animation_speed = 2.5

	third_base_animator.play(animation_name, 0.05, animation_speed)
	
	
func _animate_third_base_throw(target: Vector3) -> float:
	if third_base_animator == null:
		return 0.0

	var model = $ThirdBaseman.get_node_or_null("AnimatedPlayer") as Node3D

	if model != null:
		var direction_target = to_global(target)
		direction_target.y = model.global_position.y

		model.look_at(direction_target, Vector3.UP, true)

	third_base_animator.play("Throw_Overhand", 0.04, 3.0)

	return 0.22
	
	
var runner_animators: Dictionary = {}


func _setup_animated_runners() -> void:
	for runner in [$RunnerOnFirst, $BatterRunner]:

		var old_model = runner.get_node_or_null("BaseballPlayer") as Node3D

		if old_model == null:
			continue

		var model = preload("res://BaseballPlayer_Animated.glb").instantiate() as Node3D

		model.name = "AnimatedRunner"
		runner.add_child(model)
		model.transform = old_model.transform

		var animators = model.find_children(
			"*", "AnimationPlayer", true, false
		)

		if animators.is_empty():
			model.queue_free()
			continue

		var animator = animators[0] as AnimationPlayer

		if not animator.has_animation("Run_In_Place"):
			model.queue_free()
			continue

		_apply_offensive_uniform(model)

		animator.get_animation("Run_In_Place").loop_mode = Animation.LOOP_LINEAR

		runner_animators[runner.name] = animator

		old_model.hide()


func _start_runner_animation(runner: Node3D, target: Vector3) -> void:
	if not runner_animators.has(runner.name):
		return

	var model = runner.get_node_or_null("AnimatedRunner") as Node3D

	if model != null:
		var destination = to_global(target)
		destination.y = model.global_position.y

		model.look_at(destination, Vector3.UP, true)

	var animator = runner_animators[runner.name] as AnimationPlayer

	animator.play("Run_In_Place", 0.08, 1.5)


func _stop_runner_animation(runner: Node3D) -> void:
	if runner_animators.has(runner.name):
		var animator = runner_animators[runner.name] as AnimationPlayer
		animator.pause()
		
		
var second_base_animator: AnimationPlayer


func _setup_animated_second_baseman() -> void:
	var old_model = $SecondBaseman.get_node_or_null("BaseballPlayer") as Node3D

	if old_model == null:
		return

	var model = preload("res://BaseballPlayer_Animated.glb").instantiate() as Node3D

	model.name = "AnimatedPlayer"

	$SecondBaseman.add_child(model)
	model.transform = old_model.transform

	var animators = model.find_children(
		"*", "AnimationPlayer", true, false
	)

	if animators.is_empty():
		model.queue_free()
		return

	var animator = animators[0] as AnimationPlayer

	if not animator.has_animation("Throw_Overhand"):
		model.queue_free()
		return

	second_base_animator = animator

	old_model.hide()

	if animator.has_animation("Defensive_Ready"):
		animator.get_animation("Defensive_Ready").loop_mode = Animation.LOOP_LINEAR
		animator.play("Defensive_Ready")


func _animate_second_base_relay() -> float:
	if second_base_animator == null:
		return 0.0

	var model = $SecondBaseman.get_node_or_null("AnimatedPlayer") as Node3D

	if model != null:
		var target = to_global(Vector3(10, 0, 0))
		target.y = model.global_position.y

		model.look_at(target, Vector3.UP, true)

	second_base_animator.get_animation("Throw_Overhand").loop_mode = Animation.LOOP_NONE

	second_base_animator.play("Throw_Overhand", 0.04, 3.0)

	return 0.22




	

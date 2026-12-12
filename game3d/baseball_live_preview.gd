extends Node

# Phase 76: Quick Play session wrapper around verified Phase 75.1 gameplay.
const Scenarios = preload("res://baseball_scenario.gd")
const Runners = preload("res://baseball_runner_manager.gd")
const Rules = preload("res://baseball_rules.gd")
const Tags = preload("res://baseball_tag_rules.gd")
const Advancement = preload("res://baseball_advancement.gd")
const RunScoring = preload("res://baseball_run_scoring.gd")
const Difficulty = preload("res://baseball_difficulty.gd")
const StadiumAudio = preload("res://baseball_audio.gd")
const VisualFeedback = preload("res://baseball_visual_feedback.gd")
const Rewards = preload("res://baseball_decision_rewards.gd")
const RelayRecovery = preload("res://baseball_relay_recovery.gd")
const Cosmetics = preload("res://baseball_cosmetics.gd")
const Locker = preload("res://baseball_locker.gd")
const QuickSession = preload("res://baseball_quick_session.gd")
const VoiceCoach = preload("res://baseball_voice_coach.gd")
const BASE_NAMES = ["", "FIRST BASE", "SECOND BASE", "THIRD BASE", "HOME PLATE"]
const INDEX_KEY = "live_scenario_index"
const Infield = preload("res://baseball_infield_positions.gd")

var field
var ball: Node3D
var fielder: Node3D
var third_baseman: Node3D
var shortstop: Node3D
var shortstop_animator: AnimationPlayer
var shortstop_model: Node3D
var shortstop_start: Vector3
var shortstop_active: bool = false
var defensive_starts: Dictionary = {}
var extra_animators: Dictionary = {}
var fly_buttons: HBoxContainer
var fly_decision: bool = false
var camera: Camera3D
var action_button: Button
var scenario_index: int = 0
var scenario: Dictionary = {}
var state: Dictionary = {}
var plans: Array = []
var runner_nodes: Dictionary = {}
var runner_tweens: Dictionary = {}
var rings: Dictionary = {}
var phase: String = "WAITING"
var result_text: String = ""
var coach_text: String = ""
var relay_from: int = 0
var relay_targets: Array[int] = []
var first_out_text: String = ""
var play_outs: int = 0
var catcher_animator: AnimationPlayer
var catcher_model: Node3D
var scenario_picker: OptionButton
var picker_row: HBoxContainer
var practice_toggle: CheckButton
var target_buttons: HBoxContainer
var runner_pool: Dictionary = {}
var play_generation: int = 0
var hit_started_ms: int = 0
var fielder_start: Vector3
var initial_model_rotations: Dictionary = {}
var practice_timing: bool = true
var tag_drill_toggle: CheckButton
var tag_buttons: HBoxContainer
var tag_drill: bool = false
var advancing_ids: Array[int] = []
var decision_serial: int = 0
var run_score: Dictionary = {}
var message_heading: String = ""
var message_detail: String = ""
var difficulty_level: int = Difficulty.ALL_STAR
var difficulty_picker: OptionButton
var settings_row: HBoxContainer
var bank_button: Button
var runners_paused: bool = false
var stadium_audio: StadiumAudio
var audio_controls: HBoxContainer
var visual_feedback: VisualFeedback
var decisions: Array = []
var mastery: Dictionary = {}
var reward_summary: String = ""
var equipment_locker: Locker
var quick_session: QuickSession
var mode_button: Button
var mode_overlay: Control
var mode_title: Label
var mode_detail: Label
var mode_difficulty: OptionButton
var quick_start_button: Button
var lab_button: Button
var menu_locker_button: Button
var menu_return_button: Button
var voice_coach: VoiceCoach
var coach_controls: HBoxContainer
var coach_toggle: CheckButton
var menu_coach_toggle: CheckButton
var coach_replay: Button
var coach_recap: String = ""
var coach_request: int = 0


func _ready() -> void:
	field = get_parent()
	ball = field.baseball
	third_baseman = field.get_node("ThirdBaseman") as Node3D
	fielder = third_baseman
	_setup_animated_shortstop()
	camera = field.get_node("Camera3D") as Camera3D
	field.play_stage = 0

	fielder_start = fielder.position
	_setup_animated_catcher()
	_setup_extra_defenders()
	Infield.relocate_pitching_battery(field as Node3D)
	for defender_name in Infield.NODES:
		defensive_starts[defender_name] = field.get_node(defender_name).position
		var model = field.get_node(defender_name).get_node_or_null("AnimatedPlayer") as Node3D
		if model != null:
			initial_model_rotations[defender_name] = model.rotation

	# The original HUD tracks only first-base runners; use our own text.
	if field.scoreboard != null:
		field.scoreboard.hide()
	field.first_button.hide()
	field.throw_button.hide()
	field.next_button.hide()

	field.play_result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.play_result.add_theme_font_size_override("font_size", 22)
	field.play_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_setup_targets()

	action_button = Button.new()
	action_button.text = "I'M READY - START PLAY"
	field.get_node("CanvasLayer").add_child(action_button)
	action_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	action_button.offset_left = 20
	action_button.offset_right = -20
	action_button.offset_top = -100
	action_button.offset_bottom = -20
	action_button.add_theme_font_size_override("font_size", 26)
	action_button.pressed.connect(_on_action_button)
	_setup_test_controls()
	stadium_audio = StadiumAudio.new()
	add_child(stadium_audio)
	visual_feedback = VisualFeedback.new()
	add_child(visual_feedback)
	visual_feedback.setup(field.get_node("CanvasLayer") as CanvasLayer)
	_setup_audio_controls()
	mastery = Rewards.load_mastery()
	equipment_locker = Locker.new()
	add_child(equipment_locker)
	equipment_locker.setup(field.get_node("CanvasLayer") as CanvasLayer, field as Node3D, int(field.player_xp))
	var locker_button = Button.new()
	locker_button.text = "LOCKER"
	locker_button.add_theme_font_size_override("font_size", 18)
	settings_row.add_child(locker_button)
	locker_button.pressed.connect(_open_equipment_locker)
	_update_locker_progress()
	voice_coach = VoiceCoach.new()
	add_child(voice_coach)
	_setup_coach_controls()
	_setup_mode_menu()
	_load_scenario(posmod(int(get_tree().get_meta(INDEX_KEY, 0)), Infield.SCENARIO_COUNT))
	_open_mode_menu()


func _setup_test_controls() -> void:
	var canvas: CanvasLayer = field.get_node("CanvasLayer")
	picker_row = HBoxContainer.new()
	canvas.add_child(picker_row)
	picker_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	picker_row.offset_left = 20
	picker_row.offset_right = -20
	picker_row.offset_top = -160
	picker_row.offset_bottom = -110
	scenario_picker = OptionButton.new()
	scenario_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scenario_picker.add_theme_font_size_override("font_size", 18)
	for index in range(Infield.SCENARIO_COUNT):
		var outs: int = Infield.out_count(index)
		scenario_picker.add_item("%d: %s | %d OUTS | %s" % [index + 1, Infield.position_code(index), outs, Scenarios.describe_runners(Infield.runner_mask(index))])
	picker_row.add_child(scenario_picker)
	scenario_picker.item_selected.connect(_select_scenario)
	practice_toggle = CheckButton.new()
	practice_toggle.text = "Practice timing"
	practice_toggle.button_pressed = false
	practice_toggle.tooltip_text = "Debug timing: uses the verified Phase 70 runner speeds."
	practice_toggle.add_theme_font_size_override("font_size", 18)
	picker_row.add_child(practice_toggle)
	mode_button = Button.new()
	mode_button.text = "MODES"
	mode_button.pressed.connect(_on_mode_button)
	picker_row.add_child(mode_button)
	target_buttons = HBoxContainer.new()
	canvas.add_child(target_buttons)
	target_buttons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	target_buttons.offset_left = 20
	target_buttons.offset_right = -20
	target_buttons.offset_top = -100
	target_buttons.offset_bottom = -20
	for base in range(1, 5):
		var button = Button.new()
		button.text = ["", "FIRST", "SECOND", "STEP ON THIRD", "HOME"][base]
		button.add_theme_font_size_override("font_size", 20)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_make_play.bind(base))
		target_buttons.add_child(button)
	target_buttons.hide()
	# Use the existing settings-row space instead of covering more of the field.
	settings_row = HBoxContainer.new()
	canvas.add_child(settings_row)
	settings_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	settings_row.offset_left = 20
	settings_row.offset_right = -20
	settings_row.offset_top = -218
	settings_row.offset_bottom = -170
	difficulty_picker = OptionButton.new()
	difficulty_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	difficulty_picker.add_theme_font_size_override("font_size", 18)
	for level in range(3):
		difficulty_picker.add_item(Difficulty.display_name(level))
	difficulty_picker.select(difficulty_level)
	settings_row.add_child(difficulty_picker)
	difficulty_picker.item_selected.connect(_select_difficulty)
	tag_drill_toggle = CheckButton.new()
	tag_drill_toggle.text = "Tag drills"
	tag_drill_toggle.tooltip_text = "Allow optional runners to advance for tag practice."
	tag_drill_toggle.add_theme_font_size_override("font_size", 18)
	settings_row.add_child(tag_drill_toggle)
	bank_button = Button.new()
	bank_button.text = "FINISH PLAY"
	bank_button.tooltip_text = "Keep the outs already recorded and let the runners finish."
	canvas.add_child(bank_button)
	bank_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bank_button.offset_left = 20
	bank_button.offset_right = -20
	bank_button.offset_top = -218
	bank_button.offset_bottom = -170
	bank_button.add_theme_font_size_override("font_size", 18)
	bank_button.pressed.connect(_bank_play)
	bank_button.hide()
	tag_buttons = HBoxContainer.new()
	canvas.add_child(tag_buttons)
	tag_buttons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tag_buttons.offset_left = 20
	tag_buttons.offset_right = -20
	tag_buttons.offset_top = -160
	tag_buttons.offset_bottom = -110
	for base in range(1, 5):
		var tag_button = Button.new()
		tag_button.text = ["", "TAG FIRST", "TAG SECOND", "TAG THIRD", "TAG HOME"][base]
		tag_button.add_theme_font_size_override("font_size", 18)
		tag_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_button.pressed.connect(_make_play.bind(base, true))
		tag_buttons.add_child(tag_button)
	tag_buttons.hide()
	fly_buttons = HBoxContainer.new()
	canvas.add_child(fly_buttons)
	fly_buttons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fly_buttons.offset_left = 20
	fly_buttons.offset_right = -20
	fly_buttons.offset_top = -100
	fly_buttons.offset_bottom = -20
	for catch_now in [true, false]:
		var choice = Button.new()
		choice.text = "CATCH IN AIR" if catch_now else "PLAY ON BOUNCE"
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.add_theme_font_size_override("font_size", 24)
		choice.pressed.connect(_resolve_fly_choice.bind(catch_now))
		fly_buttons.add_child(choice)
	fly_buttons.hide()


func _select_difficulty(index: int) -> void:
	if quick_session != null or (equipment_locker != null and equipment_locker.is_open()):
		return
	if phase != "WAITING" and phase != "DONE":
		return
	difficulty_level = index
	if phase == "WAITING":
		_show_message(Infield.hit_heading(scenario_index), Difficulty.description(difficulty_level))
	else:
		_show_message(message_heading, message_detail)


func _select_scenario(index: int) -> void:
	if quick_session != null:
		return
	if equipment_locker != null and equipment_locker.is_open():
		return
	if phase == "WAITING" or phase == "DONE":
		_load_scenario(index)


func _load_scenario(index: int) -> void:
	_cancel_coach()
	coach_recap = ""
	coach_controls.hide()
	visual_feedback.reset()
	decisions.clear()
	reward_summary = ""
	play_generation += 1
	for id in runner_tweens.keys():
		var movement: Tween = runner_tweens[id]
		if movement.is_valid():
			movement.kill()
		field._stop_runner_animation(runner_nodes[id])
	runner_tweens.clear()
	phase = "WAITING"
	fly_decision = false
	fly_buttons.hide()
	runners_paused = false
	relay_from = 0
	relay_targets.clear()
	first_out_text = ""
	play_outs = 0
	result_text = ""
	coach_text = ""
	hit_started_ms = 0
	scenario_index = posmod(index, Infield.SCENARIO_COUNT)
	shortstop_active = Infield.is_shortstop(scenario_index)
	fielder = field.get_node(Infield.node_name(scenario_index)) as Node3D
	get_tree().set_meta(INDEX_KEY, scenario_index)
	var outs: int = Infield.out_count(scenario_index)
	var mask: int = Infield.runner_mask(scenario_index)
	scenario = Scenarios.create_ground_ball(outs, mask)
	state = Rules.create_play_state(outs, mask)
	run_score = RunScoring.create_score()
	plans = Runners.create_runner_plan(mask)
	field.starting_outs = outs
	field.play_stage = 0
	for name in defensive_starts.keys():
		field.get_node(name).position = defensive_starts[name]
	_reset_extra_animations()
	# Reset defenders displaced by a previous tag.
	field.get_node("FirstBaseman").position = Vector3(10, 0, 0)
	field.get_node("SecondBaseman").position = Infield.SECOND_BASE_START
	field.get_node("Catcher").position = Vector3(0, 0, 10.6)
	tag_drill = false
	advancing_ids.clear()
	third_baseman.position = fielder_start
	shortstop.position = shortstop_start
	for defender_name in initial_model_rotations.keys():
		var model = field.get_node(defender_name).get_node_or_null("AnimatedPlayer") as Node3D
		if model != null:
			model.rotation = initial_model_rotations[defender_name]
	field._play_third_base_animation("Defensive_Ready", true)
	_play_shortstop_animation("Defensive_Ready", true)
	if field.second_base_animator != null:
		var animator: AnimationPlayer = field.second_base_animator
		if animator.has_animation("Defensive_Ready"):
			animator.play("Defensive_Ready", 0.08)
	_catcher_ready()
	field._update_infield_camera(0.0)
	_setup_runners()
	ball.position = Vector3(0, 0.2, 10)
	_show_targets(false)
	scenario_picker.select(scenario_index)
	_show_idle_controls()
	action_button.text = "I'M READY - START PLAY"
	action_button.show()
	var introduction: String = Difficulty.description(difficulty_level)
	if Infield.is_fly(scenario_index):
		introduction += "\nCatchable fly ball. Bases empty."
	if quick_session != null and QuickSession.uses_tag_drill(scenario_index):
		introduction += "\nTag play: runners may advance voluntarily. Use TAG buttons when needed."
	_show_message(Infield.hit_heading(scenario_index), introduction)
	print("[PLAY71] LOAD scenario=", scenario_index + 1, " outs=", outs, " mask=", mask)


func _elapsed() -> float:
	return float(Time.get_ticks_msec() - hit_started_ms) / 1000.0 if hit_started_ms > 0 else 0.0


func _setup_runners() -> void:
	field.get_node("RunnerOnFirst").hide()
	field.get_node("BatterRunner").hide()
	for id in runner_pool.keys():
		var old_runner: Node3D = runner_pool[id]
		field._stop_runner_animation(old_runner)
		old_runner.hide()
	runner_nodes.clear()

	for plan in plans:
		var id: int = plan["starting_base"]
		var runner: Node3D
		if id == 0:
			runner = field.get_node("BatterRunner") as Node3D
		elif id == 1:
			runner = field.get_node("RunnerOnFirst") as Node3D
		else:
			if not runner_pool.has(id):
				runner_pool[id] = _create_runner(id)
			runner = runner_pool[id]

		field._stop_runner_animation(runner)
		runner.position = plan["start_position"] + (Vector3(-1.5, 0, 0) if id == 0 else Vector3.ZERO)
		runner.show()
		runner_nodes[id] = runner


func _create_runner(id: int) -> Node3D:
	var runner = Node3D.new()
	runner.name = "LiveRunner_" + str(id)
	field.add_child(runner)

	var model = preload("res://BaseballPlayer_Animated.glb").instantiate() as Node3D
	model.name = "AnimatedRunner"
	runner.add_child(model)
	model.scale = Vector3(1.5, 1.5, 1.5)
	field._apply_offensive_uniform(model)

	var animators = model.find_children("*", "AnimationPlayer", true, false)
	if not animators.is_empty():
		var animator = animators[0] as AnimationPlayer
		if animator.has_animation("Run_In_Place"):
			animator.get_animation("Run_In_Place").loop_mode = Animation.LOOP_LINEAR
			field.runner_animators[runner.name] = animator
	return runner


func _setup_animated_shortstop() -> void:
	shortstop = field.get_node_or_null("Shortstop") as Node3D
	if shortstop == null:
		shortstop = Node3D.new()
		shortstop.name = "Shortstop"
		field.add_child(shortstop)
	shortstop.position = Infield.SHORTSTOP_START
	shortstop_start = shortstop.position
	var old_model: Node3D = null
	for child in shortstop.get_children():
		if child is Node3D and not child is Label3D and child.visible and not child is CSGShape3D:
			old_model = child as Node3D
			break
	shortstop_model = shortstop.get_node_or_null("AnimatedPlayer") as Node3D
	if shortstop_model == null:
		shortstop_model = preload("res://BaseballPlayer_Animated.glb").instantiate() as Node3D
		shortstop_model.name = "AnimatedPlayer"
		shortstop.add_child(shortstop_model)
		if old_model != null:
			shortstop_model.transform = old_model.transform
		shortstop_model.scale = Vector3(1.5, 1.5, 1.5)
	var animators: Array[Node] = shortstop_model.find_children("*", "AnimationPlayer", true, false)
	if not animators.is_empty():
		shortstop_animator = animators[0] as AnimationPlayer
	if old_model != null and old_model != shortstop_model:
		old_model.hide()
	_play_shortstop_animation("Defensive_Ready", true)


func _play_shortstop_animation(animation: String, looping: bool = false, speed: float = 1.0) -> void:
	if shortstop_animator == null or not shortstop_animator.has_animation(animation):
		return
	shortstop_animator.get_animation(animation).loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	shortstop_animator.play(animation, 0.08, speed)


func _play_active_animation(animation: String, looping: bool = false) -> void:
	if shortstop_active:
		_play_shortstop_animation(animation, looping, 2.5 if animation == "Field_Ground_Ball" else 1.0)
	elif fielder == third_baseman:
		field._play_third_base_animation(animation, looping)
	else:
		_play_defender_animation(fielder, animation, looping, 2.5 if animation == "Field_Ground_Ball" else 1.0)


func _setup_extra_defenders() -> void:
	# Reuse animated assets for all remaining defenders. Existing 3B/SS/2B/C
	# models stay intact. Only hide old meshes once a replacement is usable.
	for name in ["FirstBaseman", "Pitcher", "LeftFielder", "CenterFielder", "RightFielder"]:
		var defender: Node3D = field.get_node(name) as Node3D
		var model: Node3D = defender.get_node_or_null("AnimatedPlayer") as Node3D
		if model == null:
			var old_model: Node3D = null
			for child in defender.get_children():
				if child is Node3D and not child is Label3D and child.visible and not child is CSGShape3D:
					old_model = child as Node3D
					break
			model = preload("res://BaseballPlayer_Animated.glb").instantiate() as Node3D
			model.name = "AnimatedPlayer"
			defender.add_child(model)
			if old_model != null:
				model.transform = old_model.transform
			model.scale = Vector3(1.5, 1.5, 1.5)
			if model.find_children("*", "AnimationPlayer", true, false).is_empty():
				model.queue_free()
				continue
			if old_model != null:
				old_model.hide()
		var animators: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
		if not animators.is_empty():
			extra_animators[name] = animators[0]
	_reset_extra_animations()


func _play_defender_animation(defender: Node3D, animation: String, looping: bool = false, speed: float = 1.0) -> void:
	var animator: AnimationPlayer = null
	if defender == field.get_node("SecondBaseman"):
		animator = field.second_base_animator
	elif defender == field.get_node("Catcher"):
		animator = catcher_animator
	else:
		animator = extra_animators.get(String(defender.name)) as AnimationPlayer
	if animator != null and animator.has_animation(animation):
		animator.get_animation(animation).loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
		animator.play(animation, 0.08, speed)


func _reset_extra_animations() -> void:
	for name in extra_animators.keys():
		_play_defender_animation(field.get_node(name) as Node3D, "Defensive_Ready", true)


func _face_defender(defender: Node3D, target: Vector3) -> void:
	var model: Node3D = defender.get_node_or_null("AnimatedPlayer") as Node3D
	if model == null:
		return
	var destination: Vector3 = field.to_global(target)
	destination.y = model.global_position.y
	if model.global_position.distance_to(destination) > 0.001:
		var old_scale: Vector3 = model.scale
		model.look_at(destination, Vector3.UP, true)
		model.scale = old_scale


func _face_shortstop(target: Vector3) -> void:
	if shortstop_model == null:
		return
	var destination: Vector3 = field.to_global(target)
	destination.y = shortstop_model.global_position.y
	if shortstop_model.global_position.distance_to(destination) > 0.001:
		var old_scale: Vector3 = shortstop_model.scale
		shortstop_model.look_at(destination, Vector3.UP, true)
		shortstop_model.scale = old_scale


func _setup_animated_catcher() -> void:
	var catcher: Node3D = field.get_node("Catcher") as Node3D
	var old_model: Node3D = catcher.get_child(0) as Node3D
	if old_model == null:
		return
	var model = preload("res://BaseballPlayer_Animated.glb").instantiate() as Node3D
	model.name = "AnimatedPlayer"
	catcher.add_child(model)
	model.transform = old_model.transform
	model.scale = Vector3(1.5, 1.5, 1.5)
	var animators = model.find_children("*", "AnimationPlayer", true, false)
	if animators.is_empty():
		model.queue_free()
		return
	var animator = animators[0] as AnimationPlayer
	if not animator.has_animation("Throw_Overhand") or not animator.has_animation("Defensive_Ready"):
		model.queue_free()
		return
	catcher_model = model
	catcher_animator = animator
	old_model.hide()
	if catcher.get_child_count() > 1 and catcher.get_child(1) is Label3D:
		catcher.get_child(1).position.y = 3.6
	_catcher_ready()


func _catcher_ready() -> void:
	if catcher_animator == null:
		return
	catcher_animator.get_animation("Defensive_Ready").loop_mode = Animation.LOOP_LINEAR
	catcher_animator.play("Defensive_Ready", 0.08)


func _animate_relay_throw(from_base: int, target: Vector3) -> float:
	if from_base == 0 and shortstop_active:
		_face_shortstop(target)
		_play_shortstop_animation("Throw_Overhand", false, 3.0)
		return 0.22
	if from_base == 0 and fielder != third_baseman:
		_face_defender(fielder, target)
		_play_defender_animation(fielder, "Throw_Overhand", false, 3.0)
		return 0.22
	if from_base == 1:
		var first: Node3D = _defender_at_base(1)
		_face_defender(first, target)
		_play_defender_animation(first, "Throw_Overhand", false, 3.0)
		return 0.22
	if from_base == 2:
		if target == Runners.get_runner_position(1):
			return field._animate_second_base_relay()
		var animator: AnimationPlayer = field.second_base_animator
		var model = field.get_node("SecondBaseman").get_node_or_null("AnimatedPlayer") as Node3D
		if animator == null or model == null:
			return 0.0
		var destination: Vector3 = field.to_global(target)
		destination.y = model.global_position.y
		var old_scale: Vector3 = model.scale
		model.look_at(destination, Vector3.UP, true)
		model.scale = old_scale
		animator.get_animation("Throw_Overhand").loop_mode = Animation.LOOP_NONE
		animator.play("Throw_Overhand", 0.04, 3.0)
		return 0.22
	if from_base == 4:
		if catcher_animator == null:
			return 0.0
		var destination: Vector3 = field.to_global(target)
		destination.y = catcher_model.global_position.y
		var old_scale: Vector3 = catcher_model.scale
		catcher_model.look_at(destination, Vector3.UP, true)
		catcher_model.scale = old_scale
		catcher_animator.get_animation("Throw_Overhand").loop_mode = Animation.LOOP_NONE
		catcher_animator.play("Throw_Overhand", 0.04, 3.0)
		return 0.22
	return field._animate_third_base_throw(target)


func _setup_targets() -> void:
	# For this test, teammates are already covering their bases.
	field.get_node("FirstBaseman").position = Vector3(10, 0, 0)
	field.get_node("SecondBaseman").position = Infield.SECOND_BASE_START
	field.get_node("Catcher").position = Vector3(0, 0, 10.6)
	for base in range(1, 5):
		var target: Vector3 = Runners.get_runner_position(base)
		var ring: MeshInstance3D = field._create_throw_ring(target + Vector3(0, 0.3, 0))
		ring.hide()
		rings[base] = ring


func _show_targets(visible_now: bool) -> void:
	if bank_button != null:
		bank_button.visible = visible_now and relay_from != 0
	for base in rings.keys():
		var ring: MeshInstance3D = rings[base]
		ring.visible = visible_now and _target_allowed(base) and Difficulty.show_rings(difficulty_level)
	if target_buttons != null:
		target_buttons.visible = visible_now
		for base in range(1, 5):
			var button = target_buttons.get_child(base - 1) as Button
			button.visible = _target_allowed(base)
			button.text = ["", "FIRST", "SECOND", "THIRD", "HOME"][base]
			if Infield.self_touch(scenario_index, base, relay_from):
				button.text = "STEP ON " + button.text
	if tag_buttons != null:
		tag_buttons.visible = visible_now and tag_drill
		for base in range(1, 5):
			var button = tag_buttons.get_child(base - 1) as Button
			button.visible = _target_allowed(base)


func _remaining_targets() -> Array[int]:
	var available: Array[int] = Rules.get_available_base_outs(state)
	if tag_drill:
		for id in advancing_ids:
			if runner_tweens.has(id) and state["runners"][id]["status"] == "ACTIVE" and not available.has(id + 1):
				available.append(id + 1)
		available.sort()
	return available


# Keep an arrived runner selectable briefly in practice so a late tag
# produces SAFE instead of silently ending the drill.
func _followup_targets() -> Array[int]:
	var available: Array[int] = _remaining_targets()
	if tag_drill and practice_timing:
		for id in advancing_ids:
			if state["runners"][id]["status"] == "SAFE" and not available.has(id + 1):
				available.append(id + 1)
		available.sort()
	return available


func _target_allowed(base: int) -> bool:
	return base >= 1 and base <= 4 and (relay_from == 0 or relay_targets.has(base))


func _relay_prompt() -> String:
	if not Difficulty.show_relay_hint(difficulty_level):
		return "Choose your next play or finish the play."
	var names: PackedStringArray = []
	for base in relay_targets:
		names.append(BASE_NAMES[base])
	var goal: String = "triple play" if play_outs == 2 else "double play"
	if tag_drill:
		return "Choose " + " or ".join(names) + ". Use the TAG row to attempt a tag."
	if play_outs == 0:
		return "Choose " + " or ".join(names) + " to try to record an out."
	return "Choose " + " or ".join(names) + " for the " + goal + "!"


func _show_message(heading: String, detail: String = "") -> void:
	message_heading = heading
	message_detail = detail
	var heading_prefix: String = "LAB 78B.1 | %s | SITUATION %d / %d" % [Difficulty.display_name(difficulty_level), scenario_index + 1, Infield.SCENARIO_COUNT]
	if quick_session != null:
		var play_number: int = mini(QuickSession.PLAY_COUNT, quick_session.completed + (0 if phase == "DONE" else 1))
		heading_prefix = "QUICK PLAY | %s | PLAY %d / %d" % [Difficulty.display_name(difficulty_level), play_number, QuickSession.PLAY_COUNT]
	field.play_result.text = "%s | %d OUTS\nFIELDING: %s | START: %s\n%s" % [heading_prefix, state["outs"], Infield.position_code(scenario_index), Scenarios.describe_runners(scenario["runner_mask"]), heading]
	if not detail.is_empty():
		field.play_result.text += "\n" + detail
	if phase == "DECISION" and not Infield.is_fly(scenario_index) and Difficulty.pause_decisions(difficulty_level):
		var force_names: PackedStringArray = []
		for base in Rules.get_available_base_outs(state):
			force_names.append(BASE_NAMES[base])
		var force_hint: String = ", ".join(force_names) if not force_names.is_empty() else "none"
		field.play_result.text += "\nROOKIE: RUNNERS PAUSED | Base-touch outs: " + force_hint
	if phase == "DONE":
		field.play_result.text += "\n" + VisualFeedback.summary_detail(
			play_outs, RunScoring.get_runs(run_score), state["inning_over"]
		)
		if not reward_summary.is_empty():
			field.play_result.text += "\n" + reward_summary
	elif run_score.get("home_crossed", false):
		field.play_result.text += "\nHOME CROSSED: 1 (PENDING)"


func _on_action_button() -> void:
	if equipment_locker != null and equipment_locker.is_open():
		return
	if mode_overlay != null and mode_overlay.visible:
		return
	if phase == "WAITING":
		_start_play()
	elif phase == "DONE":
		if quick_session == null:
			_load_scenario((scenario_index + 1) % Infield.SCENARIO_COUNT)
		elif quick_session.is_complete():
			_show_session_summary()
		else:
			_load_scenario(quick_session.current_scenario())


func _start_play() -> void:
	visual_feedback.reset()
	phase = "FIELDING"
	practice_timing = quick_session == null and practice_toggle.button_pressed
	tag_drill = not Infield.is_fly(scenario_index) and (QuickSession.uses_tag_drill(scenario_index) if quick_session != null else tag_drill_toggle.button_pressed)
	var optional_advances: Array = [2, 3] if tag_drill else []
	advancing_ids = Advancement.get_advancing_runners(scenario["runner_mask"], optional_advances)
	settings_row.hide()
	audio_controls.hide()
	picker_row.hide()
	action_button.hide()
	if not Infield.is_fly(scenario_index):
		await field._zoom_to_infield()
	else:
		field._update_infield_camera(0.0)
	for count in range(Difficulty.countdown(difficulty_level, practice_timing), 0, -1):
		_show_message("GET READY: " + str(count))
		stadium_audio.play_effect("countdown")
		await get_tree().create_timer(1.0).timeout
	hit_started_ms = Time.get_ticks_msec()
	stadium_audio.play_effect("bat_crack")
	print("[PLAY71] HIT difficulty=", Difficulty.display_name(difficulty_level), " practice=", practice_timing)
	_show_message(Infield.hit_heading(scenario_index) + "!")
	if Infield.is_fly(scenario_index):
		_start_fly_ball()
		return
	if fielder != field.get_node("SecondBaseman"):
		var cover_second = create_tween()
		cover_second.tween_property(field.get_node("SecondBaseman"), "position", Vector3(0, 0, -10.6), 1.2)
	if fielder != third_baseman:
		_face_defender(fielder, Infield.fielding_position(scenario_index, defensive_starts["Pitcher"]))
	_play_active_animation("Run_In_Place", true)

	var fielding = create_tween()
	fielding.tween_property(fielder, "position", Infield.fielding_position(scenario_index, defensive_starts["Pitcher"]), 1.8)
	fielding.tween_callback(_start_fielding_animation)

	var hit = create_tween()
	hit.tween_property(ball, "position", Infield.ball_destination(scenario_index, defensive_starts["Pitcher"]), 2.0)
	hit.tween_callback(_ball_fielded)

	# Phase 68 is unchanged unless the optional tag-drill mode is enabled.
	for plan in plans:
		var id: int = plan["starting_base"]
		if not advancing_ids.has(id):
			continue
		var runner: Node3D = runner_nodes[id]
		var target: Vector3 = plan["target_position"]
		var duration: float = Difficulty.runner_duration(
			difficulty_level, id, practice_timing, tag_drill, scenario["runner_mask"]
		)
		field._start_runner_animation(runner, target)
		var movement = create_tween()
		runner_tweens[id] = movement
		movement.tween_property(runner, "position", target, duration)
		movement.tween_callback(_runner_arrived.bind(id))


func _start_fly_ball() -> void:
	var destination: Vector3 = Infield.fielding_position(scenario_index, defensive_starts["Pitcher"])
	_face_defender(fielder, destination)
	_play_active_animation("Run_In_Place", true)
	var movement = create_tween()
	movement.tween_property(fielder, "position", destination, 2.4)
	var flight = create_tween()
	flight.tween_method(_fly_arc.bind(ball.position, destination + Vector3(0, 2.2, 0)), 0.0, 1.0, 2.7)
	flight.tween_callback(_offer_fly_choice)


func _fly_arc(amount: float, start: Vector3, destination: Vector3) -> void:
	ball.position = start.lerp(destination, amount) + Vector3.UP * (10.0 * 4.0 * amount * (1.0 - amount))


func _offer_fly_choice() -> void:
	_play_active_animation("Defensive_Ready", true)
	phase = "DECISION"
	fly_decision = true
	fly_buttons.show()
	_show_message("CATCHABLE FLY BALL!", "Catch the ball before it touches the ground, or play it on the bounce.")
	# Rookie has unlimited decision time. Other levels have a short response window.
	if difficulty_level != Difficulty.ROOKIE and not practice_timing:
		var generation: int = play_generation
		await get_tree().create_timer(4.0 if difficulty_level == Difficulty.ALL_STAR else 2.5).timeout
		if generation == play_generation and fly_decision:
			_resolve_fly_choice(false, true)


func _resolve_fly_choice(caught: bool, timed_out: bool = false) -> void:
	if phase != "DECISION" or not fly_decision:
		return
	fly_decision = false
	fly_buttons.hide()
	phase = "RESOLVING"
	if not Infield.resolve_fly(state, caught):
		return
	if not timed_out:
		decisions.append({"valid": caught, "skill": "catches", "fly": true, "outcome": "OUT" if caught else "SAFE"})
	field.starting_outs = state["outs"]
	if caught:
		play_outs = 1
		ball.position = fielder.position + Vector3(0.5, 1.5, 0)
		stadium_audio.play_effect("glove_pop")
		stadium_audio.play_effect("umpire_out")
		_remove_runner(0)
		result_text = "FLY BALL CAUGHT!"
	else:
		result_text = "BALL DROPPED - BATTER SAFE"
		_show_message(result_text, "A catchable ball should be caught before it lands.")
		var drop = create_tween()
		drop.tween_property(ball, "position", fielder.position + Vector3(0.5, 0.2, 0), 0.35)
		await drop.finished
		_play_active_animation("Field_Ground_Ball")
		var runner: Node3D = runner_nodes[0]
		var target: Vector3 = Runners.get_runner_position(1)
		field._start_runner_animation(runner, target)
		var running = create_tween()
		running.tween_property(runner, "position", target, 2.0)
		await running.finished
		field._stop_runner_animation(runner)
		stadium_audio.play_effect("umpire_safe")
	_finish_play()


func _start_fielding_animation() -> void:
	_play_active_animation("Field_Ground_Ball")


func _ball_fielded() -> void:
	stadium_audio.play_effect("glove_pop")
	ball.position = fielder.position + Vector3(0.5, 1.2, 0)
	phase = "DECISION"
	_pause_rookie_runners()
	_show_targets(true)
	var prompt: String = "Choose a base or use the separate TAG buttons." if tag_drill else "Tap a base to make your play."
	_show_message("BALL FIELDED! WHAT DO YOU DO?", prompt)
	_check_completion()


func _runner_arrived(id: int) -> void:
	field._stop_runner_animation(runner_nodes[id])
	var arrived: bool = Rules.record_runner_arrival(state, id)
	runner_tweens.erase(id)
	if arrived and RunScoring.record_home_arrival(run_score, state, id):
		print("[RUN70] HOME CROSSED t=", _elapsed())
		_show_message(message_heading, message_detail)
	print("[PLAY71] ARRIVAL runner=", id, " t=", _elapsed())
	if phase == "DECISION" and relay_from != 0 and relay_targets.has(id + 1):
		if _remaining_targets().is_empty():
			_show_message(result_text, "Runners reached their bases. Choose a target to see the late result.")
			_relay_timeout(play_generation, decision_serial)
		else:
			_show_message(result_text, BASE_NAMES[id + 1] + " reached safely. " + _relay_prompt())
	# Hide the runner after touching home; scoring is finalized at play end.
	if id == 3:
		runner_nodes[id].hide()
	_check_completion()


func _unhandled_input(event: InputEvent) -> void:
	if phase != "DECISION" or Infield.is_fly(scenario_index):
		return
	var tap: Vector2
	if event is InputEventMouseButton:
		if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
			return
		tap = event.position
	elif event is InputEventScreenTouch:
		if not event.pressed:
			return
		tap = event.position
	else:
		return

	var selected: int = 0
	var closest: float = INF
	for base in range(1, 5):
		var world_target: Vector3 = field.to_global(Runners.get_runner_position(base) + Vector3(0, 0.15, 0))
		if camera.is_position_behind(world_target):
			continue
		var distance: float = tap.distance_to(camera.unproject_position(world_target))
		if distance < closest:
			closest = distance
			selected = base

	var radius = clampf(get_viewport().get_visible_rect().size.y * 0.08, 40.0, 90.0)
	if selected != 0 and closest <= radius and _target_allowed(selected):
		get_viewport().set_input_as_handled()
		_make_play(selected)


func _defender_at_base(base: int) -> Node3D:
	match base:
		1:
			return field.get_node("FirstBaseman") as Node3D
		2:
			return field.get_node("SecondBaseman") as Node3D
		3:
			return third_baseman
		4:
			return field.get_node("Catcher") as Node3D
	return null


func _make_play(base: int, attempt_tag: bool = false) -> void:
	if phase != "DECISION" or Infield.is_fly(scenario_index) or not _target_allowed(base):
		return
	print("[PLAY71] SELECT base=", base, " relay=", relay_from, " tag=", attempt_tag, " t=", _elapsed())
	decision_serial += 1
	attempt_tag = attempt_tag and tag_drill
	var assessment: Dictionary = Rewards.assess(state, base, attempt_tag, advancing_ids)
	VoiceCoach.capture(state, assessment, base, attempt_tag, advancing_ids)
	decisions.append(assessment)
	print("[XP74] DECISION base=", base, " valid=", assessment["valid"], " skill=", assessment["skill"])
	phase = "THROWING"
	_resume_rookie_runners()
	_show_targets(false)
	var target: Vector3 = Runners.get_runner_position(base)
	var base_name: String = BASE_NAMES[base]
	var defender: Node3D

	if attempt_tag and relay_from == base:
		# The defender already has the ball after the preceding catch.
		defender = _defender_at_base(base)
	elif Infield.self_touch(scenario_index, base, relay_from):
		defender = fielder
		_show_message("STEP ON " + base_name)
		var model = fielder.get_node_or_null("AnimatedPlayer") as Node3D
		if model != null:
			var destination: Vector3 = field.to_global(target)
			destination.y = model.global_position.y
			if model.global_position.distance_to(destination) > 0.001:
				var old_scale: Vector3 = model.scale
				model.look_at(destination, Vector3.UP, true)
				model.scale = old_scale
		_play_active_animation("Run_In_Place", true)
		var movement = create_tween().set_parallel(true)
		var step_duration: float = 0.45 if Infield.group(scenario_index) == 0 else maxf(0.45, fielder.position.distance_to(target) / 7.5)
		movement.tween_property(fielder, "position", target, step_duration)
		movement.tween_property(ball, "position", target + Vector3(0.5, 1.2, 0), step_duration)
		await movement.finished
	else:
		match base:
			1:
				defender = field.get_node("FirstBaseman") as Node3D
			2:
				defender = field.get_node("SecondBaseman") as Node3D
			3:
				defender = third_baseman
			4:
				defender = field.get_node("Catcher") as Node3D
		_show_message("THROW TO " + base_name)
		var duration: float = 1.2 if base == 1 else 1.0
		var windup: float = 0.0
		if relay_from != 0:
			duration = 0.8
		windup = _animate_relay_throw(relay_from, target)
		var movement = create_tween()
		movement.tween_interval(windup)
		movement.tween_callback(_play_throw_audio)
		var flight: float = maxf(0.05, duration - windup)
		movement.tween_property(ball, "position", target + Vector3(0, 1.2, 0), flight)
		# Every receiving defender covers the selected base, including when
		# returning to a base after the active fielder moved for the ground ball.
		movement.parallel().tween_property(defender, "position", target, flight)
		await movement.finished
		stadium_audio.play_effect("glove_pop")

	field._play_third_base_animation("Defensive_Ready", true)
	_play_shortstop_animation("Defensive_Ready", true)
	_reset_extra_animations()
	if fielder != third_baseman and not shortstop_active:
		_play_active_animation("Defensive_Ready", true)
	if relay_from == 2 and field.second_base_animator != null:
		var animator: AnimationPlayer = field.second_base_animator
		if animator.has_animation("Defensive_Ready"):
			animator.play("Defensive_Ready", 0.08)
	if relay_from == 4:
		_catcher_ready()
	# Successful delivery assumes a clean catch; coverage is checked separately.
	var covered: bool = defender != null and defender.position.distance_to(target) <= 0.75
	# Capture the force status before recording the out. A tag on a
	# forced runner still counts as a force out for run-scoring purposes.
	var was_force: bool = Rules.can_record_base_out(state, base)
	var outcome: String
	if attempt_tag and covered:
		outcome = await _attempt_visual_tag(defender, base)
	elif attempt_tag:
		outcome = "BASE_NOT_COVERED"
	else:
		outcome = Rules.attempt_base_out(state, base, true, covered)
	assessment["outcome"] = outcome
	print("[PLAY71] RESULT base=", base, " covered=", covered, " result=", outcome, " outs=", state["outs"], " t=", _elapsed())
	field.starting_outs = state["outs"]

	match outcome:
		"OUT":
			stadium_audio.play_effect("umpire_out")
			RunScoring.record_out(run_score, state, base - 1, was_force)
			_remove_runner(base - 1)
			result_text = "OUT AT " + base_name + "!"
			if attempt_tag:
				result_text = "TAG OUT AT " + base_name + "!"
				coach_text = "You tagged the runner while they were off base."
			elif base == 1:
				coach_text = "You retired the batter before first base."
			else:
				coach_text = "You recorded a force out before the runner arrived."
		"SAFE":
			stadium_audio.play_effect("umpire_safe")
			result_text = "SAFE AT " + base_name + "!"
			coach_text = "The runner reached the base before your play."
		"SAFE_ON_BASE":
			stadium_audio.play_effect("umpire_safe")
			result_text = "SAFE ON BASE!"
			coach_text = "A runner touching a safe base cannot be retired by this tag."
		"NO_TAG_CONTACT":
			result_text = "TAG MISSED!"
			coach_text = "The glove must reach the runner before they reach safety."
		"TAG_REQUIRED":
			result_text = "TAG REQUIRED AT " + base_name
			coach_text = "There is no force here. Touching the base alone will not record an out."
		"NO_RUNNER":
			result_text = "NO RUNNER TO RETIRE AT " + base_name
			coach_text = "Check which runners must advance before choosing a base."
		_:
			result_text = "NO OUT: " + outcome.replace("_", " ")
			coach_text = "The defense must control the ball and cover the base."

	# Display the actual result without waiting for any animation.
	visual_feedback.show_action(field.to_global(target), outcome, play_outs + (1 if outcome == "OUT" else 0), attempt_tag)

	# An out can leave more force opportunities. Continue until there are
	# no available outs, an attempt fails, or the inning ends.
	if outcome == "OUT":
		play_outs += 1
		if play_outs >= 2:
			stadium_audio.play_effect("crowd_cheer")
		if not first_out_text.is_empty():
			first_out_text += " "
		first_out_text += result_text
		var prefix: String = ""
		if play_outs == 2:
			prefix = "DOUBLE PLAY! "
		elif play_outs == 3:
			prefix = "TRIPLE PLAY! "
		result_text = prefix + first_out_text
		if play_outs >= 2:
			coach_text = "You recorded %d outs by following the remaining defensive opportunities." % play_outs
		if not state["inning_over"] and _open_followup(base):
			return
	elif (outcome == "TAG_REQUIRED" and tag_drill) or (Infield.self_touch(scenario_index, base, relay_from) and not attempt_tag and covered and outcome in ["NO_RUNNER", "TAG_REQUIRED", "SAFE"]):
		# Touching third without an out does not end a live ball.
		# Preserve possession and allow a recovery throw to first.
		if play_outs > 0:
			result_text = first_out_text + " " + result_text
		if _open_followup(base):
			return
	elif play_outs > 0:
		var prefix: String = "DOUBLE PLAY! " if play_outs == 2 else ""
		result_text = prefix + first_out_text + " " + result_text
		coach_text = "You secured %d out(s). " % play_outs + coach_text

	phase = "RESOLVING"
	_show_message(result_text, coach_text)
	if state["inning_over"]:
		_finish_play()
	else:
		_check_completion()


func _open_followup(base: int) -> bool:
	relay_targets = _followup_targets()
	if Infield.steps_on_third(scenario_index, base, relay_from):
		relay_targets = RelayRecovery.after_initial_third(state, relay_targets)
	elif Infield.self_touch(scenario_index, base, relay_from) and not tag_drill:
		relay_targets.erase(base)
	if relay_targets.is_empty():
		return false
	relay_from = base
	phase = "DECISION"
	_pause_rookie_runners()
	_show_targets(true)
	_show_message(result_text, _relay_prompt())
	print("[PLAY71] RELAY OPEN from=", relay_from, " targets=", relay_targets)
	if _remaining_targets().is_empty():
		_relay_timeout(play_generation, decision_serial)
	return true


# Pause only the runners during a Rookie decision, not the entire scene.
func _pause_rookie_runners() -> void:
	if not Difficulty.pause_decisions(difficulty_level) or runners_paused:
		return
	runners_paused = true
	for id in runner_tweens.keys():
		var movement: Tween = runner_tweens[id]
		if movement.is_valid():
			movement.pause()
			field._stop_runner_animation(runner_nodes[id])
	print("[DIFF71] Rookie decision paused")


func _resume_rookie_runners() -> void:
	if not runners_paused:
		return
	runners_paused = false
	for id in runner_tweens.keys():
		var movement: Tween = runner_tweens[id]
		if movement.is_valid():
			var runner: Node3D = runner_nodes[id]
			if field.runner_animators.has(runner.name):
				var animator: AnimationPlayer = field.runner_animators[runner.name]
				animator.play("Run_In_Place", 0.0, 1.5)
			movement.play()
	print("[DIFF71] Rookie decision resumed")


func _bank_play() -> void:
	if phase != "DECISION" or relay_from == 0:
		return
	decision_serial += 1
	phase = "RESOLVING"
	_resume_rookie_runners()
	_show_targets(false)
	if play_outs > 0:
		coach_text = "You chose to keep the %d out(s) already recorded." % play_outs
	else:
		coach_text = "You ended the defensive sequence without an out."
	_show_message(result_text, coach_text)
	_check_completion()


func _remove_runner(id: int) -> void:
	if runner_tweens.has(id):
		var movement: Tween = runner_tweens[id]
		if movement.is_valid():
			movement.kill()
		runner_tweens.erase(id)
	if runner_nodes.has(id):
		var runner: Node3D = runner_nodes[id]
		field._stop_runner_animation(runner)
		runner.hide()


func _relay_timeout(generation: int, serial: int) -> void:
	if Difficulty.pause_decisions(difficulty_level):
		return
	# A brief diagnostic grace period lets players explicitly test a late throw.
	await get_tree().create_timer(6.0 if tag_drill and practice_timing else 3.0).timeout
	if generation != play_generation or serial != decision_serial or phase != "DECISION" or relay_from == 0:
		return
	var prefix: String = "DOUBLE PLAY! " if play_outs == 2 else ""
	result_text = prefix + first_out_text + " NO ADDITIONAL OUT!"
	coach_text = "You secured %d out(s). A quicker relay may record another out." % play_outs
	phase = "RESOLVING"
	_show_targets(false)
	_show_message(result_text, coach_text)
	_check_completion()


func _check_completion() -> void:
	if Infield.is_fly(scenario_index):
		return
	if phase == "DECISION" and relay_from != 0:
		return
	if not runner_tweens.is_empty():
		return
	if phase == "DECISION":
		result_text = "NO OUT RECORDED"
		coach_text = "The runners finished advancing. Plan your play before the ball is hit."
		_finish_play()
	elif phase == "RESOLVING":
		_finish_play()


func _finish_play() -> void:
	if phase == "DONE":
		return
	phase = "DONE"
	fly_decision = false
	fly_buttons.hide()
	_reset_extra_animations()
	runners_paused = false
	_show_targets(false)
	for id in runner_tweens.keys():
		var movement: Tween = runner_tweens[id]
		if movement.is_valid():
			movement.kill()
		field._stop_runner_animation(runner_nodes[id])
	runner_tweens.clear()
	field._play_third_base_animation("Defensive_Ready", true)
	_play_shortstop_animation("Defensive_Ready", true)
	_catcher_ready()
	if state["inning_over"]:
		result_text += " | INNING OVER"
		stadium_audio.play_effect("celebration")
	RunScoring.finish(run_score)
	var scoring_tip: String = RunScoring.explanation(run_score)
	coach_recap = VoiceCoach.recap(decisions, play_outs, state["inning_over"], scoring_tip)
	if Infield.is_fly(scenario_index) and decisions.is_empty():
		coach_recap = "A catchable fly ball was within reach. Make the catch before it touches the ground to retire the batter."
	coach_text = "COACH: " + coach_recap
	print("[RUN70] FINAL runs=", RunScoring.get_runs(run_score), " third_out=", run_score["third_out_type"])
	_award_decision_rewards()
	_show_message(result_text, coach_text)
	visual_feedback.show_summary(play_outs, RunScoring.get_runs(run_score), state["inning_over"])
	visual_feedback.set_reward_detail(reward_summary)
	action_button.text = "NEXT SITUATION" if quick_session == null else ("VIEW SESSION RESULTS" if quick_session.is_complete() else "NEXT PLAY")
	action_button.show()
	_show_idle_controls()
	coach_controls.show()
	coach_replay.text = "REPLAY COACH"
	coach_replay.disabled = not voice_coach.enabled
	_queue_coach()
	print("[PLAY71] FINISH scenario=", scenario_index + 1, " result=", result_text, " outs=", state["outs"])


func _attempt_visual_tag(defender: Node3D, base: int) -> String:
	var id: int = base - 1
	if not runner_nodes.has(id):
		return "NO_RUNNER"
	var runner: Node3D = runner_nodes[id]
	var runner_state: Dictionary = state["runners"][id]
	var target: Vector3 = Runners.get_runner_position(base)
	# A holding runner is safe; only chase an actual moving runner.
	if runner_state["status"] != "ACTIVE" or not runner_tweens.has(id):
		return Tags.attempt_tag_out(state, id, true, false, false)
	_show_message("ATTEMPTING TAG AT " + BASE_NAMES[base], "Fielder waits for the advancing runner.")
	# Wait for the runner to enter a small interception zone. The limit
	# prevents a tag attempt from chasing a runner across the entire field.
	var deadline: int = Time.get_ticks_msec() + (12000 if tag_drill and practice_timing else (5000 if practice_timing else 2200))
	while runner_tweens.has(id) and runner.position.distance_to(target) > 2.6 and Time.get_ticks_msec() < deadline:
		await get_tree().create_timer(0.05).timeout
	if not runner_tweens.has(id):
		return Tags.attempt_tag_out(state, id, true, false, false)
	if runner.position.distance_to(target) > 2.6:
		return "NO_TAG_CONTACT"
	# Move to the runner's current position and check the resulting distance.
	# This is a proximity-based prototype, not skeletal glove collision.
	var intercept: Vector3 = runner.position
	var model = defender.get_node_or_null("AnimatedPlayer") as Node3D
	if model != null and defender.position.distance_to(intercept) > 0.05:
		var destination: Vector3 = field.to_global(intercept)
		destination.y = model.global_position.y
		var old_scale: Vector3 = model.scale
		model.look_at(destination, Vector3.UP, true)
		model.scale = old_scale
	var movement = create_tween().set_parallel(true)
	movement.tween_property(defender, "position", intercept, 0.25)
	movement.tween_property(ball, "position", intercept + Vector3(0, 1.0, 0), 0.25)
	await movement.finished
	var off_base: bool = runner_tweens.has(id) and runner_state["status"] == "ACTIVE" and runner.position.distance_to(target) > 0.2
	var contact: bool = defender.position.distance_to(runner.position) <= 1.0
	var outcome: String = Tags.attempt_tag_out(state, id, true, contact, off_base)
	print("[PLAY71] TAG runner=", id, " contact=", contact, " off_base=", off_base, " result=", outcome)
	# Restore coverage for subsequent relays. Keep the ball with its holder.
	var reset_position: Vector3 = target
	if base == 2:
		reset_position = Vector3(0, 0, -10.6)
	elif base == 4:
		reset_position = Vector3(0, 0, 10.6)
	# The caller removes a retired runner synchronously before any new await.
	defender.position = reset_position
	ball.position = reset_position + Vector3(0, 1.2, 0)
	return outcome


func _play_throw_audio() -> void:
	stadium_audio.play_effect("throw_whoosh")


func _process(_delta: float) -> void:
	if stadium_audio == null:
		return
	# Use existing animation and tween state; never pause gameplay for sound.
	var moving: bool = (not runners_paused and not runner_tweens.is_empty())
	if phase == "FIELDING" and hit_started_ms > 0:
		moving = true
	stadium_audio.set_running(moving and phase != "DONE" and phase != "WAITING")


func _setup_audio_controls() -> void:
	audio_controls = HBoxContainer.new()
	field.get_node("CanvasLayer").add_child(audio_controls)
	audio_controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	audio_controls.offset_left = 20
	audio_controls.offset_right = -20
	audio_controls.offset_top = -272
	audio_controls.offset_bottom = -222
	for channel in ["Effects", "Crowd"]:
		var label = Label.new()
		label.text = channel
		if channel == "Crowd":
			label.tooltip_text = "Temporary synthetic crowd audio. Muted by default until real recordings are installed."
		audio_controls.add_child(label)
		var slider = HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value = stadium_audio.effects_volume if channel == "Effects" else stadium_audio.crowd_volume
		audio_controls.add_child(slider)
		if channel == "Effects":
			slider.value_changed.connect(stadium_audio.set_effects_volume)
		else:
			slider.value_changed.connect(stadium_audio.set_crowd_volume)

	var fx_toggle = CheckButton.new()
	fx_toggle.text = "FX"
	fx_toggle.tooltip_text = "Show optional visual play feedback"
	fx_toggle.button_pressed = visual_feedback.enabled
	audio_controls.add_child(fx_toggle)
	fx_toggle.toggled.connect(visual_feedback.set_enabled)


func _award_decision_rewards() -> void:
	var reward: Dictionary = Rewards.calculate(decisions, play_outs)
	if not practice_timing:
		Rewards.update_mastery(mastery, decisions)
		Rewards.save_mastery(mastery)
		field.player_xp += int(reward["total"])
		field._save_player_progress()
		field._update_xp_panel()
		_update_locker_progress()
	if quick_session != null:
		if not quick_session.record(scenario_index, reward, play_outs, RunScoring.get_runs(run_score), 0 if practice_timing else int(reward["total"])):
			push_warning("Quick Play result did not match the active situation.")
	var label_text: String = "PRACTICE (not saved)" if practice_timing else "+%d XP" % reward["total"]
	reward_summary = "%s | IQ %d | Execution %d | Effort %d" % [label_text, reward["knowledge"], reward["execution"], reward["effort"]]
	if not practice_timing:
		reward_summary += "\nForce plays: " + Rewards.mastery_text(mastery, "force_plays")
		reward_summary += " | Tags: " + Rewards.mastery_text(mastery, "tags")
		if Infield.is_fly(scenario_index):
			reward_summary += "\nCatches: " + Rewards.mastery_text(mastery, "catches")
	print("[XP74] SUMMARY ", reward, " practice=", practice_timing, " total_xp=", field.player_xp)


func _open_equipment_locker() -> void:
	if phase != "WAITING" and phase != "DONE":
		return
	_cancel_coach()
	_update_locker_progress()
	equipment_locker.open()


func _update_locker_progress() -> void:
	if equipment_locker == null:
		return
	equipment_locker.refresh_xp(int(field.player_xp))
	if field.xp_reward_label != null:
		field.xp_reward_label.text = Cosmetics.next_unlock(int(field.player_xp))


func _show_idle_controls() -> void:
	var in_lab: bool = quick_session == null
	picker_row.show()
	scenario_picker.visible = in_lab
	practice_toggle.visible = in_lab
	settings_row.visible = in_lab
	audio_controls.visible = in_lab
	mode_button.text = "MODES" if in_lab else ("SESSION RESULTS" if quick_session.is_complete() else "END SESSION")


func _setup_mode_menu() -> void:
	var canvas: CanvasLayer = field.get_node("CanvasLayer")
	mode_overlay = Control.new()
	mode_overlay.name = "GameModes"
	canvas.add_child(mode_overlay)
	mode_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mode_overlay.z_index = 110
	mode_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var backdrop = ColorRect.new()
	mode_overlay.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.05, 0.09, 0.96)
	var margin = MarginContainer.new()
	mode_overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	var scroll = ScrollContainer.new()
	margin.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var stack = VBoxContainer.new()
	scroll.add_child(stack)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 12)
	mode_title = Label.new()
	mode_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_title.add_theme_font_size_override("font_size", 32)
	mode_title.add_theme_color_override("font_color", Color.GOLD)
	stack.add_child(mode_title)
	mode_detail = Label.new()
	mode_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mode_detail.add_theme_font_size_override("font_size", 21)
	stack.add_child(mode_detail)
	mode_difficulty = OptionButton.new()
	mode_difficulty.add_theme_font_size_override("font_size", 22)
	mode_difficulty.custom_minimum_size.y = 48
	for level in range(3):
		mode_difficulty.add_item(Difficulty.display_name(level))
	stack.add_child(mode_difficulty)
	quick_start_button = _add_mode_button(stack, "QUICK PLAY", _begin_quick_session)
	lab_button = _add_mode_button(stack, "TRAINING LAB", _enter_training_lab)
	menu_locker_button = _add_mode_button(stack, "MY PLAYER & EQUIPMENT", _menu_open_locker)
	menu_return_button = _add_mode_button(stack, "MAIN MENU", _return_to_modes)
	menu_coach_toggle = CheckButton.new()
	menu_coach_toggle.text = "Voice coach"
	menu_coach_toggle.button_pressed = voice_coach.enabled
	stack.add_child(menu_coach_toggle)
	menu_coach_toggle.toggled.connect(_set_coach_enabled)
	mode_overlay.hide()


func _add_mode_button(parent: VBoxContainer, label: String, callback: Callable) -> Button:
	var button = Button.new()
	button.text = label
	button.custom_minimum_size.y = 52
	button.add_theme_font_size_override("font_size", 22)
	parent.add_child(button)
	button.pressed.connect(callback)
	return button


func _open_mode_menu() -> void:
	mode_title.text = "WHAT DO YOU DO? BASEBALL IQ"
	mode_detail.text = "THINK FAST. PLAY SMART.\nFive baseball situations per Quick Play session across all nine positions.\nChoose your difficulty, or enter the Training Lab to practice individual situations."
	mode_difficulty.select(difficulty_level)
	mode_difficulty.show()
	quick_start_button.text = "QUICK PLAY"
	quick_start_button.show()
	lab_button.show()
	menu_locker_button.show()
	menu_return_button.hide()
	_hide_game_controls_for_menu()
	mode_overlay.show()


func _begin_quick_session() -> void:
	if phase != "WAITING" and phase != "DONE":
		return
	difficulty_level = mode_difficulty.selected
	difficulty_picker.select(difficulty_level)
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	quick_session = QuickSession.new()
	quick_session.start(rng, difficulty_level == Difficulty.ROOKIE, true, true)
	mode_overlay.hide()
	_load_scenario(quick_session.current_scenario())


func _enter_training_lab() -> void:
	if phase != "WAITING" and phase != "DONE":
		return
	difficulty_level = mode_difficulty.selected
	difficulty_picker.select(difficulty_level)
	quick_session = null
	mode_overlay.hide()
	_load_scenario(scenario_index)


func _menu_open_locker() -> void:
	_enter_training_lab()
	_open_equipment_locker()


func _on_mode_button() -> void:
	if phase != "WAITING" and phase != "DONE":
		return
	if quick_session != null:
		_show_session_summary()
	else:
		_open_mode_menu()


func _show_session_summary() -> void:
	if quick_session == null:
		return
	mode_title.text = "QUICK PLAY COMPLETE" if quick_session.is_complete() else "SESSION ENDED"
	mode_detail.text = "%s | %d / %d plays completed\nValid decisions: %s\nOuts recorded: %d\nRuns allowed: %d\nXP earned: +%d\nLifetime XP: %d\n%s" % [Difficulty.display_name(difficulty_level), quick_session.completed, QuickSession.PLAY_COUNT, quick_session.accuracy_text(), quick_session.outs, quick_session.runs, quick_session.earned_xp, int(field.player_xp), Cosmetics.next_unlock(int(field.player_xp))]
	mode_difficulty.select(difficulty_level)
	mode_difficulty.hide()
	quick_start_button.text = "PLAY AGAIN"
	quick_start_button.show()
	lab_button.hide()
	menu_locker_button.show()
	menu_return_button.show()
	_hide_game_controls_for_menu()
	mode_overlay.show()


func _return_to_modes() -> void:
	quick_session = null
	_load_scenario(scenario_index)
	_open_mode_menu()


func _hide_game_controls_for_menu() -> void:
	_cancel_coach()
	coach_controls.hide()
	action_button.hide()
	picker_row.hide()
	settings_row.hide()
	audio_controls.hide()


func _setup_coach_controls() -> void:
	coach_controls = HBoxContainer.new()
	field.get_node("CanvasLayer").add_child(coach_controls)
	coach_controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	coach_controls.offset_left = 20
	coach_controls.offset_right = -20
	coach_controls.offset_top = -325
	coach_controls.offset_bottom = -280
	coach_toggle = CheckButton.new()
	coach_toggle.text = "Voice coach"
	coach_toggle.button_pressed = voice_coach.enabled
	coach_controls.add_child(coach_toggle)
	coach_toggle.toggled.connect(_set_coach_enabled)
	coach_replay = Button.new()
	coach_replay.text = "REPLAY COACH"
	coach_replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coach_controls.add_child(coach_replay)
	coach_replay.pressed.connect(_replay_coach)
	coach_controls.hide()


func _set_coach_enabled(value: bool) -> void:
	voice_coach.set_enabled(value)
	coach_toggle.set_pressed_no_signal(value)
	menu_coach_toggle.set_pressed_no_signal(value)
	if not value:
		_cancel_coach()
	coach_replay.disabled = not value


func _cancel_coach() -> void:
	coach_request += 1
	voice_coach.stop()


func _queue_coach() -> void:
	coach_request += 1
	var request: int = coach_request
	await get_tree().create_timer(0.45).timeout
	if request == coach_request and phase == "DONE" and not mode_overlay.visible and not equipment_locker.is_open():
		_replay_coach()


func _replay_coach() -> void:
	if phase != "DONE" or mode_overlay.visible or equipment_locker.is_open() or not voice_coach.enabled:
		return
	_cancel_coach()
	if voice_coach.speak(coach_recap):
		coach_replay.text = "REPLAY COACH"
	else:
		coach_replay.text = "VOICE UNAVAILABLE - RETRY"
		coach_replay.tooltip_text = "Enable text to speech in Project Settings and install an English system voice. Written coaching is still available."

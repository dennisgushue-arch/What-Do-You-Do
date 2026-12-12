extends RefCounted

# Stable IDs: six groups of 24 ground balls, then three bases-empty fly balls per outfielder.
const SCENARIO_COUNT: int = 153
const GROUND_COUNT: int = 144
const CODES = ["3B", "SS", "2B", "1B", "P", "C", "LF", "CF", "RF"]
const NODES = ["ThirdBaseman", "Shortstop", "SecondBaseman", "FirstBaseman", "Pitcher", "Catcher", "LeftFielder", "CenterFielder", "RightFielder"]
const NAMES = ["THIRD", "SHORTSTOP", "SECOND", "FIRST", "PITCHER", "CATCHER", "LEFT FIELD", "CENTER FIELD", "RIGHT FIELD"]
const LOCATIONS = [Vector3(-9.5,0,0.5), Vector3(-5.5,0,-5.8), Vector3(5.5,0,-4.8), Vector3(8,0,-1.5), Vector3(0,0,1), Vector3(1,0,7), Vector3(-16,0,-13), Vector3(0,0,-22), Vector3(16,0,-13)]

static func group(index: int) -> int:
	return floori(float(index) / 24.0) if index < GROUND_COUNT else 6 + floori(float(index - GROUND_COUNT) / 3.0)

static func is_fly(index: int) -> bool:
	return index >= GROUND_COUNT and index < SCENARIO_COUNT

static func is_shortstop(index: int) -> bool:
	return group(index) == 1

static func runner_mask(index: int) -> int:
	return 0 if is_fly(index) else index % 8

static func out_count(index: int) -> int:
	return (index - GROUND_COUNT) % 3 if is_fly(index) else floori(float(index % 24) / 8.0)

static func position_code(index: int) -> String:
	return CODES[group(index)]

static func node_name(index: int) -> String:
	return NODES[group(index)]

static func hit_heading(index: int) -> String:
	if is_fly(index):
		return "FLY BALL TO " + NAMES[group(index)]
	if group(index) == 5:
		return "BUNT IN FRONT OF HOME"
	return "GROUND BALL TO " + NAMES[group(index)]

# Home plate is at positive Z; deeper infield positions have negative Z.
const SHORTSTOP_START = Vector3(-4, 0, -7.0)
const SECOND_BASE_START = Vector3(4, 0, -7.0)
const MOUND_SHIFT: float = 2.0

static func relocate_pitching_battery(root: Node3D) -> void:
	var mound = root.get_node_or_null("PitchersMound") as Node3D
	var pitcher = root.get_node_or_null("Pitcher") as Node3D
	if mound == null or pitcher == null:
		push_warning("78B.1: PitchersMound or Pitcher missing; no mound adjustment applied.")
		return
	# The original field creates the rubber separately under StadiumDetails.
	# Match its exact BoxMesh dimensions and original mound location, not its auto-name.
	var stadium = root.get_node_or_null("StadiumDetails") as Node3D
	var old_center: Vector3 = mound.position
	if stadium != null:
		for child in stadium.get_children():
			if child is MeshInstance3D and child.mesh is BoxMesh:
				var rubber = child as MeshInstance3D
				var mesh = rubber.mesh as BoxMesh
				if mesh.size.is_equal_approx(Vector3(0.65, 0.04, 0.18)) and is_equal_approx(rubber.position.z, old_center.z) and is_equal_approx(rubber.position.x, old_center.x):
					rubber.position.z += MOUND_SHIFT
	mound.position.z += MOUND_SHIFT
	pitcher.position.x = mound.position.x
	pitcher.position.z = mound.position.z

static func fielding_position(index: int, pitcher_start: Vector3 = Vector3(0, 0.21, 0.2)) -> Vector3:
	if group(index) == 4:
		# Field a ball slightly toward home, with the pitcher still on the mound.
		return pitcher_start + Vector3(0, 0, 0.8)
	return LOCATIONS[group(index)]

static func ball_destination(index: int, pitcher_start: Vector3 = Vector3(0, 0.21, 0.2)) -> Vector3:
	return fielding_position(index, pitcher_start) + Vector3(0.5, 0.2, 0)

static func steps_on_third(index: int, base: int, relay_from: int) -> bool:
	return group(index) == 0 and base == 3 and relay_from == 0

static func self_touch(index: int, base: int, relay_from: int) -> bool:
	return relay_from == 0 and ((group(index) == 0 and base == 3) or (group(index) == 2 and base == 2) or (group(index) == 3 and base == 1) or (group(index) == 5 and base == 4))

# Fly drills intentionally have no existing runners. No tag-up or force logic.
static func resolve_fly(state: Dictionary, caught: bool) -> bool:
	if state.get("inning_over", false) or state["runners"].size() != 1 or not state["runners"].has(0) or state["runners"][0]["status"] != "ACTIVE":
		return false
	state["runners"][0]["status"] = "OUT" if caught else "SAFE"
	if caught:
		state["outs"] += 1
		state["inning_over"] = state["outs"] == 3
	return true

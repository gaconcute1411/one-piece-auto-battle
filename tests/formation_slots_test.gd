extends Node


func _ready() -> void:
	var owned := {"kaido": 1, "marco": 1, "zoro": 1, "ace": 1, "sabo": 1, "aokiji": 1}
	var team := ["kaido", "marco", "zoro"]
	var positions := ["kaido", "marco", "zoro", "", "", ""]
	var previous_owned: Dictionary = GameState.owned
	var previous_team: Array = GameState.team
	var previous_positions: Array = GameState.team_positions
	GameState.owned = owned
	GameState.team = team
	GameState.team_positions = positions
	_check(GameState.has_valid_team(), "A unique three-character team should be allowed to battle")

	var moved: Array = GameState.build_team_slots_after_assignment(positions, team, 4, "kaido", owned)
	_check(moved.size() == 6, "Formation must keep exactly six position slots")
	_check(moved[4] == "kaido" and moved[0] == "", "Moving Kaido to an empty slot should leave the source slot empty")
	_check(_active_team(moved) == ["marco", "zoro", "kaido"], "Moving a member must keep the active team at three characters")

	var swapped: Array = GameState.build_team_slots_after_assignment(positions, team, 1, "zoro", owned)
	_check(swapped[1] == "zoro" and swapped[2] == "marco", "Moving onto an occupied slot should swap the two characters")
	_check(_active_team(swapped).size() == 3, "Swapping should not add reserve characters to the active team")

	var added: Array = GameState.build_team_slots_after_assignment(positions, team, 5, "ace", owned)
	_check(added[5] == "ace" and _active_team(added).size() == 4, "Adding one character should add only that character")
	GameState.team = ["kaido", "kaido"]
	_check(not GameState.has_valid_team(), "Duplicate team members should be rejected")
	GameState.team = []
	_check(not GameState.has_valid_team(), "An empty team should be rejected")
	GameState.owned = previous_owned
	GameState.team = previous_team
	GameState.team_positions = previous_positions

	if int(get_tree().get_meta("formation_slots_failures", 0)) == 0:
		print("Formation slot tests passed.")
		get_tree().quit(0)
	else:
		get_tree().quit(1)


func _active_team(slots: Array) -> Array:
	var active: Array = []
	for id in slots:
		if not String(id).is_empty():
			active.append(String(id))
	return active


func _check(condition: bool, message: String) -> void:
	if condition:
		return
	push_error(message)
	get_tree().set_meta("formation_slots_failures", int(get_tree().get_meta("formation_slots_failures", 0)) + 1)

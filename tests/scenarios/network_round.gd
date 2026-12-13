extends SceneTree

func _initialize() -> void:
	_load_scenario.call_deferred()

func _load_scenario() -> void:
	var scenario_script: GDScript = load("res://tests/scenarios/network_round_driver.gd")
	if not scenario_script.can_instantiate():
		quit(1)
		return
	root.get_node(^"NetworkManager").add_child(scenario_script.new())

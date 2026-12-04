class_name MainScene
extends WorldBase

## main.gd
## Main entry level controller for Petualang Untidar.
## Inherits from WorldBase for level management, spawn points, Y-sort, and HUD.
## Presents MainMenuUI automatically when launched interactively from BOOT state.


func _ready() -> void:
	var game_manager := get_node_or_null("/root/GameManager")
	var launched_from_boot: bool = (game_manager != null and "current_state" in game_manager and game_manager.current_state == 0)
	super._ready()
	if launched_from_boot and DisplayServer.get_name() != "headless":
		if game_manager and game_manager.has_method("change_state"):
			game_manager.change_state(1) # GameState.MAIN_MENU
	print("[MainScene] Main game entry loaded successfully.")

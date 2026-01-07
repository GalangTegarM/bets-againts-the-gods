extends Area2D

# UI References
@onready var ui_panel = $CanvasLayer/Panel
@onready var label_text = $CanvasLayer/Panel/Label
@onready var btn_open = $CanvasLayer/Panel/ButtonOpen
@onready var btn_cancel = $CanvasLayer/Panel/ButtonCancel
@onready var cursor = $CanvasLayer/Panel/Cursor

# Logic Variables
var player_in_range = false
var current_selection = 0 
var menu_options = [] 

func _ready():
	menu_options = [btn_open, btn_cancel]
	ui_panel.visible = false
	btn_open.pressed.connect(_on_open_pressed)
	btn_cancel.pressed.connect(_on_cancel_pressed)
	
	if label_text:
		label_text.text = "Sekujur tubuhmu merinding seketika..."

func _unhandled_input(event):
	# --- CASE 1: MENU IS CLOSED ---
	if player_in_range and not ui_panel.visible:
		if event.is_action_pressed("door"):
			
			if is_active_chest_nearby():
				return 
			
			show_dialog()
			get_viewport().set_input_as_handled()

	# --- CASE 2: MENU IS OPEN ---
	# CRITICAL FIX: Changed 'if' to 'elif'. 
	# This ensures we don't open the menu and click the button in the same split second.
	elif ui_panel.visible:
		handle_menu_input(event)

func handle_menu_input(event):
	var selection_changed = false
	
	if event.is_action_pressed("ui_down"):
		current_selection += 1
		selection_changed = true
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		current_selection -= 1
		selection_changed = true
		get_viewport().set_input_as_handled()
		
	elif event.is_action_pressed("door"):
		get_viewport().set_input_as_handled()
		menu_options[current_selection].emit_signal("pressed")

	if selection_changed:
		if current_selection >= menu_options.size():
			current_selection = 0
		elif current_selection < 0:
			current_selection = menu_options.size() - 1
		update_cursor_position()

func is_active_chest_nearby() -> bool:
	var areas = get_overlapping_areas()
	for area in areas:
		if area.is_in_group("loot"):
			var p_range = area.get("player_in_range")
			var is_looted = area.get("looted")
			if p_range == true and is_looted == false:
				return true 
	return false

func update_cursor_position():
	var target_button = menu_options[current_selection]
	var y_pos = target_button.position.y + (target_button.size.y / 2) - (cursor.size.y / 2)
	var x_pos = target_button.position.x - cursor.size.x - 10 
	cursor.position = Vector2(x_pos, y_pos)

func show_dialog():
	ui_panel.visible = true
	get_tree().paused = true
	current_selection = 0
	update_cursor_position()

func close_dialog():
	ui_panel.visible = false
	get_tree().paused = false

func _on_open_pressed():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://battle.tscn")

func _on_cancel_pressed():
	close_dialog()

func _on_body_entered(body):
	if body.name == "player":
		player_in_range = true

func _on_body_exited(body):
	if body.name == "player":
		player_in_range = false
		if ui_panel.visible:
			close_dialog()

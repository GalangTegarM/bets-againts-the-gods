extends Control

enum States { OPTIONS, TARGETS, BUSY }
@export var enemy: Resource = null

var state: States = States.OPTIONS
var current_player_health = 0
var current_enemy_health = 0
var is_defending = false
var battle_ended := false

# --- NODE REFERENCES ---
@onready var ui_container = $Options # Parent Container
@onready var _options_menu = $Options/Options # Child Button List
@onready var boss = $Enemies/BossArachne
@onready var player = $Players/BattlePlayer 
@onready var player_dice = $PlayerDice 
@onready var gui_margin = $GUIMargin # Background Visuals
@onready var enemy_dice = $EnemyDice
@export var health_bar_ui: Range
@onready var menu_cursor = $Options/MenuCursor 

# --- UI LOG REFERENCES ---
@onready var log_panel = $PanelContainer 
@onready var log_text = $PanelContainer/battle_log 

func _ready() -> void:
	_options_menu.show()
	if not _options_menu.button_pressed.is_connected(_on_options_button_pressed):
		_options_menu.button_pressed.connect(_on_options_button_pressed)
	_options_menu.button_focus(0)
	
	if log_panel: log_panel.hide()
	
	if boss.has_signal("send_log"):
		if not boss.is_connected("send_log", _on_log_received):
			boss.connect("send_log", _on_log_received)
	
	if player.has_signal("health_changed"):
		if not player.health_changed.is_connected(_on_battle_player_health_changed):
			player.health_changed.connect(_on_battle_player_health_changed)
	
	if health_bar_ui:
		health_bar_ui.max_value = player.max_hp
		health_bar_ui.value = player.hp

func display_log(message: String):
	print("[BATTLE LOG] " + message)
	if log_panel and log_text:
		log_panel.show()
		log_text.show()
		log_text.text = message 

func _on_log_received(msg):
	display_log(msg)

func _input(event: InputEvent) -> void:
	if state == States.TARGETS:
		if event.is_action_pressed("ui_accept"): 
			_confirm_attack()
		elif event.is_action_pressed("ui_cancel"): 
			_cancel_selection()

func start_player_turn():
	# --- CHECK DEATH FIRST ---
	if player.hp <= 0:
		_hide_all_ui()
		return

	print("\n--- GILIRAN BARU ---")
	
	if player.is_defending:
		player.is_defending = false
		print("Posisi bertahan dilepaskan.")
	
	# Always ensure player is in Idle pose at start of turn
	player.play_idle()

	if menu_cursor.has_method("reset_to_ui_mode"):
		menu_cursor.reset_to_ui_mode()

	if player.is_controlled():
		display_log("!!! Kamu dikendalikan oleh Boss!")
		await get_tree().create_timer(1.5).timeout
		player.take_damage(10)
		_execute_boss_only_turn()
		return

	state = States.OPTIONS
	
	# --- SHOW UI ELEMENTS ---
	# We must show the Parent container AND the children
	if gui_margin: gui_margin.show() # Ensure background is back
	if ui_container: ui_container.show() # Ensure parent container is back
	_options_menu.show()
	_options_menu.button_focus(0)
	
	if log_panel: log_panel.hide()

func _on_options_button_pressed(button: BaseButton) -> void:
	match button.text:
		"Attack":
			_start_target_selection()
			
		"Skill":
			_execute_skill_attack()
			
		"Guard":
			display_log("Player mengambil kuda-kuda bertahan!")
			player.is_defending = true
			player.play_guard()
			state = States.BUSY
			_options_menu.hide()
			
			await get_tree().create_timer(0.8).timeout
			_execute_boss_only_turn()
		
		"Run":
			display_log("Tidak bisa lari dari takdir!")
			await get_tree().create_timer(1.0).timeout
			if log_panel: log_panel.hide()

func _start_target_selection():
	state = States.TARGETS
	_options_menu.hide()
	var offset_ke_badan = Vector2(boss.size.x / 14, boss.size.y / 7)
	menu_cursor.point_to_target(boss, offset_ke_badan)

func _confirm_attack():
	state = States.BUSY
	menu_cursor.reset_to_ui_mode()
	_execute_battle_round()

func _cancel_selection():
	state = States.OPTIONS
	menu_cursor.reset_to_ui_mode()
	_options_menu.show()
	_options_menu.button_focus(0)

func _execute_skill_attack():
	state = States.BUSY
	_options_menu.hide()
	display_log("Player menggunakan DEADLY ARTS!")
	
	player.play_skill()
	await get_tree().create_timer(1.2).timeout 
	
	var skill_damage = 35 
	display_log("DEADLY ARTS hits for " + str(skill_damage) + " damage!")
	boss.take_damage(skill_damage)
	
	if boss.hp <= 0:
		await get_tree().create_timer(1.0).timeout
		display_log("VICTORY! Weaver Arachne defeated.")
		_end_battle_victory()
		return 

	await get_tree().create_timer(1.5).timeout
	var boss_roll = randi() % 6 + 1
	boss.take_turn([player], boss_roll)
	
	if player.hp <= 0:
		_hide_all_ui()
		await get_tree().create_timer(1.0).timeout
		display_log("GAME OVER...")
		return

	await get_tree().create_timer(2.5).timeout
	start_player_turn()

func _execute_battle_round():
	if player_dice == null or enemy_dice == null: return
	
	var player_roll = await player_dice.roll()
	await get_tree().create_timer(0.5).timeout
	var boss_roll = await enemy_dice.roll()
	
	if boss_roll == null: boss_roll = 1
	if player_roll == null: player_roll = 1
	
	await get_tree().create_timer(1.0).timeout
	
	var player_dmg = 0
	
	if player_roll == 6:
		display_log("CRITICAL HIT! A Lucky Shot!")
		player.play_critical()
		await get_tree().create_timer(1.2).timeout
		player_dmg = 20 + (player_roll * 4)
		player.play_idle() 
	else:
		display_log("Player menyerang!")
		player.play_attack()
		await get_tree().create_timer(0.8).timeout
		player_dmg = 10 + (player_roll * 3)
		player.play_idle() 

	display_log("Hit! Boss terkena " + str(player_dmg) + " damage.")
	boss.take_damage(player_dmg)
	
	if boss.hp <= 0:
		await get_tree().create_timer(1.0).timeout
		display_log("VICTORY! Weaver Arachne defeated.")
		_end_battle_victory()
		return 

	await get_tree().create_timer(1.5).timeout
	boss.take_turn([player], boss_roll)
	
	if player.hp <= 0:
		_hide_all_ui()
		await get_tree().create_timer(1.0).timeout
		display_log("GAME OVER...")
		return

	await get_tree().create_timer(2.5).timeout
	start_player_turn()

func _execute_boss_only_turn():
	await get_tree().create_timer(1.0).timeout
	display_log("Boss mengambil kesempatan menyerang!")
	await get_tree().create_timer(1.0).timeout
	
	var fixed_boss_roll = 4 
	
	if boss and boss.has_method("take_turn"):
		boss.take_turn([player], fixed_boss_roll)
	
	if player.hp <= 0:
		_hide_all_ui()
		await get_tree().create_timer(1.0).timeout
		display_log("GAME OVER...")
		return

	await get_tree().create_timer(2.5).timeout
	start_player_turn()

# --- HELPER TO HIDE EVERYTHING ---
func _hide_all_ui():
	print("DEBUG: Hiding UI elements...")
	
	# 1. Hide the Black Background Boxes
	if gui_margin:
		gui_margin.hide()
	
	# 2. Hide the Option Parent Container (Important!)
	if ui_container:
		ui_container.hide()

	# 3. Hide the Menu Buttons (Children)
	if _options_menu:
		_options_menu.hide()
		
	# 4. Hide the Cursor
	if menu_cursor:
		menu_cursor.visible = false
	
	# 5. Hide the Log
	if log_panel: 
		log_panel.hide()

func _on_battle_player_health_changed(new_hp, max_hp):
	if health_bar_ui:
		health_bar_ui.value = new_hp
	
	if new_hp <= 0:
		_hide_all_ui()


func _on_health_bar_changed() -> void:
	pass # Replace with function body.

func _end_battle_victory():
	if battle_ended:
		return

	battle_ended = true

	display_log("VICTORY! Weaver Arachne defeated.")

	# Tandai enemy dunia sudah kalah
	if GameState.current_enemy_id != "":
		GameState.defeated_enemies[GameState.current_enemy_id] = true


	# Jangan queue_free boss lagi di tempat lain
	if boss and is_instance_valid(boss):
		boss.queue_free()

	await get_tree().create_timer(1.2).timeout
	get_tree().change_scene_to_file(GameState.last_map_scene)

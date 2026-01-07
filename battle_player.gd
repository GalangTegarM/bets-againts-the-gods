extends TextureButton

signal health_changed(new_hp, max_hp)

@onready var anim = $AnimatedSprite2D

var hp = 100
var max_hp = 100
var status_effects = []
var is_defending = false 

func _ready() -> void:
	health_changed.emit(hp, max_hp)
	if anim:
		anim.play("idle")

# --- ANIMATION FUNCTIONS ---
# Note: We removed 'await' here. Let the Main Script control the timing.
# This prevents the game from getting stuck if an animation loops.

func play_idle():
	if anim: anim.play("idle")

func play_attack():
	if anim:
		anim.stop()
		anim.play("attack")
		# We don't wait here anymore, battle.gd handles the wait.

func play_critical():
	if anim:
		anim.stop()
		anim.play("critical")

func play_skill():
	if anim:
		anim.stop()
		anim.play("skill")

func play_guard():
	if anim:
		anim.stop()
		anim.play("guard")
		# Stays in guard pose until next turn

func play_death():
	if anim:
		anim.stop()
		anim.play("death")

# --- COMBAT LOGIC ---
func take_damage(amount):
	if is_defending:
		amount = ceil(amount / 2.0)
		print("GUARD AKTIF! Damage berkurang menjadi: ", amount)
	
	hp -= amount
	
	if hp <= 0:
		hp = 0
		play_death() 
	else:
		modulate = Color(1, 0, 0)
		await get_tree().create_timer(0.1).timeout
		check_puppet_color()
	
	health_changed.emit(hp, max_hp)
	print("Player HP: " + str(hp))

func apply_status(effect_name):
	if effect_name not in status_effects:
		status_effects.append(effect_name)
		check_puppet_color()

func check_puppet_color():
	if hp <= 0: return

	if "puppet" in status_effects:
		modulate = Color(0.7, 0, 1) 
	else:
		modulate = Color(1, 1, 1) 

func is_controlled():
	return "puppet" in status_effects

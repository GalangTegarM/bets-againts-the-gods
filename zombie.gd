extends "res://script/battle_enemy.gd"

# Signal untuk mengirim teks ke Battle Log
signal send_log(text_message)

enum Phase { PHASE_1, PHASE_2}

# Variabel untuk melacak phase terakhir agar tidak spam log
var current_active_phase = -1 

func _ready():
	super._ready()
	max_hp = 200
	hp = max_hp
	enemy_name = "Zombie"
	if _atb_bar:
		_atb_bar.max_value = max_hp
		_atb_bar.value = hp

# Fungsi Utama Turn Boss
func take_turn(targets: Array, dice_value: int = 1):
	var main_target = targets[0] 
	
	# --- 2. LOGIKA PHASE & WARNA ---
	var roll = randf()
	var new_phase = Phase.PHASE_1
	
	if hp < 100:
		new_phase = Phase.PHASE_1
	else:
		new_phase = Phase.PHASE_2


	# Cek jika Phase berubah
	if new_phase != current_active_phase:
		current_active_phase = new_phase
		_announce_phase_change(new_phase)
		# Beri jeda sedikit agar pemain bisa membaca teks perubahan phase
		await get_tree().create_timer(1.0).timeout 
	
	# --- 3. EKSEKUSI SKILL (Gunakan final_luck) ---
	match new_phase:
		Phase.PHASE_1:
			if randf() < 0.3: 
				skill_rage_punch(main_target, dice_value)
			else:
				attack_basic(main_target, dice_value)
			
		Phase.PHASE_2:
			if randf() < 0.5:
				skill_primal_rage(main_target, dice_value)
			else:
				# Serangan agresif dengan scaling
				var multiplier = _get_damage_multiplier(dice_value)
				var base_dmg = 12
				var total_dmg = int(base_dmg * multiplier) + dice_value
				
				main_target.take_damage(total_dmg)
				emit_signal("send_log", "Zombie menyerang agresif! -" + str(total_dmg))
				

# --- FUNGSI HELPER: Scalling Damage ---
# Mengembalikan pengali damage berdasarkan nilai dadu
func _get_damage_multiplier(luck):
	if luck <= 2: return 0.6  # Dadu 1-2: Damage 60% (Lemah)
	if luck <= 4: return 1.0  # Dadu 3-4: Damage 100% (Normal)
	return 1.4                # Dadu 5-6: Damage 140% (Sakit)

# Fungsi Helper untuk menampilkan teks Phase
func _announce_phase_change(phase_state):
	match phase_state:
		Phase.PHASE_1:
			emit_signal("send_log", "[color=white]Zombie kembali ke posisi Normal.[/color]")
		Phase.PHASE_2:
			emit_signal("send_log", "[color=red]WARNING: Zombie memasuki Mode Berserk![/color]")


# --- SKILL SET (Semua damage sudah scaling) ---

func attack_basic(target, luck):
	var multiplier = _get_damage_multiplier(luck)
	var base_dmg = 10
	# Rumus: (Base * Multiplier) + Bonus Dadu
	var total_dmg = int(base_dmg * multiplier) + luck
	
	target.take_damage(total_dmg)
	emit_signal("send_log", "Zombie memukul. -" + str(total_dmg))

func skill_rage_punch(target, luck):
	var hits = 3
	var multiplier = _get_damage_multiplier(luck)
	# Damage per jarum
	var dmg_per_hit = int(3 * multiplier) + int(luck / 2.0)
	var total_dmg = 0
	
	for i in range(hits):
		target.take_damage(dmg_per_hit)
		total_dmg += dmg_per_hit
	
	emit_signal("send_log", "Skill: Rage Punch! Total -" + str(total_dmg))

func skill_primal_rage(target, luck):
	if luck >= 4:
		var dmg = (5 + luck) * 2
		target.take_damage(dmg)
		emit_signal("send_log", "Skill: Primal Rage! Kamu terluka parah!")
	else:
		var dmg = 5 + luck
		target.take_damage(dmg)
		emit_signal("send_log", "Skill: Primal Rage! Kamu terkena -" + str(dmg) + " HP")

func check_phase_change():
	pass

extends Unit

const ATTACK_RANGE: float = 40.0
const STOP_DISTANCE: float = 30.0

var cleave_left

func _ready() -> void:
	cleave_left = 0.0

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var target: Unit = find_nearest_enemy()
	var target_position: Vector2 = team_ai.get_unit_position(self)

	if target != null and position.distance_to(target.position) <= ATTACK_RANGE:
		velocity = Vector2.ZERO
	elif position.distance_to(target_position) > 20.0:
		velocity = (target_position - position).normalized() * MOVEMENT_SPEED
	elif target != null:
		velocity = position.direction_to(target.position) * MOVEMENT_SPEED
	else:
		velocity = Vector2.ZERO

	move_and_slide()
	attack()
	
func find_nearest_enemy() -> Unit:
	var nearest: Unit = null
	for enemy in GameManager.left_team_units:
		if nearest == null:
			nearest = enemy
		if enemy.is_dead:
			continue
		elif position.distance_to(enemy.position) < position.distance_to(nearest.position):
			nearest = enemy
	return nearest
	
func attack() -> void:
	var in_reach: Array[Unit] = []
	for enemy in GameManager.left_team_units:
		if enemy.is_dead:
			continue
		if position.distance_to(enemy.position) <= ATTACK_RANGE:
			in_reach.append(enemy)
			
	if in_reach.is_empty():
		return
		
	if in_reach.size() >= 2 and cleave_left <= 0.0:
		cleave_attack(in_reach)
		cleave_left = cleave_cooldown
	else:
		sword_attack(in_reach[0])
	

# ====================================================
# DO NOT MODIFY CODE BELOW.
# ONLY CALL THE FUNCTIONS WHEN NEEDED.
# Functions to call: 
# - sword_attack(target: Unit): Swings the fighter's sword at the given target that is 
# within a range of 40 pixels one time and deals 15 damage. The cooldown is 2.5 seconds.
# - cleave_attack(targets: Array[Unit]): Swings the fighter's sword in an arc at a
# group of enemy units and hits up to three enemies. The cooldown is 7 seconds.
# The distance a fighter can hit a target at is 40.0
# ====================================================
@export var attack_damage: float = 15.0
@export var cleave_damage: float = 15.0
@export var attack_cooldown: float = 2.5
@export var cleave_cooldown: float = 7.0
@export var attack_distance: float = 40.0
var sword_timer: Timer
var cleave_timer: Timer

# Create the timers for the ability cooldowns.
# You should not be calling this function, it is done for you.
func create_timers() -> void:
	# Sword attack timer.
	sword_timer = Timer.new()
	sword_timer.wait_time = attack_cooldown
	sword_timer.one_shot = true
	add_child(sword_timer)

	# Cleave timer.
	cleave_timer = Timer.new()
	cleave_timer.wait_time = cleave_cooldown
	cleave_timer.one_shot = true
	add_child(cleave_timer)

# Sword attack damages one enemy.
func sword_attack(target: Unit) -> void:
	if not sword_timer.is_stopped():
		return
		
	if not is_instance_valid(target) or target.is_dead:
		return
		
	if position.distance_to(target.position) > attack_distance:
		return
		
	target.take_damage(attack_damage)
	sword_timer.start()

# Cleave attack damages up to three enemies.
func cleave_attack(targets: Array[Unit]) -> void:
	if not cleave_timer.is_stopped():
		return
		
	var close_targets: int = 0
	for target in targets:
		if position.distance_to(target.position) <= attack_distance:
			close_targets += 1
		
	if close_targets == 0:
		return
		
	var hit_count = 0
	for target in targets:
		if hit_count >= 3:
			break
			
		if not is_instance_valid(target) or target.is_dead:
			continue
			
		target.take_damage(cleave_damage)
		hit_count += 1
		
	cleave_timer.start()

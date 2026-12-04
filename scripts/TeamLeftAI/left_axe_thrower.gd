
extends Unit

# Back away if enemy is closer than this
const MIN_DISTANCE: float = 100.0
# Walk closer if enemy is farther than this
const PREFERRED_DISTANCE: float = 200.0
# Throw if enemy is in this range
const MAX_RANGE: float = 300.0

func _ready() -> void:
	pass


# Makes decisions on player decisions and movements
func _physics_process(delta: float) -> void:
	# Dead fighter does nothing
	if is_dead:
		return

	# Find an enemy on the RIGHT team
	var target: Unit = find_nearest_enemy()

	# Stand still when no enemies are left
	if target == null:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	# Back away, move closer, or stay in same position
	var distance: float = position.distance_to(target.position)

	if distance < MIN_DISTANCE:
		velocity = target.position.direction_to(position) * MOVEMENT_SPEED
	elif distance > PREFERRED_DISTANCE:
		velocity = position.direction_to(target.position) * MOVEMENT_SPEED
	else:
		velocity = Vector2.ZERO

	move_and_slide()

	# Throw axe if target is in range
	if distance <= MAX_RANGE:
		throw_at(target)


# Returns closest living enemy on the RIGHT team
func find_nearest_enemy() -> Unit:
	var nearest: Unit = null
	var lowest_distance: float = INF

	for enemy in GameManager.right_team_units:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue

		var distance: float = position.distance_to(enemy.position)

		if distance < lowest_distance:
			lowest_distance = distance
			nearest = enemy

	return nearest


# Throw at target choosing between single axe and cone throw
func throw_at(target: Unit) -> void:
	var direction: Vector2 = position.direction_to(target.position)

	# Use cone when 2 or more enemies are in range
	if count_enemies_in_range() >= 2:
		cone_throw(direction)
	else:
		single_throw(direction)


# Counts living enemies within throwing range
func count_enemies_in_range() -> int:
	var count: int = 0

	for enemy in GameManager.right_team_units:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue

		if position.distance_to(enemy.position) <= MAX_RANGE:
			count += 1

	return count

# ====================================================
# DO NOT MODIFY CODE BELOW.
# ONLY CALL THE FUNCTIONS WHEN NEEDED.
# Functions to call: 
# - single_throw(direction: Vector2): Throws a single axe for 10 damage at the given direction. 
# The axe goes until it either hits an enemy or goes off the screen. The cooldown is 2 seconds.
# - cone_throw(direction: Vector2): Throws three axes for 10 damage each in a 25 degree cone at a given 
# direction. The axes go until they either hit an enemy or go off the screen. The cooldown is 6 seconds.
# ====================================================
@export var axe_scene: PackedScene

@export var attack_cooldown: float = 3.0
@export var special_cooldown: float = 6.0
@export var cone_angle: float = 25.0
var attack_timer: Timer
var special_timer: Timer

# Create the timers for the ability cooldowns.
# You should not be calling this function, it is done for you.
func create_timers() -> void:
	# Single throw attack timer.
	attack_timer = Timer.new()
	attack_timer.wait_time = attack_cooldown
	attack_timer.one_shot = true
	add_child(attack_timer)

	# Cone throw attack timer.
	special_timer = Timer.new()
	special_timer.wait_time = special_cooldown
	special_timer.one_shot = true
	add_child(special_timer)

# Throws one axe directly in a given direction.
func single_throw(direction: Vector2) -> void:
	if not attack_timer.is_stopped():
		return
		
	throw_axe(direction)
	
	attack_timer.start()

# Throws three axes in a cone at a given direction.
func cone_throw(direction: Vector2) -> void:
	if not special_timer.is_stopped():
		return
	
	var angle = deg_to_rad(cone_angle)
	
	# Center axe.
	throw_axe(direction)
	
	# Upper axe.
	throw_axe(direction.rotated(-angle))
	
	# Lower axe.
	throw_axe(direction.rotated(angle))
	
	special_timer.start()

# Spawn an axe projectile.
func throw_axe(direction: Vector2) -> void:
	var axe = axe_scene.instantiate()
	axe.team_id = team_id
	axe.direction = direction.normalized()
	
	get_tree().current_scene.add_child(axe)
	axe.position = position

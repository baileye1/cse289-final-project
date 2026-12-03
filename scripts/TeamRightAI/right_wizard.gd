extends Unit

enum WizardState { ATTACKING, REPOSITIONING, ESCAPING }

var current_state: int = WizardState.ATTACKING
var target: Unit = null

var preferred_distance: float = 225.0
var minimum_distance: float = 175.0
var maximum_distance: float = 260.0
var danger_distance: float = 130.0
var threat_detection_range: float = 160.0

# Tracks the wizard's attack combo.
var lightning_combo_count: int = 0

# Tracks enemies targeted by Lightning.
var lightning_targets: Array[Unit] = []

func _ready() -> void:
	create_timers()


func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
		return

	var enemies: Array[Unit] = []

	# Find all living enemies.
	for enemy in GameManager.left_team_units:
		if is_instance_valid(enemy) and not enemy.is_dead:
			enemies.append(enemy)

	if enemies.is_empty():
		velocity = Vector2.ZERO
		target = null
		return

	# Select the best target.
	select_target(enemies)

	if target == null:
		velocity = Vector2.ZERO
		return

	var target_distance = global_position.distance_to(target.global_position)
	var closest_enemy_distance: float = INF

	# Find the closest enemy to determine danger level.
	for enemy in enemies:
		var distance = global_position.distance_to(enemy.global_position)
		closest_enemy_distance = min(closest_enemy_distance, distance)

	# Update the wizard's current state.
	if closest_enemy_distance < danger_distance:
		current_state = WizardState.ESCAPING
	elif target_distance > maximum_distance or target_distance < minimum_distance:
		current_state = WizardState.REPOSITIONING
	else:
		current_state = WizardState.ATTACKING

	# Perform movement based on the current state.
	match current_state:
		WizardState.ATTACKING:
			velocity = Vector2.ZERO

		WizardState.REPOSITIONING:
			var direction = global_position.direction_to(target.global_position)

			if target_distance > maximum_distance:
				velocity = direction * MOVEMENT_SPEED
			else:
				velocity = -direction * MOVEMENT_SPEED

		WizardState.ESCAPING:
			var escape_direction = Vector2.ZERO

			# Move away from nearby enemies.
			for enemy in enemies:
				var distance = global_position.distance_to(enemy.global_position)

				if distance < threat_detection_range:
					var away_direction = global_position.direction_to(enemy.global_position) * -1.0
					var threat_weight = (threat_detection_range - distance) / threat_detection_range
					escape_direction += away_direction * threat_weight

			# If threats cancel each other out, escape from the closest target.
			if escape_direction.length() < 0.1:
				escape_direction = global_position.direction_to(target.global_position) * -1.0

			velocity = escape_direction.normalized() * MOVEMENT_SPEED

	if current_state != WizardState.ESCAPING:
		var target_position: Vector2 = team_ai.get_unit_position(self)

		if position.distance_to(target_position) > 20.0:
			velocity = (target_position - position).normalized() * MOVEMENT_SPEED
		else:
			velocity = Vector2.ZERO

	move_and_slide()

	# Attempt the next attack in the combo.
	use_abilities(enemies)


# Prioritize enemies based on distance and health.
func select_target(enemies: Array[Unit]) -> void:
	var best_target: Unit = null
	var best_score: float = INF

	for enemy in enemies:
		var distance = global_position.distance_to(enemy.global_position)

		# Lower health enemies receive higher priority.
		var score = distance + (enemy.current_health * 0.75)

		# Slightly favor the current target to prevent constant switching.
		if enemy == target:
			score -= 30.0

		if score < best_score:
			best_score = score
			best_target = enemy

	target = best_target


# Select an enemy that hasn't been targeted by Lightning yet.
func select_lightning_target(enemies: Array[Unit]) -> Unit:
	# Remove invalid or dead enemies from the tracking list.
	lightning_targets = lightning_targets.filter(
		func(enemy): return is_instance_valid(enemy) and not enemy.is_dead
	)

	# Find enemies that haven't been targeted yet.
	var available_targets: Array[Unit] = []

	for enemy in enemies:
		if not lightning_targets.has(enemy):
			available_targets.append(enemy)

	# If every living enemy has been targeted, reset the list.
	if available_targets.is_empty():
		lightning_targets.clear()
		available_targets = enemies.duplicate()

	# Prioritize the closest available enemy.
	var best_target: Unit = null
	var best_distance: float = INF

	for enemy in available_targets:
		var distance = global_position.distance_to(enemy.global_position)

		if distance < best_distance:
			best_distance = distance
			best_target = enemy

	if best_target != null:
		lightning_targets.append(best_target)

	return best_target


# Find the best position to aim Fireball at multiple enemies.
func get_best_fireball_direction(enemies: Array[Unit]) -> Vector2:
	var best_position: Vector2 = target.global_position
	var best_enemy_count: int = 0

	for potential_target in enemies:
		var enemy_count: int = 0

		# Count enemies within Fireball's explosion radius.
		for enemy in enemies:
			var distance = potential_target.global_position.distance_to(enemy.global_position)

			if distance <= 50.0:
				enemy_count += 1

		# Prioritize the position that hits the most enemies.
		if enemy_count > best_enemy_count:
			best_enemy_count = enemy_count
			best_position = potential_target.global_position

	return global_position.direction_to(best_position)


# Perform two lightning attacks followed by one fireball.
# If fireball is on cooldown, continue using lightning.
func use_abilities(enemies: Array[Unit]) -> void:
	if target == null or target.is_dead:
		return

	var direction = global_position.direction_to(target.global_position)

	# If fireball is on cooldown, continuously use lightning.
	if not fireball_timer.is_stopped():
		if lightning_timer.is_stopped():
			var lightning_target = select_lightning_target(enemies)

			if lightning_target != null:
				var lightning_direction = global_position.direction_to(
					lightning_target.global_position
				)
				lightning_attack(lightning_direction)
		return

	# Fireball is available, so complete the combo.
	if lightning_combo_count < 2:
		if lightning_timer.is_stopped():
			var lightning_target = select_lightning_target(enemies)

			if lightning_target != null:
				var lightning_direction = global_position.direction_to(
					lightning_target.global_position
				)
				lightning_attack(lightning_direction)
				lightning_combo_count += 1
	else:
		# Aim Fireball at the largest enemy group.
		var fireball_direction = get_best_fireball_direction(enemies)

		fireball_attack(fireball_direction)
		lightning_combo_count = 0

# ====================================================
# DO NOT MODIFY CODE BELOW.
# ONLY CALL THE FUNCTIONS WHEN NEEDED.
# Functions to call: 
# - lightning_attack(direction: Vector2): Shoots a single lightning bolt that does 15 damage at 
# the given direction. The lightning bolt goes until it either hits an enemy or goes off the screen. 
# The cooldown is 2 seconds.
# - fireball_attack(direction: Vector2): Shoots a fireball at the given direction. The fireball 
# goes until it either hits an enemy or goes off the screen. If the fireball hits an enemy, it 
# explodes and does 20 damage to all enemies within 50 pixel radius. The cooldown is 8 seconds.
# ====================================================
@export var lightning_scene: PackedScene
@export var fireball_scene: PackedScene

@export var lightning_range: float = 400.0
@export var lightning_cooldown: float = 2.0
@export var fireball_range: float = 400.0
@export var fireball_cooldown: float = 8.0
var lightning_timer: Timer
var fireball_timer: Timer

# Create the timers for the ability cooldowns.
# You should not be calling this function, it is done for you.
func create_timers() -> void:
	# Lightning cooldown.
	lightning_timer = Timer.new()
	lightning_timer.wait_time = lightning_cooldown
	lightning_timer.one_shot = true
	add_child(lightning_timer)
	
	# Fireball cooldown.
	fireball_timer = Timer.new()
	fireball_timer.wait_time = fireball_cooldown
	fireball_timer.one_shot = true
	add_child(fireball_timer)

# Shoot a lightning bolt at the nearest enemy.
func lightning_attack(direction: Vector2) -> void:
	if not lightning_timer.is_stopped():
		return
	
	var lightning = lightning_scene.instantiate()
	lightning.team_id = team_id
	lightning.direction = direction
	
	get_tree().current_scene.add_child(lightning)
	lightning.position = position
	
	lightning_timer.start()

# Shoot a fireball at the nearest enemy.
func fireball_attack(direction: Vector2) -> void:
	if not fireball_timer.is_stopped():
		return
	
	var fireball = fireball_scene.instantiate()
	fireball.team_id = team_id
	fireball.direction = direction
	
	get_tree().current_scene.add_child(fireball)
	fireball.position = position
	
	fireball_timer.start()

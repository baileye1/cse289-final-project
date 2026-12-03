extends Node

var team_id: int
var team_units: Array[Unit] = []
var team_center: Vector2 = Vector2.ZERO
var team_target: Unit = null
var formation_indices: Dictionary = {}

# Formation positions
var formation_offsets = [
	Vector2(-90, -25),
	Vector2(-90, 25),
	Vector2(-50, -75),
	Vector2(-50, 75),
	Vector2(0, -50),
	Vector2(0, 0),
	Vector2(0, 50),
	Vector2(50, -30),
	Vector2(50, 30),
	Vector2(100, 0)
]
func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	team_center = find_team_center()
	team_target = find_team_target()

	# Move the formation toward the enemy
	if is_instance_valid(team_target):
		if team_center.distance_to(team_target.position) > 100.0:
			var direction = (team_target.position - team_center).normalized()
			team_center += direction * 50.0


# Find the center of the team
func find_team_center() -> Vector2:
	var center: Vector2 = Vector2.ZERO
	var count: int = 0

	for ally in team_units:
		if not is_instance_valid(ally) or ally.is_dead:
			continue

		center += ally.position
		count += 1

	if count == 0:
		return Vector2.ZERO

	return center / count


# Find the weakest enemy
func find_team_target() -> Unit:
	var target: Unit = null
	var lowest_health: float = INF

	for enemy in GameManager.left_team_units:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue

		if enemy.current_health < lowest_health:
			lowest_health = enemy.current_health
			target = enemy

	return target


# Get formation position
func get_formation_position(index: int) -> Vector2:
	return team_center + formation_offsets[index]
	
	# Find the assigned position for each unit
func get_unit_position(unit: Unit) -> Vector2:
	if not formation_indices.has(unit):
		formation_indices[unit] = team_units.find(unit)

	var index: int = formation_indices[unit]

	if index < 0 or index >= formation_offsets.size():
		return unit.position

	return team_center + formation_offsets[index]
# ====================================================
# DO NOT CALL OR MODIFY CODE BELOW.
# ====================================================
func setup(new_team_id: int, units: Array[Unit]) -> void:
	team_id = new_team_id
	team_units = units

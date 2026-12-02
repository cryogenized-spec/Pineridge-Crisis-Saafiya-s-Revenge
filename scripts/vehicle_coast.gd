extends RefCounted

const STOP_SPEED := 3.0

static func start(car: Dictionary) -> void:
	var direction := float(car.direction)
	var forward: Vector2 = car.road_velocity
	var pace := forward.length()
	var pull := float(car.damage.get("steer_bias", 0))
	car.coast_velocity = forward + Vector2(0, signf(pull) * minf(pace * 0.31, 56.0))
	car.spin = clampf(pull * direction * .24, -.73, .73)
	car.tilt = 0.0

static func step(car: Dictionary, delta: float, braking: float, blocked: Callable) -> Rect2:
	var velocity: Vector2 = car.coast_velocity
	var origin: Vector2 = car.pos
	var footprint := Rect2(origin, car.footprint_size)
	if velocity.length() <= STOP_SPEED:
		car.coast_velocity = Vector2.ZERO
		car.pace = 0.0
		return footprint
	# Integrate in short segments so large frame times still respect collision.
	var steps := maxi(1, ceili(velocity.length() * delta / 5.0))
	var dt := delta / steps
	var travelled := footprint
	for i in range(steps):
		var next_velocity := velocity.move_toward(Vector2.ZERO, braking * dt)
		var next := footprint
		next.position += (velocity + next_velocity) * (dt * 0.5)
		var angle := clampf(float(car.tilt) + float(car.spin) * dt * minf(1., velocity.length() / 70.), -.44, .44)
		if blocked.call(body_bounds(next, angle), car):
			velocity = Vector2.ZERO
			car.collision = true
			break
		footprint = next
		travelled = travelled.merge(footprint)
		car.tilt = angle
		velocity = next_velocity
	car.pos = footprint.position
	car.pace = velocity.length()
	car.coast_velocity = velocity
	return travelled

static func body_bounds(footprint: Rect2, angle: float) -> Rect2:
	var extents := footprint.size * .5
	var axial := Vector2(absf(cos(angle)), absf(sin(angle)))
	var size := Vector2(extents.dot(axial), extents.dot(Vector2(axial.y, axial.x))) * 2.0
	return Rect2(footprint.get_center() - size * 0.5, size)

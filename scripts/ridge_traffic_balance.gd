extends Resource

@export var driver_order: Array[String] = ["timid", "cautious", "panicked", "assertive", "timid", "cautious"]
@export var timid_speed := 1.55
@export var cautious_speed := 0.80
@export var panic_speed := 1.95
@export var panic_brake_seconds := 0.45
@export var cautious_brake_seconds := 0.30
@export var confrontation_seconds := 3.5
@export_range(0.0, 1.0, 0.01) var return_chance := 0.10
@export var return_delay := 75.0
@export var return_patience := 24.0
@export var coast_braking := 95.0

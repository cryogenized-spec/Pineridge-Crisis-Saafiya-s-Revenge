extends Resource

@export_range(0.0, 1.0, 0.01) var backup_chance := 0.25
@export_range(0.0, 30.0, 0.5) var dispatch_delay := 5.0
@export_range(1.0, 60.0, 0.5) var inspection_seconds := 10.0
@export_range(40.0, 300.0, 5.0) var sight_distance := 175.0
@export_range(1.0, 15.0, 0.5) var lost_contact_seconds := 4.0

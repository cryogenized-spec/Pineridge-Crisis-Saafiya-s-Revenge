class_name JacobsBalance
extends Resource

@export_group("Struggle")
@export_range(0.0, 0.9) var starting_progress := .14
@export_range(.01, 1.0) var single_gain := .18
@export_range(.01, 1.0) var double_gain := .11
@export_range(0.0, 2.0) var single_decay := .22
@export_range(0.0, 2.0) var double_decay := .33
@export_range(.1, 30.0) var single_seconds := 4.2
@export_range(.1, 30.0) var double_seconds := 2.5
@export_range(0.0, 8.0) var escape_grace := 1.65
@export_range(1, 3) var single_failure_damage := 1
@export_range(1, 3) var double_failure_damage := 2

@export_group("Awareness and command")
@export var action_range := 168.0
@export var awareness_range := 182.0
@export var gunfire_range := 310.0
@export var gunfire_pressure := 2.0
@export var distant_gunfire_fraction := .55
@export var intimidation_pressure := 2.5
@export var bluff_pressure := 2.0
@export var diplomacy_pressure := 1.0
@export var aimed_pressure_per_second := 1.4
@export var unwatched_decay_per_second := .45
@export var command_pressure := 4.0
@export var grab_pressure_limit := 5.0
@export var maximum_pressure := 10.0
@export var watch_distance := 126.0
@export var unarmed_watch_distance := 70.0
@export var escort_hesitation_seconds := .75
@export var escort_escape_seconds := 3.0
@export var off_floor_escape_seconds := 5.0
@export_range(1, 8) var upstairs_alert_shots := 1

@export_group("Provisional speech attributes")
@export var presence := 3
@export var composure := 3
@export var guile := 2
@export var visible_firearm_bonus := 2
@export var cooperative_bonus := 2

@export_group("Equipment and injuries")
@export_range(0.0, 30.0) var pistol_knife_spread_degrees := 5.73
@export_range(0.0, 30.0) var pistol_torch_spread_degrees := 0.0
@export_range(.5, 50.0) var critical_bleed_seconds := 12.0
@export_range(.15, 10.0) var bleed_pool_interval := 2.5
@export_range(0.0, 1.0) var bleed_pool_strength := .25

@export_group("House encounter pacing")
@export var knocker_notice_distance := 115.0
@export var chair_trigger_distance := 115.0
@export_range(.05, 8.0) var chair_flight_seconds := .55
@export var chair_hit_radius := 24.0
@export var chair_follow_delay := .75
@export var hostile_resolve_bonus := 1
@export var bluff_quiet_bonus := 2
@export var composure_gunfire_penalty := 1
@export var subdued_interact_distance := 34.0
@export var subdued_aim_distance := 25.0

class_name PostureComponent
extends Node

signal posture_changed(current: float, max_val: float, is_broken: bool)
signal posture_broken
signal posture_recovered

const STAGGER_DURATION := 3.5
const RECOVERY_SCALING := 1.15

var max_posture: float = 0.0
var current_posture: float = 0.0
var is_broken: bool = false
var _stagger_timer: float = 0.0

func setup(initial_max: float) -> void:
	max_posture = maxf(0.0, initial_max)
	current_posture = max_posture
	is_broken = false
	_stagger_timer = 0.0
	posture_changed.emit(current_posture, max_posture, is_broken)

func has_posture_bar() -> bool:
	return max_posture > 0.0

func apply_posture_damage(amount: float) -> bool:
	if max_posture <= 0.0 or is_broken or amount <= 0.0:
		return false
	current_posture = maxf(0.0, current_posture - amount)
	if current_posture <= 0.0:
		is_broken = true
		_stagger_timer = STAGGER_DURATION
		posture_changed.emit(0.0, max_posture, true)
		posture_broken.emit()
		return true
	posture_changed.emit(current_posture, max_posture, false)
	return false

func apply_posture_pct_burst(pct: float) -> bool:
	if max_posture <= 0.0:
		return false
	return apply_posture_damage(max_posture * clampf(pct, 0.0, 1.0))

func tick(delta: float) -> void:
	if not is_broken:
		return
	_stagger_timer -= delta
	if _stagger_timer <= 0.0:
		is_broken = false
		max_posture = roundf(max_posture * RECOVERY_SCALING)
		current_posture = max_posture
		posture_changed.emit(current_posture, max_posture, false)
		posture_recovered.emit()

func _process(delta: float) -> void:
	tick(delta)

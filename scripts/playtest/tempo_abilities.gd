extends RefCounted
## Shared real-time tempo ability constants and pure helpers.
## 1 main-series turn = 10 seconds = 600 simulated frames at 60 Hz.
const ROUND_FRAMES := 600
const TRUANT_ABILITY := 54
const TRUANT_ROUNDS := 1
const TRUANT_FRAMES := ROUND_FRAMES * TRUANT_ROUNDS
const SLOW_START_ABILITY := 112
const SLOW_START_ROUNDS := 5
const SLOW_START_FRAMES := ROUND_FRAMES * SLOW_START_ROUNDS


static func truant_blocks(fighter, frame_number: int) -> bool:
	if fighter == null or int(fighter.hp) <= 0:
		return false
	if int(fighter.ability_id) != TRUANT_ABILITY:
		return false
	return frame_number < int(fighter.truant_until)


static func truant_remaining(fighter, frame_number: int) -> int:
	if fighter == null or int(fighter.hp) <= 0 or int(fighter.ability_id) != TRUANT_ABILITY:
		return 0
	return maxi(0, int(fighter.truant_until) - frame_number)


static func slow_start_remaining(fighter, frame_number: int) -> int:
	if fighter == null or int(fighter.hp) <= 0 or not bool(fighter.slow_start_applied):
		return 0
	if int(fighter.slow_start_epoch) < 0:
		return 0
	return maxi(0, int(fighter.slow_start_epoch) + SLOW_START_FRAMES - frame_number)


static func half_stat(value: int) -> int:
	return maxi(1, floori(float(value) * 0.5))

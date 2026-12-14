extends RefCounted

const FRAMES = preload("res://assets/pokemon/sprites/0658-ash-golden-shuriken-front.png")
const COLUMNS := 8
const RELEASE_FRAMES := 14
const CLOSE_UP_HOLD := 8
const CHARGE_BEATS := [0.13, 0.35, 0.62, 0.94]


static func frame_index(progress: float, release_left: int) -> int:
	if release_left > 0:
		if release_left > 10:
			return 5
		return 6 if release_left > 5 else 7
	return CHARGE_BEATS.bsearch(progress, false)

extends SceneTree

## Regression check for the SpriteCollab role import rules and atlas dimensions.
## The full per-pixel motion audit lives in scripts/tools/audit_sprite_actions.py.

const StarterArt = preload("res://scenes/playtest/starter_art.gd")

const EXPECTED_ROLE_ATLASES := {
	"0016": {"flight": "hop-hop.png"},
	"0050": {"ranged": "combat-attack.png", "special": "combat-attack.png",
		"ground": "combat-attack.png"},
	"0053": {"ranged": "combat-shoot.png", "special": "combat-shoot.png"},
	"0201": {"hop": "hop-rotate.png", "down": "combat-sleep.png"},
	"0266": {"walk": "combat-attack.png", "hurt": "combat-attack.png"},
	"0268": {"walk": "combat-attack.png", "hurt": "combat-attack.png"},
	"0282": {"ranged": "combat-appeal.png", "special": "combat-appeal.png",
		"ground": "combat-appeal.png"},
	"0700": {"clash": "combat-shoot.png", "down": "combat-sleep.png"},
	"0724": {"clash": "combat-shoot.png"},
	"0816": {"hop": "hop-leapforth.png"},
}
const WITHOUT_FLIGHT := ["0201"]

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for stem: String in EXPECTED_ROLE_ATLASES:
		var art := StarterArt.from_stem(stem) as StarterArt
		if art == null:
			_fail("%s has no animation index." % stem)
			continue
		for role: String in EXPECTED_ROLE_ATLASES[stem]:
			if not art.clips.has(role):
				_fail("%s is missing role '%s'." % [stem, role])
				continue
			var clip: StarterArt.Clip = art.clips[role]
			var expected: String = EXPECTED_ROLE_ATLASES[stem][role]
			var actual := clip.texture.resource_path.get_file()
			if actual != expected:
				_fail("%s role '%s' uses %s instead of %s." % [stem, role, actual, expected])
		if stem in WITHOUT_FLIGHT and art.clips.has("flight"):
			_fail("%s should not emit a pose-frozen optional flight clip." % stem)
		for role: String in art.clips:
			var clip: StarterArt.Clip = art.clips[role]
			var columns := clip.texture.get_width() / 128
			if clip.texture.get_height() != 1024 or columns != clip.end_ticks.size():
				_fail("%s role '%s' atlas %s does not match its %d frame timings." % [
					stem, role, clip.texture.resource_path.get_file(), clip.end_ticks.size()])
	if failures > 0:
		push_error("Sprite action role test failed with %d error(s)." % failures)
		quit(1)
		return
	print("Sprite action role test passed: %d species fixtures." % EXPECTED_ROLE_ATLASES.size())
	quit(0)


func _fail(message: String) -> void:
	failures += 1
	push_error(message)

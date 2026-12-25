extends RefCounted
## Battle presentation ONLY. x = atlas texel scale; y = body-relative fallback socket scale.
## A pair of two presentation measurements, NOT independent horizontal/vertical stretch.
const StarterV3 := preload("res://scripts/playtest/starter_body_scale.gd")
const OtherForms := preload("res://assets/pokemon/data/roster_visual_metrics.gd")

static func resolve(entry: Dictionary, arena_default: float) -> Vector2:
	var baseline := StarterV3.resolve(entry, arena_default)
	var dex := int(entry.id)
	var key := int(entry.get("playtest_id", dex))
	# Never apply a second gain to the approved starters or either hidden reference.
	if key == 65802 or key == 49701 or StarterV3.REVIEW.has(key):
		return baseline
	# A new alternate form must have its own roster key and be audited; don't
	# accidentally use the normal form's art profile even when they share a dex ID.
	if int(entry.get("form", 0)) != 0 and (not entry.has("playtest_id") or key == dex):
		return baseline
	var row: Dictionary = OtherForms.FORMS.get(key, {})
	if row.is_empty() or String(row.stem) != String(entry.get("asset_stem", "%04d" % dex)):
		return baseline
	return baseline * maxf(1.0, float(row.factor))

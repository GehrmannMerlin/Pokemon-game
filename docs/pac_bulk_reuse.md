# PAC bulk local art preview

The formal 534-species learning pool contains 588 unique moves. At pinned
Auto Chess commit e4d1e3f76e4e2a6c21e9a7cbb128cf23ec21b828, 285 candidates
were matched: 187 exact source directories and 98 named animation entries.
Of those, 130 use existing art (including the approved 16 PAC moves) and
were preserved. This trial introduces 107 missing visual mappings: 89
same-name sequences and 18 semantically audited upstream frame aliases.
The deduplicated set is 103 source groups and 1548 verified original PNGs.
The remaining 48 missing mapped cases consist of 8 partial components,
15 incompatible mappings and 25 procedural effects with no direct
sequence. No inappropriate artwork is silently substituted.

assets/art/pac_bulk/manifest.json records the source paths, Git object
IDs, SHA-256 hashes, actual original frame dimensions/timing, visual
mode and existing game-rule limitation for each integrated move.
Source assets are separate from the approved bespoke renderer and from
the earlier manually integrated sixteen. The registry only adds visual
metadata. No accuracy, PP, native damage, eligibility, hitbox or other
battle rule is rewritten. Native hit/actual status receipt hooks trigger
visuals; target-status cast cues and paid self/field casts are not proof
of successful status or mechanic. Fifty-seven new visual mappings have
pre-existing rule approximations or missing settlement; the CSV records
them explicitly. They are not represented as fully faithful gameplay.
See docs/pac_bulk_reuse_audit.csv for all 285 candidates.

Special alias adaptations: Poison/Toxic colored flight and impact phases,
Electro Ball electrical flight/impact, Octazooka ink tint and smoke,
three actual Triple Kick hits each render the source paw (no fabricated
extra damage), Mega Punch icon pop, source-tinted Sweet Scent/Poison Gas/
Expanding Force. Rock Wrecker's two source PNGs have 0 FPS in upstream
atlas and are treated as separate sprite variants, not a timed sequence.
No new audio or music.

**Local evaluation only.** The source repository's GPL-3.0 code license
does not establish each sprite's redistribution rights. Do not publish
these unverified assets in a Windows export or push them to GitHub until
rights have been confirmed separately.

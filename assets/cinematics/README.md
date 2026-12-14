# Emerald opening video

Place the original opening capture at `assets/cinematics/emerald_intro.ogv`.
For Godot 4.3's built-in `VideoStreamPlayer`, use Ogg Theora (`.ogv`) and put
the opening music in audio track 0. A 3:2 image ratio matches the Game Boy
Advance frame; the player letterboxes other window sizes.

The clip plays once when the game starts. Any key skips to the existing title
screen, and the existing title-screen music starts there. Returning to the
title screen from the story does not replay the intro.

The one-frame GIF from Spriters Resource is a static sprite sheet, not the
opening movie, so it is not used as the playable video.

@echo off
pushd "%~dp0..\.."
Godot_v4.7.2-stable_win64.exe --path . --script res://scripts/tools/town_sample.gd
popd

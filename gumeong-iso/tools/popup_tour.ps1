# 모든 팝업창을 10초 간격으로 차례로 띄워 본다 (대표님 2026-12-21)
$godot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.2-stable_win64.exe'
& $godot --path (Split-Path $PSScriptRoot -Parent) --script res://tools/popup_tour.gd

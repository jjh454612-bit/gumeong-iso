# 확인용: 치트 + 대형마트로 바로 시작 (코너 설치 시험).
$godot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.2-stable_win64.exe'
& $godot --path (Split-Path $PSScriptRoot -Parent) res://shop3d/shop.tscn -- cheat bigmart

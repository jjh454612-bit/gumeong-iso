# 확인용: 돈·다이아 가득, 잠금 없음, 4배속. 진짜 저장과 따로 저장됨.
$godot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.2-stable_win64.exe'
& $godot --path (Split-Path $PSScriptRoot -Parent) res://shop3d/shop.tscn -- cheat owl

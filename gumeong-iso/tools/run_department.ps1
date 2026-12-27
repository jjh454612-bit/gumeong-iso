# 확인용: 대형마트에서 시작. 메뉴의 지도에서 백화점을 누르면 짓고, 공사는 5초면 끝난다.
$godot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.2-stable_win64.exe'
& $godot --path (Split-Path $PSScriptRoot -Parent) res://shop3d/shop.tscn -- cheat three

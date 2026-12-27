# 확인용: 집 일곱 채 구경(왼쪽 위 단추로 바꾸기). 진짜 저장은 건드리지 않음.
$godot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.2-stable_win64.exe'
& $godot --path (Split-Path $PSScriptRoot -Parent) --script res://tools/home_show.gd -- @args

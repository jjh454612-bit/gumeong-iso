# 확인용: 새 가게 앞에 차를 모두 세워 두고 시작. 진짜 저장은 건드리지 않음.
$godot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.2-stable_win64.exe'
& $godot --path (Split-Path $PSScriptRoot -Parent) --script res://tools/car_show.gd

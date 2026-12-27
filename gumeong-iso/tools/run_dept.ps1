# 확인용: 백화점 다섯 층과 큰 매장 층에 매장을 섞어 놓고 시작(왼쪽 위 층 단추). 진짜 저장은 건드리지 않음.
$godot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.2-stable_win64.exe'
& $godot --path (Split-Path $PSScriptRoot -Parent) --script res://tools/dept_show.gd -- @args

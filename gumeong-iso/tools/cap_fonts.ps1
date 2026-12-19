$godot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.2-stable_win64.exe'
& $godot --path (Split-Path $PSScriptRoot -Parent) --script 'C:/Users/jjh45/AppData/Local/Temp/claude/s/990411508966/scratchpad/font_cmp.gd' --resolution 1280x720 | Out-Null

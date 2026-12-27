extends SceneTree
## 제미나이 그림 부품을 좌우 대칭으로 다듬는다: 왼쪽 절반을 뒤집어 오른쪽에 붙임 (좌우 테두리 굵기 맞춤, 2026-12-21)
func _initialize():
	for path in OS.get_cmdline_user_args():
		var img := Image.load_from_file(path)
		var w := img.get_width()
		for y in img.get_height():
			for x in range(w/2,w):
				img.set_pixel(x,y,img.get_pixel(w-1-x,y))
		img.save_png(path)
		print("대칭 ",path.get_file())
	quit()

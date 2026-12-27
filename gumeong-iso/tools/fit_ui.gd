extends SceneTree
## 제미나이 그림 부품을 화면 크기에 맞게 미리 줄이고 좌우 대칭으로 맞춘다 (2026-12-21)
## 큰 그림을 화면에서 줄여 그리면 양 끝이 화면 픽셀에 걸리는 위치가 달라 한쪽만 흐려진다.
## 인자: 원본 저장경로 결과경로 가로칸 세로칸 배율  (가로·세로칸은 투명 여백을 양쪽 똑같이 붙인 크기)
func _initialize():
	var a := OS.get_cmdline_user_args()
	var src := Image.load_from_file(a[0])
	src.convert(Image.FORMAT_RGBA8)
	var pw := int(a[2]); var ph := int(a[3]); var f := float(a[4])
	var img := Image.create(pw,ph,false,Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	img.blit_rect(src,Rect2i(Vector2i.ZERO,src.get_size()),Vector2i((pw-src.get_width())/2,(ph-src.get_height())/2))
	img.resize(roundi(pw*f),roundi(ph*f),Image.INTERPOLATE_LANCZOS)
	var w := img.get_width()
	for y in img.get_height():
		for x in range(w/2,w):
			img.set_pixel(x,y,img.get_pixel(w-1-x,y))
	img.save_png(a[1])
	print("맞춤 ",a[1].get_file()," ",img.get_size())
	quit()

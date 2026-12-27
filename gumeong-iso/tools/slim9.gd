extends SceneTree
## 9칸 늘이기 그림의 가운데를 짧게 잘라 낸다: 가운데가 줄어들면 흐린 축소본(밉맵)이 쓰여
## 모서리와 가운데 테두리 두께·밝기가 달라 보이므로, 늘리기만 하도록 (2026-12-21)
## 인자: 원본 결과 왼 위 오른 아래 (원본 픽셀) 가운데폭
func _initialize():
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	var l := int(a[2]); var t := int(a[3]); var r := int(a[4]); var b := int(a[5]); var m := int(a[6])
	var w := img.get_width(); var h := img.get_height()
	var cx := (w-m)/2; var cy := (h-m)/2
	var mx := m if w-l-r > m else w-l-r
	var my := m if h-t-b > m else h-t-b
	var out := Image.create_empty(l+mx+r, t+my+b, false, Image.FORMAT_RGBA8)
	var xs := [[0,0,l],[cx,l,mx],[w-r,l+mx,r]]
	var ys := [[0,0,t],[cy,t,my],[h-b,t+my,b]]
	if w-l-r <= m: xs[1] = [l,l,mx]
	if h-t-b <= m: ys[1] = [t,t,my]
	for X in xs:
		for Y in ys:
			out.blit_rect(img, Rect2i(X[0],Y[0],X[2],Y[2]), Vector2i(X[1],Y[1]))
	out.save_png(a[1])
	print("ok ",w,"x",h," -> ",out.get_size())
	quit()

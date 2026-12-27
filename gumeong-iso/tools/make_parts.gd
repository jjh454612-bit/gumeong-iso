extends SceneTree
## 오려 낸 부품(cut_kit.gd)을 게임에 쓸 크기로 만든다 (2026-12-22 대표님이 주신 제미나이 부품)
## 화면 1칸 = 그림 4픽셀. 이름, 원본, 배율, 가운데 자르기(왼 위 오른 아래, 0이면 안 자름)
const Q := "../ai-office/q/"
const OUT := "res://shop3d/ui_art/"
func part(kit: String, i: int) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://").path_join(Q+"%s/part_%02d.png"%[kit,i])); img.convert(Image.FORMAT_RGBA8)
	return img.get_region(img.get_used_rect())
## 오른쪽 아래에 찍힌 별표 자국을 왼쪽 아래를 뒤집어 덮는다
func heal(img: Image, fx: float, fy: float) -> Image:
	var w := img.get_width(); var h := img.get_height()
	for y in range(int(h*fy),h):
		for x in range(int(w*fx),w): img.set_pixel(x,y,img.get_pixel(w-1-x,y))
	return img
func slim(img: Image, l: int, r: int, m := 8) -> Image:
	var w := img.get_width(); var h := img.get_height(); var o := Image.create_empty(l+m+r,h,false,Image.FORMAT_RGBA8)
	o.blit_rect(img,Rect2i(0,0,l,h),Vector2i.ZERO); o.blit_rect(img,Rect2i((w-m)/2,0,m,h),Vector2i(l,0)); o.blit_rect(img,Rect2i(w-r,0,r,h),Vector2i(l+m,0)); return o
## 통짜 그림에서 네모 하나를 골라 여백을 잘라 낸다 (여러 조각으로 된 아이콘)
func area(kit: String, r: Rect2i) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://").path_join(Q+kit+"/all.png")); img.convert(Image.FORMAT_RGBA8)
	var c := img.get_region(r); return c.get_region(c.get_used_rect())
func put(n: String, img: Image, f := 1.0) -> void:
	if f != 1.0: img.resize(roundi(img.get_width()*f),roundi(img.get_height()*f),Image.INTERPOLATE_LANCZOS)
	img.save_png(ProjectSettings.globalize_path(OUT+n+".png")); print(n," ",img.get_size())
func _initialize():
	put("n_frame",part("ui_kit4_1222",0))
	put("n_close",heal(part("ui_kit4_1222",1),0.66,0.6))
	put("n_plate",part("ui_kit4_1222",2))
	var k := "ui_kit6_1222"
	put("n_btn_orange",slim(part(k,0),36,36)); put("n_btn_red",slim(part(k,1),36,36)); put("n_btn_cream",slim(part(k,2),36,36)); put("n_btn_grey",slim(part(k,3),36,36))
	put("n_card",slim(part(k,4),40,40)); put("n_panel",slim(part(k,5),40,40))
	put("n_track",slim(part(k,6),40,40),0.68)
	put("n_help",heal(part(k,7),0.62,0.6)); put("n_knob",part(k,8))
	put("n_pill",slim(part("ui_kit5_1222",9),40,40),0.62)
	k = "ui_kit7_1222"
	put("n_music",area(k,Rect2i(90,150,160,180))); put("n_music_off",area(k,Rect2i(340,150,165,180)))
	put("n_speaker",area(k,Rect2i(580,150,185,180))); put("n_speaker_off",area(k,Rect2i(835,150,180,180)))
	put("n_move",area(k,Rect2i(1080,150,190,190))); put("n_prev",area(k,Rect2i(80,425,180,180))); put("n_next",area(k,Rect2i(330,425,180,180)))
	put("n_heart",area(k,Rect2i(815,460,215,110))); put("n_tag",slim(area(k,Rect2i(1065,460,215,110)),44,44))
	k = "ui_kit8_1222"
	put("n_wood",area(k,Rect2i(60,50,1220,240)))
	var tray := area(k,Rect2i(60,305,1220,235)); put("n_tray",slim(tray,50,50))
	var tab := slim(tray,50,50); put("n_tab_on",tab.get_region(Rect2i(0,0,tab.get_width(),120)))   # 고른 탭은 판과 같은 그림이라 색이 이어진다
	put("n_tab_off",slim(heal(area(k,Rect2i(670,560,610,140)),0.7,0.2),50,50))
	put("n_coin_plus",part("ui_kit9_1222",0),0.4); put("n_gem_plus",part("ui_kit9_1222",1),0.4)
	quit()

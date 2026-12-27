extends RefCounted
# 색을 한 줄로 늘어놓은 작은 그림. 합쳐진 모양이 번호로 색을 찾아 쓴다.
# bake_colors.gd는 편집기에서만 돌아서 휴대폰 게임이 함께 쓰는 부분을 따로 둔다.
static func make(colors: Array) -> ImageTexture:
	var image := Image.create_empty(colors.size(),1,false,Image.FORMAT_RGB8)
	for i in colors.size():
		image.set_pixel(i,0,Color(colors[i].r+0.5/255,colors[i].g+0.5/255,colors[i].b+0.5/255))   # 버림이라 반 칸 더해 반올림
	return ImageTexture.create_from_image(image)

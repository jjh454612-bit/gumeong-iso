extends StyleBox
## 그림 틀 (대표님 2026-12-21: 코드로 그린 틀 말고 그림으로, 늘려도 이상하지 않게)
## 네 귀퉁이는 원래 비율 그대로 두고, 곧은 변만 길이 방향으로 늘린다.
## 그림이 화면보다 커서 scale만큼 가로세로 똑같이 줄여 그린다 (찌그러지지 않음).

var texture: Texture2D
var margin := Vector4(80,80,80,80)   # 그림 기준 왼쪽·위·오른쪽·아래 귀퉁이 크기
var scale := 0.2
var tint := Color.WHITE   # 흰 그림에 색을 곱해 입힘 (재고 막대 초록·노랑·빨강)
var inset := 0.0   # 칸보다 안쪽으로 줄여 그림 (막대 홈 안의 채움)

static func make(tex: Texture2D, m: Vector4, s: float) -> StyleBox:
	var box = new()
	box.texture = tex
	box.margin = m
	box.scale = s
	box.set_content_margin_all(0)
	return box

func _draw(ci: RID, rect: Rect2) -> void:
	if texture == null: return
	rect = rect.grow(-inset)
	# 막대 채움이 아주 짧으면 알약이 납작해 보여서, 적어도 동그라미 하나만큼은 그린다
	if inset > 0.0 and rect.size.x < rect.size.y: rect.size.x = rect.size.y
	if rect.size.x <= 0.0 or rect.size.y <= 0.0: return
	var ts := texture.get_size()
	var sx := [0.0, margin.x, ts.x-margin.z, ts.x]
	var sy := [0.0, margin.y, ts.y-margin.w, ts.y]
	# 칸이 귀퉁이 두 개보다 좁으면 귀퉁이를 같은 비율로 줄인다 (짧은 막대 채움)
	var kx := minf(1.0,rect.size.x/maxf(0.001,(margin.x+margin.z)*scale))
	var ky := minf(1.0,rect.size.y/maxf(0.001,(margin.y+margin.w)*scale))
	var dx := [rect.position.x, rect.position.x+margin.x*scale*kx, rect.end.x-margin.z*scale*kx, rect.end.x]
	var dy := [rect.position.y, rect.position.y+margin.y*scale*ky, rect.end.y-margin.w*scale*ky, rect.end.y]
	for i in 3:
		for j in 3:
			var src := Rect2(sx[i],sy[j],sx[i+1]-sx[i],sy[j+1]-sy[j])
			var dst := Rect2(dx[i],dy[j],dx[i+1]-dx[i],dy[j+1]-dy[j])
			if dst.size.x > 0.0 and dst.size.y > 0.0:
				RenderingServer.canvas_item_add_texture_rect_region(ci,dst,texture.get_rid(),src,tint)

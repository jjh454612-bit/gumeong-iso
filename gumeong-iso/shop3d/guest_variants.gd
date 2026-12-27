extends RefCounted

# Keys are permanent purchase IDs. The model's material names are sRGB hex codes.
const LOOKS := {
	"squirrel":["squirrel",0.80,"",{}],
	"squirrel_ash":["squirrel",0.76,"bow",{"D88B43":"98918A","97522F":"5A5353","578A51":"C84D58","96BF76":"FF9992"},"ED585A"],
	"squirrel_red":["squirrel",0.84,"",{"D88B43":"B95428","97522F":"6F321F","578A51":"376FAD","96BF76":"82BBDD"}],
	"squirrel_black":["squirrel",0.78,"",{"D88B43":"453B39","97522F":"241F22","FFE9BD":"DDBE94","578A51":"E58B33","96BF76":"FFCC6C"}],
	"rhino":["rhino",0.85,"",{}],
	"rhino_sand":["rhino",0.81,"",{"A1ADBD":"B5A698","FFCB43":"49B596","FFF1B9":"D5FFE2","4976A0":"614467"}],
	"rhino_slate":["rhino",0.88,"",{"A1ADBD":"6F7887","FFCB43":"DA504A","FFF1B9":"FFD4B3","4976A0":"364F6B"}],
	"rhino_mud":["rhino",0.79,"bow",{"A1ADBD":"91847F","FFCB43":"7792E7","FFF1B9":"D5E7FF","4976A0":"644839"},"7080CE"],
	"gibbon":["gibbon",0.83,"",{}],
	"gibbon_dark":["gibbon",0.87,"",{"D9AB76":"393435","E4493E":"F3AE2C","A92E33":"B9682A","F1BD99":"BD876E"}],
	"gibbon_gold":["gibbon",0.78,"bow",{"D9AB76":"EDBE62","E4493E":"399992","A92E33":"276362"},"39BA9F"],
	"gibbon_brown":["gibbon",0.81,"",{"D9AB76":"895B42","E4493E":"7770CB","A92E33":"54418B","F1BD99":"D59578"}],
	"giraffe":["giraffe",0.79,"",{}],
	"giraffe_pale":["giraffe",0.75,"",{"F7BE58":"FFDC98","BA692D":"C48646","6CB4DE":"F28083","A2D8F6":"FFBCAB","99603D":"65538B"}],
	"giraffe_russet":["giraffe",0.82,"",{"F7BE58":"ECAA53","BA692D":"954324","6CB4DE":"51A16B","A2D8F6":"9FDE89","99603D":"375266"}],
	"giraffe_dark":["giraffe",0.77,"",{"F7BE58":"E4B36D","BA692D":"5A3228","6CB4DE":"986AC3","A2D8F6":"E2AEFD","99603D":"514560"}],
	"hen":["hen",0.84,"",{}],
	"duck":["duck",0.76,"",{}],
	"mallard":["duck",0.82,"cap",{"FFFEF6":"166856","FFF9ED":"89482F","FFF7E2":"A39683","FFEAC3":"374D95","FFF2DC":"313237","FFAB28":"FFCA37","335C9C":"9C5036","ED4C3C":"E6A030"},"C28A49"],
	"spotdog":["dog",0.78,"bib",{"3368B3":"E7A438","E9AD69":"FFFAED","A55B36":"38343D"},"307C86"],
	"blackdog":["wdog",0.87,"scarf",{"304776":"397D80","203056":"E0AA45","FFFAEA":"393740","E5C9B1":"272531"},"FF7854"],
	"blackcat":["wcat",0.77,"bow",{"FFF4E6":"3B3944","BD3635":"7E64B2","AE202A":"AE8AD0"},"FFC446"],
	"ginger":["gcat",0.8,"beret",{"A1A3AE":"F6A144","535565":"BB5524","E983A4":"249689","FFC2D6":"94DDC2","B93868":"186260","C53268":"FFBF45","FFABBF":"FFEA94"},"197D77"],
	"creamcat":["wcat",0.86,"scarf",{"FFF4E6":"F49A42","BD3635":"4169A5","AE202A":"87B6DE"},"ED6060"],
	"lion_sky":["lion",0.76,"cap",{"B73849":"3176AC","F17852":"9DE1E0"},"327FC0"],
	"lion_mint":["lion",0.87,"bib",{"B73849":"F9DA81","F17852":"FEFBDE"},"208676"],
	"rabbit_ash":["rabbit",0.75,"bow",{"FFF4EA":"ADA7A5","DE6159":"5997BD"},"EF6380"],
	"rabbit_cocoa":["rabbit",0.86,"bib",{"FFF4EA":"B37B57","DE6159":"FFCC62"},"914963"],
	"bear_trip":["bear",0.88,"cap",{"78C6F3":"4A9569","BB3347":"F59135","9F283B":"C36029"},"F5AE37"],
	"penguin_snow":["penguin",0.77,"scarf",{},"DB394B"],
	"turtle_tea":["turtle",0.79,"beret",{"D4AF78":"538D87","9A6841":"275D63"},"864B39"],
	"chick_trip":["chick",0.72,"scarf",{"BE2238":"285795","F44338":"5DB5D8","E32A31":"4388CC"},"31928A"],
	"hamster_milk":["hamster",0.71,"cap",{"DF9245":"F5DFB5","309457":"D46348","338451":"AC3426"},"B03F33"],
	"sheep_mocha":["sheep",0.78,"bow",{"FFF7E7":"78503E","CE6895":"507BA0","FFBACA":"A7DAED","B12C66":"284B75"},"F9B64D"],
	"deer_plum":["deer",0.76,"scarf",{"317B61":"85467B","91CC94":"E698B7"},"F9C965"],
	"tiger_trip":["tiger",0.88,"cap",{"235594":"35765B","72C4EF":"9BCE79"},"368866"],
	"elephant_sun":["elephant",0.77,"beret",{"347FA7":"D56843","69C9CD":"FFBC5B","225983":"AB3A2E"},"E8A239"],
	"cheetah_run":["cheetah",0.79,"cap",{"168C87":"B33751","FF774B":"FFCF78"},"AC335C"],
	"horse_ash":["horse",0.88,"scarf",{"D99154":"D6D2CE","693929":"524752","75402C":"70616A","854B32":"726674","477CA6":"33554C","FFCC46":"719989","86B3D1":"66967B"},"C94342"],
	"otter_sea":["otter",0.76,"beret",{"263D6B":"2C8A8B","204577":"216868","375683":"59B3AC"},"276880"],
	"seaotter_rose":["seaotter",0.88,"bow",{"476F99":"A95772","63BDAF":"ED9D9C","709AC2":"E88B89"},"993D69"],
	"fennec_trip":["fennec",0.78,"scarf",{"C8B37A":"658791","9C804A":"3B6674","DECA93":"97BABD","EDD39A":"ABCED3"},"D75C36"],
	"arcticfox_berry":["arcticfox",0.86,"beret",{"539CD9":"CE5261","81C4F4":"EF9895","2C456C":"753051","415E85":"932E54"},"A93650"],
	"pig_ink":["pig",0.77,"cap",{"FFACA9":"51444A","FF9397":"57454A","D84249":"395C98","E66459":"64AFB2","FF7570":"739CD6"},"368B97"],
	"dog_chestnut":["dog",0.81,"cap",{"3368B3":"359987","E9AD69":"995336","A55B36":"60372A"},"246D63"],
	"dog_honey":["wdog",0.89,"bow",{"203056":"B95430","304776":"F2A33B","FFFAEA":"F3CD91","E5C9B1":"CE873E"},"D83E64"],
	"cat_brown":["gcat",0.74,"cap",{"535565":"543630","A1A3AE":"AD8062","E983A4":"9163BF","FFC2D6":"DEB7EF","B93868":"634294","C53268":"F9AE41","FFABBF":"FFF3AE"},"854789"],
	"rabbit_ink":["rabbit",0.80,"scarf",{"FFF4EA":"4C4750","DE6159":"247B74"},"25AC99"],
	"bear_snow":["bear",0.76,"scarf",{"673529":"DFCEBC","AC653F":"FFFBEB","78C6F3":"B397E4","BB3347":"5C578F","9F283B":"403463"},"9354A9"],
	"bear_coal":["bear",0.81,"bow",{"673529":"302527","AC653F":"443937","78C6F3":"F7C55B","BB3347":"27898A","9F283B":"16666A"},"EF697D"],
	"penguin_lemon":["penguin",0.86,"cap",{},"EAAA2D"],
	"penguin_peach":["penguin",0.80,"bow",{},"F26C91"],
	"turtle_sky":["turtle",0.75,"cap",{"D4AF78":"6CB9DB","9A6841":"365A97"},"336BAB"],
	"turtle_rose":["turtle",0.87,"scarf",{"D4AF78":"EE9287","9A6841":"AA3F51"},"E15665"],
	"chick_leaf":["chick",0.64,"bow",{"BE2238":"246D47","F44338":"9BC85E","E32A31":"60A754"},"48A064"],
	"chick_grape":["chick",0.70,"beret",{"BE2238":"603B90","F44338":"C5A0E8","E32A31":"9569CD"},"8360B8"],
	"hamster_ash":["hamster",0.65,"scarf",{"309457":"4C91C4","338451":"2F6192","DF9245":"A59D99"},"EDA429"],
	"hamster_snow":["hamster",0.74,"bow",{"309457":"F491A1","338451":"B23C62","DF9245":"FFFBF3"},"E54F70"],
	"sheep_ash":["sheep",0.86,"scarf",{"FFF7E7":"ADA4A1","CE6895":"53ADA2","FFBACA":"B0E5CF","B12C66":"256C67"},"318677"],
	"sheep_ink":["sheep",0.81,"bib",{"FFF7E7":"494047","CE6895":"E98F41","FFBACA":"FFE182","B12C66":"A53D2E"},"DB7346"],
	"deer_leaf":["deer",0.88,"bow",{"317B61":"AE392D","91CC94":"FFB254"},"D54B37"],
	"deer_blue":["deer",0.80,"bib",{"317B61":"4261A6","91CC94":"88C3DE"},"3472AC"],
	"tiger_sun":["tiger",0.76,"scarf",{"235594":"AA3D3F","72C4EF":"F5864E"},"E08C32"],
	"tiger_star":["tiger",0.81,"bow",{"235594":"75569E","72C4EF":"C09AD9"},"FFCE46"],
	"lion_berry":["lion",0.81,"scarf",{"B73849":"784489","F17852":"E197CB"},"D94065"],
	"elephant_leaf":["elephant",0.87,"bow",{"225983":"205D58","347FA7":"268974","69C9CD":"8BD7AB"},"FFC34E"],
	"elephant_lilac":["elephant",0.80,"cap",{"225983":"5F4683","347FA7":"9268BE","69C9CD":"D6AAEE"},"7054AD"],
	"cheetah_blue":["cheetah",0.87,"scarf",{"168C87":"3F80BE","FF774B":"8DE5E4"},"2D6CAA"],
	"cheetah_lime":["cheetah",0.75,"bow",{"168C87":"7BA43E","FF774B":"FFE87A"},"339355"],
	"horse_coal":["horse",0.76,"beret",{"693929":"282630","D99154":"433C40","75402C":"262432","854B32":"322B33","477CA6":"BB3954","FFCC46":"FFD87A","86B3D1":"F58B86"},"BF4051"],
	"horse_milk":["horse",0.81,"bow",{"693929":"D7B994","D99154":"FFF9E8","75402C":"E9CDA9","854B32":"D2AB87","477CA6":"378D89","FFCC46":"FFE69F","86B3D1":"7DD1BC"},"25897E"],
	"otter_berry":["otter",0.88,"scarf",{"204577":"8F3349","375683":"E58276","263D6B":"B44A54"},"C64955"],
	"otter_sun":["otter",0.80,"bow",{"204577":"A95434","375683":"FFD077","263D6B":"E7A344"},"F39A36"],
	"seaotter_leaf":["seaotter",0.76,"cap",{"476F99":"438461","63BDAF":"B7D376","709AC2":"8EBC78"},"438461"],
	"seaotter_night":["seaotter",0.80,"scarf",{"476F99":"6953A1","63BDAF":"FDCB68","709AC2":"AF8ED8"},"815CBB"],
	"fennec_berry":["fennec",0.87,"bow",{"C8B37A":"C95561","9C804A":"95354C","DECA93":"F98886","EDD39A":"FFB297"},"E94459"],
	"fennec_leaf":["fennec",0.81,"bib",{"C8B37A":"61A98E","9C804A":"296C60","DECA93":"9FDAAC","EDD39A":"B5E8B8"},"2C877D"],
	"arcticfox_gold":["arcticfox",0.76,"scarf",{"539CD9":"EEA340","81C4F4":"FFDC88","2C456C":"90452D","415E85":"BC6332"},"E38536"],
	"arcticfox_lilac":["arcticfox",0.80,"bow",{"539CD9":"9D77C7","81C4F4":"DDB7F1","2C456C":"543D80","415E85":"75559D"},"9657B6"],
	"pig_cocoa":["pig",0.87,"scarf",{"FFACA9":"B27251","FF9397":"975333","D84249":"257965","E66459":"8DCD98","FF7570":"5BAB79"},"289079"],
	"pig_milk":["pig",0.80,"bow",{"FFACA9":"FFE3CD","FF9397":"F5BAAF","D84249":"9050A2","E66459":"E89BD4","FF7570":"C17ACB"},"F5942E"],
	"hen_brown":["hen",0.76,"bow",{"FFFBF3":"B86232","FFF9ED":"B86232","FFF7E2":"964424","FFF2DC":"713321","CB4853":"328375","FFC541":"FFCF6B"},"FFC345"],
	"hen_black":["hen",0.88,"scarf",{"FFFBF3":"403D48","FFF9ED":"403D48","FFF7E2":"34323F","FFF2DC":"292734","CB4853":"E39D31","FFC541":"AA373B"},"EF8354"],
	"hen_buff":["hen",0.81,"bib",{"FFFBF3":"EFB363","FFF9ED":"EFB363","FFF7E2":"D48B3F","FFF2DC":"AF6029","CB4853":"749CDA","FFC541":"FF8158"},"436DAD"],
	"duck_rose":["duck",0.85,"bow",{"335C9C":"E8799B","ED4C3C":"B52D55"},"DC4273"],
	"duck_leaf":["duck",0.80,"beret",{"335C9C":"409974","ED4C3C":"FFBC45"},"318664"],
	"duck_lavender":["duck",0.88,"scarf",{"335C9C":"976FCA","ED4C3C":"FFD369"},"8657B7"],
	"mallard_sky":["duck",0.76,"scarf",{"335C9C":"4075AF","ED4C3C":"91DCF1"},"3A88CA"],
	"mallard_rose":["duck",0.86,"bow",{"335C9C":"AF3451","ED4C3C":"FFAD88"},"EF5673"],
	"mallard_grape":["duck",0.79,"beret",{"335C9C":"69419C","ED4C3C":"D7ACEC"},"885EBD"]
}

static func model_id(id: String) -> String:
	return LOOKS[id][0] if LOOKS.has(id) else id

static func size_for(id: String) -> float:
	if LOOKS.has(id): return LOOKS[id][1]
	return 0.67 if id in ["chick","hamster"] else 0.83

static func colors_for(id: String) -> Dictionary:
	var colors: Dictionary = LOOKS[id][3]
	if id.begins_with("mallard_"):
		return LOOKS["mallard"][3].merged(colors,true)
	return colors

# 옷 색 (대표님 2026-12-22: 털·무늬는 그 손님 그대로, 옷·모자·목도리만 올 때마다 바뀌게).
# 동물마다 옷인 색 → 역할. M 겉옷, L 밝은 무늬, D 진한 부분·바지, A 넥타이·리본
const CLOTHES := {
	"dog":{"3368B3":"M"},
	"gcat":{"E983A4":"M","FFC2D6":"L","B93868":"D","C53268":"A","FFABBF":"L"},
	"rabbit":{"DE6159":"M"},
	"bear":{"78C6F3":"M","BB3347":"A","9F283B":"D"},
	"hamster":{"309457":"M","338451":"D"},
	"sheep":{"CE6895":"M","FFBACA":"L","B12C66":"D"},
	"deer":{"317B61":"M","91CC94":"L","A72D45":"A"},
	"horse":{"FFCC46":"M","477CA6":"D","86B3D1":"L"},
	"lion":{"B73849":"M","F17852":"L"},
	"tiger":{"235594":"M","72C4EF":"L"},
	"cheetah":{"168C87":"M","FF774B":"A"},
	"elephant":{"347FA7":"M","69C9CD":"L","225983":"D"},
	"turtle":{"D4AF78":"M","9A6841":"D"},
	"pig":{"D84249":"D","E66459":"M","FF7570":"L"},
	"otter":{"204577":"M","263D6B":"D","375683":"D","DF3A44":"A","FB504A":"A"},
	"seaotter":{"63BDAF":"M","476F99":"D","709AC2":"L"},
	"fennec":{"C8B37A":"M","9C804A":"D","DECA93":"L","EDD39A":"L"},
	"arcticfox":{"539CD9":"M","81C4F4":"L","2C456C":"D","415E85":"D"},
	"chick":{"F44338":"M","E32A31":"D","BE2238":"D"},
	"hen":{"CB4853":"M","FFC541":"A"},
	"duck":{"335C9C":"M","ED4C3C":"A"},
	"wdog":{"304776":"M","203056":"D"},
	"wcat":{"BD3635":"M","AE202A":"D"},
	"squirrel":{"578A51":"M","96BF76":"L"},
	"rhino":{"FFCB43":"M","FFF1B9":"L","4976A0":"D"},
	"gibbon":{"E4493E":"M","A92E33":"D"},
	"giraffe":{"6CB4DE":"M","A2D8F6":"L","99603D":"D"},
}
# 서로 어울리는 색 묶음: M 겉옷, L 밝은 무늬, D 진한 부분, A 넥타이·모자·목도리
const OUTFITS := [
	{"M":"4F86C6","L":"B9DCF5","D":"2F4F80","A":"F2B441"},   # 파랑과 노랑
	{"M":"E2685C","L":"FFC9B5","D":"9C3540","A":"3F7F8C"},   # 산호와 청록
	{"M":"F0B73F","L":"FFE9A8","D":"40608F","A":"D9534F"},   # 노랑과 남색
	{"M":"4FA27A","L":"BFE6C4","D":"2B634F","A":"F4A24C"},   # 초록과 주황
	{"M":"9A7BC8","L":"DECDF3","D":"5B4486","A":"F3C24F"},   # 보라와 노랑
	{"M":"EE92AE","L":"FFD9E2","D":"A64A70","A":"6E8FD0"},   # 분홍과 하늘
	{"M":"3E9AA3","L":"B5E6E2","D":"235B69","A":"F47C5D"},   # 청록과 산호
	{"M":"F08C4A","L":"FFD7A8","D":"99502F","A":"3E7CA8"},   # 주황과 파랑
	{"M":"7FBF9E","L":"DDF3DC","D":"4A7D8C","A":"E8758A"},   # 연두와 분홍
	{"M":"C9434F","L":"FFD9C2","D":"3A4A68","A":"F3C65B"},   # 빨강과 남색
	{"M":"7CB7E3","L":"DCF0FB","D":"4A6FA3","A":"EC6F66"},   # 하늘과 빨강
	{"M":"41527F","L":"A9BCE3","D":"2A3556","A":"F0A7B5"},   # 남색과 분홍
	{"M":"B3C654","L":"EAF2B8","D":"647A35","A":"8565B4"},   # 연두와 보라
	{"M":"B25A86","L":"F3C3DB","D":"6E3158","A":"5DAF9B"},   # 자주와 민트
	{"M":"EBDCB9","L":"FFF7E3","D":"8A6B52","A":"C5524E"},   # 크림과 빨강
	{"M":"6C7A89","L":"CCD6DE","D":"3F4A57","A":"F5B94A"},   # 회색과 노랑
]
static var dice := RandomNumberGenerator.new()   # 가게 계산의 무작위와 섞이지 않게 따로

## 이번에 입을 옷. 털과 비슷해서 안 보이는 색은 빼고 고른다. -1은 원래 옷
static func pick_outfit(id: String) -> int:
	var clothes: Dictionary = CLOTHES.get(model_id(id),{})
	var fur := []
	for key in FUR.get(model_id(id),[]): fur.append(Color(colors_for(id).get(key,key) if LOOKS.has(id) else key))
	var choices := [-1]
	for i in OUTFITS.size():
		var main := Color(OUTFITS[i].M)
		if clothes.is_empty() or fur.all(func(c): return Vector3(c.r-main.r,c.g-main.g,c.b-main.b).length() > 0.28): choices.append(i)
	return choices[dice.randi_range(0,choices.size()-1)]

const FUR := {"dog":["E9AD69"],"gcat":["A1A3AE"],"rabbit":["FFF4EA"],"bear":["AC653F"],"hamster":["DF9245"],"sheep":["FFF7E7"],"deer":["CF834D"],"horse":["D99154"],"lion":["FFC462","AE592B"],"tiger":["FF9B32"],"cheetah":["FFCB56"],"elephant":["95B8D3"],"turtle":["86BC47"],"pig":["FFACA9"],"otter":["986044"],"seaotter":["A68B7B"],"fennec":["F7C47A"],"arcticfox":["FCFDFF"],"chick":["FFE057"],"hen":["FFFBF3"],"duck":["FFFEF6"],"wdog":["FFFAEA"],"wcat":["FFF4E6"],"squirrel":["D88B43"],"rhino":["A1ADBD"],"gibbon":["D9AB76"],"giraffe":["F7BE58","BA692D"]}

const ColorSheet = preload("res://shop3d/color_sheet.gd")
static var paints := {}   # 손님+옷 → 재질 (같은 차림은 함께 쓴다)

static func dress(actor: Node3D, id: String, outfit := -1) -> void:
	if actor.has_node("Body"):
		actor.set_meta(&"guest_id", id)
	if actor.has_meta(&"color_names") and actor.has_node("Body") and (outfit >= 0 or LOOKS.has(id)):
		var key := "%s|%d" % [id,outfit]
		if not paints.has(key): paints[key] = _paint(actor,id,outfit)
		for part in actor.get_children():
			if not part is MeshInstance3D: continue
			part.set_surface_override_material(0,paints[key][1] if part.name == &"Body" else paints[key][0])
	if LOOKS.has(id) and LOOKS[id][2] != "":
		accessory(actor,LOOKS[id][2],OUTFITS[outfit].A if outfit >= 0 else LOOKS[id][4],LOOKS[id][0])

## 색표에 이 손님의 털과 옷 색을 적어 재질을 만든다. 얼룩무늬 손님은 몸통만 무늬 재질
static func _paint(actor: Node3D, id: String, outfit: int) -> Array:
	var names: PackedStringArray = actor.get_meta(&"color_names")
	var colors: PackedColorArray = actor.get_meta(&"colors").duplicate()   # 복사하지 않으면 다음 손님 색까지 바뀐다
	var look: Dictionary = colors_for(id) if LOOKS.has(id) else {}
	var clothes: Dictionary = CLOTHES.get(model_id(id),{})
	for i in names.size():
		if look.has(names[i]): colors[i] = Color(look[names[i]])
		if outfit >= 0 and clothes.has(names[i]): colors[i] = Color(OUTFITS[outfit][clothes[names[i]]])
	var table: ImageTexture = ColorSheet.make(colors)
	var mat: StandardMaterial3D = actor.get_node("Body").mesh.surface_get_material(0).duplicate()
	mat.albedo_texture = table
	var body: Material = mat
	if id in ["spotdog","creamcat"]:
		body = ShaderMaterial.new()
		body.shader = preload("res://shop3d/guest_coat.gdshader")
		body.set_shader_parameter("table",table)
		body.set_shader_parameter("count",float(names.size()))
		body.set_shader_parameter("coat",float(names.find("E9AD69" if id == "spotdog" else "FFF4E6")))
		body.set_shader_parameter("spotted",id == "spotdog")
		body.set_shader_parameter("patch_color",Color("393640" if id == "spotdog" else "FFF9ED"))
	return [mat,body]

static func can_hire(id: String) -> bool:
	var kind := model_id(id)
	return kind not in ["turtle", "chick"] and ResourceLoader.exists("res://shop3d/models/aprons/" + kind + ".glb")

# Call after dress(), before or after Walk.bind(). Body follows the torso pivot.
static func set_employed(actor: Node3D, employed: bool) -> bool:
	var parent := actor.get_node_or_null("Torso")
	if parent == null:
		parent = actor
	var body := parent.get_node_or_null("Body")
	if body == null:
		return false
	var apron := body.get_node_or_null("StaffApron")
	if not employed:
		if apron != null:
			for item in apron.get_meta(&"covered"):
				item.show()
			apron.free()
		return true
	if apron != null:
		return true
	var id: String = actor.get_meta(&"guest_id", "")
	if not can_hire(id):
		return false
	var scene := load("res://shop3d/models/aprons/" + model_id(id) + ".glb") as PackedScene
	if scene == null:
		return false
	apron = scene.instantiate()
	apron.name = "StaffApron"
	# 손가방은 걷기 적용 후 어깨와 팔 아래에 있으므로 하위 노드까지 찾는다.
	var covered: Array[Node3D] = []
	for style in ["scarf", "bib", "Bag"]:
		var item := parent.find_child(style, true, false) as Node3D
		if item != null and item.visible:
			item.hide()
			covered.append(item)
	apron.set_meta(&"covered", covered)
	body.add_child(apron)
	return true

# 모자·목도리도 한 덩어리. 색 번호 0은 천, 1·2는 장식
static var accessories := {}
static func piece(list: Array, color: int, pos: Vector3, radii: Vector3, tilt := 0.0) -> void:
	list.append([color,Transform3D(Basis(Vector3.BACK,tilt)*Basis.from_scale(radii*2),pos)])

static func _join(list: Array) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radial_segments = 24
	ball.rings = 12
	var source := ball.get_mesh_arrays()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for item in list:
		var base := points.size()
		points.append_array(item[1]*source[Mesh.ARRAY_VERTEX])
		var lean: Basis = item[1].basis.inverse().transposed()
		for n in source[Mesh.ARRAY_NORMAL]:
			normals.append((lean*n).normalized())
			uvs.append(Vector2((item[0]+0.5)/3.0,0.5))
		for i in source[Mesh.ARRAY_INDEX]: indices.append(base+i)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func accessory(actor: Node3D, style: String, color: String, kind: String) -> void:
	var item := MeshInstance3D.new()
	item.name = style
	actor.add_child(item)
	var list := []
	var trim := ["FFFFFF","FFFFFF"]
	match style:
		"cap","beret":
			item.position = Vector3(-0.13,3.12 if kind=="lion" else 2.77,0.13)
			item.rotation.z = 0.15
			piece(list,0,Vector3.ZERO,Vector3(.585,.255,.535))
			piece(list,0,Vector3(0,.257,0),Vector3(.084,.078,.084))
			if style == "cap":
				piece(list,0,Vector3(0,-.096,.408),Vector3(.535,.057,.422))
				piece(list,1,Vector3(0,.044,.519),Vector3(.114,.099,.029))
				trim[0] = "FFF2C2"
		"scarf":
			piece(list,0,Vector3(0,1.015,0),Vector3(.693,.15,.619))
			piece(list,0,Vector3(.235,.761,.54),Vector3(.125,.304,.068),.28)
			piece(list,1,Vector3(.297,.585,.574),Vector3(.116,.032,.042),.28)
			trim[0] = "FFE9AE"
		"bow":
			item.position = Vector3(.43,2.75,.75) if kind == "sheep" else Vector3(.54,2.623,.472)
			item.rotation.z = -.32
			for s in [-1,1]:
				piece(list,0,Vector3(s*.168,0,0),Vector3(.179,.16,.104),s*.32)
			piece(list,1,Vector3(0,0,.063),Vector3(.098,.104,.086))
			trim[0] = "FFE0A0"
		"bib":
			piece(list,0,Vector3(0,.56,0),Vector3(.63,.35,.565))
			for s in [-1,1]:
				piece(list,0,Vector3(s*.272,.923,.461),Vector3(.075,.302,.061),-s*.28)
				piece(list,1,Vector3(s*.24,.835,.546),Vector3(.05,.05,.03))
			piece(list,0,Vector3(0,.65,.505),Vector3(.362,.292,.076))
			piece(list,2,Vector3(0,.629,.578),Vector3(.178,.105,.03))
			trim = ["FFCA59","FFE7AC"]
	if not accessories.has(style): accessories[style] = _join(list)
	item.mesh = accessories[style]
	var key := style+color
	if not paints.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = ColorSheet.make([Color(color),Color(trim[0]),Color(trim[1])])
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		paints[key] = mat
	item.material_override = paints[key]

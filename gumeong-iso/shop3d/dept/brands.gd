extends RefCounted
# 백화점 매장 53곳과 층 공사. 이름은 대표님이 지음(2026-12-22), 값은 임시(2026-12-26, 대형마트 한 달 순이익 20만쯤에 맞춤)
const C := 21.6/7.0
const TABS := ["가방","보석","화장품","옷","신발","카페","먹거리","전자제품","큰 매장"]
const GRADES := ["보통","고급","최고급"]
const COIN := [400000,900000,2000000]    # 입점비
const GEM := [0,60,200]
const MONTH := [30000,65000,140000]      # 한 달 수입
# 층을 올리는 값과 달수. 여섯째는 영화관
const FLOORS := [[4000000,300,6],[3000000,0,2],[4000000,0,2],[5000000,0,2],[6000000,0,3],[8000000,200,4]]
const CINEMA_MONTH := 350000
const TOP := 6
const ROWS := [1.5,4.5,7.5,13.5,16.5]   # 매장 가운데 줄 (18칸 가운데)
# 큰 매장: 차지하는 자리, 가운데 줄, 값, 다이아, 한 달 수입
const WIDE := {"bookstore":[[0,1,2,5,6,7],4.5,2000000,60,170000],"kidscafe":[[3,4,8,9],15.0,1500000,40,120000]}
# 번호: 이름, 갈래, 등급, 간판 글자색, 직원
const SHOPS := {
	"roibeu":["로이브땅",0,0,"6b3f26","dog"],"kkochi":["꼬치",0,0,"d8635c","pig"],"chanal":["채날",0,1,"2b2a2e","sheep"],"gossi":["고씨",0,1,"1f5a42","gcat"],"pureot":["푸렀다",0,1,"5f93c4","rabbit"],"espre":["에스프레메스",0,2,"6b3a24","deer"],"goyangid":["고양이드",0,2,"ffe3a0","wcat"],
	"swaro":["스와로보드",1,0,"4a6f8f","duck"],"pandada":["판다다",1,0,"2b2a2e","bear"],"tiara":["티아라와 귀",1,1,"3f2466","elephant"],"bolgaji":["볼가지",1,1,"1d5560","squirrel"],"carbo":["까르보띠에",1,2,"8a5a24","giraffe"],"clover":["세잎클로버",1,2,"1f5a41","rabbit"],
	"echwi":["에취드",2,0,"3f9d7f","chick"],"olive":["올리브늙",2,0,"5a3a22","turtle"],"stload":["ST로딩",2,1,"343a78","cat"],"seolle":["설레수",2,1,"c04a70","hamster"],"daom":["다옴",2,2,"24355f","hen"],"lips":["입술로랑",2,2,"ffe3c8","pig"],
	"uniq":["유니크",3,0,"b9675a","rabbit"],"geobuk":["거북이",3,0,"5d7d4f","turtle"],"tom":["톰브라우니",3,1,"4a2a20","bear"],"apollo":["아폴로",3,1,"2f4672","penguin"],"gwang":["광역시",3,2,"3a3b41","gcat"],"mung":["뭉글레앙",3,2,"3f78a3","sheep"],"balle":["발레이시아",3,2,"b0505a","duck"],
	"canvas":["캔버스",4,0,"8a5a3a","cat"],"ppans":["빤스",4,0,"6b4a30","hamster"],"pyobeom":["표범",4,1,"4a5a2f","rabbit"],"heonbal":["헌발란스",4,1,"55575f","elephant"],"samseon":["삼선",4,2,"ffe3a8","penguin"],"naki":["나의 키",4,2,"ffe3a8","gcat"],
	"mini":["미니커피",5,0,"b06a14","chick"],"appda":["앞다방",5,0,"6b4029","pig"],"eodiya":["어디야",5,1,"2f4b7c","turtle"],"dugae":["두개다방",5,1,"b02e35","sheep"],"dal":["달다방",5,2,"26315f","hen"],"red":["레드바틀",5,2,"b3242b","wcat"],"stick":["막대기셋",5,2,"2f6247","bear"],
	"burger":["햄버거집",6,0,"b5452f","hamster"],"bingsu":["빙수집",6,0,"3f7fa6","sheep"],"baguette":["서울바게뜨",6,1,"4c5561","turtle"],"samsibi":["32",6,2,"c2456f","gcat"],"hagin":["하긴다조아",6,2,"6a1a2b","rabbit"],
	"saomi":["45美",7,0,"d9601f","chick"],"son":["손",7,0,"fff0d0","dog"],"elgo":["엘고양이",7,1,"7d2b48","gcat"],"daitson":["다있손",7,1,"ffffff","elephant"],"sasung":["사성",7,2,"3d7fb0","penguin"],"mango":["망고",7,2,"d9702a","giraffe"],
	"toystore":["장난감",8,0,"c0453c","hamster"],"kidscafe":["키즈카페",8,0,"b8586a","bear"],"bookstore":["서점",8,0,"2f5f46","squirrel"],
}
static func name_of(id: String) -> String: return "영화관" if id == "cinema" else SHOPS[id][0].replace("美","미")   # 게임 글씨체에 없는 한자
static func grade(id: String) -> int: return 0 if id == "cinema" else SHOPS[id][2]
static func coin(id: String) -> int: return WIDE[id][2] if WIDE.has(id) else COIN[grade(id)]
static func gem(id: String) -> int: return WIDE[id][3] if WIDE.has(id) else GEM[grade(id)]
static func month(id: String) -> int: return CINEMA_MONTH if id == "cinema" else (WIDE[id][4] if WIDE.has(id) else MONTH[grade(id)])
static func center(slot: int) -> Vector2: return Vector2(-5.0*C if slot < 5 else 5.0*C,(ROWS[slot%5]-9.0)*C)
## 그 매장이 들어갈 자리들
static func spots(id: String, slot: int) -> Array: return WIDE[id][0] if WIDE.has(id) else [slot]

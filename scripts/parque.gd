extends RefCounted
## Cada letra ocupa um bloco de 2 px. Silhuetas desenhadas na resolução do menu.
const PALETTE := {"d":"302044","p":"aa6098","r":"f4667c","g":"ffd377","w":"fff1cf","v":"6c54a2","a":"79e5d1","b":"4787bb"}
const ICONS := [
	["...rg.....rg...", "...r......r....","...g..gg..g....","..rrrggggrrr...",".rrrrwwwwrrrr..",".gggggggggggg..",".wrwbddddbwrw..",".wrwb....bwrw..",".wrwb....bwrw..","ggggg....ggggg."],
	[".......rg......",".......g.......",".....rrwrr.....","...rrwwrwwrr...",".rrwwwrrrwwwrr.","ggggggggggggggg",".g....g.g....g.",".g..w.g.g..w.g.",".gwww.g.gwww.g.",".gw.w.g.gw.w.g.","rrrrrrrrrrrrrrr","ggggggggggggggg"],
	[".........rrr...","........rwrrr..",".......rr...rr.","..ww..rr.....r.",".wrrwrr......gr","..ggrr..aa...gr","...rgg..rrr..gr","..rrgg..rgrr.gr",".rr.gg..gggrrgr","rr..gg..ggg.rrr"],
	[".......wggg....",".......w.......",".....aaaaa.....","....aawaaaa....","...aawaaaaaa...","....ggggggg....","....rwwrwwr....","....rwwrwwr....","...aaaaaaaaa...","...arwwrwwra...","....rwwrwwr....","...ggggggggg..."],
	["......ggg......",".....gawag.....","..gg.gwwbg.gg..",".gawgawwbggawg.",".gwbgaabaggwbg.",".gabgbbaaggabg.",".gbagbaawggbag.",".gawgawwbggawg.",".ggggggggggggg.","ppppppppppppppp"],
	["...gg.....gg...","..grrg...grrg..","..grrrgggrrrg..","...gggrrrggg...",".rrrrrgggrrrrr.",".wwwwwgggwwwww.",".rrrrrgggrrrrr.","..pprrgggrrpp..","..pprrgggrrpp..","..ppppgggpppp.."],
	["...........ww..",".........wwa...","..vvvvv...w....","..bwwab..ggg...","..bwabb...p....","..bvvvbpppppp..","..vvvvaaaavaa..",".ggggggggggggr.","..pgp..pgp..prr","...p....p....p."],
	[".......g.......","......ggg......",".......g.......","...rrrrrrrrr...","....awawawa....","....ggggggg....",".....gvvvg.....",".....gawag.....",".....gvaag.....",".....ggggg.....","....ggvvvgg....","...ggvvvvvgg..."],
	["....vvvvvvv....","....vpvvvvv....","....vpvvvvv....","....ggggggg....","..vvvvvvvvvvv..","....rrwwwrr....","..rrwwrrrwwrr..",".rwwwrrrrrwwwr.","ggggggggggggggg",".pwwpwwpwwpwwp."],
	["..gg.......gg..","...b.......b...","..vvvvvvvvvvv..",".vaaawaaaaaaav.",".vaarrraarrraw.",".varwrrrrrrrav.",".vaarrrrrrraav.",".vaaarrrrraaar.",".vbaaarrraaabv.",".vbbaaaraabbv..","..ggggggggggg..","..pp.......pp.."]
]

static func icon(h: Hud, at: Vector2, index: int, locked: bool) -> void:
	var rows: Array = ICONS[index]
	for outline in [true,false]:
		for j in rows.size():
			var row: String = rows[j]
			for i in row.length():
				var key := row.substr(i,1)
				if key == ".":
					continue
				var p := at + Vector2(i*2-15,(j-rows.size())*2)
				if outline:
					h.draw_rect(Rect2(p-Vector2.ONE,Vector2(4,4)),Color("24183e"))
				else:
					var paint := Color.from_string(PALETTE[key],Color.WHITE)
					h.draw_rect(Rect2(p,Vector2(2,2)),paint.lerp(Color("625488"),0.51 if locked else 0.0))

static func draw(h: Hud, points: Array, selected: int, unlocked: int) -> void:
	var t := h.clock
	var gold := Color("ffdb82")
	var ink := Color("231a45")
	h.draw_rect(Rect2(10,37,460,180),Color("303460"))
	# Canal com reflexos curtos e ilhas arborizadas.
	for i in 142:
		var x := 13 + (i*67)%446
		var y := 40 + (i*43)%172
		h.draw_rect(Rect2(x,y,3+roundi(2+sin(t+i)*2),1),Color("79cfeb55"))
	for row: int in [82,162]:
		for i in 44:
			var y: int = row-13+roundi(4*sin(i*1.7))
			h.draw_rect(Rect2(17+i*10,y,10,48),Color("22224e"))
			h.draw_rect(Rect2(17+i*10,y,10,44),Color("28737c"))
			h.draw_rect(Rect2(17+i*10,y,10,38),Color("49a18f"))
		for i in 18:
			var p := Vector2(24+i*25,row+(-12 if i%2 else 20))
			h.draw_rect(Rect2(p+Vector2(-1,0),Vector2(3,5)),ink)
			for j in 4:
				h.draw_rect(Rect2(p+Vector2(-6+j,-3*j),Vector2(13-j*2,4)),Color("215472").lerp(Color("80dca5"),j/4.0))
			h.draw_rect(Rect2(p+Vector2(7,1),Vector2(2,2)),Color("ffb598"))
	for i in range(1,points.size()):
		var start: Vector2 = points[i-1]
		var finish: Vector2 = points[i]
		h.draw_line(start,finish,ink,9)
		h.draw_line(start,finish,Color("b97678") if i<unlocked else Color("655183"),6)
		for j in range(1,14):
			var p := start.lerp(finish,j/14.0).round()
			var c := gold if i<unlocked else Color("9f8cb0")
			if i<unlocked and j==int(t*8)%14:
				h.draw_rect(Rect2(p-Vector2(2,2),Vector2(5,5)),Color("ffc769"))
				c = Color.WHITE
			h.draw_rect(Rect2(p-Vector2.ONE,Vector2(3,3)),c)
	for i in points.size():
		var p: Vector2 = points[i]
		var active := selected == i
		var locked := i >= unlocked
		if active:
			var corner := p+Vector2(0,-8)
			for sx: int in [-1,1]:
				for sy: int in [-1,1]:
					var tip := corner+Vector2(sx*25,sy*22)
					h.draw_rect(Rect2(tip+Vector2(-8 if sx==1 else 0,0),Vector2(10,2)),gold)
					h.draw_rect(Rect2(tip+Vector2(0,-8 if sy==1 else 0),Vector2(2,10)),gold)
			for j in 4:
				var q := (p+Vector2(0,-8)+Vector2.from_angle(t+j*PI/2)*26).round()
				h.draw_rect(Rect2(q-Vector2(3,0),Vector2(7,1)),Color.WHITE)
				h.draw_rect(Rect2(q-Vector2(0,3),Vector2(1,7)),Color.WHITE)
		h.draw_rect(Rect2(p+Vector2(-20,-1),Vector2(40,8)),ink)
		h.draw_rect(Rect2(p+Vector2(-18,-1),Vector2(36,5)),gold if active else Color("b07088"))
		icon(h,p+Vector2(0,roundf(sin(t*3)*2)-2 if active else 0),i,locked)
		var festival := int(Save.data.get("clears",0))>0
		if festival or (i in [1,4,8] and i+1 < unlocked):
			for k in 7:
				var paint := ["ffdb82","76ece2","ff93af","c1a5ff"]
				var c := Color(paint[posmod(k+floori(t*2),4)])
				h.draw_rect(Rect2(p+Vector2(k*5-16,0),Vector2(3,3)),c)
			if i in [1,4,8] or festival:
				var star := p + Vector2(-16,-16+roundf(2*sin(t*3+i)))
				h.draw_rect(Rect2(star-Vector2(3,0),Vector2(7,1)),gold)
				h.draw_rect(Rect2(star-Vector2(0,3),Vector2(1,7)),Color.WHITE)
		if locked or i < unlocked - 1 or (i == 9 and int(Save.data.get("clears",0))>0):
			h.draw_rect(Rect2(p+Vector2(8,-4),Vector2(16,16)),ink)
			Moldura.sign(h,"cadeado" if locked else "estrela",p+Vector2(16,4))
		if active:
			var q := p+Vector2(0,15)
			for j in 5:
				h.draw_rect(Rect2(q.x-j*2,q.y+j*2,2+j*4,2),gold)

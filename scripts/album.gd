extends RefCounted
## O cartão do Parque continua ligado à chegada na parada, como na v045.
## Os cinco cartões novos são conquistados ao concluir o respectivo capítulo.
const NOTES := [
	"A Flor acordou no meu colo!", "A Manivela voltou a girar!",
	"Dois corações no mesmo cavalo.", "A calda chegou até o nariz.",
	"Qual de nós é o reflexo?", "Achamos uma canção esquecida.",
	"O trem tinha fome!", "Um pulo de cada vez.",
	"O Barão mora nas nuvens.", "Juntas, até o coração.",
	"Flor, aquele lençol piscou pra mim!", "Au! Au! O segundo foi o lago.",
	"Ei, o relógio latiu na sua hora!", "Flor, guardei a janela pra você.",
	"Minha sombra abanou o rabo primeiro!"
]
var pages:Array[int]=[]
var position:=0
var current:Texture2D

func open(t,last:=false)->void:
	pages.clear()
	t.screen="album"
	for i in 15:
		if (i<10 and i<Save.data.places) or (i>=10 and t.g.stage_done(i)):
			pages.append(i)
	position=pages.size()-1 if last else 0
	turn(t,0)

func turn(t,step:int)->void:
	position=posmod(position+step,pages.size())
	var id:=pages[position]
	current=t.cards[id] if id<10 else load("res://assets/album_v054/%02d.png"%(id+1))

func draw(t)->void:
	if pages.is_empty():open(t)
	var h:Hud=t.h
	var id:=pages[position]
	var forest:=id>=10
	var title:String=t.g.bosque.NAMES[id-10] if forest else str(Caminho.LIST[id][0]).capitalize()
	var ink:=Color("211937")
	var accent:=Hud.TEAL if forest else Hud.GOLD
	h.draw_texture_rect(current,Rect2(0,0,480,270),false)
	t._back_button(Vector2(8,7))
	Moldura.panel(h,Rect2(104,5,368,23),ink,accent,0.97)
	var progress:="Lembranças %02d/15     Estrelas %d/30     Retratos %d/3"%[pages.size(),Save.data.luzes.size(),t.g.bosque.photo_count()]
	PixelFont.draw(h,Vector2(288-floorf(PixelFont.width(progress)*0.5),11),progress,Hud.CREAM)
	Moldura.panel(h,Rect2(7,230,466,35),ink,accent)
	PixelFont.draw(h,Vector2(17,234),"%02d    "%(id+1)+title,accent)
	PixelFont.draw(h,Vector2(17,248),NOTES[id],Hud.CREAM)
	for i in 15:
		var x:=323+i*9
		Moldura._round(h,Rect2(x,240 if id==i else 244,6,13 if id==i else 5),accent if i==id else Color("ba9dcb") if i in pages else Color("443558"),2)
	if pages.size()==1:
		Moldura.panel(h,Rect2(145,196,286,24),ink,Hud.GOLD)
		PixelFont.draw(h,Vector2(162,202),"Jogue a campanha para ver mais fotos",Hud.CREAM)
		return
	for side in [-1,1]:
		var r:=Rect2(7 if side<0 else 442,102,31,45)
		Moldura.panel(h,r,ink,accent,0.94)
		var c:=r.get_center().floor()
		for i in 8:
			h.draw_rect(Rect2(c.x+(3-i)*side,c.y-i-1,4,3),accent)
			h.draw_rect(Rect2(c.x+(3-i)*side,c.y+i-1,4,3),accent)
		t.hot.append([r,"pagina",side])

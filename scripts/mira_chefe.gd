extends Node2D
## Posições em pixels da grade de arte. Os quatro cantos só indicam
## limites de colisão. O X assinala o impacto, nunca o objetivo.
const DARK := Color("210f32")
const RED := Color("fa4057")
const CREAM := Color("fff5c7")

static func cross_mark(canvas:CanvasItem, center:Vector2, progress:float) -> void:
	var t:=clampf(progress,0.0,1.0)
	var beat:=0.0 if Settings.still_camera else sin(PI*t*2.0)
	var size:=5.0+roundf(beat)+float(t>=0.82)
	var p:=center.round()
	for layer in 3:
		var stroke:float=[7.0,4.0,1.5][layer]
		var color:Color=[DARK,RED,CREAM][layer]
		for side in [-1,1]:
			var end:=Vector2(size,side*size)
			canvas.draw_line(p-end,p+end,color,stroke)

static func corners(canvas:CanvasItem,center:Vector2,r:Vector2,tint:Color) -> void:
	for x in [-1,1]:
		for y in [-1,1]:
			var p:=(center+Vector2(x*r.x,y*r.y)).round()
			var pts:=PackedVector2Array([p-Vector2(x*6,0),p,p-Vector2(0,y*4)])
			canvas.draw_polyline(pts,DARK,4)
			canvas.draw_polyline(pts,tint,2)

var progress:=0.0
func _draw()->void:
	cross_mark(self,Vector2.ZERO,progress)

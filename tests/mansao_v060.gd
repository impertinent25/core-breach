extends SceneTree
const Art=preload("res://scripts/bosque_arte.gd")
func _init()->void:
	var checks:=0
	for slot in 6:
		var reference:PackedFloat64Array=[]
		for hz in [30,60,120]:
			var previous:=0.
			var age:=0.
			var cycles:=0
			for i in (12*hz+1):
				var phase:=Art._peek_phase(age,slot*2)
				var y:=5.5*sin(phase)+1.5*sin(phase*.69+slot*.66)
				if i>0:
					assert(absf(y-previous)*hz<18.0)
					if y>=0. and previous<0.:cycles+=1
				if hz==30:reference.append(y)
				elif i%(hz/30)==0:assert(absf(y-reference[i*30/hz])<.00001)
				age+=1./hz
				previous=y
				checks+=1
			assert(cycles>=3 and cycles<=6)
	print("MANSÃO OK ",checks," amostras a 30/60/120 Hz")
	quit()

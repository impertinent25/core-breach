extends SceneTree
func _init()->void:
	Save.on=false
	call_deferred("run")
func run()->void:
	Save.data=Save.blank()
	var elenco=preload("res://scripts/elenco.gd").new()
	root.add_child(elenco)
	assert(elenco.prepare())
	var orig=JSON.parse_string(FileAccess.get_file_as_string("res://assets/sonhos/v024/planos.json"))
	var n:=0
	var mudou:=0
	for id in 4:
		for frame in 180:
			var row:Array=elenco.shots[id][frame]
			assert(row.size()==orig[id][frame].size())
			for i in row.size():
				n+=1
				var p:Array=row[i]
				var q:Array=orig[id][frame][i]
				assert(p[0]==q[0] and p[4]==q[4] and p[5]==q[5])
				assert(absf(p[2]-q[2])<=12 and absf(p[3]-q[3])<=14)
				if p[0]=="isis":
					var f:=int(p[1])
					assert(f in range(0,28) or f in range(44,52))
				if p!=q:mudou+=1
	var primeira:=JSON.stringify(elenco.shots)
	assert(elenco.prepare() and JSON.stringify(elenco.shots)==primeira)
	print("PLANOS ",n," ALTERADOS ",mudou)
	elenco.queue_free()
	await process_frame
	quit()

extends SceneTree
## Exercita a reserva automática só nos três arquivos sintéticos desta execução.
const Looks := preload("res://scripts/figurino_flor.gd")

func _init() -> void:
	Save.base = "user://regressao20_%d_"%Time.get_ticks_usec()
	Save.on=false
	run.call_deferred()

func run() -> void:
	for i in Save.SLOTS:
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(Save._path(i)+suffix):
				quit(2)
				return
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	Save.on=true
	var bad:=0
	for place in 10:
		Save.use(place%3)
		Save.data.places=place+1
		Save.data.flor_look=99
		Save.data.scarf=0
		Save.data.wallet=100+place
		Save.data.jobs=[6,3,8,5,3,3]
		Save.data.jobs_mask=7
		Save.data.luzes=range(30)
		if not Save.store():
			bad+=1
		Save.use((place+1)%3)
		Save.use(place%3)
		var expected:int=[1,2,2,3,3,4,4,4,5,5][place]
		if Looks.index()!=expected or Save.data.flor_look!=expected or Save.data.wallet!=100+place:
			bad+=1
		for area in [place,10]:
			g.trilhas.open(g,area)
			if not g.trilhas.active or g.trilhas.costumes.flor!=Looks.sheet(""):
				bad+=1
			g.trilhas.close(g)
		if Save.data.jobs_mask!=7 or Save.data.luzes.size()!=30:
			bad+=1
		if not Save.store():
			bad+=1
	for i in Save.SLOTS:
		var f:=FileAccess.open(Save._path(i),FileAccess.WRITE)
		f.store_string("{")
		f.close()
		Save.use(i)
		if Save.data.wallet!=[109,107,108][i] or Looks.index()!=[5,4,5][i] or Save.data.jobs_mask!=7:
			bad+=1
		Save.erase(i)
	Save.on=false
	g.queue_free()
	await process_frame
	print("RECUPERACAO perfis=3 paradas=10 falhas=",bad)
	quit(bad)

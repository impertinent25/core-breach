extends SceneTree
const Beam:=preload("res://scripts/luar.gd")
const Canopy:=preload("res://assets/bosque_v035/arvores.png")

func _init()->void:
	var sky:=Beam.new()
	var dark:=0
	var clear:=0
	var motion:=0.
	var previous:=0.
	for x in range(0,3741,2):
		sky.prepare(Canopy,x,x-18,x+338,0)
		var screen:=sky.center.x-x
		assert(absf(screen-(290.-x*.006))<.001)
		if x>0:motion=maxf(motion,absf(previous-screen))
		previous=screen
		if sky.coverage==0:dark+=1
		if sky.coverage==1:clear+=1
	assert(dark>0 and clear>0 and motion<.013)
	# Reproduz o enquadramento no primeiro encontro da Ponte.
	sky.prepare(Canopy,683.44,665.,1022.,0)
	assert(sky.coverage>.90)
	var expected:=sky.coverage
	sky.prepare(Canopy,683.44,683.,1003.,0)
	assert(sky.coverage==expected)
	print("LUAR_OK | coberta ",dark," | livre ",clear," | deslocamento ",motion," | encontro ",expected)
	quit()

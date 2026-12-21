extends RefCounted
## Local front canvas only. Both wards signify the gesture of guarding.
## The hand selection, block amount and Sly keyword belong to the game.

const ThreadFX := preload("res://gemini_silent/scripts/hakimi_step_scenes.gd")
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const MOTIFS := preload("res://gemini_silent/vfx_hd/hakimi_four_motifs.png")
const HEM := preload("res://gemini_silent/vfx_hd/hakimi_equinox.png")
const WING_IN := Rect2(635,652,308,596)
const WING_OUT := Rect2(943,652,310,596)
const CLOTH := Rect2(4,2,1245,464)

static func paint(c:Node2D, key:String, t:float, dur:float, tier:int, reach:float, rear:float=0.) -> void:
	if tier <= 0 or not is_instance_valid(c) or not is_finite(t) or not is_finite(dur):
		return
	if dur <= 0. or t <= 0. or t >= dur or not is_finite(reach) or reach < 520.:
		return
	var u := t / dur
	# Keep every fold on the caster's own side of the measured gap.
	var k := minf(1., (reach-204.)/728.)
	var fine := tier > 1
	if key == "hand_trick":
		_fold(c, u, k, fine)
	elif key == "untouchable":
		_slip(c, u, k, fine, rear > 0.)

# Each paper leaf bends around the centre crease. Give the tips more
# delay than the root, retaining the same material on both faces.
static func _leaf40(c:Node2D,hinge:Vector2,rect:Rect2,side:float,turn:float,h:float,spread:float,curl:float,a:float,fine:bool) -> void:
	var n := 9 if fine else 6
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	pts.resize((n+1)*5)
	uv.resize(pts.size())
	colors.resize(pts.size())
	var sheet := MOTIFS.get_size()
	var breadth := h*.56*spread
	for i in n+1:
		var f := float(i)/n
		var away := f*side
		var fold := sin(PI*f)
		var x := breadth*away
		var shift := h*curl*(.12*fold+.15*f*f)
		var shade := clampf(.94+.23*fold-.23*absf(curl)*f,.66,1.16)
		for j in 5:
			var v := float(j)*.25
			var index := i*5+j
			var y := h*(v-.338)*(1.-.19*absf(curl)*f)+shift
			pts[index]=hinge+Vector2(x,y).rotated(turn)
			uv[index]=(rect.position+rect.size*Vector2(f if side>0. else 1.-f,v))/sheet
			colors[index]=Color(shade,shade,1.,a)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),ThreadFX.rails(n),pts,colors,uv,PackedInt32Array(),PackedFloat32Array(),MOTIFS.get_rid())


static func _fold(c:Node2D,u:float,k:float,fine:bool) -> void:
	var a := ThreadFX._gate(u,.006,.098,.684,.933)
	if a<.006:return
	var draw := smoothstep(.017,.25,u)
	var slip := smoothstep(.225,.499,u)
	var tuck := smoothstep(.572,.879,u)
	var cross := sin(PI*slip)
	var palm := ThreadFX.palm(c)
	var anchor := palm+Vector2(22.+64.*draw-57.*tuck,72.-45.*draw+55.*tuck)*k
	var turn := -.88+1.18*draw+.52*slip-.77*tuck
	var height := (205.+224.*draw-186.*tuck)*k
	# A pinch runs across the hinge and reopens the other wing.
	var near := (.11+.89*draw)*(1.-.91*cross)*(1.-.9*tuck)
	var far := (.07+.93*smoothstep(.11,.334,u))*(1.-.81*sin(PI*smoothstep(.369,.605,u)))*(1.-.92*tuck)
	_leaf40(c,anchor,WING_OUT,1.,turn,height,far,.84-draw+.9*cross,a,fine)
	_leaf40(c,anchor,WING_IN,-1.,turn,height,near,-.82+.6*draw-.83*cross,a,fine)
	if cross>.01:
		var touch := anchor+Vector2(101.*(1.-2.*slip),-76.*cross).rotated(turn)*k
		Art.streak(c,touch,264.*k*cross,53.*k,turn-.42,a*cross,1)
		ThreadFX._star(c,touch,107.*k,turn,a*cross)
	ThreadFX._star(c,anchor,(64.+52.*slip)*k,.4*turn,a)


# A low sweep catches the shoe and rolls upward to the wrist. The five
# rails keep a monotone height so the fold cannot invert when compressed.
static func _slip(c:Node2D,u:float,k:float,fine:bool,crowded:bool) -> void:
	var a := ThreadFX._gate(u,.006,.089,.663,.955)
	if a<.005:return
	var rise := smoothstep(.018,.331,u)
	var brace := smoothstep(.282,.475,u)
	var settle := smoothstep(.548,.911,u)
	var pressure := sin(PI*smoothstep(.236,.568,u))
	var wrist := ThreadFX.palm(c)
	var boot := ThreadFX.shoe40(c)
	var bottom := boot+Vector2((46.+95.*rise+37.*brace)*k,-14.-41.*settle)
	if crowded:bottom.x=maxf(137.,bottom.x)
	var grip := wrist+Vector2(112.-65.*brace,-48.)*k
	var top := (bottom+Vector2(247.,-127.)*k).lerp(grip,rise)
	top = top.lerp(bottom+Vector2(109.,-88.)*k,settle)
	top.y=clampf(top.y,-552.,bottom.y-82.*k)
	var n := 16 if fine else 10
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	xy.resize((n+1)*5)
	uv.resize(xy.size())
	colors.resize(xy.size())
	var origin := CLOTH.position/HEM.get_size()
	var uv_size := CLOTH.size/HEM.get_size()
	var width := (157.+184.*rise-61.*brace-173.*settle)*k
	var arch := (96.+108.*rise-103.*pressure-129.*settle)*k
	var ridge := bottom
	for i in n+1:
		var v := float(i)/n
		var mid := sin(PI*v)
		var center := bottom.lerp(top,v)+Vector2(arch*mid,0.)
		var roll := sin(PI*(v-.76*rise+.47*settle))
		var wave := 1.-.29*pressure*mid+.15*roll
		for j in 5:
			var across := float(j)*.25
			var index := i*5+j
			var light := 1.04+.22*mid+.22*pressure*across
			xy[index]=center+Vector2(width*(across-.38)*wave,0.)
			uv[index]=origin+uv_size*Vector2(v,across)
			colors[index]=Color(light,light,1.24+.14*mid,a)
		if i==roundi(n*.52):ridge=xy[i*5+3]
	var floor_point := bottom+Vector2(76.,-6.)*k
	Art.streak(c,floor_point,(431.-209.*settle)*k,68.*k,-.066,a*.79,0)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),ThreadFX.rails(n),xy,colors,uv,PackedInt32Array(),PackedFloat32Array(),HEM.get_rid())
	var trail := bottom.lerp(top,.5)+Vector2(arch+width*.44,0.)
	var meet := bottom.bezier_interpolate(trail,trail,top,rise*(1.-settle))
	Art.streak(c,ridge,(102.+264.*pressure)*k,54.*k,(top-bottom).angle(),a*(.43+.56*pressure),1)
	if fine:ThreadFX._star(c,meet,(64.+69.*pressure)*k,-.39,a*(1.-settle),true)

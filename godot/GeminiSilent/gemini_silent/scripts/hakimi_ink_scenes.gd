@static_unload
extends RefCounted
## Small painted vignettes. The borrowed time, folded silk, ink and feather
## are different gestures. Keep only the gesture's own marks on screen.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")


static func paint(c:Node2D,key:String,t:float,tier:int,points:Array[Vector2],gifts:Array[float]) -> void:
	if tier<1 or not is_instance_valid(c) or t<=0. or not is_finite(t): return
	if key=="fan_of_knives":
		_fan(c,t,gifts,tier)
		return
	if key=="blade_of_ink":
		_write(c,t,gifts)
		return
	if points.is_empty() or not points[0].is_finite(): return
	var p := points[0]
	var side := signf(p.x)
	if side==0.: return
	match key:
		"memento_mori": _glass(c,p,side,t)
		"murder": _raven(c,p,side,t)
		"the_hunt": _flight(c,p,side,t)


static func _glass(c:Node2D,p:Vector2,side:float,t:float) -> void:
	if t>.78: return
	var f := smoothstep(.0,.21,t)
	var shed := smoothstep(.33,.78,t)
	var a := smoothstep(0.,.065,t)*(1.-shed)
	# A falling last grain follows the hit. Keep the sand over that
	# enemy, even when the dial has to lean in from the viewport edge.
	var pos := p+Vector2(-side*(546.-68.*f),-952.+202.*f-104.*shed)
	var angle := side*(-1.09*(1.-f)+.14*sin(f*PI)-.11*shed)
	var scale := .82+.20*f-.14*shed
	# A single last drop carries the eye to the actual struck creature.
	var foot := pos+Vector2.DOWN.rotated(angle)*364.*scale
	var fall := smoothstep(.153,.47,t)
	var arc := sin(PI*fall)
	var bead := foot.lerp(p+Vector2(-91.*side,-59.),fall)+Vector2(-44.*side,-48.)*arc
	if arc>.01:
		Art.image(c,Art.ALCHEMY,Art.VENOM,bead,Vector2(36.,60.)*arc,-.32*side,a*arc,Vector2(.5,.5),Color(1.4,.84,.55))
	Art.image(c,Art.ALCHEMY,Art.GLASS,pos,Vector2(398.,773.)*scale,angle,a)
	var cut := smoothstep(.109,.24,t)
	if cut>0.:
		Art.streak(c,p+Vector2(-52.*side,-22.),882.*cut,98.,-.44*side,a*(1.-shed),1)


# The raven is an ink impression matching the card art. Break away the
# trailing feathers as the print dives, leaving the target visible.
static func _raven(c:Node2D,p:Vector2,side:float,t:float) -> void:
	if t>.71: return
	var f := smoothstep(.0,.246,t)
	var out := smoothstep(.26,.69,t)
	var a := smoothstep(0.,.055,t)*(1.-out)
	var dx := minf(absf(p.x)*.37,1090.)
	var start := p+Vector2(-side*(dx+370.),-1270.)
	var end := p+Vector2(-side*317.,-463.)
	var pos := start.lerp(end,f)+Vector2(371.*out*side,-132.*sin(f*PI)+97.*out)
	var angle := -.22+.34*f+.09*out
	var angle2 := angle if side>0. else PI-angle
	var length := 1040.+256.*sin(f*PI*.85)-206.*out
	if f>.045:
		var tail := start+Vector2(-211.*side,-105.)
		var delta := pos-tail
		Art.streak(c,tail.lerp(pos,.53),delta.length()*1.09,179.,delta.angle(),a*.78,2,true)
	Art.image(c,Art.PAPER,Art.RAVEN,pos,Vector2(length,length*.959*side),angle2,a)
	if t>.103 and t<.49:
		Art.streak(c,p+Vector2(0.,-98.),916.*smoothstep(.103,.191,t),126.,.61*side,a,0,true)


static func _flight(c:Node2D,p:Vector2,side:float,t:float) -> void:
	if t>.80: return
	var f := smoothstep(.016,.202,t)
	var pulled := smoothstep(.24,.45,t)
	var a := smoothstep(0.,.048,t)*(1.-smoothstep(.40,.73,t))
	var aim := p+Vector2(40.*side,44.)
	var origin := Vector2(minf(533.,absf(p.x)*.27)*side,-1290.)
	var dir := (aim-origin).normalized()
	var point := origin.lerp(aim,f)-dir*(28.*pulled)+dir.orthogonal()*sin((t-.192)*69.)*pulled*(1.-pulled)*16.
	var len := minf(1630.,(aim-origin).length()*.88)
	var mid := point-dir*(len*.491)
	if f>.04 and t<.43:
		var trail := (origin-point).length()
		Art.streak(c,point.lerp(origin,.62),trail,156.,dir.angle(),a*.86*(1.-pulled),1)
	Art.image(c,Art.BRUSH,Art.ARROW,mid,Vector2(len,len*.151*side),dir.angle(),a)
	# Split the wind on contact. No reward icon is inferred from damage.
	if t>.17:
		var k := smoothstep(.17,.43,t)
		Art.streak(c,aim+Vector2(0.,-76.-90.*k),812.*k,81.,-.13*side,a*.78,0)


# The fan's paper is folded on radial ribs meeting at the painted brass
# rivet. Each rib pivots separately. Outer points use a clamped UV so
# neighbouring art on the same sheet cannot leak onto the fan.
static func _paper(c:Node2D,hinge:Vector2,openness:float,tilt:float,a:float,tier:int) -> void:
	var n := 36 if tier>1 else 22
	var extent := Art.FAN.size
	var pivot := Vector2(316.,415.)
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	var sheet := Art.PAPER.get_size()
	xy.push_back(hinge)
	uv.push_back((Art.FAN.position+pivot)/sheet)
	colors.push_back(Color(Color.WHITE,a))
	for j in n+1:
		var angle := lerpf(-1.34,1.34,float(j)/n)
		var d := Vector2.UP.rotated(angle)
		var edge := minf((pivot.y-2.)/maxf(.01,-d.y),(minf(pivot.x,extent.x-pivot.x)-1.)/maxf(.001,absf(d.x)))
		var fold := 1.-openness
		var shade := 1.-(.11 if j%2 else .0)*fold
		var v := Vector2.UP.rotated(tilt+angle*(.06+.94*openness))
		xy.push_back(hinge+v*edge*(1.89-.055*fold*(j%2)))
		uv.push_back((Art.FAN.position+pivot+d*edge)/sheet)
		colors.push_back(Color(shade,shade,shade,a))
		if j>0:
			index.append(0)
			index.append(j)
			index.append(j+1)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),index,xy,colors,uv,PackedInt32Array(),PackedFloat32Array(),Art.PAPER.get_rid())
	Art.image(c,Art.PAPER,Rect2(270.,1118.,94.,50.),hinge,Vector2(177.,94.),tilt,a,Vector2(.5,0.))


static func _fan(c:Node2D,t:float,gifts:Array[float],tier:int) -> void:
	if t>1.58: return
	var open := smoothstep(.025,.337,t)
	var fold := smoothstep(.82,1.28,t)
	var a := smoothstep(0.,.090,t)*(1.-smoothstep(1.,1.37,t))
	var hinge := Vector2(548.+73.*open,-516.-81.*open+120.*fold)
	var tilt := -.56*(1.-open)+.14-.37*fold
	if a>.01:
		_paper(c,hinge,open*(1.-fold),tilt,a,tier)
	for i in gifts.size():
		var dt := t-gifts[i]
		var u := smoothstep(.0,.21,dt)
		var give := smoothstep(.91,1.39,t)
		var alpha := smoothstep(0.,.063,dt)*(1.-smoothstep(1.19,1.48,t))
		if alpha<.01: continue
		var angle := (-.86+.57*i)*open+tilt
		var dir := Vector2.UP.rotated(angle)
		var site := hinge+dir*(318.+376.*u)
		site=site.lerp(Vector2(348.+117.*i,-331.),give)
		Art.blade(c,site,dir.angle()+give*.95,434.,sin(u*PI),u,alpha,i%2==0)


static func _write(c:Node2D,t:float,gifts:Array[float]) -> void:
	if t>1.14: return
	var u := smoothstep(.0,.34,t)
	var fade := smoothstep(.50,.91,t)
	var a := smoothstep(0.,.062,t)*(1.-fade)
	var point := Vector2(241.+937.*u,-802.+242.*sin(u*PI)-82.*u)
	var mid := Vector2(189.+510.*u,-713.)
	# Paint from the left of the stroke to the brush tip.
	if u>.02 and a>.01:
		var rect := Art.INK
		rect.size.x *= u
		Art.image(c,Art.PAPER,rect,mid,Vector2(1020.*u,452.),-.14,a)
		var angle := 2.32-.82*u+.42*fade
		Art.image(c,Art.PAPER,Art.PEN,point-Vector2(139.,250.)*fade,Vector2(787.,173.),angle,a,Vector2(.98,.5))
	for i in gifts.size():
		var dt := t-maxf(gifts[i],.15+.053*i)
		if dt<=0.: continue
		var f := smoothstep(0.,.26,dt)
		var lower := smoothstep(.32,.68,dt)
		var pos := Vector2(637.+198.*i,-576.-283.*f)+Vector2(-131.+257.*i,-46.*i)*f
		pos=pos.lerp(Vector2(283.+118.*i,-318.),lower)
		var angle := -1.96+.79*i+1.09*lower
		Art.blade(c,pos,angle,563.,.4*cos(f*4.),f,smoothstep(.0,.064,dt)*(1.-smoothstep(.48,.68,dt)),i%2==0)


# One sustained coat, with a bead moving toward the tip. It never
# travels to an enemy or predicts a successful poison proc.
static func coat(c:Node2D,t:float) -> void:
	var a := smoothstep(.003,.095,t)*(1.-smoothstep(.594,.868,t))
	if a<.005:return
	var draw := smoothstep(.0,.193,t)
	var run := smoothstep(.18,.549,t)
	var home := smoothstep(.59,.86,t)
	var angle := -.19+.32*run+.22*home
	var hilt := Vector2(266.+67.*draw-114.*home,-344.-19.*draw+49.*home)
	var span := (385.+255.*draw)*(1.-.49*home)
	var steel := Vector2.RIGHT.rotated(angle)*span
	var press := smoothstep(.068,.232,t)
	var wet := smoothstep(.18,.306,t)
	var tint := Color("ddd3ff").lerp(Color.WHITE,wet)
	Art.image(c,Art.ALCHEMY,Art.EDGE,hilt,Vector2(span,span*.403),angle,a,Vector2(.316,.5),tint)
	var dew := hilt+steel*(.14+.422*run)+Vector2(0.,-182.*(1.-press*press)+17.*run)
	var spread := sin(PI*wet)
	var size := Vector2(99.+86.*spread,138.-80.*wet)*(1.-.66*run)
	Art.image(c,Art.ALCHEMY,Art.VENOM,dew,size,angle-.08,a*(1.-smoothstep(.51,.679,t)))

@static_unload
extends RefCounted
## Small painted vignettes. The borrowed time, folded silk, ink and feather
## are different gestures. Keep only the gesture's own marks on screen.
const Fold := preload("res://gemini_silent/scripts/hakimi_deal_scenes.gd")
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
	# The real target has already been selected by AfterDamageGiven.
	# Tip the glass immediately. The final grain becomes the drawing nib.
	if t>.413:return
	var turn := smoothstep(.0,.192,t)
	var vanish := smoothstep(.176,.371,t)
	var a := smoothstep(.0,.025,t)
	var pos := p+Vector2(-side*(553.-69.*turn),-721.+68.*turn)
	var angle := side*(.26-1.18*turn)
	var sc := .93-.24*vanish
	var foot := pos+Vector2.DOWN.rotated(angle)*346.*sc
	var contact := p+Vector2(-148.*side,45.)
	var f := smoothstep(.079,.237,t)
	var bead := foot.lerp(contact,f)+Vector2(-41.*side,28.)*sin(PI*f)
	Art.image(c,Art.ALCHEMY,Art.GLASS,pos,Vector2(398.,773.)*sc,angle,a*(1.-vanish))
	Art.image(c,Art.ALCHEMY,Art.VENOM,bead,Vector2(54.,82.),angle,a*(1.-smoothstep(.222,.282,t)),Vector2(.5,.5),Color(1.26,.81,.56))
	var sweep := smoothstep(.209,.31,t)
	var erase := smoothstep(.303,.413,t)
	var dir := Vector2(419.*side,-234.)
	var trail := dir*(sweep-erase)
	if trail.length_squared()>4.:
		Art.streak(c,contact+dir*erase+trail*.5,trail.length(),86.-51.*erase,dir.angle(),(1.-erase)*a,1)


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
	# One gathering stroke, then a broad wing beat on the dive.
	var gather := smoothstep(.0,.12,t)
	var beat := smoothstep(.119,.264,t)
	var flare := smoothstep(.275,.49,t)
	var wing_time := .025-.054*gather+.108*beat-.071*flare
	Fold.wings(c,Art.PAPER,Art.RAVEN,pos,Vector2(length,length*.959*side),angle2,a,wing_time,true,1.)
	for i in 2:
		var age := smoothstep(.19+.053*i,.53+.072*i,t)
		if age<=0. or age>=1.:continue
		var loc := pos+Vector2(-side*(231.+390.*age),-68.-245.*age+145.*i)
		Art.image(c,Art.PAPER,Art.INK,loc,Vector2(318.-106.*age,112.-65.*age),side*(.81-.93*age),a*sin(PI*age))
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
	var point := origin.lerp(aim,f)-dir*(28.*pulled)+dir.orthogonal()*sin((t-.192)*24.)*pulled*(1.-pulled)*10.
	# The nock bends on the draw and rings once after impact.
	var recoil := sin(PI*smoothstep(.202,.37,t))
	dir = dir.rotated(.105*side*recoil)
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


# Fan of Knives equips the caster. The long shape on the ground is a
# foreshortened reflection, never a hit marker on a creature.
static func _fan_print(c:Node2D,hub:Vector2,spread:float,a:float,tier:int) -> void:
	if spread<.045 or a<.01:return
	var xf := c.get_global_transform_with_canvas()
	if absf(xf.determinant())<.000001:return
	var viewport := c.get_viewport_rect()
	var origin := xf*hub
	var floor_edge := xf.affine_inverse()*Vector2(viewport.end.x-viewport.size.x*.049,origin.y)
	if not floor_edge.is_finite() or floor_edge.x<hub.x+300.:return
	var end := lerpf(hub.x+158.,floor_edge.x,spread)
	var run := end-hub.x
	var n := 16 if tier>1 else 10
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var sheet := Art.PAPER.get_size()
	var pivot := Vector2(316.,415.)
	points.append(hub)
	uv.append((Art.FAN.position+pivot)/sheet)
	colors.append(Color(.52,.54,.87,.32*a))
	for j in n+1:
		var f := float(j)/n
		var d := Vector2.UP.rotated(lerpf(-1.29,1.29,f))
		var radius := minf(411./maxf(.01,-d.y),309./maxf(.01,absf(d.x)))
		var lip := hub+Vector2(run*(.49+.51*f),(lerpf(-97.,48.,f)-45.*sin(PI*f))*spread)
		points.append(lip)
		uv.append((Art.FAN.position+pivot+d*radius)/sheet)
		colors.append(Color(.69,.75,1.,a*(.21+.33*sin(PI*f))))
		if j>0:
			idx.append(0)
			idx.append(j)
			idx.append(j+1)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,points,colors,uv,PackedInt32Array(),PackedFloat32Array(),Art.PAPER.get_rid())
	# Horizontal washes fade out below the enemy, away from intent and HP.
	for j in 3:
		var ray := points[1+roundi((.18+.32*j)*n)]-hub
		Art.streak(c,hub+ray*.56,ray.length()*.88,23.+17.*spread,ray.angle(),.34*a,0,j==1)


static func _fan(c:Node2D,t:float,gifts:Array[float],tier:int) -> void:
	if t>1.53:return
	var host:Object = c.get("owner_vfx")
	var grip := Vector2(188.,-473.)
	if is_instance_valid(host) and host.has_method("_blade_wrist"):
		var now:Vector2 = host.call("_blade_wrist")
		if now.is_finite():grip = now
	var open := smoothstep(.016,.317,t)
	var close := smoothstep(.756,1.087,t)
	var lift := open*(1.-close)
	var alpha := smoothstep(.0,.081,t)*(1.-smoothstep(.942,1.172,t))
	var hub := grip+Vector2(29.+14.*lift,26.)
	var tilt := -.42+.31*open+.71*close
	if alpha>.005:
		_fan_print(c,Vector2(maxf(169.,hub.x),-21.),lift,alpha,tier)
		# The blades share a point just behind the guard. Spread to the
		# outside of the forearm, with the longest blade at the centre.
		for j in 5:
			var b := 4.-floorf(j*.5) if j%2==0 else floorf(j*.5)
			var k := b-2.
			var angle := tilt+k*(.043+.368*lift)
			var axis := Vector2.from_angle(angle)
			var length_px := (347.+232.*lift-49.*absf(k))*(1.-.31*close)
			var root := hub+Vector2(7.*absf(k),k*13.*lift)
			var a := alpha*(1.-.098*absf(k))
			Art.blade(c,root+axis*length_px*.29,angle,length_px,.42*k,open,a,j%2==0)
	# A grant leaves the hinge on its own clock, never the enemy row.
	for i in gifts.size():
		var age := t-gifts[i]
		if age<=0. or age>.46:continue
		var f := smoothstep(.0,.437,age)
		var tip := Vector2(262.+109.*(i%4),46.)
		var center := hub.bezier_interpolate(hub+Vector2(270.,44.),tip+Vector2(98.,-176.),tip,f)
		var ink := smoothstep(.0,.041,age)*(1.-smoothstep(.248,.43,age))
		Art.blade(c,center,.43+1.46*f,268.-112.*f,.7-f,f,ink,i%2==0)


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

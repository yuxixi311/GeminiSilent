extends RefCounted
## Five single-target gestures. Every position is in the stage's local space.
## The marks are visual only. Damage, block and status displays stay native.
const Relics := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const Metal := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
static func _flare(c:Node2D,p:Vector2,size:float,alpha:float,cold:bool=true) -> void:
	if alpha > .01:
		var span := Vector2.ONE*size*.63
		c.draw_texture_rect_region(Metal.GLINT,Rect2(p-span*.5,span),Metal.MOON if cold else Metal.SUN,Color(1.,1.,1.,alpha*.72))

static func paint(c:Node2D,key:String,t:float,dur:float,tier:int,targets:Array[Vector2]) -> void:
	if tier < 1 or targets.is_empty() or not is_finite(t) or t <= 0. or t >= dur or t >= .79: return
	var at := targets[0]
	if not at.is_finite() or at.is_zero_approx(): return
	# Reflect the artwork about the owner, including the blade bevel.
	# Scale overlapping melee at point-blank distance; keep true anchor.
	var hand := Vector2(minf(310.,absf(at.x)*.28),-375.)
	var scale := clampf(absf(at.x)/1020.,.36,1.)
	var side := -1. if at.x < 0. else 1.
	c.draw_set_transform(at,0.,Vector2(side*scale,scale))
	var lead := (hand-Vector2(absf(at.x),at.y))/scale
	match key:
		"slice": _slice(c,t,at,side,scale)
		"dash": _dash(c,t,lead,at,side,scale)
		"pounce": _pounce(c,t,at,side,scale)
		"suppress": _press(c,t,tier,at,side,scale)
		"assassinate": _eclipse(c,t,at,side,scale)
	c.draw_set_transform(Vector2.ZERO)

# Keep the broad side of the stroke in the central play area, even on
# the rightmost monster. No second ribbon behind the travelling edge.
static func _slice(c:Node2D,t:float,at:Vector2,side:float,scale:float) -> void:
	var u := smoothstep(.022,.246,t)
	var drift := smoothstep(.236,.56,t)
	var fade := smoothstep(.008,.095,t)*(1.-smoothstep(.304,.552,t))
	if fade <= .004: return
	var tip := Vector2((-406.+822.*u)*side,-37.-433.*u-145.*drift)
	var heel := Vector2((-673.+405.*drift)*side,-30.-90.*drift)
	var edge := tip-heel
	var center := at+scale*(tip+heel)*.5
	c.draw_set_transform(Vector2.ZERO)
	Relics.streak(c,center,edge.length()*scale,(232.-83.*drift)*scale,edge.angle(),fade)
	_flare(c,center+edge*scale*.287+Vector2(0.,83.*scale),173.*scale,fade*.75)

# Block at the shoulder, load the back foot, then carry the same cloth
# forward. Only the very tip turns up at the native hit (~416 ms).
static func _dash(c:Node2D,t:float,lead:Vector2,at:Vector2,side:float,scale:float) -> void:
	var a := smoothstep(.0,.054,t)*(1.-smoothstep(.415,.594,t))
	if a<.01:return
	var set_guard := smoothstep(.0,.137,t)
	var drive := smoothstep(.198,.414,t)
	var release := smoothstep(.405,.59,t)
	var from := lead+Vector2(-72.-24.*set_guard,81.+65.*set_guard)
	var touch := Vector2(-39.,-19.)
	var head := from.lerp(touch,drive)+Vector2(0.,91.*sin(PI*drive))
	var hem := from+Vector2(-218.,142.)
	var trail := hem.lerp(head,clampf(1.34*drive-.46+.11*release,0.,.98))
	var flip := Vector2(side,1.)*scale
	var edge := at+head*flip
	var root := at+trail*flip
	var shoulder := 131.+196.*set_guard-114.*release
	var span := root.distance_to(edge)
	c.draw_set_transform(Vector2.ZERO)
	# The cape and its silver lining turn around one moving seam.
	var angle := (edge-root).angle()
	# Pin the blue fold to the moving wrist, let the folded edge lag
	# behind and turn the lining up only as it reaches the target.
	var cloth:=minf(span+113.*scale,1130.*scale)
	var bow:=sin(PI*drive)
	var lift:=smoothstep(.316,.429,t)
	var verts:=PackedVector2Array()
	var tex:=PackedVector2Array()
	var dyes:=PackedColorArray()
	var tris:=PackedInt32Array()
	var dir:=Vector2.from_angle(angle)
	var across:=-dir.orthogonal()*side
	for i in 13:
		var f:=i/12.
		var bend:=sin(PI*f)
		var sag:=(91.*bow-65.*lift)*bend+47.*f*f*set_guard
		var seam:=edge-dir*cloth*(f-.08)+across*sag*scale
		var width:=shoulder*scale*(.78+.22*bend+.27*bow)
		var shade:=.74+.23*cos(3.1*f+drive*PI)
		for j in 2:
			verts.append(seam+across*(j-.48)*width)
			tex.append((Vector2(517.,1.)+Vector2(528.*f,489.*j))/Relics.VIOLET.get_size())
			dyes.append(Color(.71*shade,.87*shade,1.,a*.92))
		if i>0:
			var k:=2*i
			tris.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),tris,verts,dyes,tex,PackedInt32Array(),PackedFloat32Array(),Relics.VIOLET.get_rid())
	var foot := at+(lead+Vector2(-158.,300.)).lerp(Vector2(-72.,70.),drive)*flip
	var wake := (248.+507.*sin(PI*drive))*scale
	Relics.image(c,Relics.BRUSH,Relics.SILVER,foot,Vector2(side*wake,89.*scale),-.043*side,a*set_guard*.83,Vector2(.92,.5),Color("acdae5"))
	var turn := smoothstep(.298,.428,t)
	var normal := Vector2(side*(.06+.57*turn),-.998+.18*turn)
	var length := (176.+176.*set_guard+208.*turn)*scale
	Relics.streak(c,edge+normal*(31.*turn*scale),length,(188.-96.*turn)*scale,normal.angle(),a,0,side<0.)

# The canvas transform includes the stage camera, but not draw_set_transform.
# Reserve the HUD strip before choosing a lift or a rake direction.
static func _clearance(c:Node2D,at:Vector2,side:float,scale:float) -> Vector3:
	var xf := c.get_global_transform_with_canvas()
	var box := c.get_viewport_rect()
	var pivot := xf*at
	var dx := maxf(.001,xf.x.length()*scale)
	var dy := maxf(.001,xf.y.length()*scale)
	var right := (box.end.x-pivot.x-box.size.x*.018)/dx
	var left := (pivot.x-box.position.x-box.size.x*.018)/dx
	var up := (pivot.y-box.position.y-box.size.y*.104)/dy
	if side*xf.x.x<0.: return Vector3(left,right,maxf(0.,up))
	return Vector3(right,left,maxf(0.,up))

# Three strokes open as one silhouette above the previous damage number.
# Only the second movement descends to the real target, at ~188 ms.
static func _pounce(c:Node2D,t:float,at:Vector2,side:float,scale:float) -> void:
	if t>=.58: return
	var room := _clearance(c,at,side,scale)
	var inward := room.x<790. and room.y>room.x
	var direction := -side if inward else side
	var reach := clampf((room.y if inward else room.x)/1690.,0.,1.)
	var rise := minf(1.,room.z/1800.)
	var reflect := Vector2(direction*reach,rise)
	var fold := smoothstep(.163,.287,t)
	c.draw_set_transform(Vector2.ZERO)
	for i:int in 3:
		var delay := .006 if i==0 else (.0 if i==1 else .012)
		var open := smoothstep(.076+delay,.122+delay,t)
		var dive := smoothstep(.122+delay,.188+delay,t)
		var back := smoothstep(.304+.01*i,.545+.014*i,t)
		var a := smoothstep(.076+delay,.114+delay,t)*(1.-smoothstep(.348+.01*i,.55+.014*i,t))
		if a<.008 or open-back<.055: continue
		var root := Vector2(761.,-1552.) if i==0 else (Vector2(1033.,-1567.) if i==1 else Vector2(1245.,-1324.))
		var poised := Vector2(388.,-1006.) if i==0 else (Vector2(594.,-876.) if i==1 else Vector2(791.,-746.))
		var hit := Vector2(186.,-187.) if i==0 else (Vector2(277.,-85.) if i==1 else Vector2(357.,-27.))
		# Open beyond the returning card, then rake the outer shoulder.
		# Leave the middle clear for native damage and the prior block count.
		var pull := Vector2(4.,526.)*(1.-dive)+Vector2(-48.,398.)*dive+Vector2(-29.,-37.)*fold
		var start := (root+pull+Vector2(-35.,25.)*open)*reflect
		var end := ((poised+Vector2(44.,181.))*reflect).lerp(hit*reflect,dive)
		var axis := end-start
		var chord := axis.length()*scale*(open-back)
		var height := chord*(.142 if i==0 else (.158 if i==1 else .133))
		var mid := start+axis*((open+back)*.5)
		# Keep the long edge aligned to the chord. A negative Y scale
		# reflects the rotation too and can send the tips to the next foe.
		var center := at+mid*scale-axis.orthogonal().normalized()*(.34*height)
		Relics.streak(c,center,chord,height,axis.angle(),a*(1. if i==1 else .94),0 if i==1 else 1)

# Lift just two dry edges off the foot of the seal at contact. Reuse the
# painted sheet for the chips instead of building a mesh for each grain.
static func _grit(c:Node2D,t:float,tier:int,p:Vector2,width:float) -> void:
	if t<.35 or t>=.61: return
	var kick := clampf((t-.35)/.128,0.,1.)
	if kick<1.:
		for side:float in [-1.,1.]:
			var lip := p+Vector2(side*(.32+.143*kick),-.01-.036*kick)*width
			Relics.streak(c,lip,width*(.36-.183*kick),width*.047,-side*.13,.91*(1.-kick*kick))
	for i:int in (5 if tier>=2 else 3):
		var f := clampf((t-.35-.006*(i%3))/(.166+.019*i),0.,1.)
		var a := smoothstep(0.,.09,f)*(1.-smoothstep(.42,1.,f))
		if a<.01: continue
		var side := -1. if i%2==0 else 1.
		var travel := .105+.032*(i%3)
		var lift := .103+.062*cos(i*3.7)
		var offset := Vector2(side*(.325+.026*(i%3)+travel*f),-4.*lift*f*(1.-f)+.044*f)
		var angle := atan2(4.*lift*(2.*f-1.)+.044,side*travel)
		Relics.streak(c,p+offset*width,width*(.073-.032*f),width*.022,angle,a*.86,i%2)

static func _press(c:Node2D,t:float,tier:int,at:Vector2,side:float,scale:float) -> void:
	if t>=.683: return
	var a := smoothstep(.0,.076,t)*(1.-smoothstep(.447,.683,t))
	if a<.006: return
	# Allow for the tall crest, the tilted top corner and the final recoil.
	var room := _clearance(c,at,side,scale)
	var width := minf(860.,maxf(0.,room.z-153.)/1.26)
	if width<1.: return
	var loft := minf(776.,room.z-width*1.26)
	var fall := clampf((t-.064)/.286,0.,1.)
	var travel := fall*fall*(.69+.31*fall)
	var lift := smoothstep(.0,.064,t)
	var bounce := sin(PI*clampf((t-.367)/.071,0.,1.))
	var release := smoothstep(.477,.683,t)
	var y := lerpf(-loft+43.*(1.-lift),-82.,travel)-31.*bounce-minf(119.,loft-82.)*release
	var angle := -.077*(1.-travel)+.013*bounce+.027*release
	var p := at+Vector2(side*width*.054*(1.-travel),y)*scale
	c.draw_set_transform(Vector2.ZERO)
	# Enamel stays rigid above the striking foot. Compress only the
	# lower rim against the same contact plane, then release the base.
	var seat:=smoothstep(.326,.356,t)*(1.-smoothstep(.379,.443,t))
	var stamp:=width*scale
	if seat<.002:
		Relics.seal(c,p,stamp,angle*side,a)
	else:
		var h:=stamp*.978
		var foot:=.17*h
		var depth:=foot*(1.-.31*seat)
		var pivot:=Vector2(.55,.958)
		var cut:=.788
		var seam_y:=-depth
		c.draw_set_transform(p,angle*side)
		var tone:=Color(1.,1.,1.,a)
		c.draw_texture_rect_region(Relics.VIOLET,Rect2(-stamp*pivot.x,seam_y-h*cut,stamp,h*cut),Rect2(1.,1.,505.,494.*cut),tone)
		c.draw_texture_rect_region(Relics.VIOLET,Rect2(-stamp*pivot.x,seam_y,stamp,depth+.042*h),Rect2(1.,1.+494.*cut,505.,494.*(1.-cut)),tone)
		c.draw_set_transform(Vector2.ZERO)
		var glint:=smoothstep(.333,.355,t)*(1.-smoothstep(.367,.418,t))
		Relics.streak(c,p+Vector2(-.074,-.023)*stamp,stamp*.74,stamp*.054,-.014,a*.87*glint,1)
	_grit(c,t,tier,at+Vector2(0.,-82.*scale),width*scale)

# A rose stiletto parts the dark arc. The upper and lower edges peel
# away from the same point, leaving clear space around the blade.
static func _eclipse(c:Node2D,t:float,at:Vector2,side:float,scale:float) -> void:
	var f := smoothstep(.007,.172,t)
	var spread := smoothstep(.145,.47,t)
	var a := smoothstep(.0,.063,t)*(1.-smoothstep(.313,.62,t))
	if a < .005: return
	var mid := at+Vector2(side*36.,-85.)*scale
	var axis := Vector2(-.72*side,.694).normalized()
	# On contact the guard settles, the two dry edges pull apart and
	# the wrist draws the blade back along its entry. No second plunge.
	var pull:=smoothstep(.239,.567,t)
	var depth:=-258.+384.*f+41.*sin(PI*smoothstep(.153,.264,t))-465.*pull
	var tip := mid+axis*depth*scale
	var room:=_clearance(c,at,side,scale)
	var span:=minf(1435.,maxf(300.,(room.z-109.+depth*.694)/.83))
	var length:=span*scale*(1.-.18*pull)
	c.draw_set_transform(Vector2.ZERO)
	for half:float in [-1.,1.]:
		var air:=smoothstep(.042,.181,t)*(1.-smoothstep(.271,.531,t))
		var pos:=mid+axis.orthogonal()*half*scale*(80.+164.*spread)-axis*scale*(129.+224.*pull)
		Relics.streak(c,pos,(559.+362.*air)*scale,(96.+98.*air)*scale,axis.angle()+(.0 if half<0. else PI)+half*.16*spread,a*air*.86,2 if half<0. else 1)
	var center:=tip-axis*(length*.5)
	Relics.streak(c,center,length*1.03,length*.19,axis.angle(),.64*a,2)
	Relics.blade(c,center,axis.angle(),length,.7-1.03*f+1.26*pull,f-.56*pull,a,false)
	var slip:=smoothstep(.147,.423,t)
	_flare(c,tip-axis*length*(.09+.59*slip),163.*scale,a*sin(PI*slip),false)

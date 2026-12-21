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
	var from := lead+Vector2(-113.-42.*set_guard,-16.+63.*set_guard)
	var touch := Vector2(-39.,-19.)
	var head := from.lerp(touch,drive)+Vector2(0.,91.*sin(PI*drive))
	var hem := from+Vector2(-245.,228.)
	var trail := hem.lerp(head,clampf(1.34*drive-.46+.11*release,0.,.98))
	var flip := Vector2(side,1.)*scale
	var edge := at+head*flip
	var root := at+trail*flip
	var shoulder := 136.+244.*set_guard-114.*release
	var span := root.distance_to(edge)
	c.draw_set_transform(Vector2.ZERO)
	# The cape and its silver lining turn around one moving seam.
	var angle := (edge-root).angle()
	Relics.image(c,Relics.VIOLET,Rect2(517.,1.,528.,489.),edge,Vector2(-minf(span+113.*scale,1130.*scale),side*shoulder*scale),angle,a*.89,Vector2(.08,.48),Color("a7c9e6"))
	var foot := at+(lead+Vector2(-158.,300.)).lerp(Vector2(-72.,70.),drive)*flip
	var wake := (248.+507.*sin(PI*drive))*scale
	Relics.image(c,Relics.BRUSH,Relics.SILVER,foot,Vector2(side*wake,89.*scale),-.043*side,a*set_guard*.83,Vector2(.92,.5),Color("acdae5"))
	var turn := smoothstep(.298,.428,t)
	var normal := Vector2(side*(.06+.57*turn),-.998+.18*turn)
	var length := (284.+157.*set_guard+132.*turn)*scale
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
	Relics.seal(c,p,width*scale,angle*side,a)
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
	var tip := mid+axis*(-206.+328.*f+160.*spread)*scale
	var length := 1470.*scale
	c.draw_set_transform(Vector2.ZERO)
	for half:float in [-1.,1.]:
		var pos := mid+axis.orthogonal()*half*scale*(124.+235.*spread)
		Relics.streak(c,pos,985.*scale,258.*scale,axis.angle()+(.0 if half<0. else PI),a*.92,2 if half<0. else 1)
	Relics.blade(c,tip-axis*(length*.5),axis.angle(),length,.37-f*.58,f,a,false)
	_flare(c,tip-axis*length*.71,171.*scale,a,false)

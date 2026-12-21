@static_unload
extends RefCounted
## Five actions in local stage coordinates. The only blades conjured by
## the cloak and cuff follow actual, deduplicated additions to the hand.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const Deal := preload("res://gemini_silent/scripts/hakimi_deal_scenes.gd")
const MANTLE := Rect2(513,7,510,490)
const SIGHT := Rect2(11,518,492,486)
const WATCH := Rect2(1073,508,411,495)


static func paint(c:Node2D, key:String, t:float, tier:int, points:Array[Vector2], gifts:Array[float], hand:Vector2, releases:Array[Vector2]) -> void:
	if tier<1 or not is_instance_valid(c) or not is_finite(t) or t<=0. or t>1.57: return
	match key:
		"cloak_and_dagger": _mantle(c,t,gifts,tier,hand,releases)
		"up_my_sleeve": _sleeve(c,t,gifts,hand,releases)
		"pinpoint":
			if not points.is_empty() and points[0].is_finite():
				_sight(c,t,points[0])
		"adrenaline": _pulse(c,t,hand)
		"bullet_time": _brake(c,t,tier)


# The painted pin is at 18% x, 19% y of this rectangle. Resolve the
# shoulder every frame; only the lower pleats get to trail the forearm.
static func _mantle(c:Node2D,t:float,gifts:Array[float],tier:int,hand:Vector2,releases:Array[Vector2]) -> void:
	var owner:Object = c.get("owner_vfx")
	var shoulder := Vector2(73.,-531.)
	if is_instance_valid(owner) and owner.has_method("_tap_point28"):
		var sprite:Object = owner.get("_spine_sprite")
		if is_instance_valid(sprite):
			var joint:Vector2 = owner.call("_tap_point28","arm_l_upper",Vector2(13.,-24.))
			if joint.is_finite():shoulder = joint
	shoulder.y = maxf(shoulder.y,-550.)
	var cover := smoothstep(.0,.214,t)
	var peel := smoothstep(.303,.732,t)
	var lock := cover*(1.-peel)
	var alpha := smoothstep(.006,.075,t)*(1.-smoothstep(.498,.826,t))
	var reach := clampf(hand.x-shoulder.x+309.,381.,611.)
	var pull := clampf(hand.y-shoulder.y,12.,174.)
	var width := lerpf(208.,reach*1.23,lock)
	var height := 292.+224.*cover-161.*peel
	if alpha>.005:
		var n := 16 if tier>1 else 9
		var xy := PackedVector2Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		var colors := PackedColorArray()
		var sheet := Art.VIOLET.get_size()
		var row := n+1
		for j in 4:
			var v := float(j)/3.
			var hem := v-.19
			for i in row:
				var u := float(i)/n
				var across := u-.18
				var twist := sin(5.3*across-9.3*t)
				var x := width*across+hem*(-118.+218.*lock-125.*peel)
				var y := height*hem+across*(81.+pull*.62-123.*lock+78.*peel)
				y += across*hem*twist*76.
				xy.append(shoulder+Vector2(x,y))
				uv.append((MANTLE.position+MANTLE.size*Vector2(u,v))/sheet)
				var shade := .878+.106*sin(6.4*across-3.6*t)+.067*lock
				colors.append(Color(shade,shade,1.,alpha))
				if i>0 and j>0:
					var k := j*row+i
					idx.append(k-row-1)
					idx.append(k-row)
					idx.append(k)
					idx.append(k-row-1)
					idx.append(k)
					idx.append(k-1)
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,xy,colors,uv,PackedInt32Array(),PackedFloat32Array(),Art.VIOLET.get_rid())
	# With block only, the cloth simply settles. Never invent a grant.
	for i in gifts.size():
		var age := t-gifts[i]-.023*i
		if age<=0. or age>.56:continue
		var held := releases[i] if i<releases.size() else hand
		var grip := shoulder+Vector2(.465*width,.46*height)
		var peel_out := smoothstep(.0,.193,age)
		var turn := smoothstep(.185,.51,age)
		var root := grip.lerp(held+Vector2(81.+58.*i,106.),peel_out)
		root = root.lerp(hand+Vector2(84.+59.*i,259.),turn)
		var angle := .63-1.06*peel_out+1.62*turn
		var span := (98.+342.*peel_out)*(1.-.62*turn)
		var ink := smoothstep(.0,.066,age)*(1.-smoothstep(.374,.55,age))
		Art.blade(c,root+Vector2.from_angle(angle)*span*.32,angle,span,1.-1.75*peel_out,peel_out,ink,i%2==0)


# The sleeve itself stays on the rig. The cropped texture grows out from
# its seam, pommel first. Every blade has the timestamp of a real grant.
static func _sleeve(c:Node2D,t:float,gifts:Array[float],hand:Vector2,releases:Array[Vector2]) -> void:
	if not hand.is_finite():return
	var cock := smoothstep(.028,.175,t)
	var glint := cock*(1.-smoothstep(.191,.322,t))
	if glint>.01:
		Art.streak(c,hand+Vector2(-29.,13.),93.+171.*cock,39.,.58-.66*cock,.87*glint,0)
	for i in gifts.size():
		var age := t-gifts[i]-.033*i
		if age<=0. or age>=.489:continue
		var saved := releases[i] if i<releases.size() else hand
		var pull := smoothstep(.0,.168,age)
		var drop := smoothstep(.133,.461,age)
		var flick := sin(PI*pull)
		var lane := float(i%3)
		var axis := .74+.293*lane-.67*flick+.42*drop
		var length_px := (426.+57.*lane)*(1.-.58*drop)
		var at := hand.lerp(saved,pull)+Vector2(-9.+13.*lane,8.)
		at += Vector2(174.+116.*lane,314.)*drop
		at.y = minf(at.y,23.)
		var region := Rect2(809. if i%2==0 else 1180.,1.,341.,1019.*pull)
		var size := Vector2(length_px*(.325-.059*flick),length_px*pull)
		var a := smoothstep(.001,.056,age)*(1.-smoothstep(.291,.486,age))
		Art.image(c,Art.FORGE,region,at,size,axis+PI*.5,a,Vector2(.5,1.))
		if flick>.09:
			Art.streak(c,at+Vector2.from_angle(axis)*length_px*pull*.74,84.*flick,17.,axis,.81*flick*a,1)


# The four gilt scrolls come from the open parts of the original rim.
# Spin them inside the stationary jewels without filling the aperture.
static func _sight(c:Node2D,t:float,at:Vector2) -> void:
	if t>=.45:return
	var aim := smoothstep(.004,.102,t)
	var peel := smoothstep(.211,.448,t)
	var a := smoothstep(.0,.046,t)*(1.-peel)
	if a<.008:return
	var side := -1. if at.x<0. else 1.
	var center := at+Vector2(side*209.*(1.-aim),-357.+227.*aim-123.*peel)
	var radius := 397.-131.*aim+44.*peel
	var angle := side*(.38*(1.-aim)-.28*peel)
	Art.image(c,Art.VIOLET,SIGHT,center,Vector2.ONE*radius*2.,angle,a)
	var turn := smoothstep(.014,.193,t)
	var iris := (.566-.158*turn+.177*peel)*radius/245.
	var tint := a*(1.-smoothstep(.215,.358,t))
	if tint<.008:return
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var colors := PackedColorArray()
	var atlas := Art.VIOLET.get_size()
	for arm in 4:
		var rotation := arm*PI*.5-side*(1.22*(1.-turn)-.54*peel)
		for j in 11:
			var ray := Vector2.from_angle(lerpf(-1.405,-.164,float(j)*.1))
			var k := xy.size()
			for r:float in [103.,196.]:
				xy.append(center+ray.rotated(rotation)*(r*iris))
				uv.append((Vector2(256.,763.)+ray*r)/atlas)
				colors.append(Color(1.,1.,1.,0. if j==0 or j==10 else tint))
			if j>0:idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,xy,colors,uv,PackedInt32Array(),PackedFloat32Array(),Art.VIOLET.get_rid())


static func _pulse(c:Node2D,t:float,hand:Vector2) -> void:
	# Contract at the ribs. Unfurl along both arms. The strong beat goes
	# through the supporting foot, the echo feeds a pair of turning backs.
	var a:=smoothstep(0.,.066,t)*(1.-smoothstep(.58,.86,t))
	if a<.008:return
	var release:=smoothstep(.121,.332,t)
	var body:=Vector2(10.,-514.)
	var right:=Vector2(300.,-445.) if hand.is_zero_approx() else hand
	right.x=clampf(right.x,176.,375.)
	right.y=clampf(right.y,-558.,-322.)
	var beat:=sin(PI*release)
	# A pair of tight pressure waves travel along the braced arms. They
	# begin at the belt instead of materialising in empty space.
	for d:float in [-1.,1.]:
		var origin:=body+Vector2(29.*d,136.)
		var shoulder:=body+Vector2(139.*d,-25.)
		var elbow:=right if d>0. else body+Vector2(-276.,59.)
		var far:=elbow+Vector2(389.*d,-168.)
		var phase:=smoothstep(.075,.366,t)
		var tip:=origin.bezier_interpolate(shoulder,elbow,far,phase)
		var root:=origin.lerp(elbow,smoothstep(.26,.465,t))
		var v:=tip-root
		var flare:=smoothstep(.01,.18,t)*(1.-smoothstep(.242,.498,t))
		Art.streak(c,root.lerp(tip,.5),d*v.length()*1.36,169.+141.*beat,atan2(d*v.y,d*v.x),a*flare,1,true)
		Deal._star(c,tip,135.+144.*beat,d*release,flare*a)
	Deal.current(c,Vector2(-85.,-65.),t-.09,a,true)
	for i in 2:
		var at:=t-.125-.068*i
		var push:=smoothstep(0.,.437,at)
		var fly:=sin(PI*push)
		var stream:=right.lerp(Vector2(709.+218.*i,201.),push)
		stream+=Vector2((27.+164.*i)*fly,-(349.-109.*i)*fly)
		var ink:=a*smoothstep(.0,.071,at)*(1.-smoothstep(.302,.505,at))
		Art.streak(c,stream+Vector2(-121.,0.),388.,77.,-.64+1.48*push,ink*fly,1)
		Deal._packet(c,stream,181.+189.*fly,-.28+1.12*push+.48*i,ink,PI*.44*(1.-push))

# Arrest the escaping cards as a group. The watch is the small pivot at
# the caster's wrist. Stop motion lasts longer than its anticipation.
static func _brake(c:Node2D,t:float,tier:int) -> void:
	var a:=smoothstep(.0,.069,t)*(1.-smoothstep(.711,.986,t))
	if a<.008:return
	var brake:=1.-pow(1.-clampf(t/.248,0.,1.),3.)
	var loose:=smoothstep(.635,.975,t)
	var pivot:=Vector2(255.,-316.)
	var count:=5 if tier>1 else 3
	for i in count:
		var k:=float(i)/float(count-1)
		var ray:=Vector2.RIGHT.rotated(-1.15+1.64*k)
		var p:=pivot+ray*(222.+577.*brake)+Vector2(148.*loose,294.*loose)
		var frost:=smoothstep(.115,.244,t)*(1.-loose)
		Deal.leaf(c,p,266.-89.*loose,ray.angle()+.52-.39*brake,1.48*(1.-brake),a,Color.WHITE.lerp(Color("b3dfff"),frost))
		Deal._star(c,p+Vector2(0.,-76.),88.,k*.44,frost*a,true)
		if tier>1:Art.streak(c,p-ray*198.,365.,55.,ray.angle(),a*(1.-brake))
	Art.image(c,Art.VIOLET,WATCH,pivot,Vector2(244.,291.),-.71+.87*brake+.59*loose,a)

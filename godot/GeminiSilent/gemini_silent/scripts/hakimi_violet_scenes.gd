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
		var age := t-gifts[i]-.038*i
		if age<=0. or age>=.561:continue
		var saved := releases[i] if i<releases.size() and releases[i].is_finite() else hand
		var pull := smoothstep(.0,.139,age)
		var drop := smoothstep(.183,.512,age)
		var flick := sin(PI*pull)
		var lane := float(i%3)
		# Hilt clears the cuff first. Then roll around the guard and
		# bank down, keeping the cut edge attached to the releasing hand.
		var lift:=smoothstep(.077,.189,age)
		var axis := .65+.352*lane-.53*lift+.95*drop
		var length_px := (527.+38.*lane)*(1.-.48*drop)
		var at := hand.lerp(saved,pull)+Vector2(-9.+13.*lane,8.)
		at+=Vector2(95.+88.*lane,3.+17.*lane)*lift
		at+=Vector2(222.+136.*lane,303.)*drop+Vector2(73.,-91.)*sin(PI*drop)
		at.y=minf(at.y,lerpf(28.,-40.-length_px*sin(axis)*.84,drop))
		# Keep the anchored end on the cuff until the whole blade is out.
		var aim:=Vector2.from_angle(axis)
		var edge:=aim.orthogonal()
		var reveal:=smoothstep(.045,.123,age)*(1.-smoothstep(.216,.424,age))
		if reveal>.01:
			var center:=at+aim*.48*length_px*pull
			Art.streak(c,center,length_px*pull,115.*pull,axis,.68*reveal,2)
			Art.streak(c,center+edge*(53.+61.*drop),length_px*.72,49.,axis-.16,.74*reveal,1,true)


		var region := Rect2(809. if i%2==0 else 1180.,1.,341.,1019.*pull)
		var size := Vector2(length_px*(.332-.066*flick-.071*drop),length_px*pull)
		var a := smoothstep(.001,.048,age)*(1.-smoothstep(.342,.546,age))
		Art.image(c,Art.FORGE,region,at,size,axis+PI*.5,a,Vector2(.5,1.))
		if flick>.09:
			Art.streak(c,at+Vector2.from_angle(axis)*length_px*pull*.74,84.*flick,17.,axis,.81*flick*a,1)


# The four gilt scrolls come from the open parts of the original rim.
# Spin them inside the stationary jewels without filling the aperture.
static func _sight(c:Node2D,t:float,at:Vector2) -> void:
	if t>=.45:return
	var aim := smoothstep(.004,.156,t)
	var peel := smoothstep(.315,.579,t)
	var a := smoothstep(.0,.046,t)*(1.-peel)
	if a<.008:return
	var side := -1. if at.x<0. else 1.
	var center := at+Vector2(side*209.*(1.-aim),-357.+227.*aim-123.*peel)
	var radius := 397.-131.*aim+44.*peel
	var angle := side*(.38*(1.-aim)-.28*peel)
	# Four matching pieces of the rim close independently on the target.
	for i in 4:
		var quadrant:=Vector2(i%2,int(i>=2))
		var axis:=quadrant*2.-Vector2.ONE
		var crop:=Rect2(SIGHT.position+SIGHT.size*.5*quadrant,SIGHT.size*.5)
		var gap:=81.*(1.-aim)+63.*peel
		var offset:=(axis*(radius*.5+gap)).rotated(angle)
		Art.image(c,Art.VIOLET,crop,center+offset,Vector2.ONE*radius,angle,a)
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
	# One push through the legs, two different destinations. Sample just
	# this frame's bones: a follow-up card can replace the track at any time.
	var a:=smoothstep(.012,.094,t)*(1.-smoothstep(.659,.892,t))
	if a<.008:return
	var front:=hand if hand.is_finite() and not hand.is_zero_approx() else Vector2(192.,-496.)
	var back:=Vector2(-103.,-461.)
	var hip:=Vector2(10.,-391.)
	var heel:=Vector2(-117.,-49.)
	var host:Object=c.get("owner_vfx")
	if is_instance_valid(host) and host.has_method("_tap_point28") and is_instance_valid(host.get("_spine_sprite")):
		var r:Vector2=host.call("_tap_point28","hand_r",Vector2.ZERO)
		var b:Vector2=host.call("_tap_point28","hip",Vector2.ZERO)
		var h:Vector2=host.call("_tap_point28","leg_r_foot",Vector2(14.,6.))
		if r.is_finite():back=r
		if b.is_finite():hip=b
		if h.is_finite():heel=h
	front.y=maxf(front.y,hip.y-234.)
	# Stars converge below the ribs on the crouch, then part on the push.
	var wind:=smoothstep(0.,.166,t)
	for d:float in [-1.,1.]:
		var lead:=.018 if d>0. else 0.
		var launch:=smoothstep(.17+lead,.453+lead,t)
		var arm:=front if d>0. else back
		var seat:=hip+Vector2(d*33.,-34.)
		var start:=hip+Vector2(d*326.,109.)
		var aim:=arm+Vector2(268.*d,-23.)
		var close:=start.lerp(seat,wind)+Vector2(0.,-80.*sin(PI*wind))
		var head:=close.bezier_interpolate(hip+Vector2(162.*d,-61.),arm,aim,launch)
		var sweep:=smoothstep(.241,.527,t)
		var tail:=start.lerp(seat,smoothstep(.036,.205,t)).lerp(aim,sweep)
		var path:=head-tail
		var flash:=a*(1.-smoothstep(.358,.554,t))
		if path.length_squared()>80.:
			Art.streak(c,tail.lerp(head,.5),path.length()*1.18,72.+117.*sin(PI*launch),atan2(d*path.y,d*path.x),flash*.91,1,true)
		Deal._star(c,head,127.+128.*sin(PI*launch),d*(launch-.47),flash)
	# A single contact at the supporting heel, followed by the energy arc.
	var kick:=smoothstep(.139,.422,t)
	var sole:=heel+Vector2(28.,29.)
	if kick>0. and kick<1.:
		Art.streak(c,sole+Vector2(-119.*kick,0.),275.+614.*kick,102.-52.*kick,-.054,sin(PI*kick)*a,1)
	Deal.current(c,sole,t-.163,a,true)
	# Stagger the two backs so that neither covers the face at extension.
	for i in 2:
		var at:=t-.247-.088*i
		if at<=0. or at>.533:continue
		var push:=smoothstep(.0,.462,at)
		var fly:=sin(PI*push)
		var stream:=front.lerp(Vector2(507.+333.*i,178.),push)
		stream+=Vector2((22.+242.*i)*fly,-(355.-235.*i)*fly)
		stream.y=maxf(stream.y,-613.)
		var ink:=a*smoothstep(.0,.06,at)*(1.-smoothstep(.311,.505,at))
		Art.streak(c,stream+Vector2(-89.,0.),327.,61.,-.64+1.48*push,ink*fly,1)
		Deal._packet(c,stream,192.+192.*fly,-.39+1.12*push+.71*i,ink,PI*.44*(1.-push))


static func _brake(c:Node2D,t:float,tier:int) -> void:
	var a:=smoothstep(.0,.067,t)*(1.-smoothstep(.733,.984,t))
	if a<.008:return
	var catch_up:=smoothstep(.0,.259,t)
	var loose:=smoothstep(.615,.96,t)
	var lock:=smoothstep(.137,.263,t)*(1.-loose)
	var pivot:=Vector2(303.+104.*catch_up,-306.-47.*catch_up+134.*loose)
	var spread:=smoothstep(.025,.256,t)*(1.-loose)
	var size:=Vector2(598.*spread,412.*sqrt(spread))
	var tilt:=.11+.72*spread
	if spread>.009:
		Art.image(c,Art.PAPER,Art.FAN,pivot+Vector2(69.,-33.),size,tilt,a,Vector2(.5,.91),Color.WHITE.lerp(Color("b3dbff"),lock))
	var spin:=TAU*(smoothstep(.052,.267,t)+smoothstep(.619,.791,t))
	Deal.watch(c,WATCH,pivot,297.+81.*catch_up-94.*loose,-.49+.56*catch_up+.34*loose,spin,a)
	Deal._star(c,pivot+Vector2(0.,-176.),121. if tier>1 else 94.,.38,lock*a,true)

@static_unload
extends RefCounted
## Five actions in local stage coordinates. The only blades conjured by
## the cloak and cuff follow actual, deduplicated additions to the hand.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const MANTLE := Rect2(513,7,510,490)
const SIGHT := Rect2(11,518,492,486)
const BROOCH := Rect2(514,608,509,311)
const WATCH := Rect2(1073,508,411,495)


static func paint(c:Node2D, key:String, t:float, tier:int, points:Array[Vector2], gifts:Array[float], hand:Vector2, releases:Array[Vector2]) -> void:
	if tier<1 or not is_instance_valid(c) or not is_finite(t) or t<=0. or t>1.57: return
	match key:
		"cloak_and_dagger": _mantle(c,t,gifts,tier,hand,releases)
		"up_my_sleeve": _sleeve(c,t,gifts,hand,releases)
		"pinpoint":
			if not points.is_empty() and points[0].is_finite():
				_sight(c,t,points[0])
		"adrenaline": _pulse(c,t)
		"bullet_time": _brake(c,t,tier)


# Attach at the clasp. Each column shares its neighbours' boundary, and
# the hem, not the clasp, carries the last fold through the turn.
static func _mantle(c:Node2D,t:float,gifts:Array[float],tier:int,hand:Vector2,releases:Array[Vector2]) -> void:
	var open := smoothstep(.00,.21,t)
	var fold := smoothstep(.34,.85,t)
	var a := smoothstep(.0,.068,t)*(1.-smoothstep(.55,.91,t))
	var pin := hand+Vector2(7.,-5.)
	if a>.01:
		var slices := 20 if tier>1 else 10
		var xy := PackedVector2Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		var height := 553.-311.*fold
		var width := 173.+707.*open-666.*fold
		for i in slices+1:
			var u := float(i)/slices
			var wave := sin(5.1*u-10.*t)
			for j in 2:
				var v := float(j)
				var free := (u-.18)
				var x := width*free+(v-.19)*(94.+wave*64.+82.*fold)
				var y := height*(v-.19)+free*(75.*wave-154.*open+265.*fold)
				xy.append(pin+Vector2(x,y))
				uv.append((MANTLE.position+MANTLE.size*Vector2(u,v))/Art.VIOLET.get_size())
			if i>0:
				var k := 2*i
				idx.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,xy,PackedColorArray([Color(1.,1.,1.,a)]),uv,PackedInt32Array(),PackedFloat32Array(),Art.VIOLET.get_rid())
	for i in gifts.size():
		var dt := t-maxf(gifts[i],.132+.052*i)
		if dt<=0.:continue
		var draw := smoothstep(.0,.22,dt)
		var back := smoothstep(.30,.64,dt)
		var origin := releases[i] if i<releases.size() else pin
		var hilt := origin+Vector2(32.+281.*draw,39.+112.*draw+82.*i)
		hilt=hilt.lerp(hand,back)
		var angle := -.08-.95*draw+.35*i-.41*back
		var span := (255.+519.*draw)*(1.-.58*back)
		Art.blade(c,hilt+Vector2.RIGHT.rotated(angle)*span*.39,angle,span,.37,draw,smoothstep(.0,.075,dt)*(1.-back),true)


# The costume already has a cuff. The wrist opens and releases steel.
# A leaving blade inherits its own world-space origin, not the later wrist.
static func _sleeve(c:Node2D,t:float,gifts:Array[float],hand:Vector2,releases:Array[Vector2]) -> void:
	for i in gifts.size():
		var dt := t-gifts[i]
		if dt<=0. or dt>.67: continue
		var release := releases[i] if i<releases.size() else hand
		var fan := 1.-pow(1.-clampf(dt/.302,0.,1.),2.)
		var follow := smoothstep(.004,.086,dt)
		var back := smoothstep(.368,.656,dt)
		var bend := float(i%4)
		var turn := -1.34+.771*bend+.238*fan+.40*back
		var edge := Vector2.RIGHT.rotated(turn)
		var base := hand.lerp(release,follow)
		var hilt := base+Vector2(164.+23.*bend,-70.+60.*bend)*fan+edge*(162.*fan)
		hilt.y-=80.*sin(PI*fan)
		hilt=hilt.lerp(Vector2(287.+92.*bend,-163.),back)
		var length := (113.+399.*fan)*(1.-.55*back)
		var alpha := smoothstep(.0,.042,dt)*(1.-back)
		var angle := turn-.26*(1.-fan)+.38*back
		Art.blade(c,hilt+Vector2.RIGHT.rotated(angle)*length*.37,angle,length,.55-1.18*fan,fan,alpha,i!=1)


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


# A continuous sheet keeps both roots attached to the rigid gold setting.
# The outer primaries lag the heart. The two wings recover a beat apart.
static func _pulse(c:Node2D,t:float) -> void:
	if t>=.79:return
	var first := sin(PI*clampf(t/.24,0.,1.))
	var second := sin(PI*clampf((t-.205)/.315,0.,1.))
	var rise := smoothstep(.0,.37,t)
	var back := smoothstep(.39,.79,t)
	var a := smoothstep(.0,.068,t)*(1.-smoothstep(.52,.79,t))
	if a<.008:return
	var p := Vector2(557.+80.*rise-129.*back,-528.-170.*rise+218.*back)
	var size := 714.+156.*first+172.*second-270.*back
	var tilt := -.102+.096*rise+.052*back
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var atlas := Art.VIOLET.get_size()
	for i in 21:
		var u := float(i)*.05
		var x := u-.5
		var reach := smoothstep(.178,.51,absf(x))
		var dt := t-.049*reach-(.018 if x>0. else 0.)
		var lift := sin(PI*clampf(dt/.221,0.,1.))+.96*sin(PI*clampf((dt-.249)/.302,0.,1.))
		var hinge := (.218-.55*lift+.18*back)*reach
		for j in 4:
			var v := float(j)/3.
			var q := Vector2(x,(v-.5)*.611)
			var root := Vector2(.19*signf(x),.014)
			q=root+(q-root).rotated(signf(x)*hinge)
			q.y+=reach*(v-.5)*(.057*lift-.031)
			xy.append(p+q.rotated(tilt)*size)
			uv.append((BROOCH.position+BROOCH.size*Vector2(u,v))/atlas)
			if i>0 and j>0:
				var k := xy.size()-1
				idx.append_array(PackedInt32Array([k-5,k-4,k-1,k-1,k-4,k]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,xy,PackedColorArray([Color(1.,1.,1.,a)]),uv,PackedInt32Array(),PackedFloat32Array(),Art.VIOLET.get_rid())


# Keep the bezel still while the hands brake. Both blades and mechanism
# are motionless from .403 to .673, then the minute hand slips forward.
static func _brake(c:Node2D,t:float,tier:int) -> void:
	if t>=1.24:return
	var spin := 1.-pow(1.-clampf(t/.381,0.,1.),3.)
	var drop := smoothstep(.755,1.22,t)
	var a := smoothstep(.0,.086,t)*(1.-smoothstep(.86,1.24,t))
	if a<.008:return
	var p := Vector2(644.-78.*(1.-spin),-713.+231.*drop)
	var size := (428.+333.*spin)*(1.-.43*drop)
	var phi := -.71*(1.-spin)+.049*sin(t*39.)*(1.-smoothstep(.307,.403,t))+.55*drop
	var unit := size/WATCH.size.y
	Art.image(c,Art.VIOLET,WATCH,p,WATCH.size*unit,phi,a)
	var wind := smoothstep(.086,.355,t)
	var stop_kick := sin(PI*clampf((t-.332)/.071,0.,1.))
	var slip := smoothstep(.673,.856,t)
	if wind>0. and slip<1.:
		# The hands are painted into the face. Sample the opposite enamel
		# over the two resting hands, then turn the original brushwork about
		# the star. The fading margins stay inside the dial, off the bezel.
		var hub := Vector2(1282.,792.)
		var origin := p+((hub-WATCH.get_center())*unit).rotated(phi)
		var atlas := Art.VIOLET.get_size()
		var xy := PackedVector2Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		var colors := PackedColorArray()
		var motion := minf(1.,wind*18.)*minf(1.,(1.-slip)*18.)
		for layer in 4:
			var cover := layer<2
			var minute := layer%2==1
			var axis := Vector2(106.,-69.).normalized() if minute else Vector2(-92.,-60.).normalized()
			var theta := (5.04*wind+(TAU-5.04)*slip) if minute else (.59*(wind-slip))
			theta+=(.096 if minute else .034)*stop_kick
			var half := (9. if minute else 11.)+(5. if cover else 0.)
			var length := (134. if minute else 118.) if cover else (106. if minute else 109.)
			for j in 4:
				var d := float([13.,29.,length-11.,length][j])
				for k in 4:
					var across := float([-1.,-.66,.66,1.][k])*half
					var src := axis*d+axis.orthogonal()*across
					var dst := src if cover else (src+axis*(d*.104 if minute else 0.)).rotated(theta)
					if cover:src.y=-src.y
					xy.append(origin+dst.rotated(phi)*unit)
					uv.append((hub+src)/atlas)
					var edge := 0. if k==0 or k==3 else motion
					colors.append(Color(1.,1.,1.,edge))
					if j>0 and k>0:
						var n := xy.size()-1
						idx.append_array(PackedInt32Array([n-5,n-4,n-1,n-1,n-4,n]))
		# Restore the original central jewel over the moving pivots.
		var first := xy.size()
		for v:Vector2 in [Vector2.ZERO,Vector2(0,-34),Vector2(10,-11),Vector2(30,0),Vector2(10,10),Vector2(0,34),Vector2(-10,10),Vector2(-30,0),Vector2(-10,-11)]:
			xy.append(origin+v.rotated(phi)*unit)
			uv.append((hub+v)/atlas)
			colors.append(Color(1.,1.,1.,motion))
		for j in 8:idx.append_array(PackedInt32Array([first,first+j+1,first+(j+1)%8+1]))
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,xy,colors,uv,PackedInt32Array(),PackedFloat32Array(),Art.VIOLET.get_rid())
	var count := 3 if tier>1 else 2
	for i in count:
		var angle := TAU*i/count+spin*2.57-.24+.092*slip
		var arm := Vector2.RIGHT.rotated(angle)
		var blade := p+Vector2(406.,471.)*arm+Vector2(0.,215.*drop)
		Art.blade(c,blade,angle+PI*.54+drop*1.13,361.-94.*drop,.61,spin,a,i!=0)

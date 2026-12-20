@static_unload
extends RefCounted
## Five actions in local stage coordinates. The only blades conjured by
## the cloak and cuff follow actual, deduplicated additions to the hand.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const MANTLE := Rect2(513,7,510,490)
const CUFF := Rect2(1044,55,476,397)
const SIGHT := Rect2(11,518,492,486)
const BROOCH := Rect2(514,608,509,311)
const WATCH := Rect2(1073,508,411,495)


static func paint(c:Node2D, key:String, t:float, tier:int, points:Array[Vector2], gifts:Array[float]) -> void:
	if tier<1 or not is_instance_valid(c) or not is_finite(t) or t<=0. or t>1.57: return
	match key:
		"cloak_and_dagger": _mantle(c,t,gifts,tier)
		"up_my_sleeve": _sleeve(c,t,gifts)
		"pinpoint":
			if not points.is_empty() and points[0].is_finite():
				_sight(c,t,points[0])
		"adrenaline": _pulse(c,t)
		"bullet_time": _brake(c,t,tier)


# Attach at the clasp. Each column shares its neighbours' boundary, and
# the hem, not the clasp, carries the last fold through the turn.
static func _mantle(c:Node2D,t:float,gifts:Array[float],tier:int) -> void:
	var open := smoothstep(.00,.21,t)
	var fold := smoothstep(.34,.85,t)
	var a := smoothstep(.0,.068,t)*(1.-smoothstep(.55,.91,t))
	var pin := Vector2(192.+47.*open,-562.-51.*open+162.*fold)
	if a>.01:
		var slices := 20 if tier>1 else 10
		var xy := PackedVector2Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		var height := 658.-286.*fold
		var width := 300.+660.*open-542.*fold
		for i in slices+1:
			var u := float(i)/slices
			var wave := sin(5.1*u-10.*t)
			for j in 2:
				var v := float(j)
				var free := (u-.18)
				var x := width*free+(v-.19)*(186.+wave*74.+154.*fold)
				var y := height*(v-.19)+free*(84.*wave-196.*open+286.*fold)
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
		var hilt := Vector2(421.+142.*draw,-317.-80.*draw+105.*i)
		hilt=hilt.lerp(Vector2(263.,-277.),back)
		var angle := -.08-.95*draw+.35*i-.41*back
		var span := (255.+519.*draw)*(1.-.58*back)
		Art.blade(c,hilt+Vector2.RIGHT.rotated(angle)*span*.39,angle,span,.37,draw,smoothstep(.0,.075,dt)*(1.-back),true)


# The rim passes in front of each blade's heel as it leaves the cuff.
static func _sleeve(c:Node2D,t:float,gifts:Array[float]) -> void:
	var lift := smoothstep(.0,.16,t)
	var lower := smoothstep(.435,.78,t)
	var a := smoothstep(0.,.066,t)*(1.-smoothstep(.53,.85,t))
	var p := Vector2(158.+91.*lift,-340.-134.*lift+133.*lower)
	var tilt := .21-.44*lift+.52*lower
	var span := Vector2(597.,498.)*(.62+.38*lift-.34*lower)
	var pivot := Vector2(.13,.41)
	Art.image(c,Art.VIOLET,CUFF,p,span,tilt,a,pivot)
	var mouth := p+Vector2(.678*span.x,.096*span.y).rotated(tilt)
	for i in gifts.size():
		var dt := t-maxf(gifts[i],.074+.042*i)
		if dt<=0.:continue
		var fan := smoothstep(0.,.167,dt)
		var back := smoothstep(.257,.564,dt)
		var turn := -1.19+.83*i+.18*back
		var edge := Vector2.RIGHT.rotated(turn)
		var tip := mouth+edge*(91.+556.*fan)
		tip=tip.lerp(Vector2(306.+114.*i,-155.),back)
		var length := (133.+396.*fan)*(1.-.51*back)
		var ink := smoothstep(.0,.047,dt)*(1.-back)
		Art.blade(c,tip-edge*length*.5,turn+.31*back,length,.52-.94*fan,fan,ink,i!=1)
	# Small strip of the painted lip, no opaque plate across the blades.
	if a>.01:
		var r := Rect2(CUFF.position,CUFF.size*Vector2(.638,1.))
		Art.image(c,Art.VIOLET,r,p,span*Vector2(.638,1.),tilt,a,Vector2(pivot.x/.638,pivot.y))


# Lock onto the actual target. A slim closing sight leaves its centre empty.
static func _sight(c:Node2D,t:float,at:Vector2) -> void:
	if t>.55:return
	var aim := smoothstep(.009,.163,t)
	var peel := smoothstep(.201,.448,t)
	var a := smoothstep(.0,.046,t)*(1.-smoothstep(.209,.45,t))
	var side := signf(at.x)
	var center := at+Vector2(side*(302.-302.*aim),-697.+563.*aim-104.*peel)
	var radius := 542.-225.*aim+156.*peel
	Art.image(c,Art.VIOLET,SIGHT,center,Vector2.ONE*radius*2.,side*(.84*(1.-aim)-.38*peel),a)


static func _pulse(c:Node2D,t:float) -> void:
	if t>.9:return
	var first := sin(PI*clampf(t/.24,0.,1.))
	var second := sin(PI*clampf((t-.205)/.315,0.,1.))
	var rise := smoothstep(.0,.37,t)
	var back := smoothstep(.39,.79,t)
	var a := smoothstep(.0,.068,t)*(1.-smoothstep(.52,.79,t))
	var p := Vector2(380.+261.*rise-374.*back,-412.-272.*rise+261.*back)
	var size := 583.+329.*first+422.*second-410.*back
	Art.image(c,Art.VIOLET,BROOCH,p,Vector2(size,.611*size),-.194+.163*rise,a)
	var beat := maxf(first,second)
	if beat>.32:
		var b := p+Vector2(-75.,-43.)
		Art.streak(c,b,242.*beat,43.*beat,-.83,beat*.78)


# A clock brakes hard, leaves the steel hanging, then lets it fall.
# The actual No Draw status is owned by the persistent aura controller.
static func _brake(c:Node2D,t:float,tier:int) -> void:
	if t>1.32:return
	var spin := 1.-pow(1.-clampf(t/.381,0.,1.),3.)
	var drop := smoothstep(.788,1.22,t)
	var a := smoothstep(.0,.098,t)*(1.-smoothstep(.86,1.24,t))
	var p := Vector2(652.-95.*(1.-spin),-698.+286.*drop)
	var size := (396.+338.*spin)*(1.-.43*drop)
	var phi := -.96*(1.-spin)+.058*sin(t*41.)*(1.-smoothstep(.34,.50,t))+.68*drop
	Art.image(c,Art.VIOLET,WATCH,p,Vector2(size*.83,size),phi,a)
	var count := 3 if tier>1 else 2
	for i in count:
		var angle := TAU*i/count+spin*2.57-.24
		var arm := Vector2.RIGHT.rotated(angle)
		var blade := p+Vector2(448.,473.)*arm+Vector2(0.,303.*drop)
		Art.blade(c,blade,angle+PI*.54+drop*1.13,394.-105.*drop,.61,spin,a,i!=0)

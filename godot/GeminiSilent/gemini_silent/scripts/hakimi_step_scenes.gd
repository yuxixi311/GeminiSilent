@static_unload
extends RefCounted
## Three split-second skill scenes. Coordinates are local to the front canvas.
## No timers, damage callbacks or power queries. Negative guarded_at means no block.

const FOLIO := preload("res://gemini_silent/vfx_hd/hakimi_star_folio.png")
const Stroke := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const LAMP := Rect2(26,833,387,387)
const ICE := Rect2(444,833,367,387)
const PAGE := Rect2(865,831,348,370)
const HONEY := Color("ffd185")
const MILK := Color("fff1cf")
const LILAC := Color("b89aef")
const POOL := Color("6addd5")
const BLUE := Color("91bdff")
const SNOW := Color("d7ffff")
const INK := Color("453874")

static func paint(c:Node2D, key:String, t:float, dur:float, tier:int, reach:float, guarded_at:float=-1.0) -> void:
	if tier <= 0 or dur <= 0.0 or t <= 0.0 or t >= dur or reach < 530.0:
		return
	# Do not mirror here. The owner already follows the player's facing.
	var w := minf(reach,1800.0)
	var z := clampf(w/1260.0,0.55,1.0)
	var u := t/dur
	match key:
		"sidestep":
			_side(c,u+2.1*u*pow(1.-u,3.),tier,minf(w,1640.),z)
		"anticipate":
			_fork(c,u+.84*u*(1.-u)*(1.-u),tier,minf(w,1220.),z)
		"escape_plan":
			_escape(c,u,tier,minf(w,1160.),z,guarded_at/dur)

static func _gate(u:float, a:float, b:float, x:float, y:float) -> float:
	return smoothstep(a,b,u)*(1.0-smoothstep(x,y,u))

static func _stamp(c:Node2D, src:Rect2, p:Vector2, span:Vector2, tilt:float, a:float, ink:=Color.WHITE) -> void:
	if a < .004:return
	c.draw_set_transform(p,tilt)
	c.draw_texture_rect_region(FOLIO,Rect2(-span*.5,span),src,Color(ink,a))
	c.draw_set_transform(Vector2.ZERO)

static func _star(c:Node2D, p:Vector2, d:float, tilt:float, a:float, cold:=false) -> void:
	_stamp(c,ICE if cold else LAMP,p,Vector2.ONE*d,tilt,a)

static func _bead(p:Vector2, q:Vector2, r:Vector2, s:Vector2, f:float) -> Vector2:
	return p.bezier_interpolate(q,r,s,clampf(f,0.,1.))

# Tapered veil with a soft dark underside and one moving light inside the fold.
# Keep the path continuous when the frame clock advances by a large step.
# All five-rail ribbons use the same topology. Packed arrays are read-only
# after construction, shared by all of the waves in this scene.
static var _rail_cache := {}
static func rails(n:int) -> PackedInt32Array:
	if _rail_cache.has(n):
		return _rail_cache[n]
	var ids := PackedInt32Array()
	ids.resize(n*24)
	for i in n:
		for h in 4:
			var k := 5*i+h
			var b := 24*i+6*h
			ids[b] = k
			ids[b+1] = k+1
			ids[b+2] = k+5
			ids[b+3] = k+1
			ids[b+4] = k+6
			ids[b+5] = k+5
	if n <= 48:
		_rail_cache[n] = ids
	return ids

static func _silk(c:Node2D,p:Vector2,q:Vector2,r:Vector2,s:Vector2,half:float,a:float,ink:Color,light:Color,head:float,n:int) -> void:
	if a<.006 or head<.01:return
	var xy:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=rails(n)
	xy.resize((n+1)*5)
	colors.resize((n+1)*5)
	for i in n+1:
		var f:=float(i)/n
		var x:=f*minf(head,1.)
		var crest:=exp(-39.*(x-head+.135)*(x-head+.135))
		var fade:=maxf(0.,sin(PI*f))
		var v:=_bead(p,q,r,s,x)
		var d:=(q-p).lerp(r-q,x).lerp((r-q).lerp(s-r,x),x).normalized().orthogonal()
		var width:=d*(half*(.15+.85*sqrt(fade))*(1.+.34*crest))
		var j:=5*i
		xy[j]=v-width
		xy[j+1]=v-width*.29
		xy[j+2]=v
		xy[j+3]=v+width*.12
		xy[j+4]=v+width
		var alpha:=a*sqrt(fade)
		colors[j]=Color(INK,0.)
		colors[j+1]=Color(ink,alpha*.54)
		colors[j+2]=Color(ink.lerp(light,.44+.56*crest),alpha*.93)
		colors[j+3]=Color(light,alpha*(.41+.51*crest))
		colors[j+4]=Color(ink,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),indices,xy,colors)

# A cat's paw leaves a small pool of starlight. The toes point back towards her.
static func _paw(c:Node2D,p:Vector2,z:float,tilt:float,a:float,wet:float) -> void:
	if a<.006:return
	c.draw_set_transform(p,tilt,Vector2(z,z*.77))
	var pad:=HONEY.lerp(MILK,wet)
	c.draw_circle(Vector2(13.,0.),38.,Color(INK,.51*a),true,-1.,true)
	c.draw_circle(Vector2(21.,-13.),23.,Color(pad,.83*a),true,-1.,true)
	c.draw_circle(Vector2(21.,13.),23.,Color(pad,.83*a),true,-1.,true)
	c.draw_circle(Vector2(4.,0.),25.,Color(pad,.91*a),true,-1.,true)
	for j in 4:
		var theta:=.70*(j-1.5)
		var toe:=Vector2(5.-cos(theta)*57.,sin(theta)*55.)
		c.draw_circle(toe,13.5,Color(pad,.88*a),true,-1.,true)
		c.draw_circle(toe-Vector2(3.,3.),6.,Color(MILK,a),true,-1.,true)
	c.draw_set_transform(Vector2.ZERO)

# Use the shoe, not a fraction of the distance to a monster. Project the
# contact onto the floor so a raised knee never lifts a footprint with it.
static func shoe40(c:Node2D) -> Vector2:
	var stage := c.get("owner_vfx") as Node
	var boot := Vector2(107.,-86.)
	if is_instance_valid(stage):
		var sprite := stage.get("_spine_sprite") as Node
		if is_instance_valid(sprite) and sprite.has_method("get_skeleton"):
			var rig:Object = sprite.call("get_skeleton")
			if is_instance_valid(rig) and rig.has_method("find_bone"):
				var joint:Object = rig.call("find_bone","leg_l_foot")
				if is_instance_valid(joint) and joint.has_method("local_to_world"):
					var pos:Vector2 = joint.call("local_to_world",Vector2.ZERO)
					if pos.is_finite() and absf(pos.x)<420.:boot=pos
	return Vector2(boot.x+41.,clampf(boot.y+49.,-56.,-16.))


static func _side(c:Node2D,u:float,tier:int,w:float,z:float) -> void:
	var heel := shoe40(c)
	var run := clampf((w-heel.x)*.53,242.,613.)
	var n := 14 if tier>1 else 9
	var far := heel+Vector2(run,-74.*z)
	var near := heel+Vector2(59.*z,-2.)
	var q := far+Vector2(-.32*run,85.*z)
	var r := near+Vector2(.45*run,-105.*z)
	var path := smoothstep(.018,.54,u)
	_silk(c,far,q,r,near,36.*z,_gate(u,.018,.155,.52,.71)*.86,BLUE,MILK,path,n)
	for i in 3:
		var age := u-.032-.142*i
		var a := _gate(age,.0,.092,.214,.412)
		if a<.006:continue
		var p := _bead(far,q,r,near,.05+.475*i)
		var press := smoothstep(.0,.12,age)
		var rise := smoothstep(.12,.399,age)
		var span := (144.+176.*press+80.*rise)*z
		Stroke.streak(c,p+Vector2(0.,10.),span,46.*z,-.042,a*.87,2)
		Stroke.streak(c,p+Vector2(6.,17.),span*.91,28.*z,-.042,a*.93,0)
		_paw(c,p,z*(.93+.17*i+.2*press),-.32 if i!=1 else .13,a,1.-rise)
		if tier>1:
			var lift := sin(PI*rise)
			_star(c,p+Vector2(-62.*rise,-92.*lift)*z,62.*z,.6*rise,a*lift,true)
	# Leave one warm spark poised over the planted foot. The energy
	# remains for the next turn; no trail runs into the energy counter.
	var hold := _gate(u,.35,.535,.79,.973)
	if hold<.006:return
	var curl := smoothstep(.37,.703,u)
	var land := smoothstep(.674,.885,u)
	var seat := heel+Vector2(112.,-116.)*z
	var p := _bead(near,near+Vector2(-84.,-94.)*z,seat+Vector2(95.,-167.)*z,seat,curl)
	Stroke.streak(c,seat+Vector2(9.,42.)*z,(80.+170.*curl)*z,47.*z,-.09,hold,1)
	_star(c,p,(95.+67.*curl+19.*sin(PI*land))*z,.64*curl,hold)


# Both paths grow out of one gesture. The lower possibility recedes
# first; the upper glint runs home and wraps the live wrist.
static func _fork(c:Node2D,u:float,tier:int,w:float,z:float) -> void:
	var hand := palm(c)
	var hinge := Vector2(clampf(hand.x+73.*z,159.,w*.5),maxf(-455.,hand.y+66.*z))
	var span := maxf(184.,minf(687.,w-hinge.x-94.*z))
	var n := 17 if tier>1 else 11
	var close := smoothstep(.54,.862,u)
	for i in 2:
		var high := i==0
		var a := _gate(u,.038,.154,.735,.91) if high else _gate(u,.081,.206,.493,.733)
		if a<.006:continue
		var unfold := smoothstep(.026+.053*i,.401+.053*i,u)
		var return_f := close if high else smoothstep(.456,.733,u)
		var extent := unfold*(1.-return_f)
		var rise := (-258. if high else 229.)*z
		var q := hinge+Vector2(.26*span,rise*1.26)
		var r := hinge+Vector2(.78*span,rise*1.09)
		var end := hinge+Vector2(span*(1.-.12*i),rise*.48)
		var dest := _bead(hinge,q,r,end,extent)
		_silk(c,hinge,q,r,end,44.*z,a,POOL if high else LILAC,MILK,extent,n)
		var mid := _bead(hinge,q,r,end,extent*.58)
		var dir := (dest-hinge).angle()
		var depth := (35.+26.*unfold)*z
		Stroke.streak(c,mid,dest.distance_to(hinge)*.94,depth,dir,a*.87,0 if high else 1,high)
		_star(c,dest,(76.+68.*unfold)*z,.58*extent,a,high)
		if u>.403 and extent>.28:
			var lag := _bead(hinge,q,r,end,extent*.79)
			_star(c,lag,61.*z,-dir,a*.75,not high)
	var pinch := _gate(u,.51,.709,.822,.995)
	if pinch<.005:return
	var knot := hinge.lerp(hand+Vector2(31.,34.)*z,close)
	Stroke.streak(c,knot+Vector2(22.,12.)*z,(324.-163.*close)*z,72.*z,-.42+.92*close,pinch,0)
	_star(c,knot,(69.+71.*close)*z,.85*close,pinch)


# CinemaStageCanvas owns the live wrist. Keep drawing independent of a
# particular rig in a preview canvas or when the joint has gone away.
static func palm(c:Node2D) -> Vector2:
	var stage := c.get("owner_vfx") as Node
	if is_instance_valid(stage) and stage.has_method("_blade_wrist"):
		var joint:Vector2 = stage.call("_blade_wrist")
		if joint.is_finite() and joint.distance_squared_to(Vector2(202.,-474.))<420.*420.:
			return joint
	return Vector2(202.,-474.)

# One card skims the toe and folds into the palm. Only the real block
# callback can unfold the reverse into a guard.
static func _escape(c:Node2D,u:float,tier:int,w:float,z:float,guard_time:float) -> void:
	var catch_at := palm(c)+Vector2(42.,58.)*z
	var a := _gate(u,.006,.079,.336,.548)
	if a>.005:
		var heel := shoe40(c)
		var arrive := smoothstep(.009,.389,u)
		var start := Vector2(-minf(.32*w,324.),-79.*z)
		var q := heel+Vector2(-103.,12.)*z
		var r := Vector2(catch_at.x+172.*z,-123.)
		var tip := _bead(start,q,r,catch_at,arrive)
		var tail := _bead(start,q,r,catch_at,smoothstep(.105,.478,u))
		var fold := smoothstep(.338,.536,u)
		var swing := cos(PI*arrive)
		var size := z*(1.-.67*fold)
		Stroke.streak(c,(tip+tail)*.5,tip.distance_to(tail),78.*size,(tip-tail).angle(),.91*a,0)
		_stamp(c,PAGE,tip,Vector2(201.*(.17+.83*absf(swing)),245.)*size,-.76+1.04*arrive,a)
		if tier>1:_star(c,tip+Vector2(52.*swing,-28.)*size,87.*size,.48,a*sin(PI*arrive))
	if guard_time<0. or u<guard_time:return
	var ready := maxf(.333,guard_time)
	var dt := (u-ready)/maxf(.001,1.-ready)
	var hold := _gate(dt,.0,.146,.54,.964)
	if hold<.006:return
	var open := smoothstep(.0,.319,dt)
	var tuck := smoothstep(.556,.945,dt)
	var hinge := catch_at+Vector2(14.,42.)*z
	var fan := open*(1.-tuck)
	var axis := .51+1.04*open-.57*tuck
	var span := (77.+395.*fan)*z
	var height := (147.+201.*fan)*z
	Stroke.image(c,Stroke.PAPER,Stroke.FAN,hinge,Vector2(span,height),axis,hold,Vector2(.51,.93))
	var rim := hinge+Vector2.UP.rotated(axis)*height*.80
	Stroke.streak(c,rim,span*1.02,69.*z,axis,hold*fan,0,true)
	_star(c,rim.lerp(hinge,tuck),127.*z,axis,hold*fan)

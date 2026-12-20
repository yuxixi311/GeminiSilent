extends RefCounted
## R27. Draw once in the normal-blend front canvas. The stage owns targets,
## animation time, game effects and all persistent marks. No random state.
const Brush := preload("res://gemini_silent/scripts/hakimi_bind_scenes.gd")
const Steel := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
const WING := preload("res://gemini_silent/vfx_hd/vfx_hd_16_footwork_wind_wing.png")
const CARD := preload("res://gemini_silent/vfx_hd/vfx2_star_card_blue_gold.png")
const NIGHT := Color("201637")
const IRIS := Color("8456bf")
const ROSE := Color("fc6689")
const LILAC := Color("e9bbff")
const SKY := Color("338bdc")
const AZURE := Color("77e2ff")
const ICE := Color("e7fbff")
const OXIDE := Color("763346")
const BRASS := Color("b56438")
const GOLD := Color("ffba58")
const SILVER := Color("fff4ca")

static func paint(c:Node2D,key:String,t:float,dur:float,tier:int,targets:Array[Vector2],hand_count:int) -> void:
	if tier <= 0 or not is_instance_valid(c) or targets.is_empty(): return
	if not is_finite(t) or not is_finite(dur) or t <= 0. or t >= dur: return
	var pos := targets[0]
	if not pos.is_finite() or pos.is_zero_approx(): return
	var u := t/minf(.70,dur)
	if u >= .96: return
	var side := -1. if pos.x < 0. else 1.
	# Work in a reflected frame for enemies behind the owner. The endpoints
	# stay at the supplied VFX centre, with no old attack-height correction.
	var at := Vector2(absf(pos.x),pos.y)
	var hand := Vector2(minf(294.,at.x*.31),-408.)
	var n := 21 if tier >= 2 else 12
	c.draw_set_transform(Vector2.ZERO,0.,Vector2(side,1.))
	match key:
		"neutralize": _bird(c,hand,at,u,n,side)
		"sucker_punch": _punch(c,hand,at,u,n)
		"backstab": _ambush(c,hand,at,u,n,side)
		"precise_cut": _cut(c,hand,at,u,n,side,hand_count)
		"strangle": _knot(c,hand,at,u,n)
	c.draw_set_transform(Vector2.ZERO)

static func _stamp(c:Node2D,img:Texture2D,p:Vector2,sz:Vector2,rot:float,a:float,side:float) -> void:
	if a < .005: return
	c.draw_set_transform(Vector2(p.x*side,p.y),rot*side,Vector2(side,1.))
	c.draw_texture_rect(img,Rect2(-sz*.5,sz),false,Color(1.,1.,1.,a))
	c.draw_set_transform(Vector2.ZERO,0.,Vector2(side,1.))

static func _glow(c:Node2D,p:Vector2,size:float,a:float,cold:bool) -> void:
	if a < .005: return
	var span := Vector2.ONE*size
	c.draw_texture_rect_region(Steel.GLINT,Rect2(p-span*.5,span),Steel.MOON if cold else Steel.SUN,Color(1.,1.,1.,a))

static func _steel(c:Node2D,p:Vector2,angle:float,length_px:float,roll:float,a:float,cold:bool,side:float) -> void:
	if a < .005: return
	c.draw_set_transform(Vector2.ZERO)
	Steel._knife(c,Vector2(p.x*side,p.y),angle if side > 0. else PI-angle,length_px,roll,.5+.46*roll,a,cold)
	c.draw_set_transform(Vector2.ZERO,0.,Vector2(side,1.))

# A single direction of flow. Every filament carries its flecks along the curve.
static func _wake(c:Node2D,p:Vector2,q:Vector2,r:Vector2,e:Vector2,w:float,dye:Color,light:Color,a:float,n:int,lo:float,hi:float,cold:bool) -> void:
	if a < .008 or hi-lo < .012: return
	Brush._band(c,p,q,r,e,w,dye,light,.82*a,n,lo,hi)
	var axis := (e-p).normalized().orthogonal()
	for j in (3 if n>12 else 1):
		var off := axis*w*(.38 if j==0 else (-.77 if j==1 else 1.05))
		Brush._band(c,p+off*.45,q+off*1.42,r-off*.73,e+off*.23,10.+3.*j,dye,light,a*.94,n,lo,hi)
	for j in (6 if n>12 else 2):
		var f := (j+.31)/6.
		var v := lerpf(hi,lo,f)
		var pos := p.bezier_interpolate(q,r,e,v)+axis*(w*sin(23.*f+5.*hi)*.94)
		_glow(c,pos,34.+42.*(1.-f),a*(1.-.6*f),cold)

# Azure undercut. The feathered wake turns upward; only the back of one blade leads.
static func _bird(c:Node2D,h:Vector2,p:Vector2,u:float,n:int,side:float) -> void:
	var a := Brush._gate(u,.0,.066,.39,.81)
	var v := smoothstep(.0,.27,u)
	var up := smoothstep(.10,.39,u)
	var toe := p+Vector2(-137.,37.)
	var q := h.lerp(toe,.36)+Vector2(-60.,364.)
	var r := h.lerp(toe,.77)+Vector2(40.,-64.)
	_wake(c,h,q,r,toe,77.,SKY,ICE,a,n,smoothstep(.19,.64,u),v,true)
	var root := h.bezier_interpolate(q,r,toe,v)
	var open := .43+.57*smoothstep(.025,.23,u)
	var sweep := root+Vector2(-123.+135.*up,-38.-53.*up)
	_stamp(c,WING,sweep,Vector2(480.,363.)*open,-.59+.75*up,a*.9,side)
	for i in (4 if n>12 else 2):
		var b := toe+Vector2(-413.+67.*i,6.-22.*i)
		var e := toe+Vector2(345.-41.*i,-197.+37.*i)
		var lit := Brush._gate(u,.07+.018*i,.205+.016*i,.39,.69)
		Brush._band(c,b,b+Vector2(268.,106.),toe+Vector2(229.,-17.),e,39.-5.*i,SKY,ICE,lit,n,0.,up)
	var edge := root+Vector2(29.+134.*up,3.-139.*up)
	_steel(c,edge,.18-1.06*up,376.*open,sin(5.7*u),a,true,side)
	_glow(c,edge+Vector2(97.,-81.)*up,129.,a*up,true)
	Brush._feather(c,p+Vector2(-105.-97.*u,-103.+157.*smoothstep(.25,.74,u)),1.24,-.64+u,Brush._gate(u,.22,.34,.52,.84))

# Curved enamel with an off-axis specular ridge and a soft rolled edge.
static func _enamel(c:Node2D,p:Vector2,q:Vector2,radius:float,base:Color,tone:Color,shine:Color,a:float) -> void:
	if a < .005: return
	var axis := (q-p).normalized().orthogonal()
	var vv := PackedVector2Array()
	var colors := PackedColorArray()
	var stop := PackedFloat32Array([-1.,-.87,-.48,.04,.39,.59,.89,1.])
	var palette := PackedColorArray([Color(base,0.),Color(base,a),Color(base.lerp(tone,.46),a),Color(tone,a),Color(shine,a),Color(tone,a),Color(base,.86*a),Color(base,0.)])
	for j in 11:
		var x := j*.1
		var bend := sqrt(maxf(.001,1.-pow(absf(x*2.-1.),4.)))
		var center := p.lerp(q,x)+axis*radius*.12*sin(x*PI)
		for k in 8:
			vv.append(center+axis*(stop[k]*radius*bend))
			colors.append(palette[k])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_ENAMEL_GRID,vv,colors)

static var _ENAMEL_GRID := Steel._grid(10,8)

# Foreshortened star gauntlet. Four overlapping knuckles and a curled thumb
# flatten against a pair of offset air pockets rather than a weapon stroke.
static func _punch(c:Node2D,h:Vector2,p:Vector2,u:float,n:int) -> void:
	var a := Brush._gate(u,0.,.062,.355,.66)
	var launch := smoothstep(.025,.256,u)
	var crush := Brush._gate(u,.193,.284,.33,.48)
	var q := h.lerp(p,.33)+Vector2(-16.,-152.)
	var r := h.lerp(p,.67)+Vector2(-168.,125.)
	var end := p+Vector2(-18.,-25.)
	var hit := h.bezier_interpolate(q,r,end,launch)
	var k := .48+.59*launch
	var x := Vector2(1.,-.13)*(1.-.25*crush)*k
	var y := Vector2(.13,1.)*(1.+.18*crush)*k
	var jolt := hit-x*71.
	var wrist := jolt-x*250.
	for i:float in [-1.,1.]:
		_wake(c,h+Vector2(0.,16.*i),q+Vector2(0.,i*116.),r-Vector2(0.,i*61.),end+y*77.*i,69.,OXIDE,GOLD,a*.74,n,smoothstep(.18,.51,u),launch,false)
	_enamel(c,wrist-x*95.,jolt+x*28.,121.*k,NIGHT,IRIS,LILAC,a)
	_enamel(c,wrist-y*109.,wrist+y*113.,47.*k,OXIDE,GOLD,SILVER,a)
	for j in 4:
		var row := j-1.5
		var pos := jolt+y*row*54.-x*(row*row*13.)
		_enamel(c,pos-x*113.,pos+x*91.,40.*k,OXIDE,ROSE,SILVER,a)
		_enamel(c,pos-x*6.,pos+x*87.,37.*k,OXIDE,GOLD,SILVER,a)
	_enamel(c,jolt-x*211.+y*29.,jolt-x*40.+y*89.,53.*k,NIGHT,IRIS,LILAC,a)
	_glow(c,jolt-x*144.-y*14.,196.*k,a,false)
	var air := Brush._gate(u,.13,.26,.38,.65)
	for j in (3 if n>12 else 2):
		var b := hit+Vector2(-54.+42.*j+114.*(u-.25),0.)
		var high := Vector2(-117.+51.*crush,135.+37.*j)
		Brush._band(c,b+Vector2(high.x,-high.y),b+Vector2(125.,-104.),b+Vector2(131.,78.),b+Vector2(high.x,high.y*.49),34.-5.*j,ROSE,SILVER,air*.9,n)
	_glow(c,hit+Vector2(42.,-4.),153.,crush,false)

# A quiet glimmer slips past; its hook opens on the far side and cuts back.
static func _ambush(c:Node2D,h:Vector2,p:Vector2,u:float,n:int,side:float) -> void:
	var slip := smoothstep(.0,.153,u)
	var back := p+Vector2(313.,-172.)
	var q := h.lerp(back,.46)+Vector2(0.,254.)
	var r := back+Vector2(110.,260.)
	var veil := Brush._gate(u,0.,.057,.19,.45)
	_wake(c,h,q,r,back,53.,NIGHT,LILAC,veil,n,smoothstep(.122,.426,u),slip,true)
	_glow(c,h.bezier_interpolate(q,r,back,slip),116.,veil,true)
	var fold := smoothstep(.095,.405,u)
	var a := Brush._gate(u,.06,.16,.38,.68)
	var top := back+Vector2(42.,-72.)
	var lower := p+Vector2(59.,64.)
	var finish := p+Vector2(-296.,12.)
	var mid := p+Vector2(303.,62.)
	var over := back.bezier_interpolate(mid,lower,finish,fold)
	for i in (3 if n>12 else 2):
		var shift := Vector2(38.*i,-29.*i)
		Brush._band(c,top+shift,mid+shift,lower-shift,finish,130.-i*25.,NIGHT,LILAC,a*(.87-.16*i),n,0.,fold)
	_wake(c,back,mid,lower,finish,49.,IRIS,LILAC,a,n,smoothstep(.34,.61,u),fold,true)
	# One dagger turns its bevel out of the shadow, point towards the caster.
	_steel(c,over,2.42+.84*fold,423.-49.*fold,cos(PI*fold),a,true,side)
	_glow(c,over+Vector2(-163.,22.),145.,a*sin(PI*fold),true)

# Narrow, edge-on leaves are an aperture, not new cards entering the hand.
static func _cut(c:Node2D,h:Vector2,p:Vector2,u:float,n:int,side:float,held:int) -> void:
	var loose := clampf(float(held)/9.,0.,1.) if held >= 0 else .50
	var focus := 1.-loose
	var a := Brush._gate(u,.0,.053,.31,.60)
	var seal := smoothstep(.098,.335,u)
	var d := (p-h).normalized()
	var z := d.orthogonal()
	var lens := h+d*minf(400.,h.distance_to(p)*.28)
	var cross_at := lens+d*minf(330.,lens.distance_to(p)*.46)
	var spread := (141.+191.*loose)*(1.-.78*seal)
	var cards := 3 if n==12 else 5
	for j in cards:
		var f := float(j)/(cards-1)*2.-1.
		var slot := lens+z*f*spread-d*(54.*absf(f))
		_stamp(c,CARD,slot,Vector2(90.-43.*seal,211.-40.*absf(f)),d.angle()-.69+.64*f*(1.-seal),a*.90,side)
		var end := cross_at
		Brush._band(c,slot,slot.lerp(end,.33)+z*47.*f,slot.lerp(end,.69),end,26.+15.*loose,IRIS,ICE,a*(1.-.55*seal),n,0.,smoothstep(0.,.196,u))
	var fire := Brush._gate(u,.125,.249,.34,.55)
	_glow(c,cross_at,131.+92.*focus,fire*.91,true)
	var tip := p+d*minf(146.,h.distance_to(p)*.18)
	var lead := smoothstep(.0,.267,u)
	var trail := smoothstep(.31,.565,u)
	var hot := .69+.31*focus
	Brush._band(c,cross_at,cross_at.lerp(p,.38),p,tip,88.-44.*focus,IRIS,AZURE,fire*.59,n,trail,lead)
	Brush._band(c,cross_at,cross_at.lerp(p,.38),p,tip,21.-7.*focus,SKY,ICE,hot*fire,n,trail,lead)
	for i in (6 if n>12 else 3):
		var f := float(i)/(6. if n>12 else 3.)
		var v := lerpf(trail,lead,f)
		var at := cross_at.bezier_interpolate(cross_at.lerp(p,.38),p,tip,v)
		_glow(c,at,56.+39.*focus,fire*.8,true)
	_glow(c,p,168.+128.*focus,fire*hot,true)
	# The moving silver ridge stays collinear with the seam. It is one cut.
	var sweep := smoothstep(.178,.353,u)
	var center := p+d*lerpf(-168.,85.,sweep)
	Brush._band(c,center-d*189.,center-d*51.,center+d*31.,center+d*135.,39.-19.*focus,AZURE,ICE,fire*hot,n)
	_glow(c,center,98.+56.*focus,fire*.83,true)

# Star cord under load. Recede on the back rim, cross at the throat of the
# knot, then let the near braid roll over the fixed end in a single pull.
static func _knot(c:Node2D,h:Vector2,p:Vector2,u:float,n:int) -> void:
	var a := Brush._gate(u,0.,.07,.45,.81)
	var pinch := smoothstep(.117,.29,u)
	var recoil := sin(PI*clampf((u-.29)/.2,0.,1.))
	var span := 337.-153.*pinch+23.*recoil
	var depth := 125.-57.*pinch
	var center := p+Vector2(0.,-37.+46.*pinch)
	var latch := center+Vector2(-span*.56,depth*.68)
	var lead := smoothstep(0.,.15,u)
	for i:float in [-1.,1.]:
		var bend := h.lerp(latch,.63)+Vector2(0.,i*(141.-116.*pinch))
		var q := h.lerp(latch,.27)+Vector2(17.,i*(196.-123.*pinch)+65.)
		_wake(c,h,q,bend,latch,34.,OXIDE,GOLD,a*.85,n,smoothstep(.30,.61,u),lead,false)
	var open := smoothstep(.03,.177,u)
	for j in 2:
		var ring := PackedVector2Array()
		var braid := PackedVector2Array()
		var front := j==1
		for k in range(n+1):
			var v := float(k)/n
			var theta := (-PI if not front else PI)*(1.-v*open)
			var at := center+Vector2(span*cos(theta),depth*sin(theta)-42.*cos(theta))
			var warp := sin(theta*13.+pinch*4.7)
			ring.append(at)
			braid.append(at+Vector2(9.*cos(theta),13.*warp))
		if open < .01: continue
		Steel._silk(c,ring,49. if front else 33.,NIGHT,BRASS,a)
		Steel._silk(c,ring,23.,BRASS,GOLD,a*(1. if front else .78))
		Steel._silk(c,braid,11.,GOLD,SILVER,a)
	var knot_a := Brush._gate(u,.082,.18,.48,.80)
	for b:float in [-1.,1.]:
		var knot := latch+Vector2(19.*b,-9.*b)
		var loop := Vector2(134.-69.*pinch,103.-46.*pinch)*b
		var peak := knot+loop
		Brush._band(c,knot,peak+Vector2(-66.,44.),peak+Vector2(49.,-59.),knot-Vector2(20.*b,0.),36.,BRASS,SILVER,knot_a,14)
		var loose := knot+Vector2(-176.-106.*pinch,-49.+72.*b)
		Brush._band(c,knot,knot+Vector2(-77.,36.*b),loose+Vector2(64.,65.*b),loose,24.,OXIDE,GOLD,knot_a,14)
	_glow(c,latch,132.+68.*sin(PI*pinch),knot_a,false)

extends RefCounted
## Pure front-canvas decoration. The paired blades are motifs, never a count
## of created cards. No state, timers, enemy contacts or scene-tree changes.

const STEEL := preload("res://gemini_silent/vfx_hd/hakimi_moonsteel.png")
const GLINT := preload("res://gemini_silent/vfx_hd/hakimi_star_folio.png")
const SUN := Rect2(26,833,387,387)
const MOON := Rect2(444,833,367,387)
const AMBER := Color("ffb977")
const APRICOT := Color("fff1b9")
const CORAL := Color("df7796")
const INK := Color("7458ba")
const IRIS := Color("9e9af6")
const OPAL := Color("aaf4ee")
const PEARL := Color("fff6de")

static func paint(c:Node2D,key:String,t:float,dur:float,tier:int,reach:float,rear:float=0.) -> void:
	if tier <= 0 or t <= 0.0 or dur <= 0.0 or t >= dur or reach < 500.0:
		return
	var q := t / dur
	# Reach the readable turn before a fast queue replaces this play.
	q += .88*q*(1.-q)*(1.-q)
	var w := minf(1940.,reach)
	var scale_k := lerpf(.64,1.,smoothstep(560.,1390.,w))
	if key == "blade_dance":
		_dance(c,q,minf(w,1180.),scale_k,tier,rear > 0.)
	elif key == "blade_symphony":
		_score(c,q,minf(w,1320.),scale_k,tier,rear)

static func _light(c:Node2D,p:Vector2,size:float,turn:float,a:float,cold:bool) -> void:
	if a < .005 or size < 1.: return
	c.draw_set_transform(p,turn)
	c.draw_texture_rect_region(GLINT,Rect2(-size*.5,-size*.5,size,size),MOON if cold else SUN,Color(1.,1.,1.,a))
	c.draw_set_transform(Vector2.ZERO)

# Tint the two bevels and move a hot band from bolster to tip as it rolls.
# One strip for the entire dagger, including the wrapped hilt and pommel.
static func _knife(c:Node2D,p:Vector2,angle:float,length_px:float,roll:float,flash:float,fade:float,cold:bool) -> void:
	if fade < .008: return
	var page := clampi(roundi(7.+6.8*roll),0,14)
	var tile := Vector2(float(page%4)*256.,floorf(page*.25)*640.)
	var vv := PackedVector2Array()
	var cc := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var dir := Vector2.from_angle(angle)
	var side := Vector2(-dir.y,dir.x)
	var warm := OPAL if cold else AMBER
	var edge := Color("a5acfb") if cold else Color("f69ead")
	var glint_u := .58-.53*flash
	for row in 11:
		var y := float(row)*.1
		var flare := maxf(0.,1.-absf(y-glint_u)*7.2)
		var center := p+dir*((.5-y)*length_px)
		for column in 3:
			var x := float(column-1)
			vv.append(center+side*(length_px*.2*x))
			uv.append((tile+Vector2(128.+x*127.,1.+638.*y))/STEEL.get_size())
			var metal := edge.lerp(warm,clampf(.53+.48*x*roll,0.,1.)).lerp(Color.WHITE,.48)
			if y > .6: metal = Color.WHITE.lerp(warm,.18)
			cc.append(Color(metal*(1.+.19*flare),fade))
			if row < 10 and column < 2:
				var k := row*3+column
				ix.append_array(PackedInt32Array([k,k+1,k+3,k+1,k+4,k+3]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),ix,vv,cc,uv,PackedInt32Array(),PackedFloat32Array(),STEEL.get_rid())
	var glint := sin(PI*flash)
	_light(c,p+dir*((.5-glint_u)*length_px)+side*(.028*length_px*roll),length_px*(.15+.16*glint),angle+.36,.83*fade*glint,cold)

# Tapered five-stop brush. A low-contrast ink border and a thin, off-centre
# reflective seam keep the fold visible against both dark and light rooms.
static func _silk(c:Node2D,line:PackedVector2Array,width:float,pigment:Color,tint:Color,a:float) -> void:
	if a < .004 or line.size() < 2: return
	var vv := PackedVector2Array()
	var cc := PackedColorArray()
	var ix := PackedInt32Array()
	var n := line.size()-1
	for i in range(n+1):
		var f := float(i)/n
		var axis := (line[mini(n,i+1)]-line[maxi(0,i-1)]).normalized().orthogonal()
		var edge := maxf(0.,sin(f*PI))
		var r := axis*(width*(.09+edge*.91))
		var color := pigment.lerp(tint,f)
		var k := 5*i
		vv.append_array(PackedVector2Array([line[i]-r,line[i]-r*.33,line[i]+r*.19,line[i]+r*.39,line[i]+r]))
		cc.append_array(PackedColorArray([Color(pigment,0.),Color(pigment,a*edge*.48),Color(color,a*edge*.78),Color(tint,a*edge),Color(tint,0.)]))
		if i < n:
			for j in 4:
				var h := k+j
				ix.append_array(PackedInt32Array([h,h+1,h+5,h+1,h+6,h+5]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),ix,vv,cc)

# The two blades leave the same hand, open into an inclined orbit, then
# fold into the lower foreground together. Keep the high arc east of the face.
static func _orbit(q:float,w:float,s:float,b:int,compact:bool) -> Vector2:
	var open := smoothstep(.0,.32,q)*(1.-smoothstep(.59,1.,q))
	var angle := .7+PI*b+q*TAU*.92
	var home := Vector2(236.+60.*s,-364.+116.*q)
	var radius := maxf(25.,(w-342.-252.*s)*.5)
	var x := 304.+146.*s+radius
	var sample := Vector2(x+radius*cos(angle),-397.+(140.+106.*s)*sin(angle)+105.*cos(angle))
	if compact:
		# At the front of the party, turn the orbit vertically beside the hand.
		sample = Vector2(385.+124.*cos(angle), -406.+255.*sin(angle)+76.*cos(angle))
	return home.lerp(sample,open)

static func _dance(c:Node2D,q:float,w:float,s:float,tier:int,compact:bool) -> void:
	var n := 26 if tier >= 2 else 15
	for b in 2:
		var u := clampf((q-.022-.043*b)/.902,0.,1.)
		var a := smoothstep(0.,.12,u)*(1.-smoothstep(.84,.996,u))
		if a <= .001: continue
		var trail := PackedVector2Array()
		for j in range(n+1):
			var t := lerpf(maxf(0.,u-.335),u,float(j)/n)
			trail.append(_orbit(t,w,s,b,compact))
		_silk(c,trail,71.*s,CORAL if b==0 else INK,APRICOT if b==0 else OPAL,a*.93)
		var nudge := (14.+12.*sin(PI*u))*s
		for j in range(n+1):
			var x := float(j)/n
			trail[j] += Vector2(sin(PI*x),cos(x*PI-.48))*nudge*(1. if b==0 else -1.)
		_silk(c,trail,11.*s,AMBER if b==0 else IRIS,PEARL,a*.92)
		if tier >= 2:
			for j in 6:
				var f := fposmod(j*.177-u*.67,1.)
				var drift := Vector2.from_angle(5.6*j+3.2*u)*(1.-f)*72.*s
				_light(c,_orbit(maxf(.001,u-f*.37),w,s,b,compact)+drift,s*(22.+32.*f),u+j*.53,a*.86*sin(PI*f),b==1)
	for b in 2:
		var u := clampf((q-.022-.043*b)/.902,0.,1.)
		var a := smoothstep(0.,.12,u)*(1.-smoothstep(.84,.996,u))
		if a <= .001: continue
		var phase := .7+PI*b+u*TAU*.92
		var tip := phase+PI*.5+.44*sin(PI*2.*u)+smoothstep(.72,.98,u)*.91
		var length_px := (314.+70.*sin(phase))*s*(.62+.38*a)
		_knife(c,_orbit(u,w,s,b,compact),tip,length_px,sin(phase*1.9),fposmod(2.1*u+.32*b,1.),a,b==1)

# A moving treble line splits at the far bow; the reply travels back
# over and under it. Without a reliable recipient, dissolve in open air.
static func _bar(x:float,w:float,s:float,q:float,b:int,rear:float) -> Vector2:
	# The played card sits in front of the leading player. Send one phrase
	# above the space between seats and let the reply drop to the caster.
	# Layout is a visual bound, not evidence of any teammate receiving a card.
	if rear > 0.:
		var crest := Vector2(12.,-1160.)
		if b == 0:
			return Vector2(316.,-415.).bezier_interpolate(Vector2(581.,-644.),Vector2(344.,-1154.),crest,x)
		if b == 1:
			var span := clampf(rear*.78,310.,845.)
			return crest.bezier_interpolate(Vector2(-220.,-1170.),Vector2(-span,-1174.),Vector2(-span,-881.),x)
		return crest.bezier_interpolate(Vector2(275.,-1046.),Vector2(465.,-752.),Vector2(355.,-274.),x)
	var l := 252.+70.*s
	var right := w-152.*s
	var peak := Vector2(right,-235.)
	var start := Vector2(l,-434.)
	if b == 0:
		return start.lerp(peak,x)+Vector2(0.,s*sin(PI*x)*(-114.*sin(TAU*x+q*.9)-60.))
	var high := b==1
	var end := Vector2(l+58.*s,-644. if high else -240.)
	var v := -1. if high else 1.
	return peak.lerp(end,x)+Vector2(0.,s*sin(PI*x)*(v*148.+61.*sin(TAU*x+q*1.8)))

static func _note(c:Node2D,p:Vector2,size:float,r:float,a:float,cold:bool) -> void:
	if a < .01:return
	var tint := OPAL if cold else APRICOT
	c.draw_set_transform(p,-.38+r,Vector2(size,size*.64))
	c.draw_circle(Vector2.ZERO,1.26,Color(INK,a*.62))
	c.draw_circle(Vector2.ZERO,.97,Color(tint,a*.96))
	c.draw_circle(Vector2(-.17,-.04),.45,Color(INK,.51*a))
	c.draw_set_transform(Vector2.ZERO)
	var stem := Vector2.from_angle(-PI*.5+r)*size
	var heel := p+Vector2(-stem.y,stem.x)*.78
	_silk(c,PackedVector2Array([heel-stem*.5,heel+stem,heel+stem*3.,heel+stem*4.]),size*.23,IRIS,tint,a)
	_silk(c,PackedVector2Array([heel+stem*4.1,heel+stem*3.3+Vector2(size*.78,0.),heel+stem*2.75+Vector2(size*1.43,0.),heel+stem*1.4+Vector2(size*1.21,0.)]),size*.56,INK,tint,a)

static func _score(c:Node2D,q:float,w:float,s:float,tier:int,rear:float) -> void:
	var n := 22 if tier >= 2 else 14
	for b in 3:
		var start := [0.015,.317,.385][b] as float
		var u := clampf((q-start)/(.40 if b==0 else .54),0.,1.)
		var a := smoothstep(start,start+.092,q)*(1.-smoothstep(.43 if b==0 else .74,.71 if b==0 else .985,q))
		if a < .004:continue
		var extent := smoothstep(0.,1.,u)
		var cold := b==2
		var tint := OPAL if cold else APRICOT
		var line := PackedVector2Array()
		var begin := extent*smoothstep(.43 if b==0 else .73,.74 if b==0 else 1.,q)
		for j in range(n+1):
			line.append(_bar(lerpf(begin,extent,float(j)/n),w,s,q,b,rear))
		_silk(c,line,48.*s,INK,IRIS if cold else CORAL,a*.62)
		for k in 5:
			var staff := PackedVector2Array()
			for j in range(n+1):
				staff.append(line[j]+Vector2(0.,s*(k-2)*(15.+7.5*sin(PI*float(j)/n))))
			_silk(c,staff,(10. if k==2 else 7.)*s,IRIS if cold else CORAL,tint,a*.94)
		var voices := 4 if tier >= 2 else 2
		for j in voices:
			var x := fposmod(.08+j*.237+q*.72+.09*b,1.)
			var visible := smoothstep(begin,begin+.1,x)*(1.-smoothstep(extent-.14,extent,x))
			if visible < .015:continue
			var at := _bar(x,w,s,q,b,rear)+Vector2(0.,s*(j%3-1)*14.)
			_note(c,at,s*(21.+8.*sin(x*PI)),.15*sin(TAU*x),visible*a,cold)
			_light(c,at+Vector2(-18.,12.)*s,s*38.,x,visible*a*.67,cold)
		var p := line[-1]
		var life := a*(1.-smoothstep(.79,1.,u))
		if b == 0:
			_light(c,p,s*127.,-q*3.,a*(1.-smoothstep(.32,.52,q)),false)
		else:
			var tilt := (3.93 if b==1 else 2.52)+.32*sin(PI*u)
			if rear > 0. and line.size() > 1:
				tilt = (p-line[-2]).angle()
			_knife(c,p,tilt,302.*s,sin(TAU*u),u,life,cold)

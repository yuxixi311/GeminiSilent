extends RefCounted
## Two-layer canvas decoration. The paired blades are motifs, never a count
## of created cards. No play state, timers, enemy contacts or scene-tree changes.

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

# Shared read-only topology, independent of actor, quality and play time.
# The biggest stave has 24 spans. Only vertex colours and positions change.
static var _knife_grid := _grid(10,3)
static var _ribbon_grids := _make_grids()

static func _grid(rows:int,cols:int) -> PackedInt32Array:
	var indices := PackedInt32Array()
	indices.resize(6*rows*(cols-1))
	var i := 0
	for row in rows:
		for col in range(cols-1):
			var h := row*cols+col
			indices[i] = h
			indices[i+1] = h+1
			indices[i+2] = h+cols
			indices[i+3] = h+1
			indices[i+4] = h+cols+1
			indices[i+5] = h+cols
			i += 6
	return indices

static func _make_grids() -> Array[PackedInt32Array]:
	var grids:Array[PackedInt32Array] = []
	var full := _grid(24,5)
	for n in 25:
		grids.append(full.slice(0,n*24))
	return grids

static func paint(c:Node2D,key:String,t:float,dur:float,tier:int,reach:float,rear:float=0.,back:bool=false) -> void:
	if tier <= 0 or t <= 0.0 or dur <= 0.0 or t >= dur or reach < 500.0:
		return
	var q := t / dur
	# Reach the readable turn before a fast queue replaces this play.
	q += .88*q*(1.-q)*(1.-q)
	var w := minf(1940.,reach)
	var scale_k := lerpf(.64,1.,smoothstep(560.,1390.,w))
	if key == "blade_dance":
		_dance(c,q,minf(w,1180.),scale_k,tier,rear > 0.,back)
	elif not back and key == "blade_symphony":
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
	vv.resize(33)
	cc.resize(33)
	uv.resize(33)
	var sheet := STEEL.get_size()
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
			var k := row*3+column
			vv[k] = center+side*(length_px*.2*x)
			uv[k] = (tile+Vector2(128.+x*127.,1.+638.*y))/sheet
			var metal := edge.lerp(warm,clampf(.53+.48*x*roll,0.,1.)).lerp(Color.WHITE,.48)
			if y > .6: metal = Color.WHITE.lerp(warm,.18)
			cc[k] = Color(metal*(1.+.19*flare),fade)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_knife_grid,vv,cc,uv,PackedInt32Array(),PackedFloat32Array(),STEEL.get_rid())
	var glint := sin(PI*flash)
	_light(c,p+dir*((.5-glint_u)*length_px)+side*(.028*length_px*roll),length_px*(.15+.16*glint),angle+.36,.83*fade*glint,cold)

# Tapered five-stop brush. A low-contrast ink border and a thin, off-centre
# reflective seam keep the fold visible against both dark and light rooms.
static func _silk(c:Node2D,line:PackedVector2Array,width:float,pigment:Color,tint:Color,a:float) -> void:
	if a < .004 or line.size() < 2: return
	var vv := PackedVector2Array()
	var cc := PackedColorArray()
	var n := line.size()-1
	var ix := _ribbon_grids[n] if n < _ribbon_grids.size() else _grid(n,5)
	vv.resize((n+1)*5)
	cc.resize((n+1)*5)
	for i in range(n+1):
		var f := float(i)/n
		var axis := (line[mini(n,i+1)]-line[maxi(0,i-1)]).normalized().orthogonal()
		var edge := maxf(0.,sin(f*PI))
		var r := axis*(width*(.09+edge*.91))
		var color := pigment.lerp(tint,f)
		var k := 5*i
		var pos := line[i]
		vv[k] = pos-r
		vv[k+1] = pos-r*.33
		vv[k+2] = pos+r*.19
		vv[k+3] = pos+r*.39
		vv[k+4] = pos+r
		cc[k] = Color(pigment,0.)
		cc[k+1] = Color(pigment,a*edge*.48)
		cc[k+2] = Color(color,a*edge*.78)
		cc[k+3] = Color(tint,a*edge)
		cc[k+4] = Color(tint,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),ix,vv,cc)

# Two complementary throws. Each changing plane lies outside the torso.
# Sample the actual rig only in the part of the pass that needs a hand.
static func _hilt_in_hand(c: Node2D) -> bool:
	var host: Object = c.get("owner_vfx")
	if not is_instance_valid(host):
		return false
	var sprite: Object = host.get("_spine_sprite")
	if not is_instance_valid(sprite) or not sprite.has_method("get_skeleton"):
		return false
	var rig: Object = sprite.call("get_skeleton")
	if not is_instance_valid(rig):
		return false
	var slot: Object = rig.call("find_slot", "dagger_l")
	return is_instance_valid(slot) and is_instance_valid(slot.call("get_attachment"))


static func _dance_pin(sk:Object,key:String,offset:Vector2,fallback:Vector2) -> Vector2:
	if is_instance_valid(sk):
		var bone:Object = sk.call("find_bone",key)
		if is_instance_valid(bone) and bone.has_method("local_to_world"):
			var p:Vector2 = bone.call("local_to_world",offset)
			if p.is_finite() and p.length_squared()>1.:return p
	return fallback


static func _dance(c:Node2D,q:float,w:float,s:float,tier:int,compact:bool,back:bool=false) -> void:
	if tier<1 or q<.19 or q>.971:return
	var host:Object = c.get("owner_vfx")
	var sk:Object = null
	if is_instance_valid(host):
		var sprite:Object = host.get("_spine_sprite")
		if is_instance_valid(sprite) and sprite.has_method("get_skeleton"):
			sk = sprite.call("get_skeleton")
	var pinch := s*(.83 if compact else 1.)
	var west := Vector2(-291. if compact else -463.,-309.)
	var east := Vector2(minf(w-136.*pinch,626. if compact else 893.),-419.)
	for b in 2:
		var cool := b==1
		var u := (q-(.197 if cool else .254))/(.608 if cool else .687)
		if u<=0. or u>1.026:continue
		var far_side := u>=.51 if cool else u<.362
		if far_side!=back:continue
		var alpha := smoothstep(.0,.099,u)*(1.-smoothstep(.923 if cool else .976,1.026,u))
		var h := Vector2.ZERO
		var turn := 0.
		var flight := sin(PI*clampf(u,.0,1.))
		var extent := (232.+189.*flight)*pinch
		if cool:
			# Draw at the sash, pass low across the knees, lift behind the cape.
			if u<.51:
				var belt := _dance_pin(sk,"hip",Vector2(-34.,12.),Vector2(-62.,-408.))
				var draw := smoothstep(0.,.51,u)
				h = belt.bezier_interpolate(belt+Vector2(430.,79.)*pinch,west+Vector2(103.,286.),west,draw)
			else:
				var off := _dance_pin(sk,"hand_r",Vector2(-6.,0.),Vector2(-126.,-475.))
				h = west.bezier_interpolate(west-Vector2(83.,351.)*pinch,off+Vector2(-194.,-155.),off,smoothstep(.51,.995,u))
			turn = .23+4.97*smoothstep(.0,.91,u)
		else:
			# A high throw comes from behind the waist. The handle leads
			# on the inward arc and seats in the keyed near hand.
			if u<.362:
				var hip := _dance_pin(sk,"hip",Vector2(-49.,8.),Vector2(-54.,-404.))
				h = hip.bezier_interpolate(hip+Vector2(-442.,-203.)*pinch,east+Vector2(-81.,-629.)*pinch,east,smoothstep(.0,.362,u))
			else:
				var wrist := _dance_pin(sk,"hand_l",Vector2(16.,0.),Vector2(202.,-474.))
				var catch_up := smoothstep(.362,.906,u)
				h = east.bezier_interpolate(east+Vector2(38.,302.)*pinch,wrist+Vector2(9.,342.)*pinch,wrist,catch_up)
				if u>.84:
					var settle := smoothstep(.84,.958,u)
					var handle := _dance_pin(sk,"dagger_l",Vector2(27.,20.),wrist)
					var tip := _dance_pin(sk,"dagger_l",Vector2(146.,110.),handle+Vector2(130.,-89.))
					h = h.lerp(handle,settle)
					extent = lerpf(extent,clampf(tip.distance_to(handle)*1.52,149.,270.),settle)
					if u>.932 and _hilt_in_hand(c):continue
					turn = lerp_angle(5.92,(tip-handle).angle(),settle)
			if u<=.84:turn = -.78+6.70*smoothstep(.035,.84,u)
		var axis := Vector2.from_angle(turn)
		var span := extent*(.47+.53*smoothstep(0.,.15,u))
		var center := h+axis*span*.197
		var flash := smoothstep(.64,.993,u) if not cool else smoothstep(.04,.57,u)
		_knife(c,center,turn,span,.90*sin(turn-.64),flash,alpha*(.8 if back else 1.),cool)
		if not cool and u>.862:
			_light(c,h,(93.+81.*sin(PI*smoothstep(.862,.99,u)))*s,.35,alpha*.94,false)
		elif tier>1 and flight>.5:
			# A short dry stroke at the cutting edge leaves the hand readable.
			var flank := axis.orthogonal()
			var tip0 := h+axis*span*.63
			var arc := PackedVector2Array()
			for k in 8:
				var f := float(k)/7.
				arc.append(tip0+span*(flank*(.54*f)-axis*(.24*f*f)))
			_silk(c,arc,16.*pinch,IRIS if cool else CORAL,OPAL if cool else APRICOT,alpha*.74*flight)


static func _bar(x:float,w:float,s:float,_q:float,b:int,rear:float) -> Vector2:
	# The stave stays put. A moving note cannot be struck at a precise position.
	var hand := Vector2(315.,-437.)
	if rear > 0.:
		# Go around the right ear and over both silhouettes. No body hits.
		var crest := Vector2(303.,-1050.)
		var span := minf(910.,rear*.82)
		if b == 0:
			return hand.bezier_interpolate(Vector2(446.,-595.),Vector2(427.,-920.),crest,x)
		if b == 1:
			return crest.bezier_interpolate(Vector2(85.,-1500.),Vector2(-span*.78,-1488.),Vector2(-span,-970.),x)
		return crest.bezier_interpolate(Vector2(135.,-1138.),Vector2(-span*.48,-1050.),Vector2(-span+88.,-920.),x)
	# Keep the turn below the floating card, and the return to its left.
	var east := minf(1138.,w-145.*s) - 68.*smoothstep(800.,1140.,w)
	var left := minf(392.,east-108.)
	var fold := Vector2(east,-238.)
	if b == 0:
		return hand.bezier_interpolate(Vector2(lerpf(hand.x,east,.43),-700.),Vector2(east-214.*s,-121.),fold,x)
	if b == 1:
		return fold.bezier_interpolate(Vector2(lerpf(east,left,.36),-395.),Vector2(left+185.*s,-926.),Vector2(left,-727.),x)
	return fold.bezier_interpolate(Vector2(east-67.*s,-50.),Vector2(left+145.*s,-126.),Vector2(left,-303.),x)

static func _note(c:Node2D,p:Vector2,size:float,a:float,cold:bool,hit:float) -> void:
	if a < .01: return
	var hue := Color("69c7ff") if cold else AMBER
	var ink := hue.lerp(PEARL,hit)
	var sign_y := 1. if cold else -1.
	var stem := Vector2(-.18,sign_y)*size
	var heel := p+Vector2(size*.76,0.)
	var top := heel+stem*2.95
	if hit > .04:
		c.draw_circle(p,size*(1.6+hit),Color(hue,.26*hit*a))
	c.draw_line(heel,top,Color(ink,a),size*.29,true)
	_silk(c,PackedVector2Array([top,top-stem*.56+Vector2(size*.75,0.),top-stem*1.08+Vector2(size*.96,0.),top-stem*1.78+Vector2(size*.73,0.)]),size*.45,hue,ink,a)
	c.draw_set_transform(p,-.36,Vector2(size,size*.72))
	c.draw_circle(Vector2.ZERO,1.25,Color(Color("31264e"),a))
	c.draw_circle(Vector2.ZERO,1.,Color(ink,a))
	if hit < .63:
		c.draw_circle(Vector2.ZERO,.44,Color(INK,a*(.63-hit)))
	c.draw_set_transform(Vector2.ZERO)

static func _conduct(c:Node2D,sk:Object,cold:bool,q:float,start:float,s:float,level:float,accent:float) -> void:
	# Accent the actual two rig stars. Never draw two extra travelling stars.
	if not is_instance_valid(sk): return
	var bone:Object = sk.call("find_bone","star_orb_right" if cold else "star_orb_left")
	if not is_instance_valid(bone) or not bone.has_method("local_to_world"): return
	var p:Vector2 = bone.call("local_to_world",Vector2.ZERO)
	if not p.is_finite() or absf(p.x) < 173.: return
	var cue := smoothstep(start-.095,start,q)*(1.-smoothstep(start,start+.098,q))
	var beat := cue
	# The same crossing that lights a note drives a smaller answering cut.
	# No second clock: speed changes, interruption and the simplified score agree.
	beat = maxf(beat,.68*accent)
	var hue := Color("67caff") if cold else Color("ffbc54")
	var side := 1. if p.x > 0. else -1.
	var width := (154.+83.*beat+30.*cue)*s
	var ink := level*(.68+.32*beat)
	c.draw_circle(p,width*.31,Color(hue,.19*ink))
	_light(c,p,width,side*(.31-.57*beat),ink,cold)
	# A short baton dips on the downbeat, then lifts. Keep it outside the face.
	var arm := PackedVector2Array()
	arm.resize(9)
	for j in 9:
		var u := j*.125
		arm[j] = p+Vector2(side*(39.+111.*u),-41.-90.*u+beat*167.*u*u)*s
	_silk(c,arm,18.*s,hue,PEARL,ink)
	var spark := maxf(accent,cue)
	if spark > .06:
		_light(c,arm[-1],s*(39.+41.*spark),side*.41,ink*spark,cold)
	c.draw_circle(arm[-1],s*(8.+7.*beat),Color(hue,ink))

static func _score(c:Node2D,q:float,w:float,s:float,tier:int,rear:float) -> void:
	if tier <= 0 or q <= 0. or q >= 1.: return
	var n := 24 if tier >= 2 else 14
	var level := smoothstep(.008,.093,q)*(1.-smoothstep(.82,.996,q))
	var host:Object = c.get("owner_vfx")
	var sk:Object = null
	if is_instance_valid(host):
		var sprite:Object = host.get("_spine_sprite")
		if is_instance_valid(sprite) and sprite.has_method("get_skeleton"):
			sk = sprite.call("get_skeleton")
	# One warped clock for both downbeats and both blade responses.
	var gold_cue := .126
	var blue_cue := .247
	var beats := Vector2.ZERO
	var path := PackedVector2Array()
	var offsets := PackedVector2Array()
	var stave := PackedVector2Array()
	path.resize(n+1)
	offsets.resize(n+1)
	stave.resize(n+1)
	for b in 3:
		var intro := b == 0
		var cold := b == 2
		var start := .012 if intro else (blue_cue if cold else gold_cue)
		var span := .122 if intro else (.649 if cold else .681)
		var u := clampf((q-start)/span,0.,1.)
		# Slight ease at the bow, a crisp attack through the middle notes.
		var tip := lerpf(u,smoothstep(0.,1.,u),.44)
		var last := start+span
		var fade := 1.-smoothstep(.245 if intro else last-.025,.475 if intro else last+.108,q)
		var a := level*fade*smoothstep(start-.09,start+.023,q)
		if a < .005: continue
		var tint := Color("a2eaff") if cold else APRICOT
		var dye := Color("658aff") if cold else CORAL
		var head := minf(1.,tip+.20)
		var tail := maxf(0.,tip-(.83 if intro else .71))
		for k in range(n+1):
			var x := lerpf(tail,head,float(k)/n)
			path[k] = _bar(x,w,s,q,b,rear)
		for k in range(n+1):
			var axis := path[mini(n,k+1)]-path[maxi(0,k-1)]
			offsets[k] = axis.normalized().orthogonal()*16.*s
		_silk(c,path,56.*s,INK,dye,a*.68)
		for k in range(-2,3):
			if tier == 1 and abs(k)==2: continue
			for j in range(n+1):
				stave[j] = path[j]+offsets[j]*k
			_silk(c,stave,(9. if k==0 else 6.5)*s,dye,tint,a*.88)
		if intro: continue
		var count := 4 if tier >= 2 else 3
		var blade := _bar(tip,w,s,q,b,rear)
		var tangent := (_bar(minf(1.,tip+.012),w,s,q,b,rear)-_bar(maxf(0.,tip-.012),w,s,q,b,rear)).normalized()
		var length_px := s*(269. if rear > 0. else 260.)*smoothstep(.0,.14,u)
		var life := a*smoothstep(.0,.09,u)*(1.-smoothstep(.81,1.,u))
		# Bind the bright blade tip, not the grip, to the musical clock.
		if length_px > 1. and life > .01:
			_knife(c,blade-tangent*length_px*.39,tangent.angle(),length_px,sin(TAU*u),u,life,cold)
		for j in count:
			# Offset the two grids so the note heads light on alternating beats.
			var f := float(j)/(count-1)
			var at := lerpf(.100,.805,f) if cold else lerpf(.112,.876,f)
			var d := tip-at
			var visible := smoothstep(-.19,-.07,d)*(1.-smoothstep(.37,.69,d))
			if visible <= .004: continue
			var hit := smoothstep(-.019,.017,d)*(1.-smoothstep(.029,.132,d))
			# Pick up just before contact and return over the next half-beat.
			var tap := smoothstep(-.094,.0,d)*(1.-smoothstep(.0,.121,d))
			beats[b-1] = maxf(beats[b-1],tap)
			var note := _bar(at,w,s,q,b,rear)
			var size := s*(23.+10.*hit)
			# A short glint travels on the tip as it answers the first note.
			if j == 0 and hit > .04:
				_light(c,blade,s*(68.+74.*hit),tangent.angle(),life*hit,cold)
			_note(c,note,size,a*visible*(.43+.57*smoothstep(-.017,.01,d)),cold,hit)
		# A soft last chord in the air, never a strike on the recipient.
		var end := _bar(1.,w,s,q,b,rear)
		var chord := smoothstep(.81,.99,u)*a
		if chord > .01:
			_note(c,end,31.*s,chord,cold,.8)
	_conduct(c,sk,false,q,gold_cue,s,level,beats.x)
	_conduct(c,sk,true,q,blue_cue,s,level,beats.y)

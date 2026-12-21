@static_unload
extends RefCounted
## All geometry is local to the stage. An emitted cue is never a combat event.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const B := preload("res://gemini_silent/scripts/hakimi_step_scenes.gd")
const MOON := preload("res://gemini_silent/vfx_hd/hakimi_moonlit_atlas.png")
const KEEL := preload("res://gemini_silent/vfx_hd/hakimi_keel_atlas.png")
const FOLIO := preload("res://gemini_silent/vfx_hd/hakimi_star_folio.png")
const VIAL := Rect2(869,38,362,356)
const BUBBLE := Rect2(646,535,435,477)
# Full painted edge plus four transparent pixels. The looser legacy tile
# leaves the other bottle and flower cues at their original pivot.
const PEARL := Rect2(628,521,367,430)
const QUILL := Rect2(539,530,501,474)
const SILK := Rect2(517,1,528,489)
const MINT := Color("8bf8bd")
const HONEY := Color("ffcd69")
const SHINE := Color("fff8d5")
const PLUM := Color("904fbf")
const TEAL := Color("149393")
const FLAME := Color("f36c83")
const SKY := Color("68cded")

static func paint(c:Node2D,key:String,t:float,hand:Vector2,targets:Array[Vector2],drops:Array[Vector2],start:Array[float],tier:int,ally_side:float=0.) -> void:
	if tier<=0 or t<=0. or not is_finite(t):return
	var palm := hand if hand.is_finite() else Vector2(200.,-455.)
	palm = Vector2(clampf(palm.x,185.,417.),clampf(palm.y,-540.,-311.))
	match key:
		"concoct","fade":
			_send(c,palm,targets,t,key=="fade")
		"flanking":
			if not targets.is_empty(): _flank(c,targets[0],t,ally_side)
		"corrosive_wave":
			_well(c,palm,t,tier)
		"bubble_bubble":
			_foam(c,palm,t)
			# No cast target or elapsed-time fallback. Only an actual dose
			# supplies both a position and a new clock for the rising foam.
			for j in mini(drops.size(),start.size()):
				var age := t-start[j]
				if age>0. and age<.85:_cluster(c,drops[j],age,tier)
		"outbreak":
			_seed(c,palm,t)
			for j in mini(drops.size(),start.size()):
				var u := (t-start[j])/.53
				if u<=0. or u>=1.:continue
				_flower(c,drops[j],u,tier)

static func _glass(c:Node2D,p:Vector2,d:float,a:float,angle:float) -> void:
	Art.image(c,MOON,BUBBLE,p,Vector2(d,d*1.07),angle,a,Vector2(.5,.5),MINT)
	B._star(c,p+Vector2(-.21,-.23)*d,.37*d,angle,a,true)

# Travel low across the party. Keep the bottle beside the recipient's
# gauntlet and unfurl the veil by their feet, below faces and card previews.
static func _send(c:Node2D,p:Vector2,targets:Array[Vector2],t:float,veil:bool) -> void:
	var a := B._gate(t,.015,.085,.67,.91)
	if a<.01 or targets.is_empty():return
	var target := targets[0]
	if not target.is_finite() or absf(target.x)<=165.:return
	var side := signf(target.x)
	var gap := absf(target.x)
	var point := Vector2(-135.,-315.) if side<0. else Vector2(minf(p.x,.29*gap),maxf(p.y+42.,-390.))
	var reach := minf(285.,gap*.32)
	var dest := Vector2(target.x-side*reach,clampf(target.y-12.,-485.,-358.))
	if veil:dest = Vector2(target.x-side*minf(98.,.14*gap),clampf(target.y+244.,-222.,-180.))
	var dist := dest.x-point.x
	var u := smoothstep(.026,.36,t)
	var bloom := smoothstep(.212,.465,t)
	var lift := smoothstep(.43,.83,t)
	var front := Vector2(point.x+.27*dist,-165.)
	var back := Vector2(point.x+.74*dist,-204.)
	var where := B._bead(point,front,back,dest,u)
	var trail := a*(1.-smoothstep(.33,.60,t))
	if trail>.01:
		B._silk(c,point,front,back,dest,35.,trail*.79,PLUM if veil else TEAL,SKY if veil else MINT,u,16)
	if veil:
		var hem := where+Vector2(-side*42.*lift,-46.*lift)
		var spread := .37+.72*bloom
		var wrap := sin(PI*smoothstep(.26,.84,t))
		if wrap>.02:
			Art.streak(c,hem+Vector2(0.,63.),(286.+244.*lift)*wrap,64.,.13*side,a*wrap*.86,1)
		Art.image(c,Art.VIOLET,SILK,hem,Vector2(482.,339.)*spread,side*(.35-.49*u),.89*a)
		for i in 2:
			var k := float(i)
			var offset := Vector2(-side*(94.-172.*k),-66.+51.*k-58.*lift)*bloom
			Art.image(c,KEEL,QUILL,hem+offset,Vector2(188.,183.)*spread,side*(.77-k*1.24)*bloom,a*.91)
	else:
		# The vial stays upright in transit. Tilt only at the recipient,
		# let the three droplets separate and then cork it again.
		var tip := smoothstep(.328,.523,t)
		var right := smoothstep(.591,.849,t)
		var tilt := side*(.12+.16*sin(PI*u)+1.79*(tip-right))
		var bottle := where+Vector2(side*63.*lift,-65.*sin(PI*lift))
		Art.image(c,FOLIO,VIAL,bottle,Vector2(430.,423.)*(.56+.44*bloom),tilt,a,Vector2(.5,.5),Color("dbffea"))
		for i in 3:
			var k := float(i)
			var drift := smoothstep(.43+.053*k,.742+.053*k,t)
			if drift<=0.:continue
			var mouth := bottle+Vector2(0.,-148.).rotated(tilt)
			var bead := mouth.lerp(dest+Vector2(side*(205.+51.*k),216.+19.*k),drift)+Vector2(side*67.,-52.)*sin(PI*drift)
			_glass(c,bead,98.-11.*k,a*.94*sin(PI*drift),side*drift)

# Mark the exposed side, keeping a broad entrance for the ally.
# No crossed blades or impact here. Only a later ally hit can close it.
static func _flank(c:Node2D,hit:Vector2,t:float,ally_side:float) -> void:
	var a := B._gate(t,.006,.114,.56,.94)
	if a<.01 or not hit.is_finite() or hit.is_zero_approx():return
	var near := -signf(hit.x)
	if absf(ally_side)>.1:near=signf(ally_side-hit.x)
	if near==0.:near=-1.
	for i:int in 2:
		var side := near if i==1 else -near
		var f := smoothstep(.06*i,.255+.105*i,t)
		var bank := hit+Vector2(side*(155.+(82. if i==1 else 29.)*f),67.+42.*(1.-f))
		var end := bank+Vector2(-side*(63.+39.*f),-116.*f)
		var foot := bank+Vector2(-side*(113.+75.*f),51.)
		var bend := bank+Vector2(side*31.,-7.)
		var light := a*f
		var ink := Color("7ab7d1") if i==1 else Color("ca7856")
		var rim := Color("c7f3ff") if i==1 else Color("ffd29a")
		B._silk(c,foot,foot+Vector2(side*109.,4.),bend,bank,21.,light,ink,rim,1.,11)
		B._silk(c,bank,bend,bank.lerp(end,.54),end,33.,light,ink,rim,1.,11)
		Art.image(c,KEEL,QUILL,end,Vector2(side*123.,161.)*(.54+.46*f),side*(.64-.37*f),light,Vector2(.5,.52),rim)
		if i==1:
			var reach := smoothstep(.09,.37,t)
			var source := foot+Vector2(side*(252.-182.*reach),16.)
			Art.streak(c,source,188.,38.,-.11*side,light*(1.-smoothstep(.39,.64,t)))

const WAKE := preload("res://gemini_silent/vfx_hd/hakimi_dreamwake_atlas.png")
const CURL := Rect2(3,146,638,375)

# Dry cast. The first ripple comes from the draw pile side and gathers
# beneath the feet. TideImpact owns all later contacts with enemies.
static func _well(c:Node2D,hand:Vector2,t:float,tier:int) -> void:
	var a := B._gate(t,.008,.118,.59,.975)
	if a<.01:return
	var pour := smoothstep(.026,.26,t)
	var swell := smoothstep(.18,.496,t)
	var tuck := smoothstep(.48,.92,t)
	var heel := Vector2(-117.,-45.)
	var toe := Vector2(186.,-63.)
	var lead := Vector2(-531.,-29.).lerp(heel,pour)
	var end := heel.lerp(toe,swell)
	var width := 491.+365.*swell-208.*tuck
	Art.image(c,Art.BRUSH,Art.SILVER,lead.lerp(end,.5),Vector2(width,79.+64.*swell),-.031,a*.83,Vector2(.5,.5),Color("91d2ce"))
	var lip := end+Vector2(36.-133.*tuck,-92.*swell*(1.-tuck))
	Art.image(c,WAKE,CURL,lip,Vector2(387.+289.*swell,91.+261.*swell*(1.-tuck)),.08-.22*swell,.91*a,Vector2(.67,.58),Color("95dfd6"))
	if tier>1:
		var wrist := hand+Vector2(26.,25.)
		var p := wrist.bezier_interpolate(wrist+Vector2(81.,56.),toe+Vector2(91.,-126.),toe,pour)
		Art.image(c,Art.ALCHEMY,Art.VENOM,p,Vector2(103.,151.),-.13,a*(1.-smoothstep(.18,.28,t)),Vector2(.5,.5),Color("abd3ee"))

# The neutral film rises at the fingers and folds back into two silver
# wisps. It never travels towards an enemy, even on an unsuccessful cast.
static func _foam(c:Node2D,p:Vector2,t:float) -> void:
	if t>=.53:return
	var swell := smoothstep(.014,.166,t)
	var snap := smoothstep(.169,.287,t)
	var at := p+Vector2(51.+31.*swell,-11.-48.*swell)
	var d := 54.+61.*swell
	var span := Vector2(d*(1.+.17*snap),d*(.62+.45*swell-.86*snap))
	Art.image(c,MOON,PEARL,at,span,-.18+.25*swell,swell*(1.-snap),Vector2(.5,.5),Color("dfdafa"))
	if snap<=0.:return
	for i in 2:
		var side := -1. if i==0 else 1.
		var v := clampf((t-.176-.039*i)/.315,0.,1.)
		var pos := at+Vector2(side*(33.+36.*sin(PI*v)),-39.*sin(PI*v)+68.*v*v)
		Art.streak(c,pos,92.-68.*v,16.-9.*v,side*(.43+1.42*v),snap*(1.-smoothstep(.31,1.,v)))

# The native poison skull occupies the centre and the intent is above it.
# Bound the entire pair to one narrow target lane even on a zoomed camera.
static func _cluster(c:Node2D,hit:Vector2,age:float,tier:int) -> void:
	if not hit.is_finite() or hit.is_zero_approx():return
	var zoom := c.get_global_transform_with_canvas().x.length()
	var view := c.get_viewport_rect().size
	if not is_finite(zoom) or zoom<.001 or not view.is_finite():return
	var room := minf(397.,minf(view.x*.052,view.y*.093)/zoom)
	if room<1.:return
	for i in 2:
		var side := -1. if i==0 else 1.
		var t := age-.109*i
		if t<=0.:continue
		# Open from the soles before the film lifts off. No full ring.
		var foot := hit+Vector2(side*.28,.215)*room
		var wake := B._gate(t,.0,.046,.14,.298)
		if wake>.005:
			var rim := hit+Vector2(side*.836,.054)*room
			B._silk(c,foot,foot+Vector2(side*.31,.08)*room,rim+Vector2(-side*.06,.184)*room,rim,.068*room,wake,TEAL,MINT,smoothstep(.0,.13,t),10)
		_pearl(c,hit,side,room,t/(.608-.029*i),false)
		if tier>1:_pearl(c,hit,side,room,(t-.206-.019*i)/.51,true)

# A low blister bulges into a round bubble, peels off the footprint,
# then breaks into a falling drop. Smaller followers crest independently.
static func _pearl(c:Node2D,hit:Vector2,side:float,room:float,v:float,small:bool) -> void:
	if v<=0. or v>=1.:return
	var lift := minf(v,.766)
	var rise := .31*lift+.69*smoothstep(.065,.91,lift)
	var swell := smoothstep(.0,.226,v)
	var split := smoothstep(.68,.81,v)
	var release := smoothstep(.694,1.,v)
	var radius := (.121 if small else .211)*swell
	var drift := smoothstep(.0,.188,v)
	var reach := lerpf(.48,.848 if small else .754,drift)
	var x := reach-(.033 if small else .101)*smoothstep(.51,.87,v)
	var height := (.96 if small else (1.52 if side<0. else 1.37))
	var y := .23-height*rise-radius*(.61+.35*swell)
	var at := hit+Vector2(side*x,y)*room
	var film := Vector2(side*(1.+.076*split),.43+.64*swell-.86*split)
	var tilt := side*(.115-.186*rise)
	var tint := Color(.91,1.37,1.26) if small else Color(.98,1.51,1.16)
	Art.image(c,MOON,PEARL,at,film*(2.*radius*room),tilt,swell*(1.-split),Vector2(.5,.5),tint)
	if split<=0.:return
	var r := radius*room
	var crest := at+Vector2(side*.18,-.58-.54*split)*r
	Art.streak(c,crest,r*(2.-split),.32*r,side*.28,4.*split*(1.-split))
	var fall := at+Vector2(-side*.51*release,-.41*split+2.26*release*release)*r
	Art.image(c,Art.ALCHEMY,Art.VENOM,fall,Vector2(.69,.94)*r,side*(.29-.55*release),split*(1.-smoothstep(.32,1.,release)))

static func _seed(c:Node2D,p:Vector2,t:float) -> void:
	var a := B._gate(t,.01,.084,.264,.61)
	if a<.01:return
	var bud := p+Vector2(108.,-17.)
	for j in 5:
		var th := j*TAU*.2+t*3.
		var axis := Vector2.from_angle(th)
		Art.streak(c,bud+axis*(85.-52.*smoothstep(0.,.27,t)),143.,57.,th,a,1,j%2==0)
	_glass(c,bud,132.,a,.33+t)

# A rose opens from the applied drop. This is not a poison-tick counter.
static func _flower(c:Node2D,hit:Vector2,u:float,tier:int) -> void:
	var p := hit+Vector2(0.,89.)
	var bloom := smoothstep(.22,.8,u)
	var a := B._gate(u,.0,.12,.51,.97)
	var count := 7 if tier>1 else 5
	for i in count:
		var th := TAU*i/count+.37*bloom
		var axis := Vector2(cos(th),.58*sin(th))
		var reach := 36.+129.*bloom
		var b := p+axis*reach
		var bend := axis.orthogonal()*41.
		B._silk(c,p,p+axis*.38*reach+bend,b+bend,b,29.-11.*bloom,a*bloom,PLUM,FLAME,1.,8)
		B._star(c,b,37.*(1.-u*.55),th,a*bloom)
	_glass(c,p,111.-77.*bloom,a,.54+u)

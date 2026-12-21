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
		"bubble_bubble","outbreak":
			var reaction := key=="outbreak"
			if reaction:_seed(c,palm,t)
			else:_foam(c,palm,t)
			for j in mini(drops.size(),start.size()):
				var u := (t-start[j])/.53
				if u<=0. or u>=1.:continue
				if reaction:_flower(c,drops[j],u,tier)
				else:_cluster(c,drops[j],u)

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
		var spread := .44+.56*bloom
		Art.image(c,Art.VIOLET,SILK,hem,Vector2(482.,339.)*spread,side*(.35-.49*u),.89*a)
		for i in 2:
			var k := float(i)
			var offset := Vector2(-side*(94.-172.*k),-66.+51.*k-58.*lift)*bloom
			Art.image(c,KEEL,QUILL,hem+offset,Vector2(188.,183.)*spread,side*(.77-k*1.24)*bloom,a*.91)
	else:
		var tilt := side*(.32+.89*bloom+.47*lift)-.42
		var bottle := where+Vector2(side*43.*lift,-19.*sin(PI*lift))
		Art.image(c,FOLIO,VIAL,bottle,Vector2(430.,423.)*(.56+.44*bloom),tilt,a,Vector2(.5,.5),Color("dbffea"))
		for i in 3:
			var k := float(i)
			var drift := smoothstep(.31+.054*k,.70+.054*k,t)
			if drift<=0.:continue
			var bead := bottle+Vector2(side*(130.+54.*drift-17.*k),-39.+drift*(148.+42.*k))
			_glass(c,bead,74.-13.*k,a*.94*sin(PI*drift),side*drift)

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

# A dry snap at the fingers is common to both outcomes. The enemy
# response below requires a real increase, delivered via apothecary_dose.
static func _foam(c:Node2D,p:Vector2,t:float) -> void:
	var a := B._gate(t,.006,.062,.137,.231)
	if a<.01:return
	var swell := smoothstep(.015,.136,t)
	var pop := smoothstep(.126,.218,t)
	var at := p+Vector2(49.+21.*swell,-8.-36.*swell)
	Art.image(c,MOON,BUBBLE,at,Vector2(59.+46.*swell,63.+45.*swell-76.*pop),-.22,a*(1.-pop),Vector2(.5,.5),Color("d2cde0"))
	for i:int in 3:
		var axis := Vector2.from_angle(-2.08+1.38*i)
		Art.streak(c,at+axis*(37.+57.*pop),42.-28.*pop,11.,axis.angle(),a*pop)

static func _cluster(c:Node2D,hit:Vector2,u:float) -> void:
	if not hit.is_finite():return
	var pool := hit+Vector2(0.,98.)
	var gate := B._gate(u,0.,.095,.53,.97)
	Art.image(c,Art.BRUSH,Art.SILVER,pool,Vector2(404.,89.)*(.72+.28*gate),-.07,.89*gate,Vector2(.5,.5),Color("80ce98"))
	for j:int in 3:
		var v := clampf((u-.092*j)/.79,0.,1.)
		var lift := smoothstep(.05,.96,v)
		var pop := smoothstep(.64,.95,v)
		var side := -1. if j==1 else 1.
		var d := (254.-34.*j)*smoothstep(0.,.36,v)
		var pos := pool+Vector2(side*(204.+51.*j+60.*lift),-(254.-24.*j)*lift-.31*d)
		Art.image(c,MOON,BUBBLE,pos,Vector2(d,d*(.40+.73*lift))*(1.-.44*pop),side*.18,gate*(1.-pop),Vector2(.5,.5),MINT)
		if pop>.001:
			var spray := pos+Vector2(59.*side,-74.)*pop
			Art.image(c,Art.ALCHEMY,Art.VENOM,spray,Vector2(48.,66.),.48*side,gate*sin(PI*pop))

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

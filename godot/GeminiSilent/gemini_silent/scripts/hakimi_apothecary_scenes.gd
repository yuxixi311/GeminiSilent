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

static func paint(c:Node2D,key:String,t:float,hand:Vector2,targets:Array[Vector2],drops:Array[Vector2],start:Array[float],tier:int) -> void:
	if tier<=0 or t<=0. or not is_finite(t):return
	var palm := hand if hand.is_finite() else Vector2(200.,-455.)
	palm = Vector2(clampf(palm.x,185.,417.),clampf(palm.y,-540.,-311.))
	match key:
		"concoct","fade":
			_send(c,palm,targets,t,key=="fade")
		"flanking":
			if not targets.is_empty(): _flank(c,targets[0],t)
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

# A broken golden circlet opens at the flanks. Never draw a damage event.
static func _flank(c:Node2D,hit:Vector2,t:float) -> void:
	var a := B._gate(t,.054,.19,.55,.96)
	if a<.01:return
	var pinch := smoothstep(.056,.295,t)
	var place := hit+Vector2(0.,127.)
	var radius := 384.-142.*pinch+21.*sin(8.*t)
	for k in [-1.,1.]:
		var side := float(k)
		var p := place+Vector2(side*radius,0.)
		var bend := Vector2(side*57.,0.)
		var height := Vector2(0.,93.)
		B._silk(c,p-height,p-height*.67+bend,p+height*.67+bend,p+height,23.,a,Color("bd6339"),HONEY,1.,12)
		for j in 2:
			var dy := -1.+2.*j
			var tip := p+Vector2(-side*31.,0.)
			var tail := p+Vector2(side*73.,dy*56.)
			Art.streak(c,(tip+tail)*.5,139.,35.,(tip-tail).angle(),a*.96,0,j==1)
		B._star(c,p+Vector2(side*42.,0.),72.,side*.32,a)
		Art.image(c,KEEL,QUILL,p+Vector2(side*83.,-35.),Vector2(65.,95.),side*1.24-.78,a*.86,Vector2(.5,.5),HONEY)

# Store a suspended tide at the caster. Its real draw-triggered wave is separate.
static func _well(c:Node2D,hand:Vector2,t:float,tier:int) -> void:
	var a := B._gate(t,.016,.11,.56,.94)
	if a<.01:return
	var wind := smoothstep(.04,.48,t)
	var p := hand+Vector2(130.,19.-36.*wind)
	var r := 196.-86.*wind
	for j in 3:
		var k := 1.-2.*float(j%2)
		var h := Vector2(0.,(j-1.)*46.)
		var span := Vector2(r*k,15.*sin(t*7.+float(j)))
		var swell := Vector2(0.,106.*k-33.*wind)
		B._silk(c,p-span+h,p-span*.8+swell+h,p+span*.8+swell+h,p+span+h,32.-j*5.,a,TEAL,MINT,1.,12)
	Art.image(c,FOLIO,Rect2(8,24,411,380),p,Vector2(191.,169.),-.29+.22*wind,a,Vector2(.5,.5),Color("9dfbe0"))
	for i in (6 if tier>1 else 3):
		var th:=9.*t+2.4*i
		_glass(c,p+Vector2(cos(th)*r,sin(th)*73.),29.+i*4.,a*.85,th)

# Cast-only froth also plays on an unpoisoned target. The answering
# bubbles below require a committed increase from this exact card type.
static func _foam(c:Node2D,p:Vector2,t:float) -> void:
	for i in 5:
		var u:=(t-.039*i)/.53
		if u<=0. or u>=1.:continue
		var pos := p+Vector2(49.+139.*u+48.*sin(i*2.6+u*4.),56.-160.*u+23.*sin(i*1.93))
		if pos.y< -558.:pos.x=maxf(314.,pos.x)
		_glass(c,pos,54.+i*13.,B._gate(u,0.,.25,.62,.97),u*2.+i)

static func _cluster(c:Node2D,hit:Vector2,u:float) -> void:
	for j in 5:
		var phase := PI*j*.79+.64*u
		var pos := hit+Vector2(cos(phase)*(86.+59.*u),94.-115.*u+46.*sin(phase))
		_glass(c,pos,(46.+j*12.)*(.5+.57*sin(u*PI)),B._gate(u,.0,.16,.57,.99),phase)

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

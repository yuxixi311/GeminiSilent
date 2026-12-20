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

# The potion and the silk can only travel to an explicit cardPlay.Target.
# Stay below intervening faces and dissolve on the near side of the recipient.
static func _send(c:Node2D,p:Vector2,targets:Array[Vector2],t:float,veil:bool) -> void:
	var a := B._gate(t,.018,.108,.60,.86)
	if a<.01:return
	var point := p+Vector2(68.,38.)
	var dest := point
	var directed := not targets.is_empty() and absf(targets[0].x)>165.
	if directed:
		var target := targets[0]
		var side := signf(target.x)
		dest = Vector2(target.x-63.*side,clampf(target.y+198.,-275.,-140.))
		if side<0.:point = Vector2(-124.,-312.)
	else:
		dest += Vector2(71.,-46.)
	var dist := dest.x-point.x
	var u := smoothstep(.045,.405,t)
	var front := Vector2(point.x+.29*dist,-172.)
	var back := Vector2(point.x+.76*dist,-214.)
	var where := B._bead(point,front,back,dest,u)
	var pigment := PLUM if veil else TEAL
	var rim := SKY if veil else MINT
	if directed:
		for i in 2:
			var twist := Vector2(0.,(1.-2.*i)*48.*cos(7.*t))
			B._silk(c,point,front+twist,back-twist,dest,27.-12.*i,a*(.82-.17*i),pigment,rim,u,14)
	if veil:
		var fan := smoothstep(.25,.52,t)
		Art.image(c,Art.VIOLET,SILK,where,Vector2(223.,187.)*(.85+.45*fan),-.23+.43*u,.82*a)
		for i in 3:
			var k := float(i-1)
			var offset := Vector2(k*74.*fan,-44.-50.*fan+absf(k)*41.)
			Art.image(c,KEEL,QUILL,where+offset,Vector2(102.,116.)*(.75+.65*fan),-.62+k*.72*fan,a)
	else:
		var tilt := -.53+.99*u+.22*sin(12.*t)
		Art.image(c,FOLIO,VIAL,where,Vector2(218.,214.)*(.86+.15*sin(PI*u)),tilt,a,Vector2(.5,.5),Color("cafce3"))
		for i in 4:
			var angle := float(i)*1.57+8.*t
			_glass(c,where+Vector2.from_angle(angle)*(78.+16.*sin(angle)),28.+i*6.,a*.76,angle)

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

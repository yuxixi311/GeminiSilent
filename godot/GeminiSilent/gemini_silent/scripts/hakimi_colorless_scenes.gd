@static_unload
extends RefCounted

## One-shot intentions for verified regular colourless cards, behind the actor.
## No node allocation, state mutation, predicted damage, draw, loot or power proc.
const Ink := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const Cards := preload("res://gemini_silent/scripts/hakimi_deal_scenes.gd")
const Alchemy := preload("res://gemini_silent/scripts/hakimi_apothecary_scenes.gd")
const VIOLET := preload("res://gemini_silent/scripts/hakimi_violet_scenes.gd")
const WARD := preload("res://gemini_silent/vfx_hd/vfx_hd_03_star_prism_shield.png")
const SHARD := preload("res://gemini_silent/vfx_hd/vfx_hd_08c_crystal_shard.png")
const MOON := preload("res://gemini_silent/vfx_hd/hakimi_wraith_lunar_dial.png")
const FUSE := preload("res://gemini_silent/vfx_hd/vfx_hd_13_accelerant_hourglass.png")
const DIAL := Rect2(70,71,884,883)
const KEYS := ["alchemize",
	"anointed",
	"automation",
	"beacon_of_hope",
	"believe_in_you",
	"bolas",
	"calamity",
	"coordinate",
	"dark_shackles",
	"discovery",
	"dramatic_entrance",
	"entropy",
	"equilibrium",
	"eternal_armor",
	"fasten",
	"finesse",
	"flash_of_steel",
	"hand_of_greed",
	"impatience",
	"jack_of_all_trades",
	"master_of_strategy",
	"mayhem",
	"mind_blast",
	"nostalgia",
	"panache",
	"panic_button",
	"prep_time",
	"prowess",
	"purity",
	"rally",
	"rolling_boulder",
	"scrawl",
	"secret_technique",
	"secret_weapon",
	"stratagem",
	"the_bomb",
	"thinking_ahead",
	"ultimate_defend",
	"ultimate_strike"]
const GOLD := Color("ffe39e")
const CYAN := Color("9cefe8")
const ROCK_EDGES := [-.52,1.62,2.88]
const WINE := Color("d88bb7")
const IRIS := Color("c2baff")

static func _plate(c:Node2D,p:Vector2,size:Vector2,r:float,a:float) -> void:
	Ink.image(c,WARD,Rect2(Vector2.ZERO,WARD.get_size()),p,size,r,a)

static func _chip(c:Node2D,p:Vector2,size:Vector2,r:float,a:float,tint:Color=Color.WHITE) -> void:
	Ink.image(c,SHARD,Rect2(Vector2.ZERO,SHARD.get_size()),p,size,r,a,Vector2(.5,.5),tint)

static func _dial(c:Node2D,p:Vector2,size:Vector2,r:float,a:float) -> void:
	Ink.image(c,MOON,DIAL,p,size,r,a)

static func _thread(c:Node2D,origin:Vector2,tip:Vector2,width:float,a:float,brush:int=0) -> void:
	var v := tip-origin
	Ink.streak(c,(origin+tip)*.5,v.length(),width,v.angle(),a,brush)

static func _pip(c:Node2D,p:Vector2,h:float,r:float,a:float,cold:=false) -> void:
	Cards._star(c,p,h,r,a,cold)

static func _page(c:Node2D,p:Vector2,h:float,r:float,a:float,flip:=0.) -> void:
	Cards._packet(c,p,h,r,a,flip)

static func _link(c:Node2D,p:Vector2,size:Vector2,r:float,a:float,tint:Color) -> void:
	# The same painted metal band seen broadside and edge-on. Neighbouring
	# links overlap; the narrow state reveals the wire's rim rather than a hole.
	Ink.image(c,MOON,DIAL,p,size,r,a,Vector2(.5,.5),tint)

static func _seat_scale(p:Vector2) -> float:
	# A crowded party leaves more room by the boots than behind long hair.
	return clampf((absf(p.x)-64.)/389.,.65,1.)

static func _weight(c:Node2D,p:Vector2,r:float,h:float,a:float) -> void:
	# Painted bronze eyelet at the top of the weight faces the cord.
	Ink.image(c,Alchemy.KEEL,Rect2(1083,517,400,459),p,Vector2(.87,1.)*h,r,a,Vector2(.5,.56))

static func paint(c:Node2D,key:String,t:float,tier:int,points:Array[Vector2],front_gap:=0.,rear_gap:=0.) -> void:
	if tier<=0 or t<=0. or t>=1.15 or not is_finite(t): return
	var a:=smoothstep(.0,.105,t)*(1.-smoothstep(.72,1.11,t))
	var u:=smoothstep(.035,.77,t)
	var bloom:=sin(PI*u)
	# Bias the small self vignettes into open floor space in a tight party.
	var side:=-1. if front_gap>0. and front_gap<790. and (rear_gap<=0. or rear_gap>front_gap) else 1.
	var gap:=front_gap if side>0. else rear_gap
	var p:=Vector2(side*(minf(483.,maxf(230.,.51*gap)) if gap>0. else 483.),-339.-29.*bloom)
	match key:
		"bolas","flash_of_steel","hand_of_greed","mind_blast","ultimate_strike","dramatic_entrance","dark_shackles":
			_target(c,key,t,u,a,p,points,tier)
		"beacon_of_hope","believe_in_you","coordinate","rally":
			_party(c,key,u,a,points)
		"equilibrium","finesse","panic_button","ultimate_defend":
			_guard(c,key,u,a,p)
		"alchemize","the_bomb":
			_workbench(c,key,u,a,p)
		"anointed","discovery","impatience","jack_of_all_trades","master_of_strategy","purity","scrawl","secret_technique","secret_weapon","thinking_ahead":
			_library(c,key,t,u,a,p,tier)
		"automation","calamity","entropy","eternal_armor","fasten","mayhem","nostalgia","panache","prep_time","prowess","rolling_boulder","stratagem":
			_overture(c,key,t,u,a,p,tier)

static func _target(c:Node2D,key:String,t:float,u:float,a:float,p:Vector2,points:Array[Vector2],tier:int) -> void:
	if points.is_empty():return
	for base in points:
		# Work below the target's actual cast socket; do not cover its head
		# with an explosion or invent a strike when no attack has resolved.
		var end:=base+Vector2(0.,93.)
		var ray:=(end-p).normalized()
		var n:=ray.orthogonal()
		var travel:=p.lerp(end,u)
		var arc:=travel+Vector2(0.,-116.*sin(PI*u))
		match key:
			"bolas":
				# Two swinging weights on one cord. Flatten the last turn
				# under the real socket, without synthesising a hit flash.
				var coil:=smoothstep(.66,1.,u)
				var spin:=Vector2.from_angle(-.85+7.32*u)*(146.-57.*coil)
				spin.y*=.76-.38*coil
				var hub:=travel+Vector2(0.,-64.*sin(PI*u))
				_thread(c,hub-spin,hub+spin,42.,a,1)
				_weight(c,hub-spin,spin.angle()+PI*.5,136.,a)
				_weight(c,hub+spin,spin.angle()-PI*.5,154.,a)
			"flash_of_steel":
				var lead:=p.lerp(end,smoothstep(.05,.52,t))
				_thread(c,lead-ray*minf(520.,p.distance_to(end)*.6),lead,43.,a,0)
				Ink.blade(c,lead-ray*58.,ray.angle(),228.,u-.5,u,a,true)
			"hand_of_greed":
				# Four gilded, bending claws reach from an empty signet palm;
				# no gold is paid by this pre-resolution gesture.
				var palm:=travel-ray*96.
				_dial(c,palm,Vector2(145,106),ray.angle(),a)
				for i in 4:
					var splay:=(-.87+i*.46)*(1.-u*.37)
					var knuckle:=palm+ray.rotated(splay)*83.+n*(i-1.5)*12.
					var raised:=ray.rotated(splay*.69-.36)
					var joint:=knuckle+raised*(66.+9.*float(i%2))
					_thread(c,knuckle,joint,29.,a)
					var curl:=ray.rotated(splay*.59+.26+1.03*u)
					Ink.blade(c,joint+curl*27.,curl.angle(),88.-i*4.,u,u,a,false)
			"mind_blast":
				for i in 4:
					var edge:=p+Vector2(-78.+26.*i,-75.+44.*i)*(1.-u)
					_page(c,edge,149.,-.42+i*.24,a*(1.-u*.74),.4+i*.17)
					_thread(c,edge,travel,21.-2.*i,a*.62)
				_chip(c,travel,Vector2(78,132),ray.angle()+PI*.5,a,IRIS)
			"ultimate_strike":
				var wake:=minf(375.,p.distance_to(end)*.58)
				Ink.blade(c,travel-ray*wake*.34,ray.angle(),wake,0.,u,a,false)
				_thread(c,travel-ray*wake+n*23.,travel-ray*26.,53.,a)
				_thread(c,travel-ray*wake-n*32.,travel-ray*24.,31.,a*.75,1)
			"dramatic_entrance":
				# Split a painted curtain at the combatant, not at imagined seats.
				for i in [-1,1]:
					var fold:=arc+n*float(i)*(30.+83.*u)
					Ink.image(c,Ink.VIOLET,VIOLET.MANTLE,fold,Vector2(194,226),ray.angle()+i*(.35+.56*u),a)
				if tier>1:_pip(c,arc,104.,u,a)
			"dark_shackles":
				# Gather two slack halves at the recipient. The clasp sinks
				# into the chain, rather than flying out as another attack.
				var close:=smoothstep(.02,.55,t)
				var seat:=smoothstep(.39,.71,t)
				var lock:=end+Vector2(0.,14.-37.*(1.-seat))
				for j in 2:
					var side:=1. if j==1 else -1.
					for i in 3:
						var k:=float(i)*.5
						var slack:=(1.-close)*(1.-.73*k)
						var center:=end+Vector2(side*(54.+71.*i+108.*slack),11.-47.*k*k+55.*slack)
						var skew:=-side*(.06+.46*k+.25*slack)
						_link(c,center,Vector2(119.,41. if i==1 else 77.),skew,a,WINE)
				Ink.seal(c,lock+Vector2(0.,67.),172.,-.31*(1.-seat),a*smoothstep(.18,.43,t))


static func _party(c:Node2D,key:String,u:float,a:float,points:Array[Vector2]) -> void:
	# Points are player feet, snapshotted from live NCreature seats only.
	if points.is_empty():return
	for foot in points:
		var end:=foot+Vector2(0.,-92.)
		var start:=Vector2(0.,-94.)
		var ray:=(end-start).normalized()
		var pos:=start.lerp(end,u)+Vector2(0.,-52.*sin(PI*u))
		match key:
			"beacon_of_hope":
				_plate(c,start+Vector2(0.,-98.),Vector2(116,195),.03,a)
				_thread(c,start,end,37.,a*.68)
				for i in 3:
					var fraction:=clampf(u*1.28-i*.14,0.,1.)
					_pip(c,start.lerp(end,fraction)+Vector2(0.,-22.),94.-i*19.,u*1.7,a)
			"believe_in_you":
				var beat:=1.+.16*sin(4.*PI*u)
				var heart:=pos+Vector2(0.,-42.*sin(PI*u))
				_thread(c,heart-ray*215.,heart-ray*53.,47.,a,1)
				_pip(c,heart,225.*beat,-1.2*u,a,true)
				_pip(c,heart-ray*113.+Vector2(0.,19.*sin(TAU*u)),113.,-.8*u,a)
			"coordinate":
				# Offset the two strands along the ray during their crossing
				# so the central beat never collapses to one tiny glint.
				var braid:=ray.orthogonal()*(61.*cos(PI*u))+ray*(52.*sin(PI*u))
				var joint:=pos+Vector2(0.,-46.)
				for j in 2:
					var side:=1. if j==1 else -1.
					var bead:=joint-braid*side
					_thread(c,start+ray.orthogonal()*(38.*side),bead,43.,a,j)
					_chip(c,bead,Vector2(94.,154.),ray.angle()-.63*side,a,GOLD if j==1 else CYAN)
			"rally":
				var standard:=start.lerp(end,u)
				_plate(c,standard,Vector2(146.+43.*u,102.+32.*u),ray.angle()*.08,a)
				_thread(c,start,standard,27.,a*.71)
	# The caster's small standard is shown only when there is a recipient.
	if key=="rally":Ink.seal(c,Vector2(0.,-40.),120.,-.09,a)

static func _guard(c:Node2D,key:String,u:float,a:float,p:Vector2) -> void:
	match key:
		"equilibrium":
			var tilt:=(1.-u)*.32
			var beam:=Vector2.from_angle(tilt)*170.
			_thread(c,p-beam,p+beam,29.,a)
			_chip(c,p+Vector2(0.,57.),Vector2(85,119),0.,a,GOLD)
			_plate(c,p-beam-Vector2(0.,68.),Vector2(128,158),-tilt,a)
			_page(c,p+beam-Vector2(0.,68.),157.,tilt,a)
		"finesse":
			var edge:=p+Vector2(84.*sin(PI*u),-46.*sin(PI*u))
			_plate(c,p,Vector2(203,226),-.61+.48*u,a)
			_page(c,edge+Vector2(83.*u,-128.*u),142.,-.78+2.15*u,a,PI*u)
		"panic_button":
			var snap:=smoothstep(.22,.45,u)
			var latch:=p+Vector2(0.,127.-54.*snap)
			_plate(c,p+Vector2(0.,108.-120.*snap),Vector2(268,238),0.,a)
			Ink.seal(c,latch,174.,.11*(1.-snap),a)
			_chip(c,latch+Vector2(0.,-59.+39.*snap),Vector2(78,83),0.,a,WINE)
		"ultimate_defend":
			for i in 3:
				var lift:=smoothstep(.12*i,.45+.12*i,u)
				var pos:=p+Vector2(i*22.-30.,121.-lift*(69.+i*55.))
				_plate(c,pos,Vector2(312.-i*53.,216.-i*39.),-.14+.07*i,a*(.68+i*.13))

static func _workbench(c:Node2D,key:String,u:float,a:float,p:Vector2) -> void:
	match key:
		"alchemize":
			var neck:=p+Vector2(16.,-81.)
			Ink.image(c,Alchemy.FOLIO,Alchemy.VIAL,p,Vector2(249,245),-.27+.31*u,a)
			for i in 3:
				var k:=clampf(u*1.3-i*.14,0.,1.)
				var tip:=neck+Vector2(140.*(1.-k)*cos(k*PI+i),-139.*(1.-k))
				_pip(c,tip,65.-i*6.,k,a*(1.-.65*k),true)
		"the_bomb":
			# Unlit countdown core, never depict an immediate explosion.
			_dial(c,p,Vector2(227.,226.),-.48+.62*u,a)
			Ink.image(c,FUSE,Rect2(Vector2.ZERO,FUSE.get_size()),p+Vector2(0.,-6.),Vector2(114,162),.07,a)
			var wick:=p+Vector2(77.,-104.)
			_thread(c,p+Vector2(22.,-82.),wick,23.,a)
			_pip(c,wick,51.+17.*sin(TAU*u),u,a)

static func _library(c:Node2D,key:String,t:float,u:float,a:float,p:Vector2,tier:int) -> void:
	match key:
		"anointed":
			# An unturned gilded spine among shadowed covers, not a claimed draw.
			for i in 3:
				var offset:=Vector2((i-1)*86.,(0. if i!=1 else -81.*u))
				_page(c,p+offset,179.+49.*float(i==1),-.19+.19*i,a*(.41 if i!=1 else 1.))
			_pip(c,p+Vector2(48.,-101.-81.*u),65.,u,a)
		"discovery":
			for i in 3:
				var h:=TAU*i/3.+u*.64
				var at:=p+Vector2.from_angle(h)*(52.+83.*u)
				_chip(c,at,Vector2(113,181),h+1.55,a,[IRIS,GOLD,CYAN][i])
		"impatience":
			for i in 3:
				var knock:=sin(PI*clampf((t-.072*i)*2.8,0.,1.))
				Ink.seal(c,p+Vector2((i-1)*81.,103.-knock*(73.+i*11.)),99.,-.23+i*.23,a)
			_page(c,p+Vector2(0.,-71.),161.,-.12+.22*u,a*.73)
		"jack_of_all_trades":
			var pivot:=p+Vector2(0.,97.)
			for i in 3:
				var ang:=(-.61+.61*i)*(.2+.8*u)
				_page(c,pivot+Vector2(0.,-109.).rotated(ang),186.,ang,a,u*.64)
			_pip(c,pivot,107.,u,a)
		"master_of_strategy":
			var d:=85.
			for i in 3:
				var cell:=p+Vector2((i-1)*d,(i%2)*-68.)
				_dial(c,cell+Vector2(0.,33.),Vector2(112.,43.),0.,a*.63)
			var piece:=p+Vector2(-d,12.).lerp(Vector2(d,12.),u)+Vector2(0.,-93.*sin(PI*u))
			Ink.seal(c,piece,126.,0.,a)
		"purity":
			_page(c,p+Vector2(0.,43.*u),207.*(1.-.42*u),-.24+.39*u,a*(1.-.62*u),u*1.35)
			for i in (6 if tier>1 else 3):
				var dir:=Vector2.from_angle(-PI+.44+i*.45)
				_chip(c,p+dir*(39.+117.*u),Vector2(34,53)*(1.-.37*u),dir.angle(),a*.84,CYAN)
		"scrawl":
			# Widen the open folio, then expose just the wet part of a single
			# painted stroke. The right-hand end of the source brush is its nib.
			var scale:=_seat_scale(p)
			var compact:=1.-smoothstep(278.,448.,absf(p.x))
			var book:=(p+Vector2(-33.,77.)).lerp(Vector2(p.x,-116.),compact)
			var spread:=smoothstep(.01,.22,t)
			Ink.image(c,Alchemy.FOLIO,Rect2(0,31,430,377),book,Vector2(291.+97.*spread,292.)*scale,.095,a)
			var write:=smoothstep(.14,.68,t)
			var lift:=smoothstep(.64,.86,t)
			var start:=book+Vector2(-116.,-51.)*scale
			var wet:=Ink.INK
			wet.size.x*=write
			Ink.image(c,Ink.PAPER,wet,start,Vector2(231.*write,89.)*scale,-.06,a,Vector2.ZERO)
			var tip:=Vector2(231.*write,43.+21.*sin(TAU*(write-.105)))
			var nib:=start+(tip.rotated(-.06)+Vector2(-51.*lift,-57.*lift-53.*(1.-spread)))*scale
			Ink.image(c,Ink.PAPER,Ink.PEN,nib,Vector2(292.,65.)*scale,PI-.92-.18*sin(TAU*write)-.17*lift+.31*compact,a,Vector2(.986,.5))
		"secret_technique":
			for i in [-1,1]:
				var rot:=float(i)*(.12+.59*u)
				_page(c,p+Vector2(float(i)*(19.+45.*u),0.),204.,rot,a,.4*(1.-u))
			_pip(c,p+Vector2(0.,68.),69.,.1,a,false)
		"secret_weapon":
			# Draw hilt-first from inside the case. Clip the steel to the
			# opening until it clears the lip; never fire a blade at a target.
			var scale:=_seat_scale(p)
			var take:=smoothstep(.12,.69,t)
			var settle:=smoothstep(.65,.9,t)
			var compact:=1.-smoothstep(278.,448.,absf(p.x))
			var box:=(p+Vector2(-47.,119.+16.*take)).lerp(Vector2(p.x,-104.),compact)
			var lip:=box+Vector2(6.,-27.)*scale
			var exposed:=.275+.725*take
			var steel:=Rect2(809,1,341,1019.*exposed)
			var pivot:=lip+Vector2(19.*settle,-29.*settle-41.*take*compact)*scale
			# In a narrow lane pull sideways toward the caster, under the hair.
			var pitch:=lerpf(.38+.28*take-.23*settle,-signf(p.x)*(.72+.37*take+.18*settle),compact)
			Ink.image(c,Ink.FORGE,steel,pivot,Vector2(108.,341.*exposed)*scale,pitch,a,Vector2(.5,1.))
			Ink.image(c,Alchemy.FOLIO,Rect2(4,445,403,315),box,Vector2(336.,216.)*scale,.075-.08*take,a)
		"thinking_ahead":
			var lane:=p+Vector2(-118.,70.)
			_page(c,lane,163.,-.25,a*.68)
			var fly:=lane+Vector2(245.*sin(PI*u),-181.*sin(PI*u*.81)-31.*u)
			_thread(c,lane,fly,27.,a*.54)
			_page(c,fly,157.,-.25+1.6*sin(PI*u),a,TAU*u)

static func _overture(c:Node2D,key:String,t:float,u:float,a:float,p:Vector2,tier:int) -> void:
	match key:
		"automation":
			_dial(c,p,Vector2(231,231),-.72+u*1.23,a)
			for i in 10:
				var h:=TAU*i/10.+u*1.23
				_chip(c,p+Vector2.from_angle(h)*116.,Vector2(24,45),h+PI*.5,a,GOLD)
		"calamity":
			Ink.image(c,Ink.PAPER,Ink.INK,p,Vector2(237.+117.*u,101),-.43,a)
			for i in [-1,1]:
				var r:=float(i)*.53-.43
				Ink.blade(c,p+Vector2.from_angle(r)*(54.+61.*u),r,182.,float(i)*u,u,a,i<0)
		"entropy":
			for i in 4:
				var angle:=i*PI*.5+u*2.2
				var at:=p+Vector2.from_angle(angle)*(107.-45.*cos(u*PI))
				_page(c,at,125.-38.*u,angle+u*1.34,a,1.6*u+.19*i)
		"eternal_armor":
			for i in 4:
				var d:=float(i)-1.5
				var at:=p+Vector2(d*43.,46.*absf(d)-67.*u+48.*(1.-u)*d)
				_plate(c,at,Vector2(87,168),d*.19,a)
		"fasten":
			_plate(c,p,Vector2(197,229),.08,a)
			for i in [-1,1]:
				var arm:=Vector2(float(i)*80.,69.)
				_thread(c,p-arm,p+arm*u,33.,a)
			Ink.seal(c,p+Vector2(3.,48.),81.,0.,a)
		"mayhem":
			var top:=p+Vector2(0.,-159.)
			for i in 2:
				var puppet:=p+Vector2(-75.+i*144.,53.*sin(PI*u+PI*i))
				_thread(c,top+Vector2(-21.+i*42.,0.),puppet,15.,a)
				_page(c,puppet,143.,.11+.47*sin(TAU*u+i*PI),a)
		"nostalgia":
			_dial(c,p+Vector2(0.,29.),Vector2(225,102),-.19,a*.69)
			var h:=TAU*u-PI*.5
			var pos:=p+Vector2(107.*cos(h),63.*sin(h))
			_page(c,pos,167.,-.3+.38*cos(h),a,1.62*u)
			Ink.streak(c,pos+Vector2(-31.,74.),106.,24.,1.24,a*.78,1)
		"panache":
			var scale:=_seat_scale(p)
			var pivot:=p+Vector2(0.,52.)
			for i in 5:
				var ang:=-2.83+i*.55
				var swing:=smoothstep(.076*i,.37+.076*i,t)
				var end:=pivot+Vector2.from_angle(ang)*(67.+127.*swing)*scale
				_thread(c,pivot,end,27.*scale,a*.85)
				_pip(c,end,(68.+42.*swing)*scale,ang,a,i==2)
		"prep_time":
			# Nock a real painted arrow. The taut string holds it until
			# fade-out; preparation alone never releases a projectile.
			var scale:=_seat_scale(p)
			var bow:=p+Vector2(59.,51.)*scale
			var tilt:=.32-.23*u
			var limb:=Vector2.from_angle(tilt)*173.*scale
			var nock:=bow+Vector2(0.,28.+109.*u).rotated(tilt)*scale
			var edge:=bow+Vector2(0.,9.)*scale
			_thread(c,edge-limb,nock,26.*scale,a,1)
			_thread(c,nock,edge+limb,26.*scale,a,1)
			Ink.streak(c,bow+Vector2(0.,-38.).rotated(tilt)*scale,378.*scale,104.*scale,tilt+PI,a)
			Ink.image(c,Ink.BRUSH,Ink.ARROW,nock,Vector2(292.,62.)*scale,tilt-PI*.5,a,Vector2(.026,.55),Color(1.48,1.38,1.24))
		"prowess":
			var scale:=_seat_scale(p)
			var weight:=p+Vector2(0.,54.)*scale
			Ink.blade(c,p+Vector2(-62.,-18.-42.*u)*scale,-1.13,267.*scale,.12,u,a,false)
			for i in 2:
				var trail:=weight+Vector2(48.+i*39.,-38.*u+i*41.)*scale
				Ink.streak(c,trail,(215.+71.*u)*scale,(74.-i*17.)*scale,-.56+i*.22,a,i)
		"rolling_boulder":
			# Follow the caster's open side, always on the near floor.
			# The irregular shell rotates with the core as it gathers mass.
			var scale:=_seat_scale(p)
			var side:=signf(p.x)
			var radius:=(105.+53.*u)*scale
			var pos:=Vector2(p.x+side*(-133.+249.*u)*scale,-96.-radius)
			var turn:=side*(-.93+2.15*u)
			Ink.streak(c,pos+Vector2(-57.*side,radius*.92),radius*2.69,57.*scale,0.,a*.78,2)
			Ink.image(c,Alchemy.MOON,Alchemy.PEARL,pos,Vector2(2.11,2.04)*radius,turn,a,Vector2(.5,.5),Color("e0cfee"))
			for i in 3:
				var face:float=turn+ROCK_EDGES[i]
				var rock:=pos+Vector2.from_angle(face)*radius*.81
				_chip(c,rock,Vector2(.66,1.08)*radius,face+.19,a*.87,Color("b4a4b8"))
			if tier>1:
				var dust:=pos+Vector2(-side*radius*1.17,radius*.76)
				Ink.streak(c,dust,radius*1.35,35.*scale,.14*side,a*sin(PI*u),0)
		"stratagem":
			var x:=p+Vector2(0.,64.)
			for i in 4:
				var phase:=clampf(1.58*u-.15*i,0.,1.)
				var pos:=x+Vector2(-126.+74.*i,-112.-17.*i).lerp(Vector2(i*5.,-7.*i),phase)
				_page(c,pos,141.,(-.37+.21*i)*(1.-phase),a,phase*.66)
			_pip(c,x+Vector2(66.,-69.),72.,-.16,a)

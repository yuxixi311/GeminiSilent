@static_unload
extends RefCounted
## Short gestures in front-canvas space. No hand slots, card counts,
## draw/discard piles, block, or future copies are inferred from a pose.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const FOLIO := preload("res://gemini_silent/vfx_hd/hakimi_star_folio.png")
const DUSK := preload("res://gemini_silent/vfx_hd/hakimi_equinox.png")
const WAKE := preload("res://gemini_silent/vfx_hd/hakimi_dreamwake_atlas.png")

# UVs only. The dealing prop is a single painted packet throughout.
const PACKET := Rect2(865,831,348,370)
const BOOK := Rect2(8,24,411,380)
const CASE := Rect2(8,451,399,319)
const HONEY := Rect2(26,833,387,387)
const FROST := Rect2(444,833,367,387)
const CHIP := Rect2(112,468,378,369)
const DREAMER := Rect2(713,22,493,589)
const HILLS := Rect2(1,783,627,293)
const MOTH := Rect2(641,633,598,611)


static func paint(c:Node2D,key:String,t:float,tier:int,hand:Vector2) -> void:
	if tier<1 or t<=0. or t>=1.04 or not is_finite(t) or not is_instance_valid(c):return
	# The hand_l bone can cross the face or the back of the body in a flip.
	# Ease out of the wrist into the space below the floating card's left edge.
	var wrist := Vector2(202.,-474.)
	if hand.is_finite() and not hand.is_zero_approx():
		wrist=Vector2(clampf(hand.x,122.,408.),clampf(hand.y,-667.,-253.))
	var palm := wrist+Vector2(86.,-40.)
	match key:
		"acrobatics": _toss(c,t,palm,tier)
		"calculated_gamble": _wager(c,t,palm,tier)
		"expertise": _inscribe(c,t,palm,tier)
		"prepared": _pocket(c,t,palm)
		"survivor": _fold(c,t,palm)
		"nightmare": _lull(c,t,palm,tier)


static func _packet(c:Node2D,p:Vector2,h:float,angle:float,a:float,turn:float=0.) -> void:
	# Keep the flat's thickness at edge-on poses. No reverse-side image
	# or glimpse of a card face implies a particular card was selected.
	var breadth := .09+.91*absf(cos(turn))
	var dye := .71+.29*breadth
	Art.image(c,FOLIO,PACKET,p,Vector2(.94*breadth,1.)*h,angle,a,
			Vector2(.5,.5),Color(dye,dye,.13+.87*dye))


static func _star(c:Node2D,p:Vector2,h:float,angle:float,a:float,cold:bool=false) -> void:
	Art.image(c,FOLIO,FROST if cold else HONEY,p,Vector2.ONE*h,angle,a)


# The stars trade heights. Only the one prop ever comes back to the wrist.
static func _toss(c:Node2D,t:float,palm:Vector2,tier:int) -> void:
	var a := smoothstep(0.,.065,t)*(1.-smoothstep(.507,.714,t))
	if a<.008:return
	var u := clampf((t-.018)/.539,0.,1.)
	var arc := 4.*u*(1.-u)
	var rest := smoothstep(.545,.705,t)
	var p := palm.lerp(Vector2(789.,-408.),u)
	p+=Vector2(95.*sin(u*PI),-658.*arc)
	p=p.lerp(palm+Vector2(92.,-35.),rest)
	var roll := smoothstep(.035,.51,t)
	var size := 321.+196.*arc-127.*rest
	if tier>1:
		var swing := sin(PI*u)
		Art.streak(c,p+Vector2(-61.,175.)*swing,456.*swing,69.*swing,(u-.5)*2.42,a*.7*swing)
	var orbit := Vector2.from_angle(-1.37+u*TAU)*(.48*size)
	_star(c,p-orbit,143.+55.*arc,-u*2.7,a*.92,true)
	_packet(c,p,size,-.61+roll*TAU-.52*rest,a,PI*roll)
	_star(c,p+orbit,189.+39.*arc,u*2.31,a)


# Pinch the entire packet edge-on, spin a crescent counter through its
# crease, then show the same back at the opposite inclination.
static func _wager(c:Node2D,t:float,palm:Vector2,tier:int) -> void:
	var a := smoothstep(.0,.072,t)*(1.-smoothstep(.586,.808,t))
	if a<.008:return
	var gather := smoothstep(.0,.202,t)
	var return_turn := smoothstep(.431,.658,t)
	var toss := clampf((t-.084)/.49,0.,1.)
	var lift := 4.*toss*(1.-toss)
	var center := palm.lerp(Vector2(639.,-493.),smoothstep(.0,.17,t))
	center=center.lerp(palm+Vector2(92.,-25.),smoothstep(.609,.803,t))
	var knot := gather-return_turn
	_packet(c,center+Vector2(0.,79.*lift),501.-164.*knot,-.85+1.32*gather+.35*return_turn,
			a*(1.-knot),(gather+return_turn)*PI*.5)
	var show := smoothstep(.069,.151,t)*(1.-smoothstep(.512,.617,t))
	if show<.008:return
	var spin := smoothstep(.074,.602,t)
	var width := .105+.895*absf(cos(TAU*spin))
	var counter := center+Vector2(62.*sin(TAU*toss),-351.*lift)
	var size := 311.+239.*lift
	if tier>1:
		Art.image(c,Art.PAPER,Art.INK,counter+Vector2(-22.,121.),Vector2(695.,267.),
				-.73+1.18*spin,show*.73)
	Art.image(c,DUSK,CHIP,counter,Vector2(width,.98)*size,-.36+spin*3.5,show)


# The brush crosses the open folio. The last star follows the page ribbon.
# The open ledger and the page returning under its clasp mean drawing
# and keeping the hand. It never predicts the size of that hand.
const MOTIF := preload("res://gemini_silent/vfx_hd/hakimi_four_motifs.png")
const LEDGER := Rect2(10,38,615,564)
const DREAM := Rect2(630,658,615,579)
const SWIFT := Rect2(607,53,642,468)

static func _inscribe(c:Node2D,t:float,palm:Vector2,tier:int) -> void:
	var a := smoothstep(0.,.08,t)*(1.-smoothstep(.59,.85,t))
	if a<.01:return
	var open := smoothstep(.018,.212,t)
	var close := smoothstep(.547,.817,t)
	var p := palm.lerp(Vector2(581.,-501.),open-.83*close)
	var leaf := smoothstep(.148,.578,t)
	var lift := sin(PI*leaf)
	var size := (303.+248.*open)*(1.-.51*close)
	var q := Vector2(size*(.32+.68*open-.32*close),size*.93)
	if tier>1:
		_star(c,p+Vector2(-.37*size,-.18*size),95.+43.*lift,.34*leaf,a*lift,true)
	Art.image(c,MOTIF,LEDGER,p,q,-.31+.235*open+.13*leaf,a)
	var tip := p+Vector2(lerpf(-120.,124.,leaf),25.+30.*sin(leaf*TAU))
	_star(c,tip,80.+60.*lift,leaf*PI,a*lift)
	if tier>1 and lift>.02:
		var slip := p+Vector2(141.-236.*leaf,35.-336.*lift)
		_packet(c,slip,150.,.36-.62*leaf,lift*a,leaf*PI)

# The swallow clears the feet before its tail rises into the draw lane.
static func flight(c:Node2D,t:float,z:float,a:float) -> void:
	# The next card can take the foreground after only 260 ms. Read
	# the wings early, skim forward below the card, then climb.
	var spread := smoothstep(.0,.087,t)
	var lift := smoothstep(.245,.667,t)
	var f := .43*smoothstep(-.037,.214,t)+.57*lift
	var wing := .5+.5*cos(18.*(t-.125))
	var tip := Vector2(157.+632.*f,-172.-124.*spread+67.*sin(PI*lift)-279.*lift*lift)*z
	var span := (390.+234.*spread+51.*wing-99.*lift)*z
	var opacity := smoothstep(.002,.063,t)*(1.-smoothstep(.49,.717,t))
	Art.image(c,MOTIF,SWIFT,tip,Vector2(span,span*(.38+.35*wing)),.09-.09*spread-.29*lift,opacity)
	for i in 2:
		var k := float(i)
		var fleck := tip+Vector2(-.37*span-109.*k,22.+k*43.+56.*f)
		_star(c,fleck,64.+22.*wing,f*3.1+k,a*wing,i==0)


static func _pocket(c:Node2D,t:float,palm:Vector2) -> void:
	var a := smoothstep(.0,.059,t)*(1.-smoothstep(.411,.648,t))
	if a<.008:return
	var slide := smoothstep(.0,.142,t)
	var show := smoothstep(.073,.263,t)
	var snap := smoothstep(.232,.338,t)
	var close := smoothstep(.374,.597,t)
	var base := palm.lerp(Vector2(547.,-311.),slide)+Vector2(-105.,54.)*close
	var flick := show-close
	var lift := sin(PI*show)
	var page := base+Vector2(103.*flick+56.*lift,-79.-224.*flick-36.*lift)
	_packet(c,page,410.-68.*close,.6-1.24*show+.36*snap+.48*close,
			a*smoothstep(.038,.135,t)*(1.-close),.93*(1.-show)+.59*close)
	var lean := .18-.245*slide+.116*close
	Art.image(c,FOLIO,CASE,base,Vector2(577.,461.),lean,a)
	var clasp := base+Vector2(64.,60.).rotated(lean)
	_star(c,clasp,137.,lean+.37*snap,a*sin(PI*snap))


# One card folds flat against the guard, leaving a gold glint on the seam.
# A fan would read as Fan of Knives. No invented shield or discard count.
static func _fold(c:Node2D,t:float,palm:Vector2) -> void:
	var a := smoothstep(.0,.076,t)*(1.-smoothstep(.417,.705,t))
	if a<.008:return
	var lift := smoothstep(.0,.19,t)
	var brace := smoothstep(.194,.55,t)
	var edge := palm.lerp(Vector2(638.,-391.),lift)
	edge=edge.lerp(Vector2(294.,-265.),brace)
	_packet(c,edge,414.+106.*lift-206.*brace,.49-.74*lift-.58*brace,a,.31+1.18*brace)
	var shield := sin(PI*smoothstep(.13,.59,t))
	var glint := edge+Vector2(-95.+192.*brace,141.-47.*brace)
	Art.streak(c,glint,326.*shield,69.,-.52,a*shield)
	_star(c,glint,145.*shield,.29+brace,a*shield)


# The selected memory rests inside the fold. No extra dealt cards.
# Keep the cradle low, beneath the game's own reaching claws.
# The wings close over one selected card. The three echoes are a
# future promise, never real hand slots, and stay below the native claws.
static func _lull(c:Node2D,t:float,palm:Vector2,tier:int) -> void:
	var a := smoothstep(.02,.11,t)*(1.-smoothstep(.714,.98,t))
	if a<.01:return
	var rise := smoothstep(.043,.25,t)
	var close := smoothstep(.49,.74,t)
	var p := palm.lerp(Vector2(565.,-368.),rise)+Vector2(28.*close,69.*close)
	var wing := .29+.71*rise-.68*close+.045*sin(25.*t)
	Art.image(c,MOTIF,DREAM,p,Vector2(679.*wing,512.-109.*close),-.115+.135*rise,a)
	var fan := smoothstep(.208,.44,t)-smoothstep(.524,.693,t)
	if tier>1 and fan>.01:
		for side in [-1.,1.]:
			_packet(c,p+Vector2(side*137.*fan,121.-39.*fan),182.,side*.46*fan,fan*a*.94)
	_packet(c,p+Vector2(0.,121.-52.*close),183.+37.*close,-.19+.23*rise,a)
	_star(c,p+Vector2(0.,57.),94.+62.*close,close*PI,a*rise)

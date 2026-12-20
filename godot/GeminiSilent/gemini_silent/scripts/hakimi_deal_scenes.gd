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
static func _inscribe(c:Node2D,t:float,palm:Vector2,tier:int) -> void:
	var a := smoothstep(0.,.079,t)*(1.-smoothstep(.594,.887,t))
	if a<.008:return
	var open := smoothstep(.0,.18,t)
	var tuck := smoothstep(.469,.783,t)
	var cross := smoothstep(.117,.452,t)
	var p := palm.lerp(Vector2(617.,-626.),open)
	p=p.lerp(palm+Vector2(113.,-39.),tuck)
	var width := 388.+342.*open-277.*tuck
	var angle := -.39+.415*open+.208*tuck
	Art.image(c,FOLIO,BOOK,p,Vector2(1.,.924)*width,angle,a)
	var tip := p+Vector2(-.244+.486*cross,-.024-.115*cross-.064*sin(PI*cross)).rotated(angle)*width
	var stamp := tip.lerp(p+Vector2(.315,.336).rotated(angle)*width,tuck)
	if tier>1:
		_star(c,tip+Vector2(-104.,-11.),102.,-.45,a*sin(PI*cross)*.83,true)
	_star(c,stamp,141.+58.*tuck,angle+.32*cross,a*smoothstep(.07,.213,t))
	Art.image(c,Art.PAPER,Art.PEN,tip,Vector2(494.,106.),2.08+.41*cross-.26*tuck,
			a*(1.-smoothstep(.403,.605,t)),Vector2(.973,.56))


# Pocket sleight: lift one corner from behind the lid and stop it at the
# thumb. The raised packet never exits toward a pile or a hand slot.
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
static func _lull(c:Node2D,t:float,palm:Vector2,tier:int) -> void:
	var a := smoothstep(.0,.114,t)*(1.-smoothstep(.677,1.015,t))
	if a<.008:return
	var rise := smoothstep(.018,.302,t)
	var sleep := smoothstep(.243,.592,t)
	var sink := smoothstep(.648,.995,t)
	var p := palm.lerp(Vector2(596.,-417.),rise)+Vector2(-41.*sink,40.*sleep+120.*sink)
	var handoff := smoothstep(.097,.246,t)
	var h := 386.+228.*rise-167.*sink
	_packet(c,p,372.,-.5+.38*rise,a*(1.-handoff),.62*rise)
	Art.image(c,WAKE,HILLS,p+Vector2(-31.,.269*h),Vector2(666.,226.)*(.69+.31*rise),.083-.18*sleep,a*.87)
	var cat := p+Vector2(-22.,-.113*h)
	Art.image(c,WAKE,DREAMER,cat,Vector2(h*.838,h),.24-.29*sleep,a*handoff)
	if tier>1:
		var moth := cat+Vector2(193.+65.*sleep,-205.-46.*sin(PI*rise)+71.*sleep)
		var wing := .54+.46*absf(cos(14.*t))
		Art.image(c,WAKE,MOTH,moth,Vector2(146.*wing,137.),.34-.77*sleep,a*handoff)

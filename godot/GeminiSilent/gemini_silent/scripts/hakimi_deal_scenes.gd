@static_unload
extends RefCounted
## Short gestures in front-canvas space. No hand slots, card counts,
## draw/discard piles, block, or future copies are inferred from a pose.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const FOLIO := preload("res://gemini_silent/vfx_hd/hakimi_star_folio.png")
const WAKE := preload("res://gemini_silent/vfx_hd/hakimi_dreamwake_atlas.png")

# Painted atlas regions shared by the page turns and wrist flashes.
const PACKET := Rect2(865,831,348,370)
const HONEY := Rect2(26,833,387,387)
const FROST := Rect2(444,833,367,387)
const DREAMER := Rect2(713,22,493,589)
const HILLS := Rect2(1,783,627,293)
const MOTH := Rect2(641,633,598,611)


static func paint(c:Node2D,key:String,t:float,tier:int,hand:Vector2,draws:Array[float]=[]) -> void:
	if tier<1 or t<=0. or t>=(1.85 if key in ["calculated_gamble","expertise"] else 1.04) or not is_finite(t) or not is_instance_valid(c):return
	# The hand_l bone can cross the face or the back of the body in a flip.
	# Ease out of the wrist into the space below the floating card's left edge.
	var wrist := Vector2(202.,-474.)
	if hand.is_finite() and not hand.is_zero_approx():
		wrist=Vector2(clampf(hand.x,122.,408.),clampf(hand.y,-667.,-253.))
	var palm := wrist+Vector2(86.,-40.)
	match key:
		"acrobatics": _toss(c,t,palm,tier)
		"calculated_gamble": _wager(c,t,palm,tier,draws)
		"expertise": _inscribe(c,t,palm,tier,draws)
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


# A painted back, never a prediction of the front or the number of draws.
const LEAF := preload("res://gemini_silent/vfx_hd/vfx2_star_card_blue_gold.png")
static func leaf(c:Node2D,p:Vector2,h:float,angle:float,turn:float,a:float,dye:=Color.WHITE) -> void:
	if a<.008:return
	var wide:=.065+.935*absf(cos(turn))
	var rim:=.69+.31*wide
	Art.image(c,LEAF,Rect2(Vector2.ZERO,LEAF.get_size()),p,Vector2(.682*wide,1.)*h,angle,a,
		Vector2(.5,.5),Color(dye.r*rim,dye.g*rim,dye.b*(.8+.2*rim)))

# An uncounted dark sweep is the discard gesture. Each real draw
# turns one bright leaf inwards from the deck side, back to the hand.
static func _wager(c:Node2D,t:float,palm:Vector2,tier:int,draws:Array[float]) -> void:
	var snap:=smoothstep(.0,.307,t)
	var grip:=palm.lerp(Vector2(335.,-311.),.54)
	var sweep:=sin(PI*snap)
	var tail:=grip+Vector2(-925.*snap,165.*snap)
	# Sweep a single closed stack away. Only returned cards fan open.
	_packet(c,tail,329.-74.*snap,.21-1.47*snap,sweep,.43+1.2*snap)
	Art.streak(c,tail+Vector2(102.,-29.),521.,76.,-.21,.87*sweep,0)
	Art.image(c,Art.PAPER,Art.INK,tail,Vector2(836.,298.)*sweep,-.27-.49*snap,sweep)
	var count:=draws.size()
	if count==0:return
	var earliest:=maxf(.16,draws[0])
	var settle:=maxf(earliest+.39,draws[count-1]+.22)
	for i in count:
		var phase:=t-maxf(earliest+.026*i,draws[i])
		if phase<=0.:continue
		var unfold:=smoothstep(.0,.253,phase)
		var tuck:=smoothstep(settle,settle+.304,t)
		var k:=2.*i/maxf(1.,float(count-1))-1. if count>1 else 0.
		var splay:=k*minf(1.09,.34*float(count-1))
		var shift:=Vector2(200.*unfold,49.*unfold)
		var tip:=grip+shift+Vector2(0.,-326.).rotated(splay)*unfold
		tip=tip.lerp(Vector2(741.+95.*k,291.),tuck)
		var a:=smoothstep(0.,.068,phase)*(1.-tuck)
		if tier>1: Art.streak(c,tip+Vector2(-26.,42.),240.,39.,splay-.71,sin(PI*unfold)*a)
		_packet(c,tip,(202.+132.*unfold)*(1.-.49*tuck),splay*unfold-.13+tuck*.35,a,1.53*(1.-unfold))


const MOTIF := preload("res://gemini_silent/vfx_hd/hakimi_four_motifs.png")
const LEDGER := Rect2(10,38,615,564)
const DREAM := Rect2(630,658,615,579)
const SWIFT := Rect2(607,53,642,468)

# The ledger can open empty. Only the draw callback can fill its pages.
static func _inscribe(c:Node2D,t:float,palm:Vector2,tier:int,draws:Array[float]) -> void:
	var last:float=draws[-1] if not draws.is_empty() else .19
	var close_at:=maxf(.486,last+.29)
	var fold:=smoothstep(close_at,close_at+.31,t)
	var open:=smoothstep(.012,.206,t)
	var a:=smoothstep(.0,.09,t)*(1.-smoothstep(close_at+.155,close_at+.402,t))
	if a<.008:return
	var hinge:=palm.lerp(Vector2(496.,-315.),.72)
	var hub:=palm.lerp(hinge,open)+Vector2(38.*sin(6.*t),47.*sin(5.*t))
	hub=hub.lerp(palm+Vector2(-52.,-14.),fold)
	for i in draws.size():
		var dt:=t-draws[i]
		if dt<0. or dt>.57:continue
		var fly:=smoothstep(.0,.349,dt)
		var page:=Vector2(-785.,-115.).lerp(hub+Vector2(0.,-79.),fly)
		page.y-=sin(PI*fly)*(202.+57.*(i%2))
		var alpha:=a*smoothstep(.0,.061,dt)*(1.-smoothstep(.327,.531,dt))
		if tier>1: Art.streak(c,page-Vector2(119.,-46.),402.,62.,-.31,sin(PI*fly)*alpha*.77)
		_packet(c,page,315.-115.*fly,1.27*(1.-fly),alpha,PI*fly)
		_star(c,hub+Vector2(26.,-109.),164.,.44,alpha*smoothstep(.217,.357,dt))
	var size:=Vector2(586.*(.37+.63*open)*(1.-.81*fold),366.*(.67+.33*open)*(1.-.24*fold))
	Art.image(c,MOTIF,LEDGER,hub,size,-.23+.26*open-.54*fold,a)
	_star(c,hub,226.,.74*fold,fold*a)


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
	# A catch and a separate flick under the open arm.
	var pull:=smoothstep(0.,.223,t)
	var shed:=smoothstep(.258,.696,t)
	var a:=smoothstep(.0,.063,t)*(1.-smoothstep(.508,.766,t))
	var pivot:=palm+Vector2(51.,77.)
	var turn:=Vector2(-726.,-98.).lerp(pivot,pull)+Vector2(0.,-129.*sin(PI*pull))
	turn=turn.lerp(Vector2(-132.,-342.),smoothstep(.256,.636,t))
	_packet(c,turn,258.+82.*pull,-.89+pull,a*(1.-smoothstep(.39,.71,t)),PI*pull)
	var leave:=pivot+Vector2(729.*shed,277.*shed-174.*sin(PI*shed))
	Art.streak(c,leave-Vector2(194.,0.),517.,89.,-.24+1.1*shed,sin(PI*shed)*a,1)
	leaf(c,leave,301.-134.*shed,.15+2.21*shed,PI*shed,a*smoothstep(.179,.279,t))
	_star(c,pivot,171.,pull,a*sin(PI*smoothstep(.131,.34,t)))

# A banked spark travels with the planted heel; the ribbon never draws over
# the health bar or changes a counter. The crest returns toward the energy side.
static func current(c:Node2D,heel:Vector2,t:float,a:float,hot:bool) -> void:
	var origin:=heel+Vector2(-21.,-35.)
	var bolt:=smoothstep(.066,.48,t)
	var flare:=sin(PI*smoothstep(.0,.251,t))
	if a<.008:return
	# End on the near rim of the energy well in the standard solo framing.
	var river:=Vector2(-1049.,467.)
	var bend:=Vector2(-1052.,-136.)
	for i in 5:
		var v:=clampf(bolt-.073*i,0.,1.)
		var co:=origin.lerp(bend,v).lerp(bend.lerp(river,v),v)
		var slope:=(bend-origin).lerp(river-bend,v)
		var opacity:=a*(1.-.139*i)*smoothstep(.0,.125,v)*(1.-smoothstep(.428,.548,t))
		Art.streak(c,co,501.-35.*i,148.-13.*i,slope.angle(),.95*opacity,1 if hot or i<3 else 0)
		if i==0:
			_star(c,co,173.+105.*sin(PI*v),v*2.16,opacity)
	var ring:=sin(PI*smoothstep(.346,.548,t))
	if ring>.005:_star(c,river,190.+147.*ring,.49,a*ring)
	Art.streak(c,origin,681.,136.,-.09,a*flare,1)
	_star(c,origin,170.+165.*flare,-.41,a*flare)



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

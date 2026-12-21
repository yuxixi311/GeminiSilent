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
const WRIST_SILK := preload("res://gemini_silent/vfx_hd/hakimi_viaduct.png")
const DREAM := Rect2(630,658,615,579)
const SWIFT := Rect2(607,53,642,468)

# Match the forearm as it turns. The stage already sent hand_l plus
# the palm offset; the elbow is optional on standalone preview canvases.
static func _inscribe_axis(c:Node2D,wrist:Vector2) -> Vector2:
	var fallback:=Vector2(.88,.475).normalized()
	var stage:Object=c.get("owner_vfx")
	if not is_instance_valid(stage):return fallback
	var sprite:Object=stage.get("_spine_sprite")
	if not is_instance_valid(sprite) or not sprite.has_method("get_skeleton"):return fallback
	var rig:Object=sprite.call("get_skeleton")
	if not is_instance_valid(rig) or not rig.has_method("find_bone"):return fallback
	var elbow:Object=rig.call("find_bone","arm_l_forearm")
	if not is_instance_valid(elbow) or not elbow.has_method("local_to_world"):return fallback
	var at:Vector2=elbow.call("local_to_world",Vector2.ZERO)
	var span:=wrist-at
	if not span.is_finite() or span.x<12. or span.length_squared()>249.*249.:return fallback
	return span.normalized()


# Crop the single painted top leaf of PACKET. Its top edge catches first.
# The free end keeps moving, curls under the wrist and loses its highlight.
static var _inscribe_indices := PackedInt32Array([0,1,2,2,1,3,2,3,4,4,3,5,4,5,6,6,5,7,6,7,8,8,7,9,
	8,9,10,10,9,11,10,11,12,12,11,13,12,13,14,14,13,15,14,15,16,16,15,17])
static func _inscribe_leaf(c:Node2D,pin:Vector2,tilt:float,h:float,curl:float,fold:float,a:float) -> void:
	if a<.008:return
	var xy:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var dye:=PackedColorArray()
	xy.resize(18)
	uv.resize(18)
	dye.resize(18)
	var edge:=Vector2.from_angle(tilt)
	var down:=-edge.orthogonal()
	var texel:=Vector2.ONE/FOLIO.get_size()
	for j in 9:
		var u:=j*.125
		var wave:=sin(PI*u)
		var lip:=pin+h*(down*u*(1.-.56*fold)+edge*(wave*curl+.28*u*u*fold))
		var half:=edge*(h*.332*(1.-.18*curl*wave-.48*fold*u))
		var z:=j*2
		xy[z]=lip-half
		xy[z+1]=lip+half
		uv[z]=(PACKET.position+Vector2(116.,13.).lerp(Vector2(29.,315.),u))*texel
		uv[z+1]=(PACKET.position+Vector2(318.,40.).lerp(Vector2(233.,352.),u))*texel
		var shade:=1.-.27*fold*u+.15*wave*curl
		dye[z]=Color(shade,shade,1.,a)
		dye[z+1]=Color(shade,shade,shade,a)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_inscribe_indices,xy,dye,uv,PackedInt32Array(),PackedFloat32Array(),FOLIO.get_rid())


# One leaf per confirmed hand entry, on both tiers. No book or predicted
# draw. The older leaf slips up the arm as the next one reaches the palm.
static func _inscribe(c:Node2D,t:float,palm:Vector2,tier:int,draws:Array[float]) -> void:
	if draws.is_empty():return
	var end:=draws.size()-1
	while end>=0 and (not is_finite(draws[end]) or draws[end]<0. or draws[end]>t):end-=1
	if end<0:return
	var last:=t-draws[end]
	if last>=.716:return
	var wrist:=palm-Vector2(86.,-40.)
	var axis:=_inscribe_axis(c,wrist)
	var press:=smoothstep(.337,.477,last)
	var tuck:=smoothstep(.494,.705,last)
	var fade:=(1.-smoothstep(.55,.716,last))*(1.-smoothstep(1.69,1.85,t))
	var clasp:=wrist-axis*36.+Vector2(13.,44.)
	for i in end+1:
		var dt:=t-draws[i]
		if not is_finite(dt) or draws[i]<0. or dt<=0. or dt>1.12:continue
		var fly:=smoothstep(.0,.231,dt)
		var settle:=smoothstep(.181,.362,dt)
		var catch_up:=sin(PI*smoothstep(.126,.359,dt))
		# Each later catch pushes the stack once. A third callback must
		# not reset the first card back to the fingertip.
		var behind:=0.
		if i<end:
			if draws[i+1]-draws[i]>.52:continue
			behind=smoothstep(.078,.242,t-draws[i+1])
			if i+1<end:behind+=.42*smoothstep(.078,.242,t-draws[i+2])
		var grip:=wrist+Vector2(14.,23.)-axis*(14.*settle+89.*behind)
		grip=grip.lerp(clasp,press*.33+.67*tuck)
		var start:=Vector2(-600.,-209.-48.*(i%2))
		var pin:=start.bezier_interpolate(Vector2(-238.,-174.),grip+Vector2(161.,199.),grip,fly)
		var turn:=1.41*(1.-fly)-.54*fly+axis.angle()*.51*settle+.38*behind-.25*catch_up
		var curl:=.19*sin(PI*fly)-.225*catch_up+.12*press
		var span:=(269.-58.*settle-35.*press)*(1.-.69*tuck)
		var alpha:=fade*smoothstep(.002,.06,dt)*(1.-smoothstep(.954,1.12,dt))
		if tier>1 and fly<1.:
			Art.streak(c,pin+Vector2(-201.,39.),384.,49.,-.04-.59*fly,sin(PI*fly)*alpha*.81)
		_inscribe_leaf(c,pin,turn,span,curl,tuck,alpha)
	# Two short ends of the same silk draw tight across the stack.
	var bind:=smoothstep(.246,.454,last)
	if bind<=.002:return
	var lock:=sin(PI*smoothstep(.344,.603,last))
	var width:=(91.+115.*bind)*(1.-.54*tuck)
	for side:float in [-1.,1.]:
		var knot:=clasp+axis*side*width+Vector2(0.,25.*(1.-bind))
		var angle:=axis.angle()*.63+side*.42*(1.-bind)
		Art.image(c,WRIST_SILK,Rect2(3,726,1530,264),knot,Vector2(-side*width*1.27,132.-70.*tuck),angle,bind*fade,Vector2(.02,.5))
	_star(c,clasp,(91.+92.*lock)*(1.-.42*tuck),-.41+.54*bind,bind*fade)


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

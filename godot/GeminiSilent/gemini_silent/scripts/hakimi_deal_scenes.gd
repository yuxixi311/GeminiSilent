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


# Turn the same page over its leading corner before it drops beneath the wrist.
static func _toss(c:Node2D,t:float,palm:Vector2,tier:int) -> void:
	var a:=smoothstep(.0,.063,t)*(1.-smoothstep(.682,.883,t))
	if a<.008:return
	var vault:=smoothstep(.037,.725,t)
	var twist:=smoothstep(.18,.609,t)
	var roll:=smoothstep(.282,.524,t)
	var pivot:=palm+Vector2(77.+281.*sin(PI*vault)+66.*vault,-236.*sin(PI*vault)+203.*vault*vault)
	var angle:=-.52+TAU*twist+.82*vault
	var h:=254.+62.*sin(PI*vault)
	var hinge:=1.-absf(2.*roll-1.)
	peel(c,FOLIO if roll<.5 else LEAF,pivot,h,angle,hinge,.16*sin(TAU*twist),a,PACKET if roll<.5 else Rect2())
	var arc:=pivot+Vector2(0.,-.48*h).rotated(angle)
	_star(c,arc,92.+33.*sin(PI*vault),-angle*.57,a)
	if tier>1:
		_star(c,pivot*2.-arc,81.,angle,a*sin(PI*vault),true)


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
	var spread:=smoothstep(.0,.107,t)
	var dip:=smoothstep(.091,.302,t)
	var lift:=smoothstep(.268,.675,t)
	var f:=.43*smoothstep(-.037,.263,t)+.57*lift
	var tip:=Vector2(136.+629.*f,-176.-155.*spread+99.*dip-346.*lift)*z
	var span:=(397.+201.*spread-76.*lift)*z
	var ink:=smoothstep(.002,.06,t)*(1.-smoothstep(.49,.717,t))
	wings(c,MOTIF,SWIFT,tip,Vector2(span,span*.728),-.19+.37*dip-.68*lift,ink,t,true,1.)
	var skid:=smoothstep(.134,.261,t)*(1.-smoothstep(.32,.526,t))
	_star(c,Vector2(308.+116.*f,-124.)*z,116.*z,f*3.,skid*a,true)


static func _pocket(c:Node2D,t:float,palm:Vector2) -> void:
	var a:=smoothstep(.0,.061,t)*(1.-smoothstep(.65,.856,t))
	if a<.008:return
	var tuck:=smoothstep(.02,.374,t)
	var flick:=smoothstep(.31,.739,t)
	var grip:=palm+Vector2(114.,-29.)
	var corner:=grip+Vector2(-479.*(1.-tuck),182.*(1.-tuck)-94.*sin(PI*tuck))
	_inscribe_leaf(c,corner,.39-.92*tuck,246.-96.*tuck,.18*sin(tuck*PI),tuck*tuck,a*(1.-smoothstep(.286,.426,t)))
	var p:=grip+Vector2(318.*flick,112.+123.*flick-129.*sin(PI*flick))
	peel(c,LEAF,p,266.,-.42+1.81*flick,1.-sin(PI*flick),.19*cos(PI*flick),a*smoothstep(.28,.396,t))
	_star(c,grip,116.,tuck,sin(PI*smoothstep(.194,.532,t))*a)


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



# Brace at the forearm, then peel the back off beneath the native guard.
static func _fold(c:Node2D,t:float,palm:Vector2) -> void:
	var a:=smoothstep(.0,.059,t)*(1.-smoothstep(.665,.903,t))
	if a<.008:return
	var set_in:=smoothstep(.0,.193,t)
	var release:=smoothstep(.378,.82,t)
	var bend:=smoothstep(.085,.238,t)-smoothstep(.401,.68,t)
	var p:=palm+Vector2(62.+104.*set_in+194.*release,161.-184.*set_in+246.*release)
	var tilt:=.74-.96*set_in+1.32*release
	peel(c,LEAF,p,334.-52.*release,tilt,.59*(1.-set_in)+.91*release,-.22*bend+.11*release,a)
	_star(c,p+Vector2(-89.,-116.+238.*smoothstep(.124,.413,t)).rotated(tilt),120.,bend,a*bend,true)


# One sleeping memory. The three glints gather inside the folded wings.
static func _lull(c:Node2D,t:float,palm:Vector2,tier:int) -> void:
	var a:=smoothstep(.012,.094,t)*(1.-smoothstep(.763,.982,t))
	if a<.008:return
	var rise:=smoothstep(.026,.234,t)
	var close:=smoothstep(.503,.788,t)
	var p:=palm.lerp(Vector2(565.,-374.),rise)+Vector2(-136.,86.)*close
	wings(c,MOTIF,DREAM,p,Vector2(689.,520.),-.14+.17*rise-.19*close,a,t,false,.14+.86*rise-.95*close)
	peel(c,LEAF,p+Vector2(0.,121.-75.*close),226.,-.15+.22*rise,.92*close,.15*close,a)
	for i in 3:
		var k:=float(i)-1.
		var glow:=smoothstep(.144+.045*i,.311+.045*i,t)
		var ray:=Vector2(180.*k,61.*absf(k)-72.)
		_star(c,p+ray*(1.-close)+Vector2(0.,46.*close),91.+28.*close,.52*k+close,a*glow*(1.-absf(k)*close),i!=1 and tier>1)


const X := 14
const Y := 12
static var _wing_index := PackedInt32Array()


# A moth closes around the crease between the two wings, with the lower
# lobes lagging. A swallow hinges above its breast and trails two ribbons.
static func wings(c:Node2D,tex:Texture2D,src:Rect2,p:Vector2,size:Vector2,angle:float,a:float,t:float,swallow:bool,open:float) -> void:
	if a<.008:return
	if _wing_index.is_empty():
		_wing_index.resize(X*Y*6)
		for j in Y:
			for i in X:
				var row:=j*(X+1)+i
				var n:=(j*X+i)*6
				_wing_index[n]=row
				_wing_index[n+1]=row+1
				_wing_index[n+2]=row+X+1
				_wing_index[n+3]=row+X+1
				_wing_index[n+4]=row+1
				_wing_index[n+5]=row+X+2
	var xy:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var dye:=PackedColorArray()
	xy.resize((X+1)*(Y+1))
	uv.resize(xy.size())
	dye.resize(xy.size())
	var origin:=src.position/tex.get_size()
	var extent:=src.size/tex.get_size()
	var phase:=t*23.7
	for j in Y+1:
		var v:=float(j)/Y
		var lobe:=smoothstep(.33,.87,v)
		var tail_a:=sin(phase-4.7*v)
		var beat:=sin(phase-1.72*lobe)
		for i in X+1:
			var u:=float(i)/X
			var f:=Vector2(u,v)
			var q:=f-Vector2(.5,.5)
			var shade:=1.
			if swallow:
				# The nose and star stay rigid. The trailing wing has a
				# later downstroke; only the streaming tips oscillate below.
				var lift:=1.-smoothstep(.12,.625,v)
				var lag:=sin(phase-2.2*(1.-u))
				var force:=lift*(.48+.49*lag)
				var tail:=(1.-smoothstep(.0,.54,u))*smoothstep(.27,.58,v)
				q.y+=force*.276+tail*.077*tail_a
				q.x+=lift*.106*lag-.046*tail*cos(phase+v*2.)
				shade=1.-.19*force
			else:
				var side:=u*2.-1.
				var bend:=.5+.5*(beat if side<0. else sin(phase-.39-1.72*lobe))
				var tip:=absf(side)
				q.x*=.155+open*(.83-.31*bend*tip)
				q.y+=tip*(.143*(1.-open)+.108*bend-.067*open)
				q.x+=.074*tail_a*lobe*tip
				shade=1.-tip*(.28*(1.-open)+.145*bend)
			var k:=j*(X+1)+i
			xy[k]=p+(q*size).rotated(angle)
			uv[k]=origin+f*extent
			dye[k]=Color(shade,shade,lerpf(shade,1.,.53),a)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_wing_index,xy,dye,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())


# Fold a dark back away from its held corner. The far edge carries the
# rotation through the release rather than shrinking a complete icon.
static func peel(c:Node2D,tex:Texture2D,p:Vector2,h:float,angle:float,fold:float,bend:float,a:float,face:=Rect2()) -> void:
	if a<.008:return
	var xy:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var dye:=PackedColorArray()
	var edge:=Vector2.from_angle(angle)
	var down:=-edge.orthogonal()
	for i in 9:
		var v:=float(i)*.125
		var center:=p+h*(down*(v-.5)+edge*(sin(PI*v)*bend+.13*fold*v*v))
		var half:=edge*(.342*h*(1.-.89*fold*(.74+.26*v)))
		var shade:=1.-.38*fold*v
		xy.append(center-half)
		xy.append(center+half)
		if face.size.x>0.:
			uv.append((face.position+Vector2(116.,13.).lerp(Vector2(29.,315.),v))/tex.get_size())
			uv.append((face.position+Vector2(318.,40.).lerp(Vector2(233.,352.),v))/tex.get_size())
		else:
			uv.append(Vector2(0.,v))
			uv.append(Vector2(1.,v))
		dye.append(Color(shade,shade,1.,a))
		dye.append(Color(shade,shade,shade,a))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_paper_index,xy,dye,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())


static var _paper_index:=PackedInt32Array([0,1,2,2,1,3,2,3,4,4,3,5,4,5,6,6,5,7,6,7,8,8,7,9,
	8,9,10,10,9,11,10,11,12,12,11,13,12,13,14,14,13,15,14,15,16,16,15,17])


# Spin the painted enamel face inside its own rigid ring. Rotate the
# hands together, return to the atlas orientation before fading away.
static func watch(c:Node2D,rect:Rect2,p:Vector2,width:float,angle:float,spin:float,a:float) -> void:
	if a<.008:return
	var pivot:=Vector2(.507,.569)
	var scale:=width/rect.size.x
	Art.image(c,Art.VIOLET,rect,p,rect.size*scale,angle,a,pivot)
	if a<.76 or absf(spin)<.001:return
	var center:=rect.position+rect.size*pivot
	var xy:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var texel:=Vector2.ONE/Art.VIOLET.get_size()
	for i in 36:
		var ray:=Vector2.from_angle(TAU*i/36.)*123.
		xy.append(p+ray.rotated(angle+spin)*scale)
		uv.append((center+ray)*texel)
	c.draw_polygon(xy,PackedColorArray([Color.WHITE]),uv,Art.VIOLET)

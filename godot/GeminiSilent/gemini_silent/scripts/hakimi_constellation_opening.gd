extends RefCounted

## Card openings and pose-timed cues. The three sky meshes remain class-level.

const Wardrobe := preload("res://gemini_silent/scripts/hakimi_constellation_wardrobe.gd")
const Paint := preload("res://gemini_silent/scripts/hakimi_constellation_paint.gd")
const State := preload("res://gemini_silent/scripts/hakimi_constellation_state.gd")
var _frame: State
var _painter: Paint
var _wardrobe: Wardrobe


func _init(frame_in: State, painter_in: Paint, wardrobe_in: Wardrobe) -> void:
	_frame = frame_in
	_painter = painter_in
	_wardrobe = wardrobe_in

const FLOURISH:=["wraith_form","serpent_form","phantom_blades","panache"]
const PETAL := preload("res://gemini_silent/vfx_hd/vfx_hd_08b_rose_petal.png")
var _cast_serial:=0
var _has_ink_fan := false


func cast_card(card_id:String,ink_fan:bool=false) -> void:
	var key:=card_id.strip_edges().to_lower()
	if not _frame.openings.has(key):return
	_frame._cast=key
	_has_ink_fan=ink_fan and key=="fan_of_knives"
	_frame._cast_age=0.
	_frame._cast_len=.96 if key in FLOURISH else .69
	if key=="accelerant":_frame._cast_len=1.03
	if key=="serpent_form" and not _frame._packed_party():
		_frame._cast_len=1.34
		_frame._reprise=_frame._lit(key)>.35
	_cast_serial+=1
	for j in _frame._notes.keys():
		if not _frame._notes[j][1] and _frame._corresponds(_frame._notes[j][2]):
			_frame._notes.erase(j)
	if _frame._trace_gesture:
		print("[Cadence] ms=",Time.get_ticks_msec()," cast=",_frame._cast," serial=",_cast_serial," rear=",snappedf(_frame._rear,.1)," front=",snappedf(_frame._ahead,.1))


# With the full combat layer active the stage picks up the same motif after this
# first flourish. Remain readable even if combat effects are turned off.
func _draw_silver_cast(which:String, origin:Vector2, zoom:float, weight:float) -> void:
	var phase:=clampf(_frame._cast_age/.44,0.,1.)
	if phase>=1.:
		return
	var bloom:=smoothstep(.012,.3,phase)
	var settle:=smoothstep(.77,1.,phase)
	var turn:=bloom*(1.-settle)
	var reach:=sin(PI*phase)
	var opacity:=weight*(1.-smoothstep(.79,1.,phase))
	var pivot:=_wardrobe._pleat(.49) if _frame._ribbon>.01 else origin
	pivot.x=minf(-107.,pivot.x)
	var show:=origin.lerp(pivot,.12)
	var is_mirror:=which=="phantom_blades"
	var is_cycle:=which=="infinite_blades"
	var count:=2 if is_cycle else 3
	for i in count:
		var k:=i-(count-1.)*.5
		var f:=phase*TAU+.35*k
		var delta:=.56 if is_mirror else .44
		var fan:=-1.28+k*delta*turn-.39*settle+.13*sin(f)
		var tip:=show+Vector2(-53.*reach,-k*35.*turn)
		var length_px:=119. if is_mirror else 96.
		if is_cycle:
			fan=-1.49+sin(f)*k*.97
			tip=show+Vector2(-31.*reach+24.*cos(f)*k,k*(46.+sin(f)*15.)*turn)
			length_px=104.
		var point:=pivot.lerp(tip,turn)
		if is_mirror:
			var end:=point+Vector2(0.,-length_px*.55*zoom*turn).rotated(fan)
			_painter._stroke(point+Vector2(7.,4.),point.lerp(end,.54)+Vector2(0.,5.*k),end,4.,Wardrobe.IRIS,Wardrobe.ICE,.53*opacity)
		_painter._silver_at(point,length_px*zoom*(.63+.37*turn),fan,sin(f-.74),opacity*(.82 if k!=0 else .97))
	if is_mirror:
		_painter._swatch(1,pivot+Vector2(-27.*reach,7.),Vector2(86.,58.)*zoom,-2.61+.18*turn,opacity*.62)

# One-shot surface pass. The equipped knife case, proc counters and
# on-benefit reactions keep their own ownership and clocks.
const FirstSteel38 := preload("res://gemini_silent/scripts/hakimi_relics.gd")


# A paper pattern hinged over the palm. Only the upper corner turns over;
# the reverse is a crop of the illuminated leaf, not another card grant.
func _fold_plan40(layer:Node2D,t:float,a:float,size:float,room:float) -> void:
	var open:=smoothstep(.02,.29,t)
	var crease:=smoothstep(.235,.56,t)
	var release:=smoothstep(.69,.991,t)
	var spread:=open*(1.-release)
	var z:=size*(.76+.24*room)
	var wrist:=Vector2(clampf(_frame._hand.x,18.,107.*room),clampf(_frame._hand.y,-164.,-90.))
	var pin:=wrist+Vector2(12.+32.*room*spread,12.+14.*release)
	var center:=pin+Vector2(22.,-6.)*z
	center.y=maxf(center.y,_frame._eyes.y+115.*z)
	var angle:=-.50+.71*open-.73*release
	var wide:=42.*z*(.18+.82*spread)
	var tall:=60.*z
	var fold:=38.*z
	var tip:=Vector2(wide,-tall)
	var top:=tip-Vector2(fold,0.)
	var right:=tip+Vector2(0.,fold)
	var shade:=Color(.90,.93,1.,a)
	var cut:=clampf(fold/(wide*2.),.0,.97)
	top.x=wide*(1.-2.*cut)
	var outline:=PackedVector2Array([Vector2(-wide,-tall),top,right,Vector2(wide,tall),Vector2(-wide,tall)])
	var tex:=PackedVector2Array([Vector2.ZERO,Vector2(1.-cut,0.),Vector2(1.,fold/(2.*tall)),Vector2.ONE,Vector2.DOWN])
	layer.draw_set_transform(center,angle)
	layer.draw_polygon(outline,PackedColorArray([shade]),tex,Wardrobe.LEAF)
	var corner:=tip.lerp(Vector2(top.x,right.y),crease)
	if absf((right-top).cross(corner-top))>2.:
		var flap:=PackedVector2Array([top,corner,right])
		if crease<.5:
			layer.draw_polygon(flap,PackedColorArray([shade]),PackedVector2Array([tex[1],Vector2.RIGHT,tex[2]]),Wardrobe.LEAF)
		else:
			var uv:=PackedVector2Array()
			for point:Vector2 in [Vector2(988.,865.),Vector2(951.,1002.),Vector2(1133.,903.)]:
				uv.append(point/Paint.FOLIO.get_size())
			layer.draw_polygon(flap,PackedColorArray([Color(1.,.96,.91,a)]),uv,Paint.FOLIO)
	layer.draw_set_transform(Vector2.ZERO)
	var along:=smoothstep(.376,.69,t)
	var press:=center+top.lerp(right,along).rotated(angle)
	var mark:=a*smoothstep(.23,.44,t)*(1.-release)
	_painter._ink(layer,6,press,36.*z,angle+.41*along,mark)
	if along>.025:
		var line:=(right-top).rotated(angle)*along
		FirstSteel38.streak(layer,press-line*.5,line.length(),6.*z,line.angle(),mark*.87,1)


func _intro38(layer:Node2D) -> void:
	if not _frame._posed or _frame._cue_only or not _frame._on_hand38():return
	var t := clampf(_frame._cast_age/_frame._cast_len,0.,1.)
	var a := smoothstep(.0,.091,t)*(1.-smoothstep(.707,.994,t))*_frame._fade
	if a<.006:return
	# This is an opening only. The idle gear and actual turn-start benefits
	# still use their own hooks. Route the hand-off above the character.
	var left_room := 1. if _frame._rear<=0. else clampf((_frame._rear-95.)/185.,.36,1.)
	var right_room := 1. if _frame._ahead<=0. else clampf((_frame._ahead-95.)/185.,.36,1.)
	var size := .76 if _frame._packed_party() else 1.
	if _frame._cast=="master_planner":
		_fold_plan40(layer,t,a,size,right_room)
		return
	if _frame._cast=="tools_of_the_trade":
		# A single card turns at the hands. Separate the dark intake from
		# the light reverse without showing an immediate draw or discard.
		var intake := smoothstep(.03,.495,t)
		var send := smoothstep(.475,.91,t)
		var flip := smoothstep(.4,.576,t)
		var seat := Vector2(27.,-89.).lerp(_frame._hand,.28)
		seat.y = maxf(seat.y,_frame._eyes.y+84.)
		var port := Vector2(-192.*left_room,-72.)
		var exit_at := Vector2(189.*right_room,-58.)
		var take := port.lerp(seat,intake)-Vector2(0.,29.*sin(PI*intake))
		var release := seat.lerp(exit_at,send)-Vector2(0.,23.*sin(PI*send))
		var here := take.lerp(release,flip)
		var width := .15+.85*absf(cos(PI*flip))
		var lean := -.85*(1.-intake)+.71*send
		_painter._g24_flow(layer,port,port+Vector2(13.,-53.),seat-Vector2(48.,0.),take,9.,Wardrobe.IRIS,Wardrobe.ICE,a*(1.-flip)*.78,intake)
		_painter._g24_flow(layer,seat,seat+Vector2(31.,-26.),exit_at-Vector2(44.,18.),release,8.,Paint.PEARL,Wardrobe.ROSE,a*flip*(1.-send),send)
		_painter._stamp(layer,Wardrobe.LEAF,here,Vector2(75.*width,100.)*size,lean,a*(1.-flip))
		_painter._ink(layer,8,here,(104.-39.*send)*size,lean,a*flip)
		_painter._ink(layer,6,here,22.+27.*(1.-width),lean,a*.86)
		return
	if _frame._cast=="infinite_blades":
		# A paired engraving winds out from one scabbard, rolls past the
		# far turn and feeds back in. Keep the mouth below the rig beam.
		var socket:=_wardrobe._hip_socket()+Vector2(0.,9.)
		var wake:=smoothstep(.01,.246,t)*(1.-smoothstep(.63,.95,t))
		for i in 2:
			var side:=-1. if i==0 else 1.
			var room:=left_room if i==0 else right_room
			var phase:=t-.062*i
			var draw_out:=smoothstep(.0,.364,phase)
			var seat:=smoothstep(.461,.869,phase)
			var bloom:=draw_out*(1.-seat)
			var sweep:=smoothstep(.076,.799,phase)
			var grip:=socket+Vector2(side*(16.+150.*bloom)*room,(-19.+90.*sweep)*bloom)*size
			grip.y=clampf(grip.y,_frame._eyes.y+75.,-42.)
			var mouth:=socket+Vector2(side*8.,-4.)*size
			var root:=grip.lerp(mouth,.05)
			var metal:=mouth-root
			var ink:=a*smoothstep(.012,.173,phase)*(1.-smoothstep(.664,.878,phase))
			if metal.length()<7. or ink<.005:continue
			var ripple:=sin(PI*sweep)
			var return_at:=mouth+Vector2(side*97.*room,-79.+32.*sweep)*size
			return_at.y=maxf(return_at.y,_frame._eyes.y+57.)
			_painter._g24_flow(layer,mouth,return_at,grip+Vector2(0.,-45.*size),grip,5.6*size,Wardrobe.IRIS,Wardrobe.ICE if i==0 else Wardrobe.GOLD,ink*.77,sweep)
			var blade_len:=metal.length()/.86
			var breadth:=(29.+37.*bloom)*(1.-.36*ripple)*size
			var rect:=Rect2(809. if i==0 else 1180.,1.,341.,1019.*(.24+.76*bloom))
			FirstSteel38.image(layer,FirstSteel38.FORGE,rect,root,Vector2(breadth,blade_len),metal.angle()-PI*.5,ink,Vector2(.5,.14))
			var point:=root.lerp(mouth,smoothstep(.31,.75,phase))
			_painter._ink(layer,7-i,point,(28.+14.*ripple)*size,.13+side*sweep,ink*.93)
		var close:=smoothstep(.59,.878,t)
		FirstSteel38.streak(layer,socket,83.-41.*close,12.,-.23,a*close,1)
		_painter._ink(layer,6,socket,22.+22.*close,.3,a*(1.-.63*wake))
		return
	if not _frame._holds_edge[0]:return
	var hilt:Vector2 = _frame._steel[0]
	var tip:Vector2 = _frame._steel[1]
	var axis := tip-hilt
	var length_px := axis.length()
	if not hilt.is_finite() or not axis.is_finite() or length_px<5. or length_px>119.:return
	if Geometry2D.get_closest_point_to_segment(_frame._eyes,hilt,tip).distance_to(_frame._eyes)<39.:return
	var space := size*(.66+.34*right_room)
	if _frame._cast=="accuracy":
		_focus39(layer,hilt,tip,t,a,space)
	elif _frame._cast=="phantom_blades":
		# Stagger both the peel and its reversal. No separate handles,
		# projectiles or hit marks: the steel never leaves the hand.
		_peel39(layer,hilt,tip,t,a,space,1)
		_peel39(layer,hilt,tip,t,a,space,0)


# Two painted bevels bend inward as the wrist levels, then a single
# warm glint travels along the physical blade and holds at the point.
func _focus39(layer:Node2D,hilt:Vector2,tip:Vector2,t:float,a:float,space:float) -> void:
	var axis := tip-hilt
	var along := axis.normalized()
	var normal := along.orthogonal()
	var gather := smoothstep(.044,.574,t)
	var track := smoothstep(.21,.648,t)
	var flare := smoothstep(.47,.65,t)*(1.-smoothstep(.755,.932,t))
	var settle := smoothstep(.72,.976,t)
	var p := hilt.lerp(tip,track)
	var origin := hilt.lerp(tip,.16+.65*settle)
	var width := (1.-gather)*space
	if gather<.998:
		for j in 2:
			var sign_side := 1. if j==0 else -1.
			var tail := tip+along*(70.-13.*j)*width+normal*(79.+5.*j)*width*sign_side
			tail.y = minf(tail.y,-61.)
			if Geometry2D.get_closest_point_to_segment(_frame._eyes,tail,p).distance_to(_frame._eyes)<42.:continue
			var path := p-tail
			var reach := path.length()
			if reach<4.:continue
			var focus := a*(1.-gather*gather)
			FirstSteel38.streak(layer,(tail+p)*.5,reach*1.19,31.*space+4.,path.angle(),focus*.78,2)
			FirstSteel38.streak(layer,(tail+p)*.5,reach*1.14,18.*space+4.,path.angle(),focus,1-j,j==1)
			_painter._ink(layer,6+j,tail,space*(36.+22.*gather),path.angle(),focus)
	# A narrow plum underpaint separates the real bevel from the purple cast light.
	var stroke := origin.lerp(tip,.5)
	var span := origin.distance_to(tip)
	FirstSteel38.streak(layer,stroke,span+16.,16.,axis.angle(),a*.83,2)
	FirstSteel38.streak(layer,stroke,span+8.,8.+7.*track,axis.angle(),a,1)
	var diameter := (40.+23.*track+51.*flare-25.*settle)*space
	var gleam := p+along*(3.*flare)
	_painter._ink(layer,6,gleam,diameter,.14+axis.angle()-.33*track,a,Color(1.19,1.08,.9))
	if flare>.005:
		# Use the painted silver edge as a brief transverse reflection.
		var sweep := normal.rotated(.27)
		FirstSteel38.streak(layer,tip,diameter*1.11,8.5,sweep.angle(),flare*a*.94,0)


# The two reflections are strips of the existing engraved blade. The
# tip pulls away first, the middle bows and the heel follows. On return
# the exposed surface closes from the heel, travelling up the engraving.
func _peel39(layer:Node2D,hilt:Vector2,tip:Vector2,t:float,a:float,space:float,j:int) -> void:
	var phase := t-.101*j
	if phase<=.043 or phase>=.898:return
	var release := smoothstep(.052,.323,phase)
	var follow := smoothstep(.143,.424,phase)
	var retract := smoothstep(.536,.891,phase)
	var spread := release*(1.-retract)
	var weight := a*smoothstep(.048,.179,phase)*(1.-smoothstep(.685,.894,phase))
	if weight<.009:return
	# The heel stays against the grip. Open the two reflections like
	# shears around the actual edge, with the lower tip clear of the lake.
	var side_y := -1. if j==0 else 1.
	var heel := hilt+Vector2(17.,side_y*8.)*space*follow*(1.-retract)
	var far_end := hilt+Vector2(191.-15.*j, -103. if j==0 else 48.)*space
	far_end.y = clampf(far_end.y,_frame._eyes.y+19.,-87.)
	var peak := tip.lerp(far_end,spread)
	var heel_glow := smoothstep(.14,.38,phase)*(1.-retract)
	var edge := peak-heel
	var span := edge.length()
	if span<8. or Geometry2D.get_closest_point_to_segment(_frame._eyes,heel,peak).distance_to(_frame._eyes)<43.:return
	var side := edge.orthogonal()/span
	var bow := (release-follow-1.12*retract*(1.-retract))*space*(18.+4.*j)
	var breadth := (11.+17.*spread)*space
	var cut := .83*retract*retract
	var n := 9 if _frame._high else 6
	var verts := PackedVector2Array()
	var ink := PackedColorArray()
	var uv := PackedVector2Array()
	var sheet := FirstSteel38.FORGE.get_size()
	var tint := Color(.77,1.19,1.37) if j==0 else Color(1.19,.94,1.05)
	var shade := Color(.45,.44,.84) if j==0 else Color(.65,.42,.61)
	var crop_x := 979. if j==0 else 1350.
	# One bearing glints as each separated bevel reaches full length.
	if heel_glow>.03:
		FirstSteel38.streak(layer,heel.lerp(peak,.48),span*1.12,breadth*1.59,edge.angle(),weight*heel_glow*.85,2)
		_painter._ink(layer,6+j,heel,space*(33.+15.*heel_glow),edge.angle(),weight*heel_glow)
	var glint := smoothstep(.192,.55,phase)
	verts.resize(3*(n+1))
	ink.resize(verts.size())
	uv.resize(verts.size())
	for i in n+1:
		var u := lerpf(cut,1.,float(i)/n)
		var center := heel+edge*u+side*(bow*4.*u*(1.-u))
		var z := clampf(1.-absf(glint-u)*3.7,0.,1.)
		var wash := weight*(.44+.56*smoothstep(cut,cut+.24,u))
		var ridge := tint.lerp(Color(1.55,1.52,1.4),z*z)
		var k := i*3
		verts[k] = center-side*breadth
		verts[k+1] = center
		verts[k+2] = center+side*breadth
		ink[k] = Color(shade,wash*.63)
		ink[k+1] = Color(ridge,wash)
		ink[k+2] = Color(tint,wash*.78)
		var v := lerpf(342.,1007.,u)
		uv[k] = Vector2(crop_x-97.,v)/sheet
		uv[k+1] = Vector2(crop_x,v)/sheet
		uv[k+2] = Vector2(crop_x+97.,v)/sheet
	RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(),_painter._grid_index(n,2),verts,ink,uv,PackedInt32Array(),PackedFloat32Array(),FirstSteel38.FORGE.get_rid())
	if spread>.17:
		var mark := heel+edge*glint+side*(bow*4.*glint*(1.-glint))
		_painter._ink(layer,7,mark,(17.+14.*spread)*space,edge.angle(),weight*spread*.89)


func _opening() -> void:
	if _frame._on_hand38():
		if not is_instance_valid(_painter.front_canvas) or not _painter.front_canvas.visible:_intro38(_painter.back_canvas)
		return
	if _frame._cast.is_empty():return
	var t:=clampf(_frame._cast_age/_frame._cast_len,0.,1.)
	var a:=smoothstep(0.,.136,t)*(1.-smoothstep(.57,1.,t))*_frame._fade
	if a<.003:return
	var sweep:=smoothstep(.055,.82,t)
	var fall:=smoothstep(.43,.978,t)
	var arc:=sin(PI*t)
	var z:=.59+.41*_frame._room
	var key:String=_frame.openings[_frame._cast]
	var family:=_frame._family(key)
	var spot:=_wardrobe._focus(family)
	var p:=Vector2(-183.*z,-171.)+Vector2(0.,-13.*arc)
	if family==2 or family==3:
		if _frame._major[family]>.02:p=p.lerp(spot,fall)
	elif family>=4:p=Vector2(-166.*z,-216.-15.*arc).lerp(spot,fall)
	elif family==0 and _frame._chart>.08:p=p.lerp(spot,fall)
	var water:=Vector2(-114.*z,-35.)
	if _frame._packed_party():
		z=lerpf(.32,.61,_frame._side_span())
		p=Vector2(-44.,-93.-4.*arc).lerp(Vector2(154.,-140.-16.*arc),_frame._side_span())
		if family>=2:
			if _frame._packed_above():
				# Let the signal travel along the cloth and bypass the eye line.
				p=Vector2(-54.,-162.).bezier_interpolate(Vector2(-81.,-205.),Vector2(-83.,-307.),spot,fall)
			else:p=p.lerp(spot,fall*.72)
		water=Vector2(41.+72.*_frame._side_span(),-33.)
	var silk:=Color("b6a6ee")
	var quiet:=Color("dce2ff")
	match _frame._cast:
		"wraith_form":
			# The mantle slips off the shoulder and leaves a cold seam behind it.
			var c:=p+Vector2(37.-65.*sweep,46.-67.*arc)
			_painter._stamp(_painter.back_canvas,Wardrobe.MANTLE,c,Vector2(-267.,202.)*z*(.61+.39*arc),-.45+.71*sweep,.82*a,quiet)
			_painter._stroke(c-Vector2(77.,-12.),c+Vector2(0.,-64.),_frame._root,5.,Wardrobe.IRIS,Wardrobe.ICE,a*.9)
			_painter._swatch(1,c+Vector2(-39.,5.-48.*sweep),Vector2(175.,118.)*z,-.89,a)
		"serpent_form":
			# Solo uses the real guardian mesh from first glimmer to idle.
			if not _frame._packed_party():return
			for i in 3:
				var q:=clampf((t-.08*i)*1.29,0.,1.)
				var h:=sin(PI*q)
				var coils:=0.76+0.24*h
				var c:=Vector2((-176.+(i-1)*57.+14.*cos(TAU*q+i))*z,-71.-103.*h-18.*i)
				_painter._stamp(_painter.back_canvas,[Wardrobe.SERP_L,Wardrobe.SERP_M,Wardrobe.SERP_R][i],c,Vector2(141.,150.+107.*h)*z,.23*(i-1)-.18*sin(TAU*q),a*h*coils,Color(1.17,1.12,1.19))
			_painter._stroke(water-Vector2(100.,0.),water-Vector2(38.,39.*arc),_frame._boot,6.,Wardrobe.IRIS,Wardrobe.ICE,a)
		"panache":
			# Five petals open from the mast, one for each card in the counter.
			for i in 5:
				var r:=-2.89+.676*i+.28*sweep
				var petal:=smoothstep(.0,.4,t-.049*i)
				var tip:=p+Vector2(105.*arc*z*petal,0.).rotated(r)
				_painter._stroke(p,p.lerp(tip,.66)+Vector2(0.,22.),tip,4.4,Wardrobe.ROSE,Wardrobe.GOLD,a)
				_painter._stamp(_painter.back_canvas,PETAL,tip,Vector2(30.,30.)*z,r+.8,a*.69,Color("fcc6e7"))
				_painter._star(tip,8.,Paint.PEARL,a,r)
			_painter._swatch(0,p,Vector2(117.,127.)*z,t*.97,a)
		"tracking":
			# Pick up a trail at her heel; sight along it. No target has
			# been marked yet and no enemy-side debuff is drawn.
			var reach:=131.*z
			var nose:=_frame._instep+Vector2(8.,-11.)
			for i in 3:
				var when:=smoothstep(.05+.13*i,.29+.13*i,t)
				var tip:=nose+Vector2((.29+.37*i)*reach,-11.-26.*(i%2))
				var tail:=tip-Vector2(56.*z,1.)
				_painter._stroke(tail,tail+Vector2(22.,-11.),tip,5.8*z,Wardrobe.ICE,Wardrobe.GOLD,a*when)
				_painter._stamp(_painter.back_canvas,Wardrobe.THORN,tip,Vector2(20.,38.)*z,1.17,a*when)
			var eye:=nose+Vector2(reach*sweep,-23.-85.*sweep)
			var sharpen:=smoothstep(.27,.71,t)
			for d:float in [-1.,1.]:
				var offset:=Vector2(0.,d*(38.-31.*sharpen)*z)
				_painter._stroke(eye-Vector2(51.,0.)*z,eye+2.*offset,eye+Vector2(51.,0.)*z,5.*z,Wardrobe.ROSE,Paint.PEARL,a*sharpen)
			_painter._star(eye,15.*z,Wardrobe.GOLD,a,.44*fall)
		"well_laid_plans":
			var shelf:=_frame._opening_anchor(p,z)
			var open:=smoothstep(.06,.33,t)*(1.-smoothstep(.53,.89,t))
			for i in 2:
				var k:=float(i)*2.-1.
				var tip:=shelf+Vector2(k*(4.+31.*open),k*7.-21.*open)*z
				_painter._stamp(_painter.back_canvas,Wardrobe.LEAF,tip,Vector2(54.,83.)*z,k*.55*open-.12,a,quiet if i==0 else Paint.PEARL)
				_painter._stroke(tip+Vector2(k*9.,20.),tip+Vector2(-k*5.,44.),shelf+Vector2(k*13.,55.-8.*open),4.,Wardrobe.ROSE,Wardrobe.GOLD,a)
			_painter._star(shelf+Vector2(0.,27.),12.,Wardrobe.GOLD,a*fall,.76)
		"abrasive":
			_painter._stamp(_painter.back_canvas,Wardrobe.BRIAR,water-Vector2(0.,19.*arc),Vector2(119.,44.)*z,-.21*arc,a,quiet)
			for i in 3:
				_painter._stamp(_painter.back_canvas,Wardrobe.THORN,water+Vector2(31.*(i-1),-15.-19.*arc),Vector2(12.,27.)*z,.32*(i-1),a)
		"afterimage":
			for i in 3:
				var echo:=Vector2(-92.-(16.+21.*arc)*i,-94.+11.*i)
				_painter._stamp(_painter.back_canvas,Wardrobe.MANTLE,echo,Vector2(70.,58.),-.23,a*(.81-.19*i),Color("edb2fc"))
		"sneaky":
			# Tuck the mask into the hem towards the seated ally.
			var side := -1. if _frame._rear>0. or _frame._ahead<=0. else 1.
			var tuck := smoothstep(.06,.79,t)
			var pt := Vector2(side*(132.-59.*tuck)*z,-131.+76.*tuck)
			_painter._stamp(_painter.back_canvas,Wardrobe.MANTLE,pt,Vector2(-side*142.,85.)*z,side*(.13+.56*tuck),a*.79,quiet)
			_painter._stamp(_painter.back_canvas,Wardrobe.GAZE,pt+Vector2(0.,-27.+23.*tuck),Vector2(107.,63.-52.*tuck)*z,side*.26,a*(1.-tuck))
		"footwork":
			_painter._stamp(_painter.back_canvas,Wardrobe.WIND,water+Vector2(72.*sweep-26.,8.-14.*arc),Vector2(126.,27.),-.14,a,quiet)
			_painter._stroke(water-Vector2(52.,-3.),water+Vector2(9.,14.),_frame._instep,3.,Wardrobe.ICE,Wardrobe.IRIS,a)
		"speedster":
			for j in 3:
				var lead:=water+Vector2(79.*sweep-19.*j,4.-13.*j)
				_painter._stroke(lead-Vector2(92.,-12.),lead-Vector2(36.,0.),lead,5.-.7*j,Wardrobe.IRIS,Paint.PEARL,a)
				_painter._star(lead,5.,Wardrobe.ICE,a,.3)
		"envenom":
			var lip:=_frame._opening_anchor(p,z)+Vector2(0.,13.)
			var sink:=smoothstep(.12,.5,t)
			var hit:=smoothstep(.47,.66,t)
			var drop:=lip+Vector2(-19.+19.*sink,-91.+91.*sink*sink)*z
			_painter._stroke(drop-Vector2(5.,30.),drop-Vector2(2.,14.),drop,4.,Wardrobe.ICE,Wardrobe.EMERALD,a*(1.-hit))
			_painter._stamp(_painter.back_canvas,Wardrobe.DROPLET,drop,Vector2(41.+24.*hit,61.-45.*hit)*z,-.14+.14*sink,a*(1.-hit),Color("b6ffe3"))
			_painter._swatch(2,lip,Vector2(121.,57.)*z*(.5+.5*hit),.04,a*hit)
			for k in [-1.,1.]:
				var crest:=lip+Vector2(k*51.*hit,-32.*sin(PI*hit*.83))*z
				_painter._stroke(lip,lip+Vector2(k*24.,12.),crest,4.,Wardrobe.EMERALD,Paint.PEARL,a*hit)
				_painter._star(crest,7.,Wardrobe.EMERALD,a*hit,.34)
		"accelerant":
			# The two reservoirs share a waist. Prime the lower one when
			# played; only a confirmed extra poison tick runs it backwards.
			var core:=_frame._opening_anchor(p,z)
			var flip:=smoothstep(.12,.66,t)
			if not _frame._packed_party():
				# The palm carries the glass. Keep the wider spinning silhouette outside the face.
				var palm:=_frame._hand+Vector2(23.+16.*arc,-29.-21.*arc)
				palm.x=maxf(palm.x,_frame._eyes.x+98.)
				var dock:=smoothstep(.664,.986,t)
				var low:=maxf(_frame._eyes.y+105.,palm.y+22.)
				core=palm.bezier_interpolate(Vector2(palm.x,low),Vector2(spot.x,low),spot,dock)
			var tilt:=PI*flip-.17*(1.-flip)+.13*sin(TAU*flip)
			var lip:=core+Vector2(0.,31.)*z
			var fork:=core+Vector2(0.,-14.)*z
			var rise:=smoothstep(.024,.327,t)
			# Wind one bead round each side of the same hourglass and
			# catch both in the lower bowl. Reflux belongs to on_benefit.
			_painter._g32_glass(_painter.back_canvas,core,Vector2(112.,123.)*z,tilt,a,0.)
			var bead:=lip.lerp(fork,rise)
			_painter._stamp(_painter.back_canvas,Wardrobe.DROPLET,bead,Vector2(47.,53.)*z,PI,a*(1.-smoothstep(.27,.361,t)),Color("ffd494"))
			for sign_x:float in [-1.,1.]:
				var delay:=.046 if sign_x>0. else .0
				var run:=smoothstep(.233,.789,t-delay)
				var wave:=sin(PI*run)
				var bright:=a*smoothstep(.205,.36,t-delay)*(1.-smoothstep(.65,.818,t-delay))
				if bright<.003:continue
				var neck:=fork+Vector2(sign_x*36.,-106.)*z
				var edge:=core+Vector2(sign_x*116.,15.)*z
				var end:=core+Vector2(0.,31.)*z
				if not _frame._packed_party():
					neck.x=maxf(neck.x,_frame._eyes.x+47.)
					edge.x=maxf(edge.x,_frame._eyes.x+45.)
				var tip:=fork.bezier_interpolate(neck,edge,end,run)
				var tail:=maxf(.0,run-.34)
				var at:=fork.bezier_interpolate(neck,edge,end,tail)
				var c1:=fork.bezier_interpolate(neck,edge,end,lerpf(tail,run,.32))
				var c2:=fork.bezier_interpolate(neck,edge,end,lerpf(tail,run,.69))
				_painter._g24_flow(_painter.back_canvas,at,c1,c2,tip,5.8*z,Color("896798"),Color("ecc07d"),bright*.85,run)
				var turn:=(tip-c2).angle()-PI*.5
				_painter._stamp(_painter.back_canvas,Wardrobe.DROPLET,tip,Vector2(45.+12.*wave,57.+13.*wave)*z,turn,bright,Color("ffda99"))
		"noxious_fumes":
			var neck:=_frame._opening_anchor(p,z)+Vector2(0.,35.*z)
			for i in 3:
				var w:=clampf((t-.084*i)*1.42,0.,1.)
				var k:=-1. if i==1 else 1.
				var cloud:=neck+Vector2(23.*k*sin(PI*w),-83.*w-8.*i)*z
				var shade:=Color("8883c4") if i==0 else (Color("7fdfb5") if i==1 else Color("dcffbc"))
				_painter._stamp(_painter.back_canvas,Wardrobe.FOG,cloud,Vector2(118.+48.*w,67.+49.*w)*z,k*(.43-w*.8),a*sin(PI*w)*.89,shade)
		"fan_of_knives":
			if not _has_ink_fan:_draw_silver_cast(_frame._cast,p,z,a)
		"automation":
			var hub:=_frame._opening_anchor(p,z)
			for i in 5:
				var r:=TAU*(i*.2+sweep*.47)
				var tooth:=hub+Vector2((33.+25.*arc)*z,0.).rotated(r)
				_painter._stroke(hub,hub.lerp(tooth,.62)+Vector2(0.,16.).rotated(r),tooth,3.,Wardrobe.IRIS,Wardrobe.ICE,a*.89)
				_painter._star(tooth,8.,Paint.PEARL,a,r)
			_painter._ink(_painter.back_canvas,2,hub,54.*z,-sweep*1.21,a)
		"beacon_of_hope":
			var mast:=_frame._opening_anchor(p,z)+Vector2(0.,24.)
			var peak:=mast+Vector2(0.,-78.*arc)*z
			_painter._stroke(mast,mast-Vector2(0.,22.),peak,6.,Wardrobe.ICE,Wardrobe.GOLD,a)
			for k in [-1.,1.]:
				var end:=peak+Vector2(k*(35.+42.*arc),-16.+33.*sweep)*z
				_painter._stroke(peak,peak.lerp(end,.5)-Vector2(0.,12.),end,8.,Wardrobe.GOLD,Paint.PEARL,a*.89)
			_painter._star(peak,22.,Paint.PEARL,a,t*.65)
			_painter._glow(peak,46.,Wardrobe.GOLD,a*.63)
		"calamity":
			for i in 2:
				_painter._stamp(_painter.back_canvas,Wardrobe.LEAF,p+Vector2(-18.+29.*i,-11.*arc*i),Vector2(31.,44.)*z,.42*(i*2-1),a)
			_painter._silver_center(p+Vector2(7.,-23.*arc),76.*z,.69,sin(TAU*t-.76),a)
		"entropy":
			var hub:=_frame._opening_anchor(p,z)
			var flip:=smoothstep(.14,.69,t)
			var edge:=maxf(.022,absf(cos(PI*flip)))
			_painter._stamp(_painter.back_canvas,Wardrobe.LEAF,hub,Vector2(66.*edge,98.)*z,-.57+flip,a,Wardrobe.ROSE if flip>.5 else Wardrobe.ICE)
			for j in 4:
				var s:=Vector2(1.,0.).rotated(j*1.571+1.4*flip)
				_painter._stamp(_painter.back_canvas,Wardrobe.SHARD,hub+s*(29.+38.*sin(PI*flip))*z,Vector2(15.,30.)*z,flip*PI+j,a*.94)
		"eternal_armor":
			var chest:=_frame._opening_anchor(p,z)
			for i in 2:
				var k:=float(i)*2.-1.
				var wing:=chest+Vector2(k*(59.-31.*sweep),26.-49.*arc)*z
				_painter._stamp(_painter.back_canvas,Wardrobe.WARD,wing,Vector2(48.,66.)*z,k*.53,a*.56,Wardrobe.ICE)
			_painter._stamp(_painter.back_canvas,Wardrobe.WARD,chest+Vector2(0.,34.*(1.-arc)),Vector2(84.,103.)*z,-.12+.15*sweep,a)
		"fasten":
			var joint:=_frame._opening_anchor(p,z)
			var latch:=smoothstep(.17,.43,t)
			for i in 2:
				var k:=float(i)*2.-1.
				var buckle:=joint+Vector2(k*(63.-54.*latch),0.)*z
				_painter._stamp(_painter.back_canvas,Wardrobe.THORN,buckle,Vector2(32.,51.)*z,k*.84,a)
				_painter._stroke(buckle+Vector2(k*22.,-38.)*z,buckle-Vector2(k*19.,0.),buckle+Vector2(k*22.,38.)*z,6.,Wardrobe.GOLD,Wardrobe.IRIS,a)
			_painter._star(joint,17.,Paint.PEARL,a*latch,.81)
		"mayhem":
			var hub:=_frame._opening_anchor(p,z)
			for i in 3:
				var r:=i*2.094+sweep*3.5
				var loc:=hub+Vector2(48.*arc,0.).rotated(r)*z
				_painter._stamp(_painter.back_canvas,Wardrobe.LEAF,loc,Vector2(34.,51.)*z,r+.64,a)
				_painter._star(loc+Vector2(0.,21.).rotated(r),5.,Wardrobe.GOLD,a,.33)
		"nostalgia":
			var book:=_frame._opening_anchor(p,z)
			var angle:=PI*1.78*sweep
			var prev:=book+Vector2(28.,15.)
			var card:=book+Vector2(41.*cos(angle),-53.*sin(angle))*z
			_painter._stroke(prev,book+Vector2(75.,-117.)*z,book+Vector2(-42.,-14.)*z,3.5,Wardrobe.IRIS,Wardrobe.ROSE,a)
			_painter._stroke(book+Vector2(-42.,-14.)*z,book+Vector2(-45.,67.)*z,prev,3.,Wardrobe.ROSE,Wardrobe.GOLD,a)
			_painter._stamp(_painter.back_canvas,Wardrobe.LEAF,card,Vector2(39.,57.)*z,-.8*arc,a,Wardrobe.ROSE)
		"prep_time":
			var mast:=_frame._opening_anchor(p,z)
			var rise:=mast+Vector2(0.,37.-72.*sweep)
			for i in 3:
				var tick:=mast+Vector2(0.,34.-22.*i)*z
				var span:=(36.+8.*i)*z
				_painter._stroke(tick-Vector2(span,0.),tick+Vector2(0.,21.),tick+Vector2(span,0.),4.,Wardrobe.IRIS,Wardrobe.GOLD,a*smoothstep(.03,.33,t-.089*i))
			_painter._stamp(_painter.back_canvas,Paint.SAND,rise,Vector2(43.,73.)*z,0.,a)
		"prowess":
			_painter._stamp(_painter.back_canvas,Wardrobe.WARD,p-Vector2(12.,-6.),Vector2(46.,52.),-.33,a)
			_painter._silver_center(p+Vector2(19.,-8.*arc),79.,.59,sin(TAU*t-.49),a)
		"rolling_boulder":
			var rim:=_frame._opening_anchor(p,z)
			var leap:=absf(sin(2.*PI*sweep))*(1.-.55*sweep)
			var c:=rim+Vector2(-58.+109.*sweep,19.-57.*leap)*z
			_painter._stroke(rim-Vector2(68.,-11.)*z,rim+Vector2(0.,48.)*z,rim+Vector2(60.,15.)*z,5.,Wardrobe.IRIS,Wardrobe.ICE,a)
			_painter._stamp(_painter.back_canvas,Wardrobe.SHARD,c,Vector2(55.,71.)*z,2.2*PI*sweep,a,quiet)
			_painter._star(c+Vector2(5.,27.),9.,Paint.PEARL,a*(1.-leap),.18)
		"stratagem":
			var hub:=_frame._opening_anchor(p,z)
			var pick:=smoothstep(.26,.54,t)
			for k in [-1.,1.]:
				var tip:=hub+Vector2(k*(42.-15.*pick),15.+17.*pick)*z
				_painter._stamp(_painter.back_canvas,Wardrobe.LEAF,tip,Vector2(36.,54.)*z,k*.29,a*(.88-.35*pick),quiet)
			var kept:=hub+Vector2(0.,7.-50.*pick)*z
			_painter._stamp(_painter.back_canvas,Wardrobe.LEAF,kept,Vector2(44.,67.)*z,0.,a,Wardrobe.GOLD)
			_painter._star(kept+Vector2(0.,-32.)*z,10.,Paint.PEARL,a*pick,.62)


# Small, rig-bound cues are part of the casting gesture. They do not
# travel to an enemy or imply a successful application of poison.
# The bottle rises while the wrist opens. Once a crest breaks away it
# follows its own parabola instead of sticking to the withdrawing hand.
func _pour(t:float, lip:Vector2) -> void:
	var glass:=Color("42358e")
	var mint:=Color("56e6c3")
	var pearl:=Color("effed4")
	var wet:=smoothstep(.186,.252,t)*(1.-smoothstep(.316,.393,t))
	if wet>.003:
		_painter._glow(lip,24.,mint,wet*.74)
		_painter.back_canvas.draw_circle(lip,4.5,Color(pearl,.83*wet),true,-1.,true)
	var u:=(t-.248)/.355
	if u<=0. or u>=1.:return
	var envelope:=smoothstep(0.,.21,u)*(1.-smoothstep(.60,.989,u))
	var reach:=.65 if _frame._packed_party() else 1.
	var origin:=lip.lerp(Vector2(128,-208),smoothstep(.281,.352,t))
	var head:=origin+Vector2((10.+127.*u)*reach,-13.-117.*u+196.*u*u)
	var tail:=lip.lerp(head-Vector2(33.*reach,57.*u-27.),smoothstep(.317,.383,t))
	var bend:=tail.lerp(head,.56)+Vector2(0,-15.-5.*sin(PI*u))
	_painter._stroke(tail,bend+Vector2(0,4),head,15.1,glass,Color("3c7c9f"),envelope*.91)
	_painter._stroke(tail,bend,head,10.7,Color("c8c4ff"),mint,envelope)
	_painter._stroke(tail,bend+Vector2(0,-5),head,3.4,mint,pearl,envelope)
	var r:=11.*(.60+.40*sin(PI*u))
	_painter._glow(head,26.,mint,.44*envelope)
	_painter.back_canvas.draw_circle(head,r,Color(glass,envelope),true,-1.,true)
	_painter.back_canvas.draw_circle(head+Vector2(0,-1.3),r*.855,Color(mint,envelope),true,-1.,true)
	_painter.back_canvas.draw_circle(head+Vector2(-.4,-1.9),r*.67,Color("3a9fb9",envelope*.84),true,-1.,true)
	_painter.back_canvas.draw_arc(head+Vector2(0,-1.3),r*.62,.20,1.85,9,Color(mint,envelope),1.65,true)
	_painter.back_canvas.draw_circle(head+Vector2(2.3,-4.2),r*.34,Color(pearl,envelope),true,-1.,true)
	_painter.back_canvas.draw_circle(head+Vector2(-3,-1.5),r*.14,Color(pearl,envelope*.75),true,-1.,true)
	for i in (4 if _frame._high else 2):
		var v:=u-i*.062
		if v<.01:continue
		var cross:=(-1. if i%2==0 else 1.)*(15.+4.*i)
		var fleck:=origin+Vector2((11.+(115.-5.*i)*v)*reach,-20.-87.*v+152.*v*v+cross*sin(v*PI))
		var shine:=envelope*smoothstep(.018,.24,v)
		_painter.back_canvas.draw_circle(fleck,5.3-.76*i,Color(mint,shine*.95),true,-1.,true)
		_painter.back_canvas.draw_circle(fleck+Vector2(1,-1),2.2-.31*i,Color(pearl,shine),true,-1.,true)


func _decant() -> void:
	var t:=_frame._time
	var mist:=_frame._chapter=="card_brew_haze"
	var stab:=_frame._chapter=="card_brew_poisoned_stab"
	if not mist and not stab:
		_pour(t,_frame._flask_lip)
		return
	var beat:=.64 if mist else .16
	var x:=t-beat
	var appear:=smoothstep(-.114,.012,x)*(1.-smoothstep(.066,.302,x))
	if appear<.005:
		return
	var teal:=Color("56d4c4")
	var opal:=Color("efffd8")
	var blue:=Color("8869b6")
	var spout:=_frame._flask_lip
	if stab:
		# A single bead runs out to the tip as the wrist straightens.
		var start:=_frame._flask_lip
		var end:=_frame._flask_tip
		var shine:=start.lerp(end,smoothstep(-.09,.042,x))
		_painter._stroke(start,start.lerp(end,.56)+Vector2(0,-1.4),end,7,blue,teal,appear*.85)
		_painter._stroke(start,start.lerp(end,.52),end,2.8,teal,opal,appear)
		_painter._glow(shine,11,teal,appear*.90)
		return
	_painter._glow(spout,16,teal,appear*.58)
	# One broad fan follows the open wrist. The strands have different
	# radii but share a taper, leaving the hand and face uncovered.
	for j in 3:
		var u:=smoothstep(-.084+.026*j,.205+.021*j,x)
		var tip:=spout+Vector2(9+u*(101.-j*12),6.+(j-1)*u*48.-17.*sin(u*PI))
		var bend:=spout.lerp(tip,.45)+Vector2(11,-12.-j*3)
		_painter._stroke(spout,bend,tip,12.-j,blue,teal,appear*.55)
		_painter._stroke(spout,bend+Vector2(-1,1),tip,2.6,teal,opal,appear*.91)
		_painter._glow(tip,9,teal,appear*.8)


# Stage units are rig units / 3. The sweep stays on the ground, away from
# the target layer. It is a pose cue and cannot report or resolve a hit.
# R22 sky. All shapes and vertex colours below are computed at script load.
# Two independent depths share neither texture, silhouette nor animation clock.
static func _sky_cloud(near:bool) -> ArrayMesh:
	var nx:=76 if near else 62
	var ny:=17 if near else 20
	var ink:=FastNoiseLite.new()
	ink.seed=1239 if near else 4093
	ink.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ink.frequency=.026 if near else .019
	ink.fractal_octaves=3
	ink.fractal_gain=.48
	var verts:=PackedVector2Array()
	var rgba:=PackedColorArray()
	var ids:=PackedInt32Array()
	var deep:=Color("433986")
	var violet:=Color("856ac7")
	var haze:=Color("b494ed")
	var ice:=Color("b3c9ff")
	var lilac:=Color("f4c9ff")
	for i in nx+1:
		var u:=2.*float(i)/nx-1.
		var x:=u*255.
		var crest:=80.*u*u+6.*sin(u*7.3)+7.*sin(2.6+u*12.)
		var ridge:=crest-12.+sin(u*5.5+1.)*17. if near else crest
		var span:=(45.+13.*sin(9.*u)) if near else 85.+17.*cos(10.*u-.5)
		var edge:=1.-smoothstep(.68,1.,absf(u))
		var tide:=ink.get_noise_2d(x*1.2,0.)
		# Let light break through in several valleys rather than painting
		# an uninterrupted arc. Stagger the breaks between the two depths.
		var gap:=smoothstep(.024,.19,absf(u-(.12 if near else -.12)))
		var fissure:=smoothstep(.028,.205,absf(u+(.62 if near else -.54)))
		var window:=(.14+.86*gap)*(.32+.68*fissure)
		for j in ny+1:
			var v:=2.*float(j)/ny-1.
			var y:=ridge+v*span
			var fog:=ink.get_noise_2d(x,y*1.4)
			var lane:=v+.48*tide+.29*fog
			var veil:=edge*(1.-smoothstep(.48,1.,absf(v)))
			var hue:Color
			var a:float
			if near:
				var core:=1.-smoothstep(.03,.6,absf(lane))
				var silk:=smoothstep(-.35,.36,fog)
				hue=haze.lerp(ice,.5+.5*sin(7.*u+fog)).lerp(lilac,core*silk*.83)
				a=veil*window*(.10+.64*core)*(.22+.78*silk)
			else:
				var body:=1.-smoothstep(.16,1.,absf(lane))
				var dust:=smoothstep(-.37,.37,fog)
				hue=deep.lerp(violet,dust*.87).lerp(haze,.25*body)
				a=veil*window*(.09+.60*body)*(.51+.49*dust)
			verts.append(Vector2(x,y))
			rgba.append(Color(hue,a))
			if i>0 and j>0:
				var n:=i*(ny+1)+j
				var k:=n-ny-1
				ids.append(k-1)
				ids.append(k)
				ids.append(n)
				ids.append(k-1)
				ids.append(n)
				ids.append(n-1)
	return _sky_mesh(verts,rgba,ids)


static func _sky_mesh(points:PackedVector2Array,inks:PackedColorArray,indices:PackedInt32Array) -> ArrayMesh:
	var channels:=[]
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX]=points
	channels[Mesh.ARRAY_COLOR]=inks
	channels[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,channels)
	return mesh


# A quiet field of tiny violet and blue-white stars, from a local fixed seed.
# Centre plus eight faded tips gives each point a soft falloff without an image.
static func _sky_grains() -> ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=90276
	var verts:=PackedVector2Array()
	var rgba:=PackedColorArray()
	var ids:=PackedInt32Array()
	for i in 148:
		var u:=rng.randf_range(-.952,.952)
		var spread:=(rng.randf()+rng.randf()+rng.randf()-1.5)
		var mid:=Vector2(255.*u,80.*u*u+10.*sin(u*7.3)-6.+spread*49.)
		var size:=rng.randf_range(.88,2.4)
		var gleam:=1. if i%14 else 2.7
		var hue:=Color("afcfff").lerp(Color("ffddf8"),rng.randf())
		var brightness:=rng.randf_range(.54,.98)*(1.-smoothstep(.68,.98,absf(u)))
		var first:=verts.size()
		verts.append(mid)
		rgba.append(Color(hue,brightness))
		for j in 8:
			var offset:=Vector2.from_angle(j*PI*.25)*size
			if j%2==0:offset*=gleam
			verts.append(mid+offset)
			rgba.append(Color(hue,0.))
			ids.append(first)
			ids.append(first+1+j)
			ids.append(first+1+((j+1)%8))
	return _sky_mesh(verts,rgba,ids)

static var _sky_depth:=_sky_cloud(false)
static var _sky_vapour:=_sky_cloud(true)
static var _sky_dust:=_sky_grains()


func _sky_peel(j:int,t:float) -> void:
	var beat:=.386 if j==0 else .497
	var weight:=smoothstep(beat-.225,beat-.112,t)*(1.-smoothstep(beat-.019,beat+.016,t))
	if weight<.004:return
	var pos:=_frame._near if j==0 else _frame._far
	var hue:=Color("ffdda3") if j==0 else Color("b9ecff")
	var tilt:=lerpf(-.68 if j==0 else -.31,1.49,smoothstep(beat-.136,beat-.012,t))
	var count:=9 if _frame._high else 5
	for k in count:
		var u:=fposmod((t-beat)*4.86+.618*k,1.)
		var p:=pos+Vector2(sin(18.1*k+7.*t)*u*17.,-13.-u*52.).rotated(tilt-.42*u)
		var a:=weight*(1.-u)*smoothstep(43.,75.,p.distance_to(_frame._eyes))
		if a>.01:
			_painter.back_canvas.draw_circle(p,.88+1.48*a,Color(hue,a),true,-1.,true)


func _sky_reach() -> void:
	var t:=_frame._time
	var lift:=smoothstep(.018,.177,t)
	var fold:=smoothstep(.471,.779,t)
	var alpha:=lift*(1.-fold)
	if alpha<.003:return
	var left:=minf(255.,_frame._rear*.58) if _frame._rear>0. else 255.
	var right:=minf(255.,_frame._ahead*.58) if _frame._ahead>0. else 255.
	var sx:=(left+right)/510.*(.68+.32*lift-.12*fold)
	var sy:=.68+.32*lift-.25*fold
	var drift:=smoothstep(.08,.72,t)
	var origin:=Vector2(.5*(right-left),-302.-58.*lift+54.*fold)
	var haze:=alpha*(.69 if _frame._cue_only else 1.)
	var back:=Transform2D(0.,Vector2(sx,sy),0.,origin)
	var near:=Transform2D(.044-.073*drift,Vector2(sx*.95,sy),0.,origin+Vector2((-17.+35.*drift)*sx,8.*sin(8.*t)))
	var dust:=Transform2D(0.,Vector2(sx,sy),0.,origin+Vector2((11.-17.*drift)*sx,-7.*drift))
	_painter.back_canvas.draw_mesh(_sky_depth,null,back,Color(Color.WHITE,haze))
	_painter.back_canvas.draw_mesh(_sky_vapour,null,near,Color(Color.WHITE,haze*(.74+.23*sin(6.3*t))))
	_painter.back_canvas.draw_mesh(_sky_dust,null,dust,Color(Color.WHITE,alpha*(.67 if _frame._cue_only else 1.)))
	if _frame._posed:
		for j in _frame._star_capacity:
			_sky_peel(j,t)


# End R22 sky.
func _passage() -> void:
	_sky_reach()
	var t:=_frame._time
	var weight:=smoothstep(.128,.195,t)*(1.-smoothstep(.406,.506,t))
	if weight>.003:
		var u:=clampf((t-.147)/.295,0.,1.)
		var cut:=Vector2(276.-531.*u,-39.+8.*sin(u*PI))
		var heel:=Vector2(minf(308.,cut.x+148.+u*128.),-49.+9.*u)
		var belly:=cut.lerp(heel,.49)+Vector2(0,31.-u*7.)
		var point:=cut+Vector2(-13,-3)
		var edge:=cut.lerp(belly,.69)+Vector2(0,2)
		var intensity:=weight*(1.-.5*smoothstep(.39,.49,t))
		# Magenta steel against bright floors, amber edge against deep shadow.
		_painter._stroke(point,belly+Vector2(2,-4),heel,27.,Wardrobe.INK,Color("c06685"),.74*intensity)
		_painter._stroke(point,belly,heel,16.,Color("ef8c79"),Color("a15aa3"),.98*intensity)
		_painter._stroke(point,belly+Vector2(0,6),heel,5.4,Paint.PEARL,Color("ff9d68"),intensity)
		_painter._stroke(point+Vector2(2,0),cut+Vector2(15,-3),edge,7.8,Color("fffde4"),Wardrobe.GOLD,intensity)
		_painter._stroke(point,cut+Vector2(21,-16),edge+Vector2(-4,-12),3.3,Paint.PEARL,Wardrobe.ROSE,.9*intensity)
		_painter._glow(cut+Vector2(13,0),21,Wardrobe.GOLD,.38*intensity)
		if _frame._high:
			var echo:=cut+Vector2(44,-10)
			_painter._stroke(echo,belly+Vector2(25,-19),heel+Vector2(19,-7),3.2,Wardrobe.ROSE,Wardrobe.IRIS,.68*intensity)
			_painter._stroke(cut+Vector2(17,9),belly+Vector2(13,17),heel+Vector2(-20,3),1.55,Paint.PEARL,Wardrobe.ROSE,.62*intensity)
			for k in 4:
				var skid:=fposmod(7.2*t+.27*k,1.)
				var mark:=Vector2(cut.x+40.+163.*skid,-9.-7.*sin(k+skid*PI))
				_painter._stroke(mark,mark+Vector2(7,-1),mark+Vector2(13+9.*skid,1),2.3,Paint.PEARL,Wardrobe.GOLD,.67*intensity*(1.-skid))
	# A short transfer at each hand. Skip the chord once the partner
	# peels away so that it never sweeps across the inverted face.
	for j in _frame._star_capacity:
		var beat:=.386 if j==0 else .497
		var veil:=smoothstep(beat-.015,beat+.005,t)*(1.-smoothstep(beat+.028,beat+.076,t))
		if veil<.002:continue
		var star:=_frame._near if j==0 else _frame._far
		var card:=_frame._card1 if j==0 else _frame._card2
		var tint:=Wardrobe.GOLD if j==0 else Wardrobe.ICE
		_painter._glow(card,26,tint,veil*.65)
		if star.distance_squared_to(card)>4.:
			_painter._stroke(star,star.lerp(card,.55)+Vector2(7 if j==0 else -7,4),card,3.2,tint,Paint.PEARL,veil*.76)


# Read the animated basis so the foil stays on the physical card, including
# the wrist turn. Each back carries the colour of the star it came from.
func _picked_stars() -> void:
	for j in _frame._star_capacity:
		var beat:=.386 if j==0 else .497
		var loc:=_frame._near if j==0 else _frame._far
		var hue:=Color("ffd391") if j==0 else Color("88edff")
		var u:=_frame._time-beat
		var shine:=smoothstep(-.165,-.062,u)*(1.-smoothstep(.003,.046,u))
		shine*=smoothstep(47.,73.,loc.distance_to(_frame._eyes))
		if shine>.005:
			_painter._ink(_painter.front_canvas,6+j,loc,54.+18.*shine,.14*sin(_frame._time*11.),shine)
		var a:=smoothstep(-.004,.025,u)*(1.-smoothstep(.713,.789,_frame._time))
		if a<.004:continue
		var center:=_frame._card1 if j==0 else _frame._card2
		var axis:Vector2=_frame._edge_axes[j]
		var r:=axis.length()
		if r<1.:continue
		var spark:=1.-smoothstep(.024,.12,u)
		_painter.front_canvas.draw_set_transform(center,axis.angle())
		var f:=Rect2(-r,-1.46*r,2.*r,2.92*r)
		_painter.front_canvas.draw_rect(f,Color(hue,a*(.19+.25*spark)))
		_painter.front_canvas.draw_rect(f,Color(hue,.97*a),false,minf(2.8,r*.22),true)
		_painter.front_canvas.draw_line(f.position,f.position+Vector2(r*.85,0),Color(Paint.PEARL,a),3.3,true)
		_painter.front_canvas.draw_line(f.end,f.end-Vector2(r*.85,0),Color(Paint.PEARL,a),3.3,true)
		_painter.front_canvas.draw_set_transform(Vector2.ZERO)
		_painter._ink(_painter.front_canvas,6+j,center,r*(2.+spark*1.7),axis.angle(),a)


# Two charges gather at the hands in sequence. No second skill is
# depicted here. The repeated play is driven by the game's own callback.
func _charge_pair41() -> void:
	var size := .72 if _frame._packed_party() else 1.
	for j in 2:
		var t := clampf((_frame._time-.05-.17*j)/.76,0.,1.)
		var lit := _frame._spot*smoothstep(.0,.21,t)*(1.-smoothstep(.66,.995,t))
		if lit<.004:continue
		var start := _frame._near if j==0 else _frame._far
		var end := _frame._other if j==0 else _frame._hand
		var side := -1. if j==0 else 1.
		end.y = maxf(end.y,_frame._eyes.y+72.)
		var reach := smoothstep(.085,.78,t)
		var c1 := start+Vector2(side*87.,12.)*size
		var c2 := end+Vector2(side*81.,65.)*size
		var p := start.bezier_interpolate(c1,c2,end,reach)
		var tip := start.lerp(c1,reach)
		var turn := tip.lerp(c1.lerp(c2,reach),reach)
		var tint := Wardrobe.GOLD if j==0 else Wardrobe.ICE
		if start.distance_to(_frame._eyes)>54.:
			_painter._g24_flow(_painter.front_canvas,start,tip,turn,p,11.*size,tint,Paint.PEARL,lit*.87,reach)
			_painter._ink(_painter.front_canvas,6+j,start,(99.-52.*reach)*size,side*t*.45,lit)
		if p.distance_to(_frame._eyes)>51.:
			_painter._ink(_painter.front_canvas,6+j,p,(43.+28.*reach)*size,-side*t*.54,lit)
			FirstSteel38.streak(_painter.front_canvas,p,77.*size,11.*size,.23*side,lit*.9,1-j)

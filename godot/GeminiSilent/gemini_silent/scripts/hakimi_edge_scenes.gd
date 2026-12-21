extends RefCounted
## Draw once in the normal-blend front canvas. The stage owns targets,
## animation time, game effects and all persistent marks. No random state.
const Brush := preload("res://gemini_silent/scripts/hakimi_bind_scenes.gd")
const Steel := preload("res://gemini_silent/scripts/hakimi_blade_scenes.gd")
const WING := preload("res://gemini_silent/vfx_hd/vfx_hd_16_footwork_wind_wing.png")
const CARD := preload("res://gemini_silent/vfx_hd/vfx2_star_card_blue_gold.png")
const NIGHT := Color("201637")
const IRIS := Color("8456bf")
const ROSE := Color("fc6689")
const LILAC := Color("e9bbff")
const SKY := Color("338bdc")
const AZURE := Color("77e2ff")
const ICE := Color("e7fbff")
const OXIDE := Color("763346")
const BRASS := Color("b56438")
const GOLD := Color("ffba58")
const SILVER := Color("fff4ca")

static func paint(c:Node2D,key:String,t:float,dur:float,tier:int,targets:Array[Vector2],hand_count:int) -> void:
	if tier <= 0 or not is_instance_valid(c) or targets.is_empty(): return
	if not is_finite(t) or not is_finite(dur) or t <= 0. or t >= dur: return
	var pos := targets[0]
	if not pos.is_finite() or pos.is_zero_approx(): return
	var u := t/minf(.70,dur)
	if u >= .96: return
	var side := -1. if pos.x < 0. else 1.
	# Work in a reflected frame for enemies behind the owner. The endpoints
	# stay at the supplied VFX centre, with no old attack-height correction.
	var at := Vector2(absf(pos.x),pos.y)
	var hand := Vector2(minf(294.,at.x*.31),-408.)
	var n := 21 if tier >= 2 else 12
	c.draw_set_transform(Vector2.ZERO,0.,Vector2(side,1.))
	match key:
		"neutralize": _bird(c,hand,at,u,n,side)
		"sucker_punch": _punch(c,hand,at,u,n)
		"backstab": _ambush(c,hand,at,u,n,side)
		"precise_cut": _cut(c,hand,at,u,n,side,hand_count)
		"strangle": _knot(c,hand,at,u,n)
	c.draw_set_transform(Vector2.ZERO)

static func _stamp(c:Node2D,img:Texture2D,p:Vector2,sz:Vector2,rot:float,a:float,side:float) -> void:
	if a < .005: return
	c.draw_set_transform(Vector2(p.x*side,p.y),rot*side,Vector2(side,1.))
	c.draw_texture_rect(img,Rect2(-sz*.5,sz),false,Color(1.,1.,1.,a))
	c.draw_set_transform(Vector2.ZERO,0.,Vector2(side,1.))

static func _glow(c:Node2D,p:Vector2,size:float,a:float,cold:bool) -> void:
	if a < .005: return
	var span := Vector2.ONE*(size*.84)
	c.draw_texture_rect_region(Steel.GLINT,Rect2(p-span*.5,span),Steel.MOON if cold else Steel.SUN,Color(1.,1.,1.,a))

static func _steel(c:Node2D,p:Vector2,angle:float,length_px:float,roll:float,a:float,cold:bool,side:float) -> void:
	if a < .005: return
	c.draw_set_transform(Vector2.ZERO)
	Steel._knife(c,Vector2(p.x*side,p.y),angle if side > 0. else PI-angle,length_px,roll,.5+.46*roll,a,cold)
	c.draw_set_transform(Vector2.ZERO,0.,Vector2(side,1.))

# The folded pigment reaches the silhouette. Only the final pixel fades.
# Sweep, cuff and sash share the same eight-stop topology.
static var _wash_grid := Steel._grid(16,8)
static func _wash(c:Node2D,b:Vector2,q:Vector2,r:Vector2,e:Vector2,width:float,base:Color,tone:Color,pearl:Color,a:float,seed:float) -> void:
	if a < .006: return
	var pixel := Brush._pixel(c)
	var xy := PackedVector2Array()
	var cc := PackedColorArray()
	xy.resize(136)
	cc.resize(136)
	for i in 17:
		var v := i*.0625
		var k := i*8
		var t := (q-b).lerp(r-q,v).lerp((r-q).lerp(e-r,v),v).normalized().orthogonal()
		var f := maxf(0.,sin(PI*v))
		var radius := width*sqrt(f)*(.77+.36*v+.048*sin(seed+31.*v))
		var aa := t*minf(pixel*.5,radius*.21)
		var span := t*radius
		var mid := b.bezier_interpolate(q,r,e,v)
		var fold := mid+span*(.39+.20*sin(v*5.+seed))
		var w := a*minf(1.,f*4.)
		var gleam := .55+.44*sin(PI*v*1.7+seed)
		xy[k]=mid-span*.97-aa
		xy[k+1]=mid-span*.97+aa
		xy[k+2]=mid-span*.40
		xy[k+3]=mid+span*.03
		xy[k+4]=fold
		xy[k+5]=fold.lerp(mid+span,.38)
		xy[k+6]=mid+span*.99-aa
		xy[k+7]=mid+span*.99+aa
		cc[k]=Color(base,0.)
		cc[k+1]=Color(base.lerp(tone,.14),w*.96)
		cc[k+2]=Color(base.lerp(tone,.33),w)
		cc[k+3]=Color(tone,w)
		cc[k+4]=Color(tone.lerp(pearl,.38+.58*gleam),w)
		cc[k+5]=Color(tone.lerp(pearl,.24),w)
		cc[k+6]=Color(base.lerp(tone,.79),w*.96)
		cc[k+7]=Color(tone,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_wash_grid,xy,cc)

# The fan drops out of the sky. Quills arrive in sequence and the broken
# moon closes from both ends, leaving a notch where the steel turns.
static func _bird(c:Node2D,_h:Vector2,p:Vector2,u:float,n:int,side:float) -> void:
	var a := Brush._gate(u,0.,.063,.39,.76)
	if a < .006: return
	var down := smoothstep(.015,.302,u)
	var close := smoothstep(.236,.56,u)
	var root := p+Vector2(-114.+69.*down,-344.+316.*down-58.*close)
	var wide := .86+.18*down-.67*close
	var ink := Color("192749")
	var lake := Color("406d9f")
	var fog := Color("9bcbd5")
	var count := 7 if n>12 else 5
	for i in count:
		var z := 2.*i/(count-1.)-1.
		var f := smoothstep(.015+.042*(z+1.),.302+.039*z,u)
		var tip := root+Vector2((z*510.-62.)*wide,-689.+345.*z*z-45.*sin(i*4.)+112.*close)
		var heel := root+Vector2(91.*z*wide,67.*(1.-f)-24.*z*z)
		var q := tip+Vector2(-128.+122.*z,212.)
		var r := heel+Vector2(-181.+164.*z,-80.-135.*f)
		var mood := .43+.26*cos(5.*z+1.7*down)
		_wash(c,tip,q,r,heel,101.+21.*(1.-absf(z)),ink,lake.lerp(fog,mood*.6),ICE,a*(.69+.23*f),i*2.44-3.*f)
		if n>12:
			var cut := tip.bezier_interpolate(q,r,heel,.23+.18*f)
			Brush._band(c,tip+Vector2(20.,-26.),q+Vector2(49.,-12.),cut,heel,22.,lake,fog,.67*a,12)
	var jaw := Brush._gate(u,.046,.17,.403,.66)
	var gap := root+Vector2(64.,-16.)
	for d:float in [-1.,1.]:
		var horn := root+Vector2(d*518.*wide,-345.+d*107.-97.*close)
		var elbow := root+Vector2(d*425.*wide,42.+d*42.)
		var end := gap+Vector2(d*(73.-49.*down),d*15.)
		_wash(c,horn,elbow,root+Vector2(d*188.*wide,91.),end,91.,ink,lake,ICE,jaw,d+down)
		Brush._band(c,horn,elbow+Vector2(0.,66.),end+Vector2(144.*d,78.),end,24.,fog,ICE,.87*jaw,n)
	var angle := 1.34-.82*down
	var blade_center := gap+Vector2(-107.,-139.)-Vector2.from_angle(angle)*48.
	_steel(c,blade_center,angle,700.-174.*close,.38-.51*down,jaw,true,side)
	_glow(c,gap,183.,jaw*.87,true)
	if n>12:
		Brush._feather(c,root+Vector2(-408.+131.*close,-217.+220.*close),1.72,-.86+.8*u,jaw*.85)

# Curved enamel with an off-axis specular ridge and a soft rolled edge.
static func _enamel(c:Node2D,p:Vector2,q:Vector2,radius:float,base:Color,tone:Color,shine:Color,a:float) -> void:
	if a < .005: return
	var axis := (q-p).normalized().orthogonal()
	var vv := PackedVector2Array()
	var colors := PackedColorArray()
	var pixel := Brush._pixel(c)
	var stop := PackedFloat32Array([0.,0.,-.48,.04,.39,.59,0.,0.])
	var palette := PackedColorArray([Color(base,0.),Color(base,a),Color(base.lerp(tone,.46),a),Color(tone,a),Color(shine,a),Color(tone,a),Color(base.lerp(tone,.17),.98*a),Color(base,0.)])
	for j in 11:
		var x := j*.1
		var bend := sqrt(maxf(.001,1.-pow(absf(x*2.-1.),4.)))
		var center := p.lerp(q,x)+axis*radius*.12*sin(x*PI)
		var aa := minf(.30,pixel*.5/maxf(.001,radius*bend))
		stop[0] = -.94-aa
		stop[1] = -.94+aa
		stop[6] = .94-aa
		stop[7] = .94+aa
		for k in 8:
			vv.append(center+axis*(stop[k]*radius*bend))
			colors.append(palette[k])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_ENAMEL_GRID,vv,colors)

static var _ENAMEL_GRID := Steel._grid(10,8)

# The shoulder of the gauntlet owns the midground. It squashes as the
# knuckles stop, then three air folds peel away at different velocities.
static func _punch(c:Node2D,h:Vector2,p:Vector2,u:float,n:int) -> void:
	var a := Brush._gate(u,0.,.058,.365,.61)
	var launch:float = 1.-pow(1.-smoothstep(.0,.31,u),1.65)
	var crush := Brush._gate(u,.157,.27,.34,.49)
	var release := smoothstep(.34,.60,u)
	var reach := minf(1560.,maxf(0.,(p.x-h.x)*.57))
	var hit := p+Vector2(-reach*(1.-launch)+46.-194.*release,-158.+8.*launch-68.*release)
	var k := (.65+.50*launch-.17*release)*minf(1.,.56+p.x*.00027)
	var x := Vector2(1.,-.092)*(1.-.19*crush)*k
	var y := Vector2(.092,1.)*(1.+.17*crush)*k
	var wine := Color("4a2639")
	var hide := Color("b15a4a")
	var amber := Color("e69a60")
	var silk := Color("ffe0ae")
	var plum := Color("754758")
	var palm := hit-x*314.
	var cuff := hit-x*609.
	if a>.005:
		for d:float in [-1.,1.]:
			var start := cuff-x*(610.+d*72.)+y*(119.*d-39.)
			_wash(c,start,start+x*527.-y*d*115.,palm-x*267.+y*d*238.,palm+y*d*91.,115.*k,wine,hide,amber,a*.58,d+launch)
		_enamel(c,cuff-x*262.,palm,198.*k,NIGHT,plum,hide,a)
		_enamel(c,cuff-x*57.-y*184.,cuff+x*6.+y*183.,98.*k,wine,amber,silk,a)
		_enamel(c,cuff-x*41.,hit-x*9.,235.*k,wine,hide,amber,a)
		for j in 4:
			var row := j-1.5
			var end := hit+y*(row*94.)-x*(row*row*30.+11.*j)
			var base := palm+y*(row*78.)-x*(89.-25.*j)
			_enamel(c,base,end,82.*k,wine,hide,amber,a)
			_enamel(c,end-x*(174.-11.*j)-y*14.,end+x*11.+y*12.,68.*k,wine,amber,silk,a)
		# Folded thumb crosses the palm and disappears under the index.
		_enamel(c,cuff+x*83.+y*54.,palm+x*161.+y*136.,95.*k,wine,hide,amber,a)
		_enamel(c,palm-x*2.+y*133.,palm+x*132.+y*58.,67.*k,wine,amber,silk,a)
		_wash(c,cuff-y*165.,palm-x*70.-y*245.,palm+x*210.-y*241.,hit-y*117.,42.*k,wine,amber,silk,a,launch)
		_glow(c,cuff+x*137.-y*39.,282.*k,a,false)
	for i in (3 if n>12 else 2):
		var f := smoothstep(.132+.039*i,.60+.046*i,u)
		var air := Brush._gate(u,.087+.042*i,.212+.033*i,.39+.018*i,.74+.04*i)
		var axis := p+Vector2(-123.+126.*i+316.*f,-52.-38.*i)
		var tall := 253.+i*68.+f*206.
		for d:float in [-1.,1.]:
			var tip := axis+Vector2(-273.+56.*i-153.*f,tall*d*(.81-.24*d))
			_wash(c,axis+Vector2(97.,-32.*d),axis+Vector2(110.,tall*.46*d),tip+Vector2(260.,-8.*d),tip,91.-15.*i,hide,amber,silk,air*(.91-.12*i),f+d)
			if n>12:
				Brush._band(c,axis,axis+Vector2(166.,tall*.57*d),tip+Vector2(82.,d*48.),tip-x*149.,24.,amber,silk,air*.67,12)
	_glow(c,hit+Vector2(34.,-71.),239.,crush*.74,false)

# Backstab. Keep the tear behind the hilt and the whole bevel in front.
# The point starts above the far shoulder and drives down into the silhouette.
static func _ambush(c:Node2D,_h:Vector2,p:Vector2,u:float,n:int,side:float) -> void:
	var a := Brush._gate(u,0.,.055,.414,.755)
	if a < .006: return
	var open := smoothstep(0.,.178,u)*(1.-smoothstep(.38,.681,u))
	var drive := smoothstep(.063,.284,u)
	var out := smoothstep(.352,.61,u)
	var blade := Brush._gate(u,.026,.134,.395,.602)
	var dir := Vector2.from_angle(2.47+.195*drive+.075*out)
	var cross_axis := dir.orthogonal()
	var tip := p+Vector2(202.-194.*drive-88.*out,-313.+257.*drive-54.*out)
	var span := 847.+163.*drive
	var guard := tip-dir*span*.61
	var heel := tip-dir*span
	var slit := p+Vector2(611.-98.*drive,-404.+104.*drive)
	var top := slit+Vector2(149.-33.*open,-301.-102.*open)
	var foot := slit+Vector2(-172.,261.+42.*open)
	var dark := Color("171429")
	var plum := Color("493657")
	var iris := Color("8573a5")
	var pearl := Color("dacfea")
	var width := 19.+81.*open
	Brush._band(c,top,slit+Vector2(-104.,-203.),slit+Vector2(89.,109.),foot,width*1.28,dark,dark,a*.87,n)
	for d:float in [-1.,1.]:
		var q := slit+Vector2(width*d*1.72-93.,-187.+64.*d)
		var r := slit+Vector2(width*d*1.29+58.,111.+33.*d)
		_wash(c,top,q,r,foot,31.+46.*open,dark,plum,iris,a*.83,d*2.+drive)
	if blade < .006: return
	# Draw the wake on the shadow side only. No foreground fold over the steel.
	_wash(c,heel,guard+cross_axis*214.,tip-dir*218.+cross_axis*127.,tip,117.,dark,plum,iris,blade*.76,drive)
	if n>12:
		_wash(c,heel+cross_axis*104.,guard+cross_axis*251.,tip-dir*262.+cross_axis*105.,tip,48.,plum,iris,pearl,blade*.65,out)
	_wash(c,guard,guard+dir*160.-cross_axis*115.,tip-dir*190.-cross_axis*56.,tip,62.,plum,iris,pearl,blade*.93,1.6+drive)
	_steel(c,tip-dir*span*.5,dir.angle(),span,.18-.29*drive,blade,true,side)
	_glow(c,tip-dir*101.-cross_axis*13.,141.,blade*.82,true)

# Five paper leaves close like an iris. Only one cutting edge can leave it.
static func _cut(c:Node2D,h:Vector2,p:Vector2,u:float,n:int,side:float,held:int) -> void:
	var loose := clampf(held/9.,0.,1.) if held>=0 else .52
	var d := (p-h).normalized()
	var v := d.orthogonal()
	var dist := h.distance_to(p)
	var scale_k := clampf(dist/1490.,.27,1.)
	var length := minf(dist*.54,865.)
	var point := h+d*length
	var a := Brush._gate(u,.0,.062,.34,.59)
	var closing := smoothstep(.099,.348,u)
	var width := (438.+173.*loose)*(1.-.88*closing)*scale_k
	var count := 5 if n>12 else 3
	var g := smoothstep(.0,.114,u)
	for j in count:
		var t := 2.*j/(count-1)-1.
		var s := h+d*(length*(.34+.17*absf(t)))+v*t*width*g
		var axis := (point-s).normalized()
		var wing := s+axis*133.*scale_k
		var flare := 95.*(1.-.43*closing)*scale_k
		var cool := IRIS.lerp(SKY,.5+.5*t)
		Brush._band(c,s-d*100.,s,wing+v*t*53.,point,flare*2.,NIGHT,cool,a*.54,10)
		Brush._band(c,s,wing,point-axis*119.,point,flare,cool,LILAC,a,n)
		Brush._band(c,s,wing+v*36.,point-axis*69.,point,17.,AZURE,ICE,a,9)
		_stamp(c,CARD,s,Vector2(153.,270.-56.*absf(t))*scale_k,axis.angle()-.56,a,side)
		_glow(c,s+axis*54.*scale_k,126.*scale_k,a*.77,true)
	# The negative space on both sides of the edge remains open at impact.
	var pulse := Brush._gate(u,.102,.215,.371,.685)
	var head := smoothstep(.097,.27,u)
	var tail := smoothstep(.338,.675,u)
	var shoulder := p+Vector2(0.,-104.*scale_k)
	var impact := shoulder+d*minf(66.,dist*.06)
	var prism := point.lerp(impact,.45)
	_glow(c,point,410.*scale_k,a,true)
	if pulse<.01:return
	var blade := (112.-44.*closing+26.*loose)*scale_k
	Brush._band(c,point,prism,shoulder,impact,blade*1.53,NIGHT,IRIS,pulse*.34,n,tail,head)
	Brush._band(c,point,prism,shoulder,impact,blade,IRIS,AZURE,pulse,n,tail,head)
	Brush._band(c,point,prism,shoulder,impact,28.*scale_k,AZURE,ICE,pulse,n,tail,head)
	var snap := Brush._gate(u,.18,.25,.354,.591)
	var notch := point.bezier_interpolate(prism,shoulder,impact,head)
	_glow(c,notch,322.,pulse,true)
	# A bevel opens at the selected target. Pale shards recede on the same axis.
	for k:float in [-1.,1.]:
		var corner := notch+v*k*193.*snap*scale_k-d*96.
		var start := notch-d*526.*scale_k
		Brush._band(c,start,start+d*310.,corner,notch,56.*scale_k,IRIS,ICE,snap,12)
		Brush._band(c,start,start+d*228.,corner+v*92.*k,notch,22.*scale_k,LILAC,ICE,.82*snap,12)
		for j in (4 if n>12 else 2):
			var f := (j+1.)*.19
			var q := notch+v*k*f*191.*scale_k-d*(37.+u*422.+f*163.)
			_glow(c,q,38.+28.*sin(14.*f),snap,true)

# A weighted hem has a broad, slanted end even where the cloth turns.
# The satin fold rolls across its width, breaking up the long highlight.
static func _drape(c:Node2D,b:Vector2,q:Vector2,r:Vector2,e:Vector2,w:float,phase:float,a:float) -> void:
	if a<.006: return
	var xy := PackedVector2Array()
	var cc := PackedColorArray()
	xy.resize(136)
	cc.resize(136)
	var pixel := Brush._pixel(c)
	var shade := Color("512b43")
	var rust := Color("9f5042")
	var honey := Color("e1995c")
	var light := Color("ffe0ae")
	# Reserve the last row for the diagonal hem's antialiasing. The cubic
	# approaches its end at three times the final control segment length.
	var lip := 1.-minf(.0625,pixel/maxf(.001,3.*e.distance_to(r)))
	for i in 17:
		var f := lip if i==15 else i*.0625
		var k := i*8
		var tangent := (q-b).lerp(r-q,f).lerp((r-q).lerp(e-r,f),f).normalized()
		var center := b.bezier_interpolate(q,r,e,f)
		var roll := sin(phase+f*5.1)
		var hem := smoothstep(.72,1.,f)
		var radius := w*(.55+.42*smoothstep(0.,.48,f)+.11*roll-.18*hem)
		var span := (tangent.orthogonal()+tangent*hem*.51)*radius
		var aa := tangent.orthogonal()*minf(.5*pixel,.17*radius)
		var ridge := center+span*(.16+.31*roll)
		var shine := honey.lerp(light,.36+.33*cos(phase+f*8.4))
		var opacity := 0. if i==16 else a*(.55+.45*smoothstep(0.,.17,f))
		xy[k] = center-span*.97-aa
		xy[k+1] = center-span*.97+aa
		xy[k+2] = center-span*.54
		xy[k+3] = ridge-span*.25
		xy[k+4] = ridge
		xy[k+5] = ridge.lerp(center+span,.43)
		xy[k+6] = center+span*.98-aa
		xy[k+7] = center+span*.98+aa
		cc[k] = Color(shade,0.)
		cc[k+1] = Color(shade.lerp(rust,.29),opacity*.97)
		cc[k+2] = Color(rust,opacity)
		cc[k+3] = Color(honey,opacity)
		cc[k+4] = Color(shine,opacity)
		cc[k+5] = Color(honey.lerp(rust,.46),opacity)
		cc[k+6] = Color(rust,opacity*.97)
		cc[k+7] = Color(rust,0.)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),_wash_grid,xy,cc)

# Strangle. The shoulder folds draw in first. The two loose lengths lag,
# then fall to different heights on either side of the target.
static func _knot(c:Node2D,_h:Vector2,p:Vector2,u:float,n:int) -> void:
	var a := Brush._gate(u,.004,.078,.428,.824)
	if a<.006:return
	var wrap := smoothstep(.0,.254,u)
	var tug := smoothstep(.185,.398,u)
	var fall := smoothstep(.13,.56,u)
	var uncoil := smoothstep(.424,.746,u)
	var snap := Brush._gate(u,.108,.258,.441,.766)
	var pull := sin(PI*tug)
	var spread := 329.+145.*wrap-214.*tug+43.*pull
	var center := p+Vector2(-62.*(1.-wrap),-182.+91.*fall+34.*wrap)
	var left := center+Vector2(-spread,32.-58.*tug)
	var right := center+Vector2(spread*.94,-53.+27.*tug)
	var clasp := center+Vector2(-spread*.77,35.-58.*tug)
	var wine := Color("532b41")
	var ochre := Color("ba6941")
	var gold := Color("f3be77")
	var cream := Color("ffe2b5")
	# A low, loose back fold turns into a diagonal crossing at the shoulder.
	_wash(c,left+Vector2(-36.,63.),left+Vector2(83.,-173.),right+Vector2(-206.,-78.),right+Vector2(28.,66.),119.-19.*tug,wine,ochre,gold,a,1.5+wrap)
	var lag := 121.*(1.-wrap)+56.*pull
	var west := left+Vector2(-183.-lag-149.*uncoil,218.+94.*fall-42.*pull)
	var east := right+Vector2(232.+lag+103.*uncoil,164.+122.*fall+43.*pull)
	_drape(c,left+Vector2(102.,-31.),left+Vector2(-192.,-56.),west+Vector2(144.,-46.),west,114.-14.*tug,1.8+fall,a)
	_drape(c,right+Vector2(-91.,-54.),right+Vector2(101.,-6.),east+Vector2(-179.,-12.),east,94.+16.*fall,4.3+fall,a)
	_wash(c,right+Vector2(56.,-58.),right+Vector2(-113.,164.),left+Vector2(87.,96.),left+Vector2(-57.,-31.),131.-26.*tug,wine,ochre,gold,a,wrap-.86)
	_wash(c,left+Vector2(-55.,-39.),left+Vector2(98.,142.),right+Vector2(-164.,-43.),right+Vector2(42.,26.),86.-17.*tug,wine,ochre,cream,a,1.43+tug)
	# The knot rolls across the left fold. No closed loop or upturned tips.
	var k := Vector2(86.-19.*tug,93.-28.*tug)
	_wash(c,clasp-k,clasp+Vector2(8.,-53.),clasp+Vector2(-7.,59.),clasp+k,83.,wine,ochre,gold,snap,.7+fall)
	if n>12:
		_wash(c,clasp+Vector2(-k.x,k.y),clasp+Vector2(-44.,-12.),clasp+Vector2(58.,13.),clasp+Vector2(k.x,-k.y),49.,ochre,gold,cream,snap*.84,1.+tug)
	_glow(c,clasp,144.+65.*pull,snap*.78,false)


# A matching pair only folds shut on the ally's confirmed attack.
# Both jaws stay to either side of the target's native number.
static func close_flank(c:Node2D,at:Vector2,t:float,entry:float) -> void:
	if not at.is_finite() or t<0. or t>.32:return
	var open := smoothstep(.0,.094,t)
	var a := 1.-smoothstep(.093,.301,t)
	for side:float in [-1.,1.]:
		var ally := side==entry
		var span := (347. if ally else 242.)*(1.-open)+87.
		var tip := at+Vector2(side*span,31.)
		var offset := Vector2(133.*side,89.)
		var edge := tip+offset
		var dye := AZURE if ally else GOLD
		_wash(c,edge,edge+Vector2(0.,-42.),tip+Vector2(side*66.,-6.),tip,23.,IRIS,dye,SILVER,a,.32)
		_wash(c,tip,tip+Vector2(side*31.,4.),edge-Vector2(0.,106.),edge-Vector2(0.,201.),31.,IRIS,dye,SILVER,a,.58)

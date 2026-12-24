extends RefCounted

## Persistent costume surfaces and their painter-ordered passes.
## State holds simulation values; Paint submits to the original canvas/RID.

const Paint := preload("res://gemini_silent/scripts/hakimi_constellation_paint.gd")
const State := preload("res://gemini_silent/scripts/hakimi_constellation_state.gd")
var _frame: State
var _painter: Paint


func _init(frame_in: State, painter_in: Paint) -> void:
	_frame = frame_in
	_painter = painter_in

const GOLD := Color("ffbe69")
const ICE := Color("8ce9f7")
const IRIS := Color("a9a0fc")
const ROSE := Color("ecabe7")
const INK := Color("353158")
const MANTLE := preload("res://gemini_silent/vfx_hd/vfx_hd_11_refractive_prism_cloak.png")
const FOG := preload("res://gemini_silent/vfx_hd/vfx_hd_10_toxic_fog_plume.png")
const GAZE := preload("res://gemini_silent/vfx_hd/vfx_hd_15c_sneaky_eyes.png")
const DROPLET := preload("res://gemini_silent/vfx_hd/vfx_hd_13b_accelerant_drop.png")

# Four physical surfaces share one wind field. The combat snapshot owns lifetime.
const NIGHT := preload("res://gemini_silent/vfx_hd/hakimi_mantle.png")
const EMERALD := Color("74e8d2")
const SAIL := Rect2(157,523,565,460)
const FLASK := Rect2(866,522,444,477)


func _update_chart(delta: float) -> void:
	_frame._root = Vector2(-8,-130)+(_frame._belt-Vector2(0,-134)).clamp(Vector2(-43,-50),Vector2(45,26))*.79
	var dt:=minf(delta,.045)
	_frame._wind(dt)
	_frame._fade = (1.0-0.30*_frame._spot)*(1.0-.67*_frame._turn_fade)
	if _frame._chart_dirty:
		_frame._recount_chart()
	var goal:=_frame._goal_rest
	var sky:=_frame._sky_rest
	var wave:=_frame._wave_rest
	var sail:=_frame._sail_rest
	_frame._billow=lerpf(_frame._billow,goal,1.0-exp(-dt*4.6))
	_frame._dusk=_frame._billow*(1.0 if _frame._high else .86)
	_frame._chart=smoothstep(.08,.58,sky)*_frame._fade
	_frame._boat=minf(1.0,sail*1.5)*_frame._fade
	_frame._length=minf(lerpf(234.+186.*_frame._dusk,176.+45.*_frame._dawn,_frame._close_silk),426.*_frame._room)
	_frame._highpoint=lerpf(100.+211.*_frame._dusk,68.+26.*_frame._dawn,_frame._close_silk)
	_frame._lake=maxf(_frame._chart*smoothstep(.45,1.,_frame._dusk),wave*.78*_frame._fade)*(1.-_frame._close_silk*(.87-.2*_frame._dawn))
	_frame._bias=lerpf(_frame._bias,_frame._dusk,1.0-exp(-dt*3.1))
	_rig(dt)


func _land(u: float,v: float) -> Vector2:
	var d:=1.0-u
	var index:=clampi(int(d*8),0,7)
	var displacement:=lerpf(_frame._cloth[index],_frame._cloth[index+1],d*8-index)-_frame._cloth[0]
	var free:=smoothstep(.06,.98,d)
	var rip:=free*(sin(2.14*_frame._clock+u*8.5+v*2.4)*4.55+displacement*.83)
	var rise:=lerpf(-13.0,-27.0,_frame._dusk)*d
	var wave:=exp(-pow((u-.51)/.183,2.0))
	rise-=wave*(21.0+_frame._dusk*27.0)*(1.0-smoothstep(.36,.84,v))*(.57+_frame._boat*.43)
	var crease:=sin(_frame._clock*1.71+v*6.3+u*6.4)*free
	var lip:=smoothstep(.67,.99,v)
	var pinned:=smoothstep(.0,.55,d)
	var height:=(v-.50)*_frame._highpoint*(.62+.38*pinned)
	var reach:=-d*_frame._length+free*(crease*5.6+sin(_frame._clock*1.18+v*7.1)*4.8)
	# The hem has its own drag. The shoreline is lower than the cloth pin.
	var y:=height+rise+rip+sin(4.05*d)*9.0+lip*_frame._bias*5.0
	return _frame._root+Vector2(reach,_cowl(d,v,y))


# A low, pleated train, opening only once it has cleared the hair and tail.
# Keep the scene marks attached to the very same deformed cloth as the sky.
func _cowl(d:float,v:float,y:float) -> float:
	var width:=clampf(_frame._length,190.,430.)
	var travel:=d*width
	var blend:=smoothstep(58.,159.,travel)
	var fall:=smoothstep(0.,130.,travel)
	var seam:=-16.+fall*12.+4.*_frame._air*fall
	return lerpf(seam+(v-.48)*(14.+98.*fall),y,blend)

# Same surface as _land. A column shares its drift, anchor and falloff.
# The UV grid depends only on the existing quality tier.
var _cloth_uv:=PackedVector2Array()
var _heights:=PackedFloat64Array()
var _lifts:=PackedFloat64Array()
var _shades:=PackedFloat64Array()
var _lips:=PackedFloat64Array()
var _shine:=PackedFloat64Array()


func _prepare_weave(cols:int,rows:int) -> void:
	_cloth_uv.clear()
	_heights.clear()
	_lifts.clear()
	_shades.clear()
	_lips.clear()
	_shine.clear()
	for j in range(rows+1):
		var v:=float(j)/rows
		_heights.append(v)
		_lifts.append(smoothstep(.58,1.0,v))
		_shades.append(.91+.06*smoothstep(.3,.62,v))
		_lips.append(smoothstep(.67,.99,v))
		_shine.append(1.0-smoothstep(.36,.84,v))
	for i in range(cols+1):
		for v in _heights:
			_cloth_uv.append(Vector2(float(i)/cols,v))


func _textile() -> void:
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var count:=13 if _frame._high else 9
	var rows:=4 if _frame._high else 3
	var indices:=_painter._grid_index(count,rows)
	var dim:=(count+1)*(rows+1)
	if _cloth_uv.size()!=dim:
		_prepare_weave(count,rows)
	pts.resize(dim)
	colors.resize(dim)
	for j in range(rows+1):_row_rip[j]=sin(_frame._clock*1.18+_heights[j]*7.1)*4.8
	var alpha:=_frame._chart*(1.-.07*_frame._lit("shadowmeld"))*(1.-_frame._close_silk if not _frame._packed_party() else 1.)
	var cursor:=0
	for i in range(count+1):
		var u:=float(i)/count
		var phase:=7.0*u+_frame._clock*1.71
		var d:=1.0-u
		var index:=clampi(int(d*8),0,7)
		var displacement:=lerpf(_frame._cloth[index],_frame._cloth[index+1],d*8-index)-_frame._cloth[0]
		var free:=smoothstep(.06,.98,d)
		var base_y:=lerpf(-13.0,-27.0,_frame._dusk)*d
		var wave:=exp(-pow((u-.51)/.183,2.0))*(21.0+_frame._dusk*27.0)
		var lift_base:=.13*sin(phase-2.8)
		var loose:=smoothstep(.03,.96,d)
		var dimming:=.06*smoothstep(.49,.88,u)
		var pinned:=.62+.38*smoothstep(.0,.55,d)
		var fall:=sin(4.05*d)*9.0
		var tide:=2.14*_frame._clock+u*8.5
		var travel:=d*clampf(_frame._length,190.,430.)
		var ramp:=smoothstep(0.,130.,travel)
		var shoulder:=-16.+ramp*12.+4.*_frame._air*ramp
		var connect:=smoothstep(58.,159.,travel)
		for j in range(rows+1):
			var v:=_heights[j]
			var crease:=sin(phase+v*5.9)*.081+sin(phase*1.52-v*6.6)*.043
			var light:=1.10+loose*crease-dimming
			var lift:=lift_base*_lifts[j]
			var shade:=_shades[j]
			colors[cursor]=Color((light+lift)*shade,light*.99*shade,1.01*light*shade,alpha)
			var rip:=free*(sin(tide+v*2.4)*4.55+displacement*.83)
			var rise:=base_y-wave*_shine[j]*(.57+_frame._boat*.43)
			var curl:=sin(_frame._clock*1.71+v*6.3+u*6.4)*free
			var height:=(v-.50)*_frame._highpoint*pinned
			var reach:=-d*_frame._length+free*(curl*5.6+_row_rip[j])
			var y:=height+rise+rip+fall+_lips[j]*_frame._bias*5.0
			pts[cursor]=_frame._root+Vector2(reach,lerpf(shoulder+(v-.48)*(14.+98.*ramp),y,connect))
			cursor+=1
	if not _painter._wet_points.is_empty(): _painter._flush_wash()
	RenderingServer.canvas_item_add_triangle_array(_painter.back_canvas.get_canvas_item(),indices,pts,colors,_cloth_uv,PackedInt32Array(),PackedFloat32Array(),NIGHT.get_rid())
	if not _frame._packed_party():_mantle_fold(false)


func _crescent() -> Vector2:
	return _land(.133,.442)+Vector2(1.,11.)*_frame._show(3)+Vector2(-19.,-3.)*_frame._lit("serpent_form")

# A moving crescent is a uniformly scaled silhouette. Triangulate once.
var _moon_points:=PackedVector2Array()
var _moon_faces:=PackedInt32Array()


func _cut_moon() -> void:
	for i in 25:
		var a:=lerpf(-1.6,-5.62,float(i)/24.0)
		_moon_points.append(Vector2(cos(a),sin(a)))
	for i in 17:
		var t:=float(i+1)/19.0
		_moon_points.append(_moon_points[24].bezier_interpolate(Vector2(-.38,1.05),Vector2(-.97,-.35),_moon_points[0],t))
	_moon_faces=Geometry2D.triangulate_polygon(_moon_points)


# The sky is a folded route map. When the valley fills, keep the chart above its western ridge.
func _plot25(amount:float) -> void:
	var gold:=_frame._herald(State.PLAN)
	var keep:=_frame._answer(State.PLAN)
	var occupied:=smoothstep(.01,.69,_frame._lit("serpent_form"))
	var rhythm:=sin(_frame._clock*1.35)
	var centre:=_land(.364,.39)+Vector2(-3.,-6.)
	var summit:=_land(.145,.212)
	summit.y=minf(summit.y,-254.+_frame._cloth[7]*.32)-14.*minf(1.,_frame._room*1.19)
	summit.x=minf(summit.x,-305.)*minf(1.,_frame._room*1.19)
	centre=centre.lerp(summit,occupied)
	var z:=(1.-.25*occupied-.06*_frame._crowd+.09*gold)*clampf(_frame._room*1.7,.68,1.)
	var swing:=-.087+.026*rhythm
	var size:=115.*z
	var point:=centre+Vector2(0.,11.*z)
	var hue:=Color("f7dfab")
	var pulse:=fposmod(_frame._clock*.22,1.)
	_painter._glow(centre,size*.74,Color("776bd7"),.39*amount)
	_painter._ink(_painter.back_canvas,0,point,size*(.91+.19*keep),swing,amount*(.81+.16*gold),Color("ddd7ff"))
	var last:=Vector2.ZERO
	for j in 4:
		var d:=j/3.
		var xx:=lerpf(-60.,57.,d)*z
		var dur:=absf(d-.5)*2.
		var yy:=(-8.+(-14. if j%2 else 5.)+sin(_frame._clock*1.63+float(j))*(2.+gold*2.))*z
		var loc:=centre+Vector2(xx*(1.-.23*keep),yy-10.*keep*dur).rotated(swing)
		if j>0:
			var travel:=fposmod(pulse*3.,1.)
			var shine:=floori(pulse*3.)==j-1
			var mid:=last.lerp(loc,.5)+Vector2(0.,3.*z)
			_painter._stroke(last,mid,loc,1.74*z,Paint.PEARL,GOLD,amount*.95)
			if shine:
				var spark:=last.bezier_interpolate(last.lerp(mid,.67),loc.lerp(mid,.67),loc,travel)
				_painter._glow(spark,10.*z,Paint.PEARL,.76*amount)
				_painter._disk(spark,1.7*z,Color(Paint.PEARL,amount))
		if not _painter._wet_points.is_empty():_painter._flush_wash()
		var tip:=(1. if j in [0,3] else .65)+.34*gold
		_painter._ink(_painter.back_canvas,6,loc,(19.+5.*rhythm)*z*tip,swing,amount,hue)
		last=loc
	if keep>.005:
		_painter._ink(_painter.back_canvas,8,point-Vector2(-9.,keep*19.),43.*z,swing+keep*.11,keep*amount)


func _moon() -> void:
	var cen:=_crescent()
	if _frame._packed_party():
		cen=_frame._pendant(4)+(Vector2(-37.,-10.) if _frame._packed_above() else Vector2(-29.,-42.)*lerpf(.42,1.,_frame._side_span()))
	var r:=13.+_frame._dusk*5.3+_frame._flare(State.TRACK)*3.5
	var opacity:=_frame._lit(State.TRACK)
	var quiet := _frame._clearance*(1.-_frame._herald(State.TRACK))
	opacity*=1.-.29*quiet
	if not _frame._packed_party():
		# Keep the crescent on the upper hem, away from the planner's pages.
		var occupied := _frame._lit(State.PLAN)
		cen+=Vector2(-7.,-17.)*occupied
		r*=1.-.16*occupied
	if opacity>0.005:
		_painter._glow(cen,r*2.1,GOLD,opacity*.33*(1.-.41*quiet))
		if _moon_points.is_empty():
			_cut_moon()
		var disk:=Transform2D(0.,Vector2(r,r),0.,cen)*_moon_points
		if not _painter._wet_points.is_empty(): _painter._flush_wash()
		RenderingServer.canvas_item_add_triangle_array(_painter.back_canvas.get_canvas_item(),_moon_faces,disk,PackedColorArray([Color(Paint.PEARL,opacity)]))
		_painter._stroke(cen+Vector2(-r,0),cen+Vector2(-r*0.7,r),cen+Vector2(r*0.68,r*.65),1.9,GOLD,Paint.PEARL,opacity*.92)
	var p:=_frame._lit(State.PLAN)*(.82+.18*_frame._herald(State.PLAN))
	if p > 0.0 and not _frame._packed_party():
		_plot25(minf(1.,p*1.25))
	elif p > 0.0:
		var points:=[_land(.221,.397),_land(.305,.364),_land(.376,.457),_land(.486,.435)]
		if _frame._lit("serpent_form")>.03 and not _frame._packed_party():
			points=[_land(.086,.37),_land(.147,.271),_land(.201,.298),_land(.255,.239)]
		if _frame._packed_party():
			var base:=cen+Vector2(6.,-20.)
			var zoom:=lerpf(.72,1.,_frame._side_span())
			points=[base,base+Vector2(29.,-22.)*zoom,base+Vector2(51.,-11.)*zoom,base+Vector2(76.,-42.)*zoom]
		if _frame._packed_party() and _frame._packed_above():
			# The line bends with the keepsake. Avoid the upper HUD, even at the apex.
			points=[cen+Vector2(6.,-18.),cen+Vector2(28.,-28.),cen+Vector2(47.,-20.),cen+Vector2(72.,-33.)]
		var last:Vector2=points[0]
		for i in points.size():
			var pos:Vector2=points[i]
			if i>0:
				if not _painter._wet_points.is_empty(): _painter._flush_wash()
				_painter.back_canvas.draw_line(last,pos,Color(Paint.PEARL,p*.95),2.19,true)
			var pulse:=pow(maxf(0,cos(_frame._age*6.0-i*.8)),6)*_frame._flare(State.PLAN)
			_painter._glow(pos,10.0+5*pulse,GOLD,p*.46)
			_painter._disk(pos,3.68+float(pulse)*2.5,Color(Paint.PEARL,p))
			last=pos
	# Each secondary power illuminates a distinct feature in the valley or sky.
	var sites:=[Vector2(.248,.606),Vector2(.366,.532),Vector2(.167,.32),Vector2(.22,.284),Vector2(.13,.552),Vector2(.307,.634),Vector2(.291,.245),Vector2(.41,.638),Vector2(.452,.547)]
	for j in sites.size():
		var key:String=_frame.families[0][j+3]
		var power:=0.0 if key in ["energy_next_turn","tools_of_the_trade"] else _frame._lit(key)*(1.-.65*_frame._crowd)
		if power<.004:
			continue
		var v:Vector2=sites[j]
		var at:=_land(v.x,v.y)
		var col:= [GOLD,ROSE,ICE,Paint.PEARL][j%4] as Color
		_painter._glow(at,16,col,power*.42)
		if j%3==0:
			_painter._star(at,4.9,col,power,0.13*sin(_frame._clock))
		elif j%3==1:
			_painter._stroke(at+Vector2(-14,-4),at+Vector2(-5,2),at+Vector2(9,-1),1.75,col,Paint.PEARL,power)
		else:
			_painter._disk(at,2.3,Color(col,power))
			_painter._disk(at+Vector2(-7,3),1.3,Color(col,power*.86))
	var pen:=_frame._lit("bullet_time")
	if pen>0:
		_painter._stroke(_land(.21,.687),_land(.32,.66),_land(.363,.7),2.8,ROSE,Paint.PEARL,pen)
	if _frame._dusk>0.01:
		var alpha:=_frame._chart*_frame._dusk
		# Distant moving stardust follows a band, never a halo around the head.
		for j in (6 if _frame._high else 3):
			var u:=0.068+0.49*fposmod(j*0.38196+0.032*_frame._clock,1)
			var v:=.28+.27*u+.095*sin(3.1*j+_frame._clock*0.45)
			var a:=alpha*(.41+.38*cos(_frame._clock*1.6+2.8*j))
			var pt:=_land(u,v)
			_painter._disk(pt,1.42 if j%3==0 else .85,Color(Paint.PEARL,a))
			if j%5==1:
				_painter._glow(pt,9.5,ROSE,0.45*a)


# R21. The 96 px radial ink tile has the same falloff as _light.
# Insets remain inline with the other wet marks, in original painter order.
func _reflected_light(at:Vector2,radius:Vector2,tint:Color) -> void:
	_painter._wet_tri.append_array(_painter._grid_index(1,1,_painter._wet_points.size()))
	_painter._wet_points.append(at-radius)
	_painter._wet_points.append(at+Vector2(radius.x,-radius.y))
	_painter._wet_points.append(at+Vector2(-radius.x,radius.y))
	_painter._wet_points.append(at+radius)
	for i in 4:
		_painter._wet_colors.append(tint)
		_painter._wet_uv.append(Paint._GLOW_UV[i])

# Row terms are invariant across the grid and change only at a tier switch.
var _lip_uv:=PackedVector2Array()
var _sea_warp_axis:=PackedFloat64Array()
var _sea_alpha:=PackedFloat64Array()
var _sea_v:=PackedFloat64Array()
var _sea_t:=PackedFloat64Array()
var _sea_sin:=PackedFloat64Array()
var _sea_soft:=PackedFloat64Array()
var _sea_band:=PackedColorArray()
var _sea_swell:=PackedFloat64Array()
var _sea_edge:=PackedFloat64Array()
var _sea_bulge:=PackedFloat64Array()
var _sea_silk:=PackedFloat64Array()


func _prepare_tide(cols:int,rows:int) -> void:
	_sea_edge.resize(cols+1)
	_sea_bulge.resize(cols+1)
	_sea_silk.resize(cols+1)
	for i in range(cols+1):
		var u:=float(i)/cols
		_sea_edge[i]=smoothstep(.015,.235,minf(u,1.-u))
		_sea_bulge[i]=sqrt(maxf(0.,1.-pow(2.*u-1.,2.)))
		_sea_silk[i]=exp(-pow((u-.24)/.23,2.))
	_sea_v.resize(rows+1)
	_sea_t.resize(rows+1)
	_sea_sin.resize(rows+1)
	_sea_soft.resize(rows+1)
	_sea_band.resize(rows+1)
	_sea_swell.resize(rows+1)
	_sea_alpha.resize(rows+1)
	_sea_warp_axis.resize((cols+1)*(rows+1))
	for j in range(rows+1):
		var v:=float(j)/rows
		_sea_v[j]=v
		_sea_t[j]=v*v*.46+v*.54
		_sea_sin[j]=sin(PI*v)
		_sea_soft[j]=smoothstep(.0,.22,v)*(1.-smoothstep(.69,1.,v))
		_sea_alpha[j]=_sea_soft[j]*(.81+.15*_sea_t[j])
		for i in range(cols+1):_sea_warp_axis[i*(rows+1)+j]=(float(i)/cols-.5)*(v-.58)*58.
		var c:=Color("433661").lerp(Color("e1c6e4"),smoothstep(.19,.74,v))
		_sea_band[j]=c.lerp(Color("6a527e"),smoothstep(.71,.99,v)*.61)


func _tide_surface(reach:float) -> void:
	var cols:=12 if _frame._high else 9
	var rows:=5 if _frame._high else 4
	var n:=(cols+1)*(rows+1)
	var xy:=PackedVector2Array()
	var tint:=PackedColorArray()
	var uv:=PackedVector2Array()
	xy.resize(n)
	tint.resize(n)
	uv.resize(n)
	var atlas:=Vector2(Paint.HARBOR.get_size())
	var base_uv:=Paint.LAKE.position/atlas
	var factor:=Paint.LAKE.size/atlas
	var hue:=Color("9b86b9")
	var glint:=_frame._clock*1.41
	if _sea_v.size()!=rows+1:_prepare_tide(cols,rows)
	for j in range(rows+1):
		_sea_swell[j]=sin(_sea_v[j]*14.+glint)
	var free:=.6+.4*_frame._dusk
	var extent:=reach+148.
	var idx:=0
	for i in range(cols+1):
		var u:=float(i)/cols
		var bulge:=_sea_bulge[i]
		var edge:=_sea_edge[i]*_frame._lake
		var x:=-reach+u*extent
		var ridges:=sin(u*13.-glint)*3.+cos(u*20.+1.6*glint)*1.76
		var drift:=3.1*sin(u*12.+glint*1.11)
		var back:=-13.-(53.+26.*_frame._dusk)*bulge+free*ridges
		var near:=-10.+bulge*20.+ridges*.52
		var silk:=_sea_silk[i]
		back-=silk*18.*free
		for j in range(rows+1):
			var v:=_sea_v[j]
			var t:=_sea_t[j]
			var wave:=sin(v*28.+8.*u+glint*1.27)
			var delta:=_sea_swell[j]+1.22*wave
			var xx:=x+_sea_warp_axis[idx]+delta*(2.6+v)
			var y:=lerpf(back,near,t)+_sea_sin[j]*(wave*3.+drift)
			xy[idx]=Vector2(xx,y)
			var refraction:=Vector2(clampf(u+delta*.009,.004,.995),clampf(v+sin(v*19.+glint+u*9.)*.024,.005,.991))
			uv[idx]=base_uv+refraction*factor
			var c:=_sea_band[j].lerp(hue,.24+.10*wave)
			tint[idx]=Color(c,edge*_sea_alpha[j])
			idx+=1
	if not _painter._wet_points.is_empty():_painter._flush_wash()
	RenderingServer.canvas_item_add_triangle_array(_painter.back_canvas.get_canvas_item(),_painter._grid_index(cols,rows),xy,tint,uv,PackedInt32Array(),PackedFloat32Array(),Paint.HARBOR.get_rid())


# Split the reflection into brush marks. The bright side travels up the crest;
# the dark side recedes into the fabric. No horizontal cut at either end.
func _sea_fold(a:Vector2,b:Vector2,c:Vector2,w:float,k:float,warm:bool) -> void:
	if k<.004:return
	var shade:=Color("433558")
	var mid:=Color("a66cb5") if warm else Color("8273c8")
	var edge:=Color("ffd2a3") if warm else Color("b6deff")
	var down:=Vector2(0.,w*.46)
	_painter._stroke(a+down,b+down*1.46,c+down,w*1.13,Color("352449"),shade,.71*k)
	_painter._stroke(a,b,c,w,Color("5c4f91"),mid,.79*k)
	_painter._stroke(a,b-down*.76,c,w*.46,mid,Color("c1a8e4"),.71*k)
	_painter._stroke(a,b-down*1.43,c,maxf(1.44,w*.135),edge,mid,.87*k)


func _shore() -> void:
	if _frame._lake<=.18 or _frame._close_silk>.9:return
	var reach:=lerpf(minf(159.,412.*_frame._room),_frame._length*.93,_frame._chart)
	var sw:=_frame._clock*1.5
	var lift:=3.*sin(sw)
	var dim:=_frame._lake*(.63+.32*_frame._dusk)
	if not _painter._wet_points.is_empty():_painter._flush_wash()
	_painter.back_canvas.draw_texture_rect(_painter._light,Rect2(-reach-22.,-29.,reach+145.,48.),false,Color("1b142b",.73*_frame._lake))
	_tide_surface(reach)
	# Water is the continuation of the lower hem. Keep the centre clear for the valley.
	if _frame._chart>.08:
		var end:=_land(.13,.89)
		var seam:=Vector2(clampf(end.x,-reach+23.,-81.),clampf(end.y,-90.,-33.))
		_sea_fold(seam,Vector2(-reach-11.,-9.+lift),Vector2(-.50*reach,-14.),9.6,dim*.72,true)
		var path:=_crescent()
		var gleam:=dim*_frame._lit(State.TRACK)
		if gleam>.05:
			for i in 4:
				var p:=Vector2(path.x+12.*i+sin(sw+i)*7.,-31.+8.*i)
				var r:=Vector2(3.+3.1*i,.5)
				_painter._stroke(p-r,p+Vector2(-1,1.7),p+r,2.-.28*i,GOLD,ROSE,gleam*(.64-.09*i))
	for j in 2:
		var leg:=_frame._boot if j==0 else _frame._instep
		var at:=Vector2(clampf(leg.x,-115.,114.),-4.2 if j==0 else -9.3)
		var support:=_frame._support[j]
		var power:=_frame._lake*support
		var pulse:=sin(_frame._landing[j]*PI)
		_reflected_light(at,Vector2(49.,12.),Color("1b142f",_frame._lake*(.26+.59*support)))
		if power<.03:continue
		var length:=Vector2(26.+6.*sin(sw+j)+pulse*21.,0.)
		_painter._stroke(at-length,at+Vector2(0.,8.+4.*pulse),at+length,2.2,ROSE,Paint.PEARL,power*.66)
		if pulse>.08:
			_painter._stroke(at-length,at-Vector2(0.,14.+11.*pulse),at+length,2.8,ICE,IRIS,power*pulse)
	# Reflections are short horizontal brushstrokes, not a stack of rings.
	for j in 14:
		var a:=_frame._lit(_frame.families[1][j])
		if a<.005 or j==1 or j==2 or _frame.families[1][j] in ["wraith_form","abrasive","sneaky","speedster","master_planner","intangible","shadowmeld","double_damage"]:continue
		var x:=-.67*reach+float(j)*(reach*.62+65.)/13.
		var y:=-6.-(j%4)*5.+sin(_frame._clock*1.7+j)*1.45
		var p:=Vector2(x,y)
		var hue:=ICE if j%3==0 else (ROSE if j%3==1 else GOLD)
		_painter._stroke(p-Vector2(11.,0.),p+Vector2(4,2.),p+Vector2(21.,-1.),1.87,hue,Paint.PEARL,.57*a*dim)

# Cut the paper back out of its atlas. Keep the two sails hinged to the keel.
# UVs and seams follow the actual hand-painted folds of the old illustration.
const _PAPER25:=[Vector2(27,347),Vector2(159,366),Vector2(310,350),Vector2(416,434),Vector2(130,443),Vector2(543,296),Vector2(210,299),Vector2(62,334),Vector2(305,29),Vector2(323,346),Vector2(315,97),Vector2(347,268),Vector2(415,289),Vector2(502,300),Vector2(182,343)]
const _PAPER_FACES := [Vector3i(0,1,4),Vector3i(1,2,4),Vector3i(2,3,4),Vector3i(2,5,3),
	Vector3i(0,14,1),Vector3i(14,6,1),Vector3i(1,6,2),Vector3i(6,7,8),Vector3i(6,8,2),Vector3i(9,11,12),
	Vector3i(10,11,12),Vector3i(10,12,13),Vector3i(9,12,13),Vector3i(9,13,5)]

var _voyage_uv25:=PackedVector2Array()
var _voyage_ix25:=PackedInt32Array()


func _paper25(pos:Vector2,span:float,roll:float,alpha:float,turn:float) -> void:
	if not _painter._wet_points.is_empty():_painter._flush_wash()
	var normalized:=PackedVector2Array(_PAPER25)
	# Left edge of sail and the two facets of the prow are cut separately.
	if _voyage_uv25.is_empty():
		for p in _PAPER25:_voyage_uv25.append((SAIL.position+p)/Vector2(Paint.VOYAGE.get_size()))
		for k in _PAPER_FACES:_voyage_ix25.append_array(PackedInt32Array([k.x,k.y,k.z]))
	# The hull rocks as a unit. The two page-shaped sails open in opposite directions.
	var scale0:=span/538.
	var wind:=sin(_frame._clock*1.8)*.5
	var pigment:=PackedColorArray()
	for n in normalized.size():
		var at:=normalized[n]
		if n==8:at+=Vector2(-18.-41.*turn+13.*wind,-31.-21.*turn)
		if n==10:at+=Vector2(9.+25.*turn,-8.+12.*turn)
		if n==12:at+=Vector2(14.+12.*wind,3.)
		if n==7:at+=Vector2(-15.*turn,7.*wind)
		if n==3 or n==4:at.y+=9.
		normalized[n]=pos+((at-Vector2(288.,255.))*scale0).rotated(roll)
		var c:=Color("d0adcb") if n in [3,4] else Color("fff3e6")
		if n==8 or n==10:c=Color(1.18,1.13,1.13)
		pigment.append(Color(c,alpha))
	RenderingServer.canvas_item_add_triangle_array(_painter.back_canvas.get_canvas_item(),_voyage_ix25,normalized,pigment,_voyage_uv25,PackedInt32Array(),PackedFloat32Array(),Paint.VOYAGE.get_rid())
	var mast:=normalized[8].lerp(normalized[2],.55)-Vector2(46.*scale0,0.)
	_painter.back_canvas.draw_line(normalized[8],normalized[2],Color("fbd598",alpha*.91),1.13,true)
	_painter.back_canvas.draw_polyline(PackedVector2Array([normalized[0],normalized[1],normalized[2],normalized[5]]),Color("ffdc98",alpha*.97),1.38,true)
	_painter._ink(_painter.back_canvas,6,mast,span*(.23+.12*turn),roll,alpha)
	var rim:=pos+Vector2(2.,span*.343)
	_painter._glow(rim,span*.27,Color("eab588"),alpha*.34)
	for i in 3:
		var sway:=sin(_frame._clock*1.6+i*.7)*4.
		var v:=rim+Vector2(sway,3.2*i)
		_painter.back_canvas.draw_line(v-Vector2(13.-3.*i,-.4),v+Vector2(12.-2.*i,.2),Color("ffdbb0",alpha*(.63-.165*i)),1.4,true)


func _distant_boat() -> Vector2:
	var tools:=_frame._lit("tools_of_the_trade")
	var drift:=Vector2(sin(_frame._clock*.74)*5.,2.2*sin(_frame._clock*1.35))
	var water:=_land(.311,.749)+drift
	if _frame._close_silk>.01:
		var bank:=_frame._pinbone+Vector2(-162.-25.*_frame._dawn,38.+5.*sin(_frame._clock*1.62+3.73))+drift
		water=water.lerp(bank,_frame._close_silk)
	return water-Vector2(tools*6.+18.*tools*_frame._lit("serpent_form"),5.*_frame._herald("tools_of_the_trade")-12.*tools*_frame._lit("serpent_form"))


func _river() -> void:
	var pos:=_distant_boat()
	var tools:=_frame._lit("tools_of_the_trade")
	var turn:=_frame._herald("tools_of_the_trade")
	var tip:=_frame._accent(4)
	for j in range(5,9):tip=maxf(tip,_frame._accent(j))
	tip=maxf(tip,turn)
	var span:=(76.+24.*tools+16.*tip)*(1.-_frame._crowd*.21-.19*_frame._close_silk)
	var a:=_frame._boat*(.95+.05*tip)
	var keel:=pos+Vector2(-2.,span*.30)
	var roll:=.031+sin(1.23*_frame._clock)*.07
	_painter._tex(Paint.LAKE,keel,Vector2(span*1.88,span*.43),-.04,a*.76,Color("c8bafa"))
	_painter._stroke(keel-Vector2(span*.88,5.),keel+Vector2(0.,8.),keel+Vector2(span*.54,-4.),1.9,IRIS,Paint.PEARL,a*.8)
	_painter._glow(pos+Vector2(-4.,-7.),span*.51,Color("f6b77a"),.31*tools*a)
	_paper25(pos,span,roll,a,turn)
	for i in range(4,9):
		var rest:=(i-4)*4.5
		for j in _frame.families[i].size():
			var k:String=_frame.families[i][j]
			var vel:=_frame._lit(k)
			if vel<.003:continue
			var loc:=keel+Vector2(11.+j*8.-4.*i+rest*2.,rest*.66+sin(_frame._clock*1.3+j)*2.1-1.)
			var c:=GOLD if i==6 else (IRIS if i==8 else ROSE)
			_painter._stroke(loc-Vector2(3,1),loc,loc+Vector2(6.,-.7),1.8,c,Paint.PEARL,vel*(.23+.51*tip))


func _sail() -> void:
	var a:=_frame._boat
	if _frame._chart>.48 and not _frame._packed_party():return
	if a<=0.005:
		return
	var drift:=Vector2(7.5*sin(.86*_frame._clock),.59*_frame._cloth[5]+1.8*sin(1.8*_frame._clock+.51))
	var co:=Vector2(maxf(-172.-39.*_frame._dusk,-315.*_frame._room),-217.-42.*_frame._dusk-21.*(1.-_frame._room))+drift-_frame._parallax*.42
	var keel:=co+Vector2(-4,20+5*_frame._dusk)
	var span:=(83.0+11.0*_frame._dusk)*(.74+.26*smoothstep(.14,.77,_frame._ship_fill))
	var white:=Color("ffecf7")
	# A current of silver wash under the keel. Break before the tail.
	var crest:=keel+Vector2(-9,2+2*sin(_frame._clock*1.87))
	var wake:=keel+Vector2(-54,7.5)
	var sea:=Vector2(127+_frame._dusk*61,17+_frame._dusk*9)
	_painter._tex(Paint.LAKE,keel+Vector2(-12,4),sea,-.090+sin(_frame._clock*.91)*.04,a*.60,Color("cfdefc"))
	_painter._stroke(crest+Vector2(46,-8),crest+Vector2(5,16),wake,2.9,Paint.PEARL,IRIS,a*.93)
	_painter._stroke(wake-Vector2(35,17),wake+Vector2(-6,3),crest,2.7,IRIS,ICE,a*.68)
	var spill:=_land(.59,.386) if _frame._chart>.01 else co+Vector2(42,39)
	_painter._stroke(crest+Vector2(6,1),keel+Vector2(41,-7),spill,4.3,Color("c2a5fa"),IRIS,a*.53)
	_painter._stroke(crest+Vector2(5,5),keel+Vector2(34,-5),spill+Vector2(-22,4),1.46,Paint.PEARL,ROSE,a*.68)
	for n in 8:
		var z:=fposmod(.13*n+.19*_frame._clock,1)
		var splash:=crest+Vector2(-110*z,-7*sin(PI*z)+3.0*sin(30.0*z))
		_painter._disk(splash,.84+.61*sin(z*PI),Color(white,a*(1.0-z)))
	_painter._glow(co,span*.80,Color("d8b5ff"),a*.26)
	_painter._tex(SAIL,co,Vector2(span,span*.81),.04+sin(1.23*_frame._clock)*.066,a,Color("f8e6ef"))
	# Five constellations in the lee of the sail.
	for j in 5:
		var cur:=co+Vector2(-span*.54-9*j,-5-3.9*j+3.2*sin(_frame._clock+j))
		var p:=_frame._lit(_frame.families[4][j])
		if p>.004:
			_painter._star(cur,5.9+j*.34,white,p,-.25)
			_painter._stroke(cur,cur+Vector2(14,-3),co+Vector2(-18,-1),1.35,white,IRIS,p*.78)
		var plate:=_frame._lit(_frame.families[5][j])
		if plate>.004:
			var start:=keel+Vector2((j-2)*10,7-1.3*pow(j-1,2))
			_painter._stroke(start-Vector2(6,2),start+Vector2(0,3),start+Vector2(6,-2),2.75,ICE,Paint.PEARL,plate)
			_painter._glow(start,9.4,ICE,.44*plate)
		var lamp:=_frame._lit(_frame.families[6][j])
		if lamp>.004:
			var spark:=co+Vector2(2+10*j, -span*.33+3.9*j+1.8*sin(.9*_frame._clock+2*j))
			_painter._glow(spark,11.4,GOLD,.58*lamp)
			_painter._disk(spark,3.45,Color(Paint.PEARL,lamp))
	for j in 6:
		var gust:=_frame._lit(_frame.families[7][j])
		if gust>.004:
			var end:=keel+Vector2(28+9*j,-7-j*4)
			if _frame.families[7][j]=="no_block":
				_painter._stroke(keel+Vector2(-26,11),keel+Vector2(-9,21),keel+Vector2(14,15),2.28,Color("63337e"),Color("cc77b1"),gust)
			else:
				_painter._stroke(end+Vector2(-43,-36-2.3*j),end+Vector2(-27,-4+2*sin(_frame._clock+j)),end,1.36,IRIS,Color("ffc9ab"),gust*.85)
		var ink:=_frame._lit(_frame.families[8][j])
		if ink>.004:
			var center:=keel+Vector2(-74+9*j,5+j*1.65+sin(_frame._clock*1.35+j)*2.0)
			_painter._stroke(center+Vector2(-8,0),center+Vector2(1,6),center+Vector2(11,1),2.14,Color("53296b"),Color("bc7bb4"),ink)
	if _frame._stray>.004:
		_painter._star(keel-Vector2(53,2),5.5,white,_frame._stray*_frame._fade)

const BRIDGE_UV := Rect2(3,24,1530,431)
const CLOUD_UV := Rect2(3,475,1530,214)


func _hem(u:float) -> Vector2:
	var edge:=_frame._silk_end.lerp(_frame._silk_tip,u)
	var slope:=sin(u*PI)
	edge.y+=slope*(11.0*sin(7.1*u+1.38+_frame._clock*.91)-7.0*cos(4.1*u))
	edge.y+=slope*(_frame._silk_sag+6.0*cos(6.0*u+_frame._clock*1.7))+u*_frame._cloth[6]*.65
	return edge


func _fastener(u:float) -> Vector2:
	# Follow the painted lower lip of the near fold (UV runs right to left).
	if _frame._show(3)>.004:
		return _pleat(u)+Vector2(0,-6.+3.*_frame._dusk)
	var thickness:=sin(u*PI)
	var v:=.32+.51*exp(-pow((u-.54)*5.7,2.0))+.06*thickness
	return _hem(u)+Vector2(0,(v-.5)*_frame._band_size)


func _rig(dt:float) -> void:
	var deep:=minf(_frame._dusk*1.6,1.0)
	var tension:=minf(dt*8.4,1.)
	_frame._parallax=_frame._parallax.lerp((_frame._chest-Vector2(7,-178)).clamp(Vector2(-55,-44),Vector2(55,40))*.52+Vector2(9.7*sin(_frame._clock*.91),4.3*cos(_frame._clock*1.49)),tension)
	_frame._air=sin(.81*_frame._clock)
	_frame._basil=cos(1.33*_frame._clock)
	var box:=_frame._show(3)
	var vial:=_frame._show(2)
	_frame._ribbon=maxf(box,vial)
	if _frame._ribbon<=.004:
		_frame._pins.fill(Vector2.ZERO)
		_frame._speeds.fill(Vector2.ZERO)
		return
	_frame._both=lerpf(_frame._both,smoothstep(.018,.25,minf(_frame._major[2],_frame._major[3])),minf(dt*7.1,1.))
	# Only the complete night mantle has a train. Otherwise use the sewn hip pocket.
	_frame._case_fold=1.
	if _frame._packed_party():_frame._case_fold=0.
	var span:=minf(260.+minf(1.,_frame._both+deep*.50)*107.+deep*58.,416.*_frame._room)
	_frame._silk_end=_frame._root+Vector2(-1,-26)+(_frame._shoulder-Vector2(-8,-187)).clamp(Vector2(-36,-28),Vector2(30,23))*.49
	_frame._silk_tip=Vector2(-span,-195.-deep*29.)+Vector2(_frame._parallax.x*.69+_frame._air*6.,_frame._parallax.y*.63+7.*_frame._basil)
	_frame._silk_sag=-7.+10.0*_frame._air+_frame._parallax.y*.62
	_frame._band_size=46.+15.*deep
	_frame._loop0=clampf(173./span,.395,.76)
	_frame._loop1=lerpf(_frame._loop0,.852,_frame._both)
	for i in 2:
		var at:=_fastener(_frame._loop0 if i==0 else _frame._loop1)
		var sp:=Vector2.ZERO
		var kick:=0.0
		if dt>.00005 and _frame._pins[i]!=Vector2.ZERO:
			var speed:=(at-_frame._pins[i])/dt
			sp=_frame._speeds[i].lerp(speed.limit_length(310.),minf(1.,dt*17.))
			kick=(sp-_frame._speeds[i]).dot(Vector2(cos(_frame._angles[i]),sin(_frame._angles[i])))
		var period:=26. if i==0 else 37.
		var velocity:=_frame._omega[i]+clampf(kick/(80. if i==0 else 64.),-.72,.72)
		var force:=period*(.068*sin(_frame._clock*1.87+i*1.35)+.052*cos(_frame._clock*2.38-.8*i)-sin(_frame._angles[i]))
		velocity=(velocity+dt*force)*exp(-dt*(3.68 if i==0 else 3.03))
		_frame._omega[i]=clampf(velocity,-3.8,3.8)
		_frame._angles[i]=clampf(_frame._angles[i]+_frame._omega[i]*dt,-.51,.51)
		_frame._speeds[i]=sp
		_frame._pins[i]=at


func _depth() -> void:
	if _frame._chart<.005:
		return
	# The valley stays distant. The bridge and lower cloud bank have
	# separate camera offsets, so the sky is visible through the arches.
	var far:=_land(.435,.689)
	var rise:=_frame._parallax*Vector2(.79,.41)
	var length:=_frame._length*.609
	var bridge:=far+Vector2(-.5,5.1)-rise*.90
	var mist:=_frame._clock*.61
	var ledge:=_frame._chart*smoothstep(.50,.94,_frame._dusk)*.43
	if ledge<.03:return
	_painter._plane(CLOUD_UV,far+Vector2(18.*sin(mist),-10.)-rise*.45,Vector2(length*.98,length*.141),-.06,.47*ledge,Color("cfbfef"))
	_painter._plane(BRIDGE_UV,bridge,Vector2(length,length*.267),-.037+.022*_frame._air,ledge*.99,Color("efd7ed"))
	_painter._plane(CLOUD_UV,bridge+Vector2(-17.*cos(mist),length*.106+2.5*_frame._basil)-rise*.65,Vector2(length*1.02,length*.11),-.03,ledge*.64,Color("a996d4"))
	for i in 3:
		var post:=bridge+Vector2(([-.198,.081,.287][i] as float)*length,-length*(.037 if i==1 else .017))
		var gold:=ledge*(.69+.22*sin(2.12*_frame._clock+i))
		_painter._glow(post,9.7,GOLD,gold*.75)
		if not _painter._wet_points.is_empty(): _painter._flush_wash()
		_painter.back_canvas.draw_circle(post,1.38,Color(Paint.PEARL,gold))


func _border() -> void:
	if _frame._ribbon<.005 or _frame._case_fold>.995:
		return
	var woven:=smoothstep(.002,.24,_frame._show(3))
	if woven>.999:
		return
	var count:=17 if _frame._high else 9
	var pts:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=_painter._grid_index(count,1)
	for j in range(count+1):
		var u:=float(j)/count
		var p:=_hem(u)
		var shade:=.92+.079*sin(_frame._clock*2.14+u*6.)
		var tone:=Color(shade,.97*shade,.98,_frame._ribbon*(1.-woven)*(1.-_frame._case_fold))
		pts.append(p-Vector2(0,_frame._band_size*.5))
		pts.append(p+Vector2(0,_frame._band_size*.5))
		uv.append(Vector2(1.-u,.709))
		uv.append(Vector2(1.-u,.967))
		colors.append(tone)
		colors.append(tone)
	if not _painter._wet_points.is_empty(): _painter._flush_wash()
	RenderingServer.canvas_item_add_triangle_array(_painter.back_canvas.get_canvas_item(),indices,pts,colors,uv,PackedInt32Array(),PackedFloat32Array(),Paint.RIDGE.get_rid())


func _pleat(u:float) -> Vector2:
	var mid:=smoothstep(0.,.34,u)*(1.-smoothstep(.625,1.,u))
	var p:=_hem(u)
	var hinge:=_frame._silk_end.lerp(_frame._silk_tip,.5)
	var twist:=(u-.5)*(_frame._angles[0]*80.-18.)
	var drop:=_frame._silk_sag*.48+17.+_frame._cloth[4]*.52
	var open:=_frame._accent(3)
	p.y=lerpf(p.y,hinge.y+twist+drop-9.*open,mid)
	p.x+=sin(u*PI)*(_frame._angles[0]*14.-6.*open)
	if _frame._case_fold>.01 and _frame._show(3)>.004:
		var inset:=_hip_socket()+Vector2((.5-u)*64.,0.).rotated(-.71)
		return p.lerp(inset,_frame._case_fold)
	return p


func _hip_socket() -> Vector2:
	return _frame._belt+Vector2(-30.,21.)


func scabbard_at() -> Vector2:
	return _pleat(.566)*3. if _frame._ribbon>.01 else Vector2(-487,-401)


func _blades() -> void:
	var a:=_frame._show(3)*(1.-_frame._case_fold)
	if a<=.004:
		return
	var glow:=_frame._accent(3)
	var height:=84.+18.*_frame._both+9.*_frame._dusk+13.*glow
	var count:=18 if _frame._high else 12
	var points:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	for i in range(count+1):
		var u:=float(i)/count
		var f:=_pleat(u)
		var h:=height*(1.-.13*cos(TAU*u))
		var sheen:=.92+.08*sin(6.*u+_frame._clock*1.5)
		var tone:=Color(sheen+.11*glow,.96*sheen+.12*glow,1.,a)
		points.append(f-Vector2(0,h*.604))
		points.append(f+Vector2(0,h*.396))
		uv.append(Vector2(1.-u,.005))
		uv.append(Vector2(1.-u,.428))
		colors.append(tone)
		colors.append(tone)
	if not _painter._wet_points.is_empty(): _painter._flush_wash()
	RenderingServer.canvas_item_add_triangle_array(_painter.back_canvas.get_canvas_item(),_painter._grid_index(count,1),points,colors,uv,PackedInt32Array(),PackedFloat32Array(),Paint.WEFT.get_rid())
	var tip:=_pleat(.613)
	var hilt:=_pleat(.366)
	var clasp:=_pleat(.438)
	var ghost:=_frame._lit("phantom_blades")
	if ghost>.005:
		_painter._stroke(tip-Vector2(33,4),tip+Vector2(7,43),hilt+Vector2(14,15),5.,IRIS,ICE,ghost*.86)
		_painter._stroke(tip-Vector2(44,4),tip+Vector2(4,46),hilt+Vector2(25,12),2.,ICE,IRIS,ghost*.85)
	if glow>.005:
		for j in 3:
			var corner:=tip+Vector2(3.-4.*j,(float(j)-1.)*height*.132+3.)
			_painter._stroke(corner-Vector2(27.+glow*12.,(1.-j)*9.),corner,hilt+Vector2(4.,11.*j-12.),2.6,ICE,Paint.PEARL,glow)
			_painter._star(corner,4.+glow*3.,Paint.PEARL,glow,.18)
	var dart:=_frame._lit("helical_dart")
	if dart>.005:
		_painter._stroke(tip+Vector2(0,17),clasp+Vector2(12.,25.),hilt+Vector2(9,-13),3.1,ROSE,Paint.PEARL,dart)


func _vial() -> void:
	var a:=_frame._show(2)*(1.-_frame._case_fold)
	if a<=.004:
		return
	var size:=.68+.32*smoothstep(.12,.81,_frame._glass_fill)
	var tilt:=_frame._angles[1]-.095
	var pin:=_frame._pins[1]
	var c:=pin+Vector2(-5,62).rotated(tilt)*size
	var neck:=c+Vector2(5,-17).rotated(tilt)*size
	var cen:=c+Vector2(6,9).rotated(tilt)*size
	_painter._rope(pin,neck-Vector2(0,3).rotated(tilt)*size,a)
	_painter._pin(pin,a)

	var ebb:=Vector2(cen.x-4,-12)
	_painter._tex(Paint.LAKE,ebb,Vector2(72,10)*size,-.03,.48*a,Color("9dc4dc"))
	_painter._glow(cen,37*size,Color("82c9d9"),a*.18)
	var fog:=_frame._lit("noxious_fumes")
	if fog>.004:
		if not _painter._wet_points.is_empty(): _painter._flush_wash()
		_painter._stamp(_painter.back_canvas,FOG,neck+Vector2(15,-13),Vector2(95,53),-.32,fog*.67,Color("9ed7d9"))
		for j in 4:
			var t:=fposmod(.55*_frame._clock+.25*j,1)
			var bubble:=neck+Vector2(23*t+5*sin(t*7.3),-47*t)
			_painter._disk(bubble,1.9+1.2*t,Color(EMERALD,fog*(1.0-t)))
	var amber:=_frame._lit("accelerant")
	_painter._tex(FLASK,c,Vector2(71,78)*size,tilt,a*(1.-amber),Color("e8e1fa"))
	_painter._star(neck+Vector2(6,-4),6.2,Paint.PEARL,_frame._lit("concoct"),.3)


func _focus(j:int) -> Vector2:
	if j>=2 and _frame._packed_party():return _frame._pendant(j)
	if j==3 and _frame._case_fold>.5:return _hip_socket()
	if j==2 and _frame._case_fold>.5:return _frame._glass_socket
	match j:
		0: return _crescent()
		1: return _land(.52,.737)
		2: return _frame._pins[1]+Vector2(-5,62).rotated(_frame._angles[1]-.095)*(.68+.32*smoothstep(.12,.81,_frame._glass_fill))
		3: return _pleat(.48)
	if _frame._chart>.48:return _distant_boat()
	return Vector2(maxf(-172.-39.*_frame._dusk,-315.*_frame._room),-217.-42.*_frame._dusk-21.*(1.-_frame._room))+Vector2(7.5*sin(.86*_frame._clock),.59*_frame._cloth[5]+1.8*sin(1.8*_frame._clock+.51))-_frame._parallax*.42


func _echo_notes() -> void:
	if _frame._notes.is_empty():
		return
	for j in _frame._notes:
		# Shared sail: combine adjacent knots for a simultaneous snapshot.
		if j>=4 and _frame._last_note!=j and _frame._notes.size()>2:
			var side:Array=_frame._notes[j]
			if side[1]:
				var beat:=float(side[0])
				_inset(side[3],beat,sin(PI*beat)*.7*_frame._fade,.83,_focus(j))
			continue
		var e:Array=_frame._notes[j]
		var t:=float(e[0])
		var proc:=bool(e[1])
		if not proc and not _frame._cast.is_empty():continue
		if str(e[2]) in REWORK_IDS:continue
		if not _frame._packed_party() and (j==2 or str(e[2]) in ["serpent_form","abrasive","afterimage","footwork"]):continue
		var at:=_focus(j)
		var accent:=1. if _frame._last_note==j else (.78 if _frame._notes.size()==2 else .37)
		var shade:=_frame._fade*accent*(.73 if not proc or not _frame._cast.is_empty() else .91)
		var celadon:bool=j==2
		var cold:bool=j==3 or j==1
		var hue:=EMERALD if celadon else (ICE if cold else GOLD)
		var origin:=_frame._root+Vector2(-26.,14.)
		var start:=at if proc else origin
		var end:=origin if proc else at
		var arc:=(start+end)*.5+Vector2(-6.,(52. if j==2 or j==3 else -58.))
		var u:=smoothstep(.025,.79 if proc else .48,t)
		var pos:=start.lerp(arc,u).lerp(arc.lerp(end,u),u)
		var turn:=(arc.lerp(end,u)-start.lerp(arc,u)).angle()
		var travel:=sin(PI*u)*shade
		if travel>.004 and accent>.82:
			var prev:=maxf(0.,u-.41)
			var trail:=start.lerp(arc,prev).lerp(arc.lerp(end,prev),prev)
			_painter._stroke(trail,start.lerp(arc,prev).lerp(arc.lerp(end,prev),u),pos,6.8,IRIS,hue,travel)
			_painter._swatch(1,pos-Vector2(25.,0.).rotated(turn),Vector2(82.,76.),turn+.62,travel)
			_painter._glow(pos,22,hue,travel*.86)
			_painter._star(pos,9.5,Paint.PEARL,travel,turn)
		var reach:=smoothstep(.0 if proc else .17,.22 if proc else .50,t)
		var bloom:=reach*(1.-smoothstep(.46,.98,t))*shade
		if bloom<.004:
			continue
		var size:=(.47+.56*reach+.19*t)*(1. if _frame._high else .84)*(.78 if not proc else .94)
		_painter._glow(at,70.*size,hue,bloom*.46)
		if celadon:
			_painter._swatch(2,at+Vector2(0,-8),Vector2(145,137)*size,.085*sin(TAU*t),bloom)
			_painter._swatch(0,at+Vector2(10,-14),Vector2(57,54)*size,t*.8,bloom)
		elif cold:
			_painter._swatch(1,at+Vector2(6.,-5.),Vector2(150,103)*size,-.44+t*.74,bloom)
			_painter._swatch(0,at+Vector2(11,2),Vector2(76,80)*size,t*.74,bloom*.96)
		else:
			_painter._swatch(0,at,Vector2(133,142)*size,.5*t-.25,bloom)
			_painter._stroke(at+Vector2(-67,7)*size,at+Vector2(0.,-23.)*size,at+Vector2(65,10)*size,4.,GOLD,Paint.PEARL,bloom*.87)
		if proc:
			_inset(e[3],t,bloom,size,at)
		if proc and j==3:
			# Shared shiv, independent evidence. Accuracy lights the clasp.
			# Phantom leaves a second translucent cutting arc at the tip.
			if "phantom_blades" in e[3]:
				_painter._swatch(1,_pleat(.607)+Vector2(-13,-19.*reach),Vector2(121.,92.)*size,-2.54-.35*t,bloom)
				_painter._stroke(at+Vector2(30,12),at+Vector2(-49,44),at+Vector2(-81,-29.*reach),5.,ROSE,IRIS,bloom)
		if proc:
			_painter._swatch(0,end,Vector2(76.,79.)*(.5+.5*u),t*.6,smoothstep(.5,.78,t)*(1.-smoothstep(.78,.99,t))*shade)


# Local details share a budget with the existing glow. Carrier marks describe
# the event even when a different cue has the character's attention.
func _inset(keys:Array,t:float,power:float,size:float,at:Vector2) -> void:
	if power<.004:
		return
	for id in keys:
		match id:
			"fan_of_knives":
				for i in 3:
					var p:=at+Vector2(-31.-31.*t,(i-1)*(13.+16.*t))
					_painter._star(p,6.5,ICE,power,.16*i)
			"noxious_fumes","accelerant":
				var drop:=at+Vector2(12.+22.*sin(t*PI),-33.-20.*t)
				_painter._stamp(_painter.back_canvas,DROPLET,drop,Vector2(19,29)*size,.36,power)
			"afterimage","speedster":
				var shadow:=_frame._boot+Vector2(-24.-57.*t,-1.)
				_painter._stroke(shadow,shadow+Vector2(25.,-19.),_frame._boot,5.,IRIS,ICE,power)
				_painter._swatch(1,shadow,Vector2(85.,45.)*size,.26,power*.85)
			"footwork","abrasive","sneaky":
				var heel:=_frame._instep+Vector2(-4,-8.)
				_painter._swatch(0,heel,Vector2(65.,70.)*size,t*.51,power)
			"well_laid_plans","master_planner","tools_of_the_trade":
				var p:=_land(.52,.35)
				_painter._swatch(0,p,Vector2(79.,84.)*size,-t*.77,power)
				_painter._stroke(p,p+Vector2(-26.,19.),at,4.,ROSE,GOLD,power)
			"serpent_form","intangible":
				var p:=at+Vector2(-15.,-49.*t)
				_painter._swatch(2,p,Vector2(111.,104.)*size,t*.85,power)

			"automation","prep_time","stratagem","nostalgia","entropy":
				# Stars peel from their own place in the wake, fly upwind, and fade.
				var index: int = _frame.families[4].find(id)
				var sign:=-1. if index%2==1 else 1.
				var from:=at+Vector2(-40.-index*9.,-5.-3.9*index)
				var to:=from+Vector2(-28.*sign*t,-46.*sin(t*PI))
				_painter._stroke(from,from+Vector2(-27.,-18.),to,4.,IRIS,Paint.PEARL,power)
				_painter._star(to,10.*size,Paint.PEARL,power,.7*t)
			"plating","fasten","beacon_of_hope":
				# Unfold a second paper edge under the keel, starting at the active plate.
				var x: float = (_frame.families[5].find(id)-2)*10.
				var keel:=at+Vector2(x,23.+sin(t*PI)*11.)
				var w:=size*(18.+t*29.)
				_painter._stroke(keel-Vector2(w,7.),keel+Vector2(1.,15.),keel+Vector2(w,-8.),5.8,ICE,Paint.PEARL,power)
				_painter._swatch(0,keel,Vector2(59.,64.)*size,-t*.58,power)
			"strength","panache","calamity","rolling_boulder":
				var index: int = _frame.families[6].find(id)
				var lamp:=at+Vector2(2.+10.*index,-24.+4.*index)
				var high:=lamp+Vector2(13.*sin(t*PI),-32.*t)
				_painter._stroke(lamp,lamp-Vector2(16.,13.),high,5.,ROSE,GOLD,power)
				_painter._glow(high,25.*size,GOLD,power)
				_painter._star(high,12.*size,Paint.PEARL,power,-t*.56)
			"mayhem":
				var gust:=at+Vector2(32.+24.*t,-6.)
				_painter._stroke(at-Vector2(33.,45.),gust-Vector2(37.,-5.),gust,5.,IRIS,ROSE,power)
				_painter._swatch(1,gust,Vector2(84.,58.)*size,t-.4,power)


func _fleeting() -> void:
	# The glow travels outward on arrival and returns on removal. The gameplay
	# signal drives it; no turn length or charge count is inferred from the clock.
	var energy:=_frame._lit("energy_next_turn")
	var event:=float(_frame._signals.get("energy_next_turn",0))
	var rest:=Vector2(-161,-92+.36*_frame._cloth[5]+3*sin(2.13*_frame._clock))
	if _frame._chart>.24:
		rest=_land(.346,.557)+Vector2(0,1.8*sin(2.13*_frame._clock))
	var anchor:=Vector2(-77,-117)+Vector2(0,_frame._cloth[2])
	if energy>.003 or absf(event)>.0:
		var t:=smoothstep(.0,.54,absf(event))
		var between:=1.0 if event==0 else (t if event>0 else 1.0-t)
		var point:=anchor.lerp(rest,between)+Vector2(0,-47*sin(PI*between))
		var pulse:=sin(t*PI)
		var power:=maxf(energy,pulse)*_frame._fade
		var scale_mark:=1.62-.24*_frame._chart
		_painter._glow(point,33+17*pulse,Color("eeb473"),power*.65)
		var sail:=Vector2(21*scale_mark,-7)
		_painter._stroke(point-sail,point+Vector2(4,9.5),point+sail,1.74,Color("f7ac60"),Paint.PEARL,power*.91)
		_painter._stroke(point-sail*1.63,point+Vector2(-15,-6),point-Vector2(8,1),1.6,ROSE,Paint.LACE,power*.80)
		_painter._star(point,(12.3+7*pulse+1.1*sin(_frame._clock*3.7))*scale_mark,Color("ffad4d"),power,.05+.13*sin(_frame._clock*3.4))
		if absf(event)>.0:
			var prev:=clampf(between-.30*signf(event),0,1)
			var lag:=anchor.lerp(rest,prev)+Vector2(0,-47*sin(PI*prev))
			_painter._stroke(lag,lag.lerp(point,.66)+Vector2(0,-16),point,3.1,ROSE,Paint.PEARL,pulse*power)
		for n in 4:
			var phase:=_frame._clock*1.26+n*1.57
			_painter._disk(point+Vector2(19*cos(phase),9*sin(phase)).rotated(-.38),1.56,Color(Paint.LACE,power*.86))
	if _frame._signals.is_empty() and _frame._chart >= .11:
		return
	# Brief signals share a quiet anchor at rest. Each group has one incoming or returning glint.
	for g in (1 if _frame._signals.is_empty() else _frame.families.size()):
		var site:=Vector2(-222,-193)
		match g:
			0: site=Vector2(-155,-119)
			1: site=Vector2(-108,-19)
			2: site=_focus(2)
			3: site=_pleat(.50)
		var fired:=false
		for id in _frame.families[g]:
			if not id in State.BRIEF or id=="energy_next_turn" or id in REWORK_IDS:
				continue
			var amount:=_frame._lit(id)
			var age:=float(_frame._signals.get(id,0))
			if amount<.004 and absf(age)<.001:
				continue
			var j:=int(_frame.families[g].find(id))
			var origin:=site+Vector2(-10.5*(j%4),-7*(j/4))
			if g==0 and _frame._chart<.11 and amount>.004 and not id in ["nightmare","draw_cards_next_turn","free_skill","bullet_time"]:
				_painter._star(origin,6.4,IRIS,amount,-.14)
			if absf(age)<.001 or fired:
				continue
			fired=true
			var progress:=smoothstep(0,.55,absf(age))
			var glint:=origin+Vector2(12,-36)*(1-progress if age>0 else progress)
			var tint:=Paint.LACE if age>0 else Color("ccbde4")
			_painter._star(glint,6.5,tint,sin(progress*PI)*_frame._fade,.12)

const LEAF := preload("res://gemini_silent/vfx_hd/vfx2_star_card_blue_gold.png")
const WARD := preload("res://gemini_silent/vfx_hd/vfx_hd_03_star_prism_shield.png")
const SHARD := preload("res://gemini_silent/vfx_hd/vfx_hd_08c_crystal_shard.png")
const SERP_M := preload("res://gemini_silent/vfx_hd/vfx_hd_09c_serpent_layer_center_mid.png")
const SERP_L := preload("res://gemini_silent/vfx_hd/vfx_hd_09c_serpent_layer_left_near.png")
const SERP_R := preload("res://gemini_silent/vfx_hd/vfx_hd_09c_serpent_layer_right_far.png")
const BRIAR := preload("res://gemini_silent/vfx_hd/vfx_hd_14b_abrasive_vine_ribbon.png")
const THORN := preload("res://gemini_silent/vfx_hd/vfx_hd_14c_crystal_thorn_a.png")
const WIND := preload("res://gemini_silent/vfx_hd/vfx_hd_16b_footwork_wind_ribbon.png")
const GLINT := preload("res://gemini_silent/vfx_hd/vfx_hd_17b_accuracy_glint.png")


# Stitch long-lived details into existing surfaces. Only the worn group can
# spend its ink. Short effects keep their previous time envelope.
func _embroidery() -> void:
	var airy:=1.-.47*_frame._crowd
	var wave:=sin(_frame._clock*1.87)
	var quiet_card:=Color("c6dbf8")
	if _frame._packed_party() and _frame._show(3)>.004:
		var ghost:=_frame._lit("phantom_blades")
		if ghost>.004 and _frame._case_fold<.5:
			var draw:=.44+.56*sin(1.79*_frame._clock)
			var hilt:=_pleat(.49)+Vector2(-6.*draw,17.+3.*wave)
			var tilt:=-1.72+.13*wave+.045*_frame._angles[0]
			var under:=.13 if _frame._cast in ["phantom_blades","fan_of_knives","infinite_blades"] else .73
			_painter._silver_at(hilt,(79.+10.*draw)*airy,tilt,sin(_frame._clock*2.05),ghost*under)
	if _frame._boat>.004 and (_frame._chart<=.48 or _frame._packed_party()):
		var mast:=_focus(4)
		var plate:=_frame._lit("plating")
		if plate>.004:
			_painter._stamp(_painter.back_canvas,WARD,mast+Vector2(-26.,18.),Vector2(27.,31.)*airy,.03,plate)
		var flame:=_frame._lit("panache")
		if flame>.004:
			_painter._star(mast+Vector2(14.,-26.+2.*wave),9.7,GOLD,flame,.5)
		var beacon:=_frame._lit("beacon_of_hope")
		if beacon>.004:
			_painter._swatch(0,mast+Vector2(0.,-29.),Vector2(58.,61.)*airy,-.15,beacon)
		var stone:=_frame._lit("rolling_boulder")
		if stone>.004:
			_painter._stamp(_painter.back_canvas,SHARD,mast+Vector2(27.,1.),Vector2(18.,24.)*airy,.34+_frame._clock*.64,stone*.94,IRIS)
		var timer:=_frame._lit("prep_time")
		if timer>.004:
			_painter._stamp(_painter.back_canvas,Paint.SAND,mast+Vector2(-37.,-11.),Vector2(17.,27.),-.2,timer)
		var lamp:=_frame._lit("calamity")
		if lamp>.004:
			_painter._silver_center(mast+Vector2(37.,-13.),47.*airy,.49,.66*sin(_frame._clock*1.46),lamp)
		var picked:=_frame._lit("stratagem")
		if picked>.004:
			_painter._stamp(_painter.back_canvas,LEAF,mast+Vector2(-47.,-17.),Vector2(17.,26.)*airy,-.3,picked)


func _party_charms() -> void:
	var box:=_frame._show(3)
	var glass:=_frame._show(2)
	var alpha:=maxf(_frame._boat,maxf(box,glass))
	if alpha<.005:return
	var above:=_frame._packed_above()
	var size:=.76 if above else 1.
	var crest:=_frame._pendant(4)+Vector2(0.,13. if above else 0.)
	var fan:=_frame._pendant(3)
	var flask:=_frame._pendant(2)
	var pin:=crest+Vector2(-9.,23.)*size
	if above:
		# Fold the existing shoulder ribbon behind the ear, then braid it into the
		# hanging knife case. No straight plumb lines down the character's face.
		var hook:=Vector2(-54.,-215.)+((_frame._root-Vector2(-8.,-130.))*.16).limit_length(7.)
		var knot:=fan+Vector2(-9.,4.)
		var bow:=Vector2(-80.+7.*sin(_frame._clock*1.73),-272.)
		_painter._stroke(hook,bow,knot,13.,IRIS,Color("9177bb"),.69*alpha)
		_painter._stroke(hook+Vector2(2.,0.),bow+Vector2(6.,0.),knot,2.3,ROSE,Paint.PEARL,.83*alpha)
		_painter._stroke(knot,knot.lerp(pin,.55)+Vector2(-10.,-8.),pin,5.,IRIS,ROSE,.6*alpha)
		_painter._star(knot,5.2,Paint.PEARL,.69*alpha)
	else:
		var start:=_frame._root+Vector2(13.,4.)
		var mid:=pin.lerp(start,.52)+Vector2(0,45.)
		_painter._stroke(start,mid,pin,9.,IRIS,ICE,.62*alpha)
		_painter._stroke(start,mid+Vector2(0.,8.),pin,2.,Paint.PEARL,ROSE,.94*alpha)
	_painter._pin(pin,alpha)
	if _frame._boat>.004:
		_painter._glow(crest,43.*size,ROSE,_frame._boat*.29)
		_painter._tex(SAIL,crest,Vector2(82.,66.)*size,.071*sin(_frame._clock*1.23),_frame._boat,Color("fff3fa"))
		_painter._star(crest+Vector2(15.,-14.)*size,6.*size,Paint.PEARL,_frame._boat*.87)
	if box>.004:
		var tilt:=-.15+_frame._angles[0]*.16
		_painter._rope(pin,fan+Vector2(36.,-8.)*size,box)
		if not _painter._wet_points.is_empty():_painter._flush_wash()
		# The pocket and fan move as one. Use existing atlas frames in a single
		# contiguous pass, so the three readable silhouettes share a texture.
		var dims:=Vector2(111.,41.)*size
		_painter.back_canvas.draw_set_transform(fan+Vector2(0.,6.)*size,tilt)
		_painter.back_canvas.draw_texture_rect_region(Paint.WEFT,Rect2(-dims*.5,dims),Rect2(0.,5.,1536.,430.),Color(1.,1.,1.,box))
		_painter.back_canvas.draw_set_transform(Vector2.ZERO)
		_painter._star(fan+Vector2(2.,4.)*size,6.5*size,GOLD,box*.86)
	if glass>.004:
		var tilt:=_frame._angles[1]-.15
		_painter._rope(pin,flask+Vector2(4.,-17.).rotated(tilt)*size,glass)
		_painter._glow(flask,32.*size,ICE,glass*.16)
		_painter._tex(FLASK,flask,Vector2(60.,66.)*size,tilt,glass*(1.-_frame._lit("accelerant")),Color("e2eafa"))


# Close states show a short piece of the same sky. The left tip curves back,
# with the lining on the underside. Sampling just the middle of the mountain
# texture keeps the tower and the upper curl reserved for a fully opened sky.
# The hem has two faces. A second, delayed fold carries the reflected star.
# Footwork pulls a cool slipstream along the underside of the very same seam.
func _folded_horizon() -> void:
	var echo:=_frame._lit("afterimage")
	var step:=_frame._lit("footwork")
	var glow:=_frame._herald("afterimage")
	var wind:=_frame._herald("footwork")
	var a:=_frame._close_silk*_frame._chart
	var breadth:=minf(222.+46.*echo+26.*_frame._dawn+19.*glow+18.*wind,390.*_frame._room)
	if breadth<56.:return
	var pin:=_frame._pinbone+Vector2(-1.,4.)
	if not _painter._wet_points.is_empty():_painter._flush_wash()
	if echo>.015:
		_mirror_train(pin,breadth,echo,step,glow,wind,a*echo*.81,1)
	if step>.015:
		_mirror_train(pin,breadth,echo,step,glow,wind,a*step,2)
	_mirror_train(pin,breadth,echo,step,glow,wind,a,0)

var _pleats25:=PackedVector4Array()
var _ripples25:=PackedVector3Array()
var _seam_uv25:Array[PackedVector2Array]=[]


func _cut_silk25(n:int) -> void:
	for layer in 3:
		var uv:=PackedVector2Array()
		for i in range(n+1):
			var d:=float(i)/n
			var arc:=sin(d*PI)
			if layer==0:
				var free:=smoothstep(.0,.70,d)
				_pleats25.append(Vector4(d,arc,free,smoothstep(.61,1.,d)))
				_ripples25.append(Vector3(18.*sin(PI*d*1.66),17.*sin(d*5.)*free,smoothstep(.07,.47,d)*(.6+.4*arc)))
			for j in 4:
				var v:=j/3.
				if layer==1:uv.append(Vector2(.564-.409*d,.6-.32*v+.03*arc))
				elif layer==2:uv.append(Vector2(.59-.38*d,.397+.231*v))
				else:uv.append(Vector2(.614-.483*d,.282+.415*v-.034*arc))
		_seam_uv25.append(uv)


func _mirror_train(pin:Vector2,breadth:float,echo:float,step:float,glow:float,wind:float,a:float,layer:int) -> void:
	var back:=layer==1
	var stream:=layer==2
	var t:=_frame._clock*1.61-(.68 if back else (.32 if stream else 0.))
	var verts:=PackedVector2Array()
	var cols:=PackedColorArray()
	var edge:=PackedVector2Array()
	var shades:=PackedColorArray()
	var seed:=Vector2.ZERO
	var size:=0.
	var n:=24
	if _pleats25.is_empty():_cut_silk25(n)
	var uv:PackedVector2Array=_seam_uv25[layer]
	verts.resize((n+1)*4)
	cols.resize((n+1)*4)
	edge.resize(n+1)
	shades.resize(n+1)
	var sway:=Vector4(sin(t),sin(t+5./3.),sin(t+10./3.),sin(t+5.))*1.94
	var corner:=19. if back else 18.+7.*sin(t)
	var tone:=Color("b5f3ff") if stream else (Color("ffb4cf") if back else Color("ffd699"))
	var width:=breadth*(1.053 if back else (1.083 if stream else 1.))
	for i in range(n+1):
		var params:=_pleats25[i]
		var d:=params.x
		var arc:=params.y
		var free:=params.z
		var curl:=params.w
		var drift:=(sin(5.4*d+t)*8.8+_frame._cloth[7]*.51)*free
		var x:=pin.x-d*width+curl*corner
		var y:=lerpf(pin.y,_frame._root.y-4.,free)+_ripples25[i].x+drift-6.*glow*arc
		y+=free*(8.-25.*step+16.*echo)+curl*(9.+34.*step-22.*echo)
		var h:=(21.+29.*arc+15.*echo+7.*_frame._dawn+10.*glow)*(.69+.31*free)*(1.-.986*curl)
		if back:
			y+=curl*(24.+14.*cos(t))
			y-=free*(30.+12.*glow+11.*sin(t+2.1*d))+8.*arc
			h*=.78
		if stream:
			y+=free*(27.+11.*wind+12.*sin(t*.84+d*6.1))+7.*arc
			x+=_ripples25[i].y
			h=(16.+16.*arc+14.*wind)*(.60+.4*free)*(1.-.985*curl)
		for j in 4:
			var v:=float(j)/3.
			var pt:=Vector2(x+(.35-d)*h*(v-.5)*arc,y+(v-.47)*h+sway[j]*arc)
			verts[i*4+j]=pt
			var light:=.88+.15*v+.15*sin(8.7*d+1.8*v+t)+glow*.15
			var c:=Color(light,light*.97,1.04,a)
			if back:c=Color(1.20*light,.79*light,1.04,a*(.68+.30*v))
			if stream:c=Color(.69*light,1.11*light,1.14,a*.85)
			cols[i*4+j]=c
			if j==3:
				edge[i]=pt
				shades[i]=Color(tone,a*_ripples25[i].z)
				if i==17:seed=pt-Vector2(0.,.50*h)
				if i==17:size=h
	RenderingServer.canvas_item_add_triangle_array(_painter.back_canvas.get_canvas_item(),_painter._grid_index(n,3),verts,cols,uv,PackedInt32Array(),PackedFloat32Array(),NIGHT.get_rid())
	_painter.back_canvas.draw_polyline_colors(edge,shades,1.8 if not stream else 2.1,true)
	if stream:
		var path:=edge[18].lerp(edge[16],.5)-Vector2(0.,7.)
		_painter._stamp(_painter.back_canvas,WIND,path+Vector2(41.,-5.),Vector2(126.+34.*wind,27.+18.*wind),.06+.09*sin(t),a*(.12+.77*wind),Color("a9ebff"))
		_painter._ink(_painter.back_canvas,7,path,26.+12.*wind,-.21,a)
	elif echo>.02:
		var radius:=minf(size*.9,35.+13.*glow)
		_painter._ink(_painter.back_canvas,6,seed,radius*(.74 if back else .84),-.05+.15*sin(t),a*echo,Color("ffd1ed") if back else Paint.PEARL)
	else:
		_painter._ink(_painter.back_canvas,7,seed,24.+9.*wind,-.12,a)

# Same ten samples and two independent waves. Feather both shoulders
# in one indexed strip, sharing the hot centre vertices at each join.
var _foam_x:=PackedFloat64Array()
var _foam_y:=PackedFloat64Array()
var _foam_hue:=PackedColorArray()
var _foam_drift:=PackedVector2Array()
var _foam_path:=PackedVector2Array()


func _prepare_foam() -> void:
	_foam_path.resize(10)
	_foam_drift.resize(10)
	for i in 10:
		var u:=float(i)/9.
		_foam_x.append(cos(PI*u))
		_foam_y.append(maxf(0.,sin(PI*u)))
		_foam_hue.append(ICE.lerp(Paint.PEARL,u))


func _foam_band(k:float,echo:bool) -> void:
	var first:=_painter._wet_points.size()
	_painter._wet_tri.append_array(_painter._grid_index(9,3,first))
	_painter._wet_uv.append_array(_painter._solid_uv[9])
	var half_width:=.595 if echo else .76
	var strength:=k*.81*(.51 if echo else 1.)
	var prev:=(_foam_path[1]-_foam_path[0]).normalized()
	for i in 10:
		var p:=_foam_path[i]
		var lead:=(_foam_path[i+1]-p).normalized() if i<9 else prev
		var normal:=(prev+lead).orthogonal()/maxf(.35,1.+prev.dot(lead))
		var core:=normal*half_width
		var edge:=normal*(half_width+1.25)
		_painter._wet_points.append(p-edge)
		_painter._wet_points.append(p-core)
		_painter._wet_points.append(p+core)
		_painter._wet_points.append(p+edge)
		var hue:=Paint.PEARL if echo else _foam_hue[i]
		var dye:=Color(hue,strength*_foam_y[i])
		var clear:=Color(hue,0.)
		_painter._wet_colors.append(clear)
		_painter._wet_colors.append(dye)
		_painter._wet_colors.append(dye)
		_painter._wet_colors.append(clear)
		prev=lead


func _shoals_front() -> void:
	if _frame._lake<=.20 or _frame._turn_fade>.25 or _frame._close_silk>.9:return
	if _foam_x.is_empty():_prepare_foam()
	if _frame._high:
		for i in 10:
			var q:=float(i)/9.
			_foam_drift[i]=Vector2(-10.+14.*q,3.1+1.6*sin(q*4.+_frame._clock*2.))
	# _draw and _dress are separate synchronous CanvasItem draws. Both
	# finish their own batch, the heel glints remain above the actor.
	for j in 2:
		var leg:=_frame._boot if j==0 else _frame._instep
		var k:=_frame._support[j]*_frame._lake
		if k<.06:continue
		var c:=Vector2(clampf(leg.x,-115.,114.)+6.,-3. if j==0 else -8.)
		var phase:=sin(2.03*_frame._clock+j)
		var peak:=sin(_frame._landing[j]*PI)
		var w:=24.+phase*4.1+17.*peak
		var base:=Vector2(w*1.33,7.+peak*3.)
		_reflected_light(c,base,Color("916ec7",k*.46))
		for i in 10:
			var t:=float(i)/9.
			_foam_path[i]=c+Vector2(_foam_x[i]*w,_foam_y[i]*(5.6+peak*3.)-6.*t-3.)
		_foam_band(k,false)
		if _frame._high:
			var swing:=Vector2(4.*phase,0.)
			for i in 10:
				_foam_path[i]+=_foam_drift[i]+swing
			_foam_band(k,true)
		if peak>.05:
			var p:=c+Vector2(24.+12.*_frame._landing[j],-peak*14.)
			_painter._disk(p,1.92,Color(ICE,k*peak))
	if not _painter._wet_points.is_empty():_painter._flush_wash(_painter.front_canvas.get_canvas_item())

# The pocket is cut from the painted middle of the existing train. Its
# feathered ends disappear into the diagonal edge of the costume.
# One long reflected blade emerges from the stitched case. The three real inlays keep their own rhythm.
# Silver face from the existing moonsteel atlas. Cache its folded UVs, then
# move only the transform and the little reflection across the blade.
var _moon_verts26:=PackedVector2Array()
var _moon_uv26:=PackedVector2Array()
var _moon_cols26:=PackedColorArray()


func _edge26() -> void:
	for row in 6:
		var along:float=[-.09,.0,.34,.67,.91,1.][row]
		var tex_y:float=[394.,352.,228.,112.,37.,8.][row]
		var alpha:float=[0.,.61,.90,.99,1.,.98][row]
		var widths:float=[.127,.132,.128,.131,.114,.060][row]
		var warmth:=smoothstep(.22,.96,along)
		for seam in 3:
			var col:=Color(1.12,1.16,1.15).lerp(Color(1.52,1.16,.70),warmth)
			if seam==0:col=Color(.48,.65,.98).lerp(Color(1.15,.71,.54),warmth)
			if seam==1:col=Color(1.35,1.38,1.39).lerp(Color(1.73,1.41,1.06),warmth)
			_moon_cols26.append(Color(col,alpha))
			_moon_verts26.append(Vector2((seam-1)*widths,-along))
			_moon_uv26.append(Vector2((640.+(seam-1)*75.)/1024.,(640.+tex_y)/2560.))


func _phantom25(at:Vector2,power:float,flare:float,forge:float) -> void:
	if power<.005:return
	if _moon_verts26.is_empty():_edge26()
	var breath:=sin(_frame._clock*1.76)
	var lift:=sin(_frame._clock*2.31)
	var angle:=lerpf(-2.566,-1.96,_frame._lake)-.059*breath+.06*flare
	var length:=(96.+5.*lift+15.*flare)*(1.+.045*_frame._lake)
	var root:=at+Vector2(-19.-6.*forge,6.+2.*breath)
	var axis:=Vector2.UP.rotated(angle)
	var tip:=root+axis*length
	var twin:=root+axis*length*.46+axis.orthogonal()*(15.+2.*breath+7.*flare)
	var p:=power*(1.+.19*_frame._crowd)
	# The tail and the lamp on the water are different planes. Keep both
	# silhouettes by limiting the penumbra to the crossing under the steel.
	_painter._stamp(_painter.front_canvas,_painter._light,root.lerp(tip,.43)+Vector2(2.15,2.45),Vector2(35.,length*1.34),angle,.88*p,Color("1e1438"))
	if _frame._lake>.005:
		_painter._stamp(_painter.front_canvas,_painter._light,root.lerp(tip,.74),Vector2(38.,length*1.23),angle,.83*p*_frame._lake,Color("1b1032"))
	_painter._stamp(_painter.front_canvas,ECHO_KNIFE,twin,Vector2(length*.59,length*1.09),angle-.152,p*(.79+.15*flare),Color("90d5ff"))
	_painter.front_canvas.draw_set_transform(root,angle,Vector2.ONE*length)
	var cols:=_moon_cols26
	if p<.999:
		cols=cols.duplicate()
		for i in cols.size():cols[i].a*=p
	RenderingServer.canvas_item_add_triangle_array(_painter.front_canvas.get_canvas_item(),_painter._grid_index(5,2),_moon_verts26,cols,_moon_uv26,PackedInt32Array(),PackedFloat32Array(),Paint.SILVER_PROP.get_rid())
	_painter.front_canvas.draw_set_transform(Vector2.ZERO)
	var track:=fposmod(_frame._clock*.48,1.)
	var light:=sin(track*PI)
	_painter._stamp(_painter.front_canvas,_painter._light,root.lerp(tip,track),Vector2(8.+4.*flare,27.),angle,light*p*.91,Color("fff4ca"))
	_painter._ink(_painter.front_canvas,7,root.lerp(tip,.6+.32*track),12.+7.*flare,angle,p*light,Color(1.14,1.07,.74))


func _wear_knives() -> void:
	var a:=_frame._show(3)*_frame._case_fold
	if a<.005 or _frame._packed_party():return
	if not _frame._gear_rest():return
	a*=smoothstep(.0,.11,_frame._time)
	var lift:=_frame._accent(3)
	var at:=_hip_socket()
	var angle:=-.96+_frame._angles[0]*.05+.07*lift
	var span:=Vector2(59.+4.*lift,29.)
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	for j in 9:
		var u:=float(j)*.125
		var shade:=smoothstep(0.,.155,u)*(1.-smoothstep(.815,1.,u))
		var c:=Color(1.,.98,1.,shade*a)
		for side in 2:
			var v:=float(side)
			pts.append(at+((Vector2(u,v)-Vector2(.5,.5))*span).rotated(angle))
			uv.append(Vector2(lerpf(.316,.738,u),lerpf(.142,.371,v)))
			colors.append(c)
	RenderingServer.canvas_item_add_triangle_array(_painter.front_canvas.get_canvas_item(),_painter._grid_index(8,1),pts,colors,uv,PackedInt32Array(),PackedFloat32Array(),Paint.WEFT.get_rid())
	var ghost:=_frame._lit("phantom_blades")
	var forge:=_frame._lit("infinite_blades")
	if ghost>.004:
		_phantom25(at,a*ghost*(.17 if _frame._cast=="phantom_blades" else 1.),_frame._herald("phantom_blades"),forge)


# The clasp and the poison on the steel stay in front. The textile and
# glass draw behind the sprite, so a moving thigh or hand covers them.
func _charge_glass() -> void:
	var a:=_frame._flask_opacity()
	if a<.005:return
	_g24_cord(_frame._flask_clasp,a,0.)
	_painter._cameo(_painter.front_canvas,0,_frame._flask_clasp,Vector2(13.,13.),_frame._flask_lean,a,Color("e2d7ff"))

var _flask_fold_uv:=PackedVector2Array([Vector2(.157,.091),Vector2(.391,.166),Vector2(.322,.192),Vector2(.168,.228)])


func _hang_flask() -> void:
	var a:=_frame._flask_opacity()
	if a<.005:return
	var p:=_frame._glass_socket
	var amber:=_frame._tincture("accelerant")
	var distil:=_frame._tincture("concoct")
	var s:=smoothstep(.10,.95,_frame._vial_scale*.56)*.94
	var shoulder:=lerpf(17.,35.,amber)*s
	var cork:=p-Vector2(0.,shoulder).rotated(_frame._flask_lean)
	var band:=cork-_frame._flask_clasp
	var angle:=band.angle()
	# A flared gusset comes out from behind the skirt and tapers to
	# the neck. The broad side is tucked under the actual costume.
	var hem:=_frame._flask_clasp+Vector2(-13.,-5.)
	var corners:=PackedVector2Array([hem,cork+Vector2(5.,-3.),cork+Vector2(-2.,13.),hem+Vector2(-4.,42.)])
	var dye:=Color(.87,.82,1.07,a)
	var shades:=PackedColorArray([dye,Color(.99,.96,1.13,a),dye,Color(.57,.59,.91,a*.55)])
	_painter.back_canvas.draw_polygon(corners,shades,_flask_fold_uv,Paint.EQUINOX)
	if distil>.004:
		var cast:=_frame._herald("concoct")
		var braid:=Vector2(17.5+4.5*cast,band.length()+8.)
		_painter._cameo(_painter.back_canvas,2,_frame._flask_clasp.lerp(cork,.58),braid,angle-PI*.5,distil*a*(.90+.10*cast))
	var w:=(18.+6.*_frame._accent(2))*s
	var hue:=Color("9885dc").lerp(Color("65cec9"),_frame._lit("envenom")*.54)
	_painter._glow(p,w*1.35,hue,a*.38)
	if amber<.996:
		_painter._tex(FLASK,p+Vector2(-3.,-1.)*s,Vector2(38.,42.)*s,_frame._flask_lean,a*(1.-amber),Color("dde4ff"))
		_painter._ink(_painter.back_canvas,7,p+Vector2(-6.,-2.)*s,12.*s,.13,a*(1.-amber)*.84,Color("dcfff7"))

# A continuous waist seam. Above it the two stars stay free. Below it, the sky opens
# only when the wearer has an enduring landscape, never just for one passing step.
var _fold_u := PackedVector2Array()
var _fold_arc := PackedFloat32Array()
var _fold_drop := PackedFloat32Array()
var _fold_width := PackedFloat32Array()
var _fold_front := PackedFloat32Array()
var _fold_back := PackedFloat32Array()
const FOLD_COLS := 12
const FOLD_LIP := 4
const FOLD_ROWS := 2


func _prepare_fold() -> void:
	for i in range(FOLD_COLS+1):
		var d:=float(i)/FOLD_COLS
		_fold_arc.append(sin(PI*d))
		_fold_drop.append(smoothstep(.04,1.,d))
		_fold_width.append((.57+.43*smoothstep(0.,.24,d)))
		_fold_front.append(1.-smoothstep(.09,.31,d))
		_fold_back.append(1.-smoothstep(.43,.99,d))
		for j in range(FOLD_ROWS+1):
			_fold_u.append(Vector2((4.+1225.*(1.-d))/1254.,(3.+462.*float(j)/FOLD_ROWS)/1254.))


func _mantle_fold(front:bool) -> void:
	var gate:=smoothstep(.015,.22,_frame._time) if _frame._gear_rest() else 0.
	var canvas:Node2D=_painter.front_canvas if front else _painter.back_canvas
	var pin:=_frame._pinbone+Vector2(-2.,3.)
	var a:=_frame._chart*(gate if front else (1.-_frame._close_silk))
	var width:=minf(_frame._length*.64,243.)
	if a<.004 or width<50.:return
	if _fold_u.is_empty():_prepare_fold()
	var last:=FOLD_LIP if front else FOLD_COLS
	var pts:=PackedVector2Array()
	var col:=PackedColorArray()
	var size0:=(last+1)*(FOLD_ROWS+1)
	pts.resize(size0)
	col.resize(size0)
	var waves:=Vector3(sin(_frame._clock),sin(2.5+_frame._clock),sin(5.+_frame._clock))*2.2
	var curtain:=_frame._root.y-54.-_frame._dusk*37.
	var cursor:=0
	for i in range(last+1):
		var d:=float(i)/FOLD_COLS
		var arc:=_fold_arc[i]
		var x:=pin.x-d*width
		var wind:=(sin(2.86*d+1.69*_frame._clock)*7.+_frame._cloth[6]*.38)*d
		var y:=lerpf(pin.y,curtain,_fold_drop[i])+arc*14.+wind
		var height:=(55.+36.*d+18.*_frame._dusk)*_fold_width[i]
		var alpha:=a*(_fold_front[i] if front else _fold_back[i])
		var lum:=1.12-.15*arc+.047*sin(8.3*d+_frame._clock*.98)
		var tint:=Color(lum*.88,lum*.88,lum*1.08,alpha)
		for j in range(FOLD_ROWS+1):
			var v:=j*.5
			pts[cursor]=Vector2(x-9.*arc*v,y+(v-.18)*height+arc*waves[j])
			col[cursor]=tint
			cursor+=1
	if front and _lip_uv.is_empty():_lip_uv=_fold_u.slice(0,size0)
	var uv:=_lip_uv if front else _fold_u
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),_painter._grid_index(last,FOLD_ROWS),pts,col,uv,PackedInt32Array(),PackedFloat32Array(),Paint.EQUINOX.get_rid())
	if not front:return
	var gleam:=maxf(_frame._herald(State.TRACK),_frame._herald(State.PLAN))
	_painter._cameo(canvas,0,pin,Vector2.ONE*(24.+4.*gleam),-.18+.04*_frame._air,a)
	if gleam>.03:_painter._ink(canvas,6,pin,21.+6.*gleam,_frame._clock,gleam*a)


func _g24_cord(p:Vector2,alpha:float,_hot:float) -> void:
	# The guardians keep their own seam behind the belt. Nothing runs
	# from the stopper across the costume to either hand.
	var spirit:=_frame._lit("serpent_form")
	if spirit>.006:
		var surge:=_frame._answer("serpent_form")
		var tuck:=_frame._belt+Vector2(-30.,4.)
		var spout:=p
		_painter._g24_flow(_painter.front_canvas,spout,spout+Vector2(-10.,-6.),_frame._belt+Vector2(-4.,9.),tuck,3.7+1.7*surge,Color("58759d"),Color("9896df"),alpha*spirit*(.31+.49*surge),_frame._clock*.49)


func _g25_mist(bank:Vector2,fog:float) -> void:
	if fog<=.005:return
	var pulse:=_frame._herald("noxious_fumes")
	var t:=_frame._clock*1.72
	var far:=.43+.57*_frame._side_span()
	var quiet:=_frame._clearance*(1.-maxf(pulse,_frame._answer("noxious_fumes")))
	var a:=minf(1.,fog*1.25)*(.88+.12*pulse)*(1.-.49*quiet)
	var origin:=bank+Vector2(-25.-16.*quiet,10.+3.*quiet)
	var width:=(158.+23.*pulse)*far*(1.-.26*quiet)
	var rise:=(93.+28.*pulse)*(.81+.19*far)*(1.-.29*quiet)
	# The low tail picks up the reflections of the cloak. Its far edge
	# thins into the same water as the opposite end of the hem.
	var floor_light:=Vector2(origin.x+width*.28,-17.+1.35*sin(t*.53))
	_painter._tex(Paint.LAKE,floor_light,Vector2(1.52*width,24.),-.027,a*.52,Color("8178ce"))
	_painter._stamp(_painter.back_canvas,FOG,origin+Vector2(width*.28,-rise*.20),Vector2(width*1.31,rise*.57),.016,a*.59,Color("8989dc"))
	# The dark, slowly drifting body sits behind the bright folded edge.
	var bed:=origin+Vector2(width*.52,-rise*.40)
	_painter._stamp(_painter.back_canvas,FOG,bed,Vector2(width*1.17,rise*.99),-.03+.051*sin(t*.7),a*.67,Color("8775c9"))
	var arm:=origin+Vector2(width*(.66+.06*sin(t*.87)),-rise*(.58+.08*cos(t)))
	_painter._stamp(_painter.back_canvas,FOG,arm,Vector2(width*.83,rise*.88),-.21+.17*sin(t),a*.57,Color("91d9b6"))
	# Bloom once per true poison application. Idle swells never fire it.
	var age:=float(_frame._flashes.get("noxious_fumes",2.))
	if age<.78:
		var bloom:=smoothstep(.02,.69,age)
		var breath:=a*sin(PI*clampf(age/.78,0.,1.))
		var crown:=bed+Vector2((9.+28.*bloom)*far,-12.-rise*bloom*.48)
		_painter._stamp(_painter.back_canvas,FOG,crown,Vector2((103.+66.*bloom)*far,72.+45.*bloom),-.48+.73*bloom,breath*.90,Color("adffaf"))
	# Advection travels along the lower bank. The upper edge rises and
	# curls back while the underside stays dark against the paper shore.
	var n:=16 if _frame._high else 10
	var rows:=5 if _frame._high else 3
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	for i in range(n+1):
		var u:=float(i)/n
		var wave:=sin(t-TAU*1.35*u)
		var drift:=sin(t*.71-TAU*u)
		var crest:=.5+.5*cos(1.4*t-TAU*1.4*u)
		var swell:=smoothstep(.08,.75,u)
		for j in range(rows+1):
			var v:=float(j)/rows
			var top:=1.-v
			var reach:=top*(.44+.56*swell)
			var x:=u*width+far*reach*(9.*drift+7.*sin(t-3.*v)-8.)
			var y:=4.-top*rise*(.66+.44*swell)+reach*wave*12.-swell*(6.+pulse*6.)
			points.append(origin+Vector2(x,y))
			uv.append(Vector2(u,v))
			var color:=Color("574885").lerp(Color("56aeb5"),smoothstep(.09,.64,top))
			color=color.lerp(Color("c4f7ac"),smoothstep(.41,.87,top)*(.52+.48*crest))
			var density:=a*smoothstep(.0,.24,u)*(.68+.22*crest)
			colors.append(Color(color.r*1.25,color.g*1.33,color.b*1.15,density))
	RenderingServer.canvas_item_add_triangle_array(_painter.back_canvas.get_canvas_item(),_painter._grid_index(n,rows),points,colors,uv,PackedInt32Array(),PackedFloat32Array(),FOG.get_rid())
	# Let the curled tips in the actual texture do the work. Only the
	# advancing crown picks up a few cool glints as it expands.
	if age<.68:
		var k:=smoothstep(.0,.66,age)
		var tip:=origin+Vector2(width*(.49+.25*k),-rise*(.49+.38*k))
		_painter._ink(_painter.back_canvas,7,tip,13.+6.*k,k,a*sin(PI*k)*.74,Color("d5ffe3"))


func _prescription() -> void:
	if _frame._show(2)<.004:return
	var fog:=_frame._tincture("noxious_fumes")*(1.-.18*_frame._crowd*(1.-_frame._herald("noxious_fumes")))
	# The wake stays on the ground while the cat turns upside down.
	# Take off and rejoin the boot smoothly without dragging the fog across the eyes.
	var shore:=_frame._instep.lerp(Vector2(36.,-28.),_frame._turn_fade)
	var bank:=shore+Vector2(19.,-13.)
	bank.y=minf(-25.,bank.y)
	_g25_mist(bank,fog)

const VIPERS:=[SERP_L,SERP_M,SERP_R]
const BOUNDS:=[Rect2(60.,135.,394.,682.),Rect2(355.,12.,366.,817.),Rect2(523.,174.,456.,556.)]

# Four inlaid crystals per painted serpent, in its original texture pixels.
# Read the same diagonal as _grid_index so the glint sticks to the moving head.
const VIPER_JEWELS:=[
	[Vector2(182,398),Vector2(164,361),Vector2(174,333),Vector2(188,361),
	 Vector2(177,324),Vector2(174,299),Vector2(188,280),Vector2(185,312),
	 Vector2(205,299),Vector2(211,273),Vector2(239,255),Vector2(230,283),
	 Vector2(237,257),Vector2(251,218),Vector2(303,191),Vector2(277,232)],
	[Vector2(513,311),Vector2(492,278),Vector2(494,251),Vector2(507,277),
	 Vector2(502,249),Vector2(487,230),Vector2(494,208),Vector2(513,228),
	 Vector2(512,196),Vector2(516,165),Vector2(540,153),Vector2(534,179),
	 Vector2(546,144),Vector2(559,104),Vector2(604,77),Vector2(582,122)],
	[Vector2(749,404),Vector2(729,393),Vector2(743,378),Vector2(751,384),
	 Vector2(756,371),Vector2(756,347),Vector2(776,319),Vector2(773,345),
	 Vector2(787,320),Vector2(802,294),Vector2(833,285),Vector2(819,309),
	 Vector2(833,282),Vector2(850,250),Vector2(898,226),Vector2(873,269)]
]


func _viper_point(pts:PackedVector2Array,rect:Rect2,p:Vector2,n:int) -> Vector2:
	var uv:=(p-rect.position)/rect.size
	var row:=(1.-uv.y)*n
	var j:=floori(row)
	var u:=uv.x
	var v:=row-float(j)
	var k:=j*2
	if u+v<=1.:
		return pts[k]*(1.-u-v)+pts[k+1]*u+pts[k+2]*v
	return pts[k+3]*(u+v-1.)+pts[k+2]*(1.-u)+pts[k+1]*(1.-v)


# Keep the three roots in their permanent order. Only the upper jaw of
# the striking snake can pass in front of its neighbours, with no second rim.
func _viper_glint(pts:PackedVector2Array,strength:float) -> void:
	if pts.is_empty():return
	var h:=float(_frame._flashes.get("serpent_form",1.))
	var power:=strength*smoothstep(.0,.044,h)*(1.-smoothstep(.275,.483,h))
	if power<.005:return
	var n:=16 if _frame._high else 10
	var rect:Rect2=BOUNDS[_frame._fang]
	var target:=_painter.back_canvas.get_canvas_item()
	if _frame._fang!=1:
		var tex:Texture2D=VIPERS[_frame._fang]
		var uv:=PackedVector2Array()
		var pigment:=PackedColorArray()
		for j in range(n+1):
			var u:=float(j)/n
			var color:=Color(1.19,1.08,.99,power*smoothstep(.59,.79,u))
			for k in 2:
				uv.append((rect.position+rect.size*Vector2(float(k),1.-u))/1024.)
				pigment.append(color)
		RenderingServer.canvas_item_add_triangle_array(target,_painter._grid_index(n,1),pts,pigment,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	var marks:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var gems:Array=VIPER_JEWELS[_frame._fang]
	for i in 4:
		var delay:=.034*i
		var a:=power*smoothstep(delay,delay+.046,h)
		if i<3:a*=1.-smoothstep(delay+.104,delay+.237,h)
		if a<.005:continue
		var j:=marks.size()
		for k in 4:
			marks.append(_viper_point(pts,rect,gems[i*4+k],n))
		indices.append_array(PackedInt32Array([j,j+1,j+2,j,j+2,j+3]))
		colors.append_array(PackedColorArray([Color(.94,.37,.09,.8*a),Color(1.,.73,.21,.95*a),
			Color(1.,1.,.79,a),Color(1.,.61,.09,.91*a)]))
	if not marks.is_empty():
		RenderingServer.canvas_item_add_triangle_array(target,indices,marks,colors)


func _snake(index:int,root:Vector2,height:float,width:float,lean:float,flash:float,amount:float,raised:PackedVector2Array) -> void:
	if amount<.004:return
	# Eyes open with the middle head, followed by the rear and lead palms.
	# A second cast leaves the whole neck visible, only repeating the lift.
	var inhale:=0.
	var grown:=1.
	if _frame._cast=="serpent_form":
		var lag:=.144 if index==0 else (.286 if index==2 else 0.)
		var beat_age:=_frame._cast_age-lag
		var rise:=smoothstep(.181,.653,beat_age)
		var show:=1. if _frame._reprise else rise
		grown=show
		inhale=smoothstep(.31,.671,beat_age)*(1.-smoothstep(.684,1.038,beat_age))
		amount*=smoothstep(.012,.36,show)
		if amount<.004:return
		height*=.37+.63*show+.105*inhale
		width*=.68+.32*show
		lean=lean*(.65+.35*show)+inhale*(9. if index==2 else -5.)
	var rect:Rect2=BOUNDS[index]
	var pts:=PackedVector2Array()
	var rim:=PackedVector2Array()
	var dark:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var cols:=PackedColorArray()
	var highlights:=PackedColorArray()
	var shadows:=PackedColorArray()
	var beat:=_frame._clock*(1.63+.17*index)+index*2.09
	# Real benefit only. An unopened serpent has no mass to throw forward yet.
	var thrust:=0.
	var gather:=0.
	var selected:=index==_frame._fang and flash>.001
	if selected:
		var h:=float(_frame._flashes.get("serpent_form",1.))
		gather=grown*sin(PI*clampf(h/.146,0.,1.))
		thrust=grown*smoothstep(.069,.18,h)*(1.-smoothstep(.256,.521,h))
	var pivot:=Vector2(lean*.85,-height*.85)
	var reach:=31. if index==2 else (61. if index==1 else 57.)
	var shift:=Vector2(reach*thrust-12.*gather,(15. if index==1 else 1.)*thrust-(20. if index==0 else 34.)*gather)
	var pitch:=.82*thrust-.18*gather
	var n:=16 if _frame._high else 10
	var avoid:=_frame._lit(State.TRACK) if index==0 else 0.
	# Keep the original painted silhouette. Its offset alpha supplies both the
	# rim and the shadow, even when the three summits move independently.
	var pearl:=Color("ffc6da") if index==0 else (Color("9cf6ee") if index==2 else Color("e9dcff"))
	var depth:=Color("6a529f") if index==0 else (Color("365f82") if index==2 else Color("4a4385"))
	var air:=.5+.5*sin(beat)
	for j in range(n+1):
		var u:=float(j)/n
		# The neck takes up the turn. Everything above it moves as one
		# rigid piece, including the tip, even on the coarser medium strip.
		var flex:=smoothstep(.09,.78,u)
		var ripple:=sin(beat-5.1*u)
		var bend:=sin(PI*u)*(.48*lean+ripple*7.4)
		if index==0:bend-=(16.-14.*avoid)*width/92.*sin(PI*u)
		var head:=Vector2(lean*u+bend+sin(beat-2.1)*u*7.5,-height*u+u*5.1*cos(beat))
		var crest:=smoothstep(.45,.86,u)
		var wave:=pow(.5+.5*cos(TAU*(1.53*u-_frame._clock*.43)-index*1.68),4.)
		var light:=.95+.205*crest+.155*wave+.15*thrust*crest+.29*inhale*crest
		var silk:=depth.lerp(pearl,smoothstep(.11,.92,u))
		var fade:=smoothstep(.018,.33,u)*minf(1.,amount*1.19)
		var pigment:=Color(silk.r*light,silk.g*light,silk.b*light,fade)
		for k in 2:
			var x:=(float(k)-.5)*width*(.69+.31*smoothstep(0.,.32,u))
			var yaw:=lean/height*.49+(.073+.023*index)*ripple
			var q:=head+Vector2(x,yaw*x)
			if selected:
				q=pivot+(q-pivot).rotated(pitch*flex)+shift*flex
			q+=root
			pts.append(q)
			dark.append(q+Vector2(.081*x-1.6,3.8+1.7*crest))
			rim.append(q+Vector2(.038*x+.86,-1.56-.71*crest))
			uv.append((rect.position+rect.size*Vector2(float(k),1.-u))/1024.)
			cols.append(pigment)
			shadows.append(Color(.055,.033,.19,fade*.97))
			highlights.append(Color(pearl.r*1.64,pearl.g*1.63,pearl.b*1.71,fade*(.47+.29*crest+.11*air)))
	if selected and grown>=.36:raised.append_array(pts)
	var tex:Texture2D=VIPERS[index]
	var faces:=_painter._grid_index(n,1)
	var target:=_painter.back_canvas.get_canvas_item()
	RenderingServer.canvas_item_add_triangle_array(target,faces,dark,shadows,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	RenderingServer.canvas_item_add_triangle_array(target,faces,rim,highlights,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())
	RenderingServer.canvas_item_add_triangle_array(target,faces,pts,cols,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())


func _guardians() -> void:
	var snakes:=_frame._lit("serpent_form")
	var opening:=_frame._cast=="serpent_form"
	if opening:snakes=maxf(snakes,smoothstep(.14,.49,_frame._cast_age)*(1.-smoothstep(1.00,1.32,_frame._cast_age))*_frame._fade)
	if snakes>.005:
		var surge:=_frame._answer("serpent_form")
		var a:=minf(1.,snakes*1.23)
		var z:=1.-.043*_frame._crowd*(1.-.54*surge)-.019*_frame._boat
		var spring:=sin(1.87*_frame._clock)
		var from_belt:=_frame._g24_origin()
		var well:=Vector2(-222.+10.*_frame._crowd,-87.+3.*_frame._crowd+2.1*spring)
		var curl:=Vector2(-112.,-52.+6.*spring)
		var vapor:=Color("74e4c3")
		var night:=Color("a38bea")
		var phase:=_frame._clock*.32
		# Keep the boat's bow and the crescent clear. The pale trail turns
		# up at the ridge, where the dark scales pick up the sky.
		_painter._g24_flow(_painter.back_canvas,from_belt,_frame._belt+Vector2(-91.,-32.),curl,well+Vector2(-21.,-5.),12.+4.*surge,vapor,night,a*.78,phase)
		_painter._g24_flow(_painter.back_canvas,from_belt,_frame._belt+Vector2(-81.,16.+spring*16.),curl-Vector2(9.,46.),well+Vector2(4.,-31.),5.3,vapor,Color("989fee"),a*.82,phase+.44)
		_painter._g24_flow(_painter.back_canvas,well+Vector2(97.,-11.),well+Vector2(14.,7.+spring*5.),well+Vector2(-67.,-8.),well+Vector2(-34.,-45.),7.6,Color("aaa2f5"),Color("73dece"),a*.78,phase-.28)
		_painter._stamp(_painter.back_canvas,FOG,well+Vector2(4.,-17.),Vector2(186.,56.)*z,-.08+.11*spring,a*.44,Color("8ddccc"))
		# The left head settles below the planning stars on a crowded sky.
		var clear:=maxf(_frame._lit(State.PLAN),_frame._lit(State.TRACK))
		var lift:=maxf(_frame._crowd,clear)
		var raised:=PackedVector2Array()
		_snake(2,well+Vector2(23.,8.),133.*z,105.*z,17.*z,surge,a*.87,raised)
		_snake(0,well+Vector2(-69.+11.*lift,-2.),(162.-27.*lift)*z,(96.-5.*lift)*z,(-30.+3.*lift)*z,surge,a*.94,raised)
		_snake(1,well+Vector2(-7.+7.*lift,6.),216.*z,106.*z,-10.*z,surge,a,raised)
		if not raised.is_empty():_viper_glint(raised,a)


# The deck in the cloth: one spreading fan shares its binding at high density.
const VEIL_RIBBON := preload("res://gemini_silent/vfx_hd/vfx_hd_15b_dodge_guard_ribbon.png")
const ECHO_KNIFE := preload("res://gemini_silent/vfx_hd/vfx_hd_12b_blade_echo.png")
var _row_rip:=PackedFloat64Array([0.,0.,0.,0.,0.])


func _library() -> void:
	if _frame._folios<.004:return
	var dream:=_frame._lit("nightmare")
	var page:=_frame._lit("draw_cards_next_turn")
	var keep:=_frame._lit("retain_hand")
	var tools:=_frame._lit("tools_of_the_trade") if _frame._packed_party() else 0.
	var plan:=_frame._lit(State.PLAN)
	var free:=_frame._lit("free_skill")
	var timewarp:=_frame._lit("bullet_time")
	var book:=maxf(tools,maxf(dream,maxf(keep,maxf(page,free))))
	if plan>.004 and _frame._chart>.004 and _frame._packed_party():
		var quill:=_land(.255,.239) if _frame._lit("serpent_form")>.03 and not _frame._packed_party() else _land(.486,.435)
		_painter._ink(_painter.back_canvas,6,quill,17.+13.*_frame._answer(State.PLAN),.08,plan)
	if _frame._packed_party() or (book<=.004 and timewarp<=.004):return
	var swing:=sin(_frame._clock*1.52)
	var distance:=smoothstep(.05,.87,_frame._chart)
	var base:=Vector2(-172.,-153.+5.*swing)
	if distance>.006:base=base.lerp(_land(.42,.49),distance)
	var focus:=maxf(_frame._herald("nightmare"),_frame._herald("tools_of_the_trade"))
	var busy:=_frame._crowd
	if _frame._lit("serpent_form")>.01:base=_land(.51,.508)
	var coexist := minf(_frame._lit(State.TRACK),plan)
	base+=Vector2(7.,15.)*coexist
	if book>.004:
		var a:=minf(1.,book*1.32)*(.72+.28*focus)*(1.-.64*busy*(1.-focus))
		var scale0:=(.84-.34*busy)*(1.+.34*focus)*(1.-.12*coexist*(1.-focus))
		var spread:=maxf(dream,maxf(page,keep))
		var amount:=3 if spread>.01 else 2
		var turn_mark:=maxf(page,free)*(1.-maxf(dream,maxf(keep,tools)))
		scale0*=1.+.58*turn_mark
		a=minf(1.,a*(1.+.31*turn_mark))
		var shade:=Color("fff0fd")
		if dream>.004:
			_painter._stamp(_painter.back_canvas,GAZE,base+Vector2(0,-39.*scale0),Vector2(121.,84.)*scale0,.06*swing,dream*.97)
			shade=Color(1.04,.64,1.09)
		elif tools>.01:shade=Color(.88,1.,1.1)
		for j in amount:
			var f:=j-.5*(amount-1)
			var tilt:=f*(.46+.16*focus)+.06*swing
			var pos:=base+Vector2(21.*f,-5.+absf(f)*4.+4.*sin(_frame._clock*2.06+j*2.1))*scale0
			if j==0:pos.y-=tools*12.*focus
			if j==1:pos.y+=tools*15.*focus
			_painter._stamp(_painter.back_canvas,LEAF,pos,Vector2(29.,43.)*scale0,tilt,a,shade)
		if free+keep>.006:
			_painter._ink(_painter.back_canvas,0,base+Vector2(0.,15.*scale0),37.*scale0,.07*swing,maxf(free,keep))
		if page>.006:
			var arc:=fposmod(_frame._clock*.55,1.)
			_painter._ink(_painter.back_canvas,6,base+Vector2(0.,16.-42.*arc),15.,.2,page*sin(PI*arc))
	if timewarp>.004:
		var hold:=base+Vector2(0.,37.+swing*2.)*float(book>.01)
		timewarp=minf(1.,timewarp*1.36)*(1.-.60*busy*(1.-_frame._herald("bullet_time")))
		var t:=fposmod(_frame._clock*.31,1.)
		_painter._stamp(_painter.back_canvas,Paint.SAND,hold,Vector2(81.,86.)*(1.-.38*busy),-.34+PI*smoothstep(.65,.98,t),timewarp,Color("d0cdff"))
		for i in 2:
			var s:=-1. if i==0 else 1.
			_painter._stamp(_painter.back_canvas,WIND,hold+Vector2(34.*s,12.*s),Vector2(62.,12.),.28,timewarp*.84,IRIS)
		_painter._ink(_painter.back_canvas,7,hold,18.,.14*_frame.spring_wave(),timewarp)


# Leg states follow the two contact points. Never place a static sprite in the play lane.
func _footfalls() -> void:
	if _frame._stride<.004 or _frame._packed_party():return
	var breath:=_frame.spring_wave()
	var echo:=_frame._lit("afterimage")
	var step:=_frame._lit("footwork")
	var rest:=_frame._lit("dodge_and_roll")
	var hold:=_frame._lit("blur")
	var move:=_frame._lit("shadow_step")
	var pre:=_frame._lit("fade")
	var q:=1.-.51*_frame._crowd
	var at:=_frame._instep.lerp(_frame._boot,.43)
	at.y=clampf(at.y,-54.,-12.)
	# Pair, don't stack. One silk glint runs under each contacting foot, the
	# other is caught higher in the returning fold. No permanent shield decal.
	if step+pre>.004:
		var b:=_frame._herald("footwork")
		var amount:=maxf(step,pre)
		for k in 2:
			var foot:=_frame._boot if k==0 else _frame._instep
			if foot.y< -90.:continue
			var lead:=.5+.5*sin(_frame._clock*2.35+k*PI)
			var off:=foot+Vector2(-18.-4.*breath,-5.-lead*6.)
			var f:=.38+lead*.38+b*.21
			var tone:=Color("a7f5ff") if step>.004 else Paint.LACE
			_painter._stamp(_painter.back_canvas,WIND,off,Vector2(75.+40.*b,19.+11.*b)*q,.05-.28*k+.04*breath,amount*f,tone)
			if b>.06:_painter._ink(_painter.back_canvas,7,off+Vector2(-29.+24.*b,-9.+k*6.),(12.+12.*b)*q,.05,amount*b)
	if echo>.004:
		var sig:=echo*(1.-_frame._close_silk)
		if sig>.01:
			var path:=_land(.189,.502) if _frame._lit(State.TRACK)<.04 else _land(.235,.511)
			var shift:=Vector2(-13.,10.+2.*sin(_frame._clock*1.2))
			var echo_size:=(26.+14.*_frame._herald("afterimage"))*(1.-.31*_frame._crowd)
			_painter._ink(_painter.back_canvas,6,path,echo_size,.11,sig)
			_painter._ink(_painter.back_canvas,6,path+shift,echo_size*.7,.11,sig*.8,ROSE)
		var flare:=_frame._answer("afterimage")
		var hook:=_frame._pinbone+Vector2(-90.-19.*flare,10.+6.*breath)
		var height:=.89+.11*breath
		if flare>.01:_painter._stamp(_painter.back_canvas,VEIL_RIBBON,hook,Vector2(124.+27.*flare,27.*height)*q,-.24,echo*flare*.78,Color("d5b4ec"))
		if flare>.015:
			var guard:=at+Vector2(-67.-23.*flare,-32.-30.*flare)
			_painter._stamp(_painter.back_canvas,WARD,guard,Vector2(43.,45.)*q*(1.+.37*flare),-.19,echo*flare,ICE)
	if hold>.004:
		var val:=hold
		var shift:=Vector2(-130.+6.*breath,-51.+2.*_frame._air)
		var eye:=at+shift
		var tone:=Color("8fd9fe") if hold>.004 else Color("c995f7")
		for k in 2:
			var h:=Vector2(12.*k,-11.*k)
			_painter._stamp(_painter.back_canvas,VEIL_RIBBON,eye+h,Vector2(105.,28.)*q,.32-.08*k,val*(.85-.45*k),tone)
		_painter._stamp(_painter.back_canvas,WARD,eye,Vector2(54.,59.)*q,.16+.09*breath,minf(1.,val*1.36),tone)
	if rest>.004:
		var dot:=at+Vector2(64.,-46.+4.*breath)
		_painter._stamp(_painter.back_canvas,WARD,dot,Vector2(42.,46.)*q,-.2,rest,Color("ffdbbc"))
		_painter._ink(_painter.back_canvas,6,dot+Vector2(12.,-17.),15.*q,0.,rest)
	if move>.001:
		var target:=at+Vector2(-109.+3.*breath,-78.)
		for k in 2:
			var mult:=float(2*k-1)
			_painter._stamp(_painter.back_canvas,ECHO_KNIFE,target+Vector2(11.*mult,4.*mult),Vector2(30.,77.)*q,mult*.64+.22,move,ROSE)
		_painter._ink(_painter.back_canvas,6,target,19.*q,0.,move)

# S2: Each signed-off watercolour is cut at the supplied alpha bounds. Static
# regions are sampled directly; no copied textures or extra render nodes.
const LUNAR_DIAL := preload("res://gemini_silent/vfx_hd/hakimi_wraith_lunar_dial.png")
const STATUS_A := preload("res://gemini_silent/vfx_hd/hakimi_status_motifs_a.png")
const STATUS_B := preload("res://gemini_silent/vfx_hd/hakimi_status_motifs_b.png")
const BRIAR_HD := preload("res://gemini_silent/vfx_hd/hakimi_abrasive_briar_hd.png")
const SHADOW_CAT := preload("res://gemini_silent/vfx_hd/hakimi_sneaky_shadow_cat.png")
const CORROSIVE_HD := preload("res://gemini_silent/vfx_hd/hakimi_corrosive_wave_hd.png")
const BRIAR_REGION := Rect2(20, 54, 984, 275)
const CAT_REGION := Rect2(20, 71, 984, 625)
const WAVE_REGION := Rect2(20, 70, 984, 179)
const LUNAR_REGION := Rect2(70, 71, 884, 883)
const PLANNER_REGION := Rect2(71, 69, 496, 478)
const INFINITE_REGION := Rect2(787, 649, 407, 575)
const SPEEDSTER_REGION := Rect2(663, 44, 547, 546)
const BURST_REGION := Rect2(39, 721, 547, 441)
const DOUBLE_REGION := Rect2(678, 668, 517, 512)
const REWORK_IDS := ["wraith_form","abrasive","sneaky","speedster","master_planner","burst","fan_of_knives","infinite_blades","accuracy","accelerant","corrosive_wave","envenom","anticipate","intangible","shadowmeld","double_damage","no_draw"]


func _rw_power(id:String) -> float:
	# Preserve the existing smooth ownership/response envelope. In a full
	# party the signature remains strong; reduce only secondary washes.
	return _frame._lit(id)*(1.-.13*_frame._crowd)*(1.-.20*_frame._clearance)


func _rw_limits() -> Vector2:
	# Same hard formation bounds as the facade's edge mask. Apply to both
	# canvases, including front-layer geometry that follows a live hand.
	return Vector2(-maxf(95.,_frame._rear-91.) if _frame._rear>0. else -2000.,
		maxf(95.,_frame._ahead-91.) if _frame._ahead>0. else 2000.)


func _rw_face() -> Rect2:
	# Conservative live eye-line exclusion, wider than the visible face slots.
	# It guards the whole primitive, not just its center or opaque pixels.
	return Rect2(_frame._eyes-Vector2(49.,43.),Vector2(98.,86.))


func _rw_half(size:Vector2,angle:float) -> Vector2:
	var q:=size.abs()*.5
	return Vector2(absf(cos(angle))*q.x+absf(sin(angle))*q.y,absf(sin(angle))*q.x+absf(cos(angle))*q.y)+Vector2.ONE*2.


func _rw_box_ok(p:Vector2,half:Vector2) -> bool:
	var edge:=_rw_limits()
	return p.x-half.x>=edge.x and p.x+half.x<=edge.y and not Rect2(p-half,half*2.).intersects(_rw_face())


func _rw_anchor(p:Vector2,size:Vector2,angle:float,side:float) -> Vector2:
	var half:=_rw_half(size,angle)
	var edge:=_rw_limits()+Vector2(2.,-2.)
	var out:=p
	out.y=maxf(out.y,-350.+half.y)
	if edge.y-edge.x >= half.x*2.:
		out.x=clampf(p.x,edge.x+half.x,edge.y-half.x)
	if Rect2(out-half,half*2.).intersects(_rw_face()):
		var face:=_rw_face()
		var x:=face.position.x-half.x-2. if side<0. else face.end.x+half.x+2.
		if x-half.x>=edge.x and x+half.x<=edge.y:
			out.x=x
		else:
			# A narrow lane cannot fit an ornament at eye height. Slide below
			# the face, or above if this is an already high floating emblem.
			out.y=face.position.y-half.y-3. if p.y<_frame._eyes.y else face.end.y+half.y+3.
	return out


func _rw_scale(side:float) -> float:
	return (.59+.41*_frame._room if side<0. else .61+.39*_frame._side_span())*(1.-.12*_frame._crowd)


func _motif(layer:Node2D,tex:Texture2D,region:Rect2,p:Vector2,size:Vector2,angle:float,a:float,tint:Color) -> void:
	if a<=.004 or not _rw_box_ok(p,_rw_half(size,angle)):return
	layer.draw_set_transform(p,angle,Vector2(signf(size.x),signf(size.y)))
	var extent:=size.abs()
	layer.draw_texture_rect_region(tex,Rect2(-extent*.5,extent),region,Color(tint,clampf(a,0.,1.)),false,true)
	layer.draw_set_transform(Vector2.ZERO)


func _rw_stamp(layer:Node2D,tex:Texture2D,p:Vector2,size:Vector2,angle:float,a:float,tint:Color) -> void:
	if a>.004 and _rw_box_ok(p,_rw_half(size,angle)):
		_painter._stamp(layer,tex,p,size,angle,a,tint)


func _rw_ink(layer:Node2D,cell:int,p:Vector2,diam:float,angle:float,a:float,tint:Color) -> void:
	if a>.004 and _rw_box_ok(p,Vector2.ONE*(diam*.72+2.)):
		_painter._ink(layer,cell,p,diam,angle,a,tint)


func _rw_glow(layer:Node2D,p:Vector2,r:float,tint:Color,a:float) -> void:
	if a>.004 and _rw_box_ok(p,Vector2.ONE*(r+2.)):
		layer.draw_texture_rect(_painter._light,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(tint,a))


func _rw_dust(layer:Node2D,p:Vector2,r:float,tint:Color,a:float) -> void:
	if a>.004 and _rw_box_ok(p,Vector2.ONE*(r+2.)):
		_painter._disk(p,r,Color(tint,a))
		_painter._flush_wash(layer.get_canvas_item())


func _rw_flow(layer:Node2D,p:Vector2,m:Vector2,q:Vector2,w:float,ink:Color,light:Color,a:float) -> void:
	if a<.004:return
	var low:=p.min(m).min(q)-Vector2.ONE*(w*2.+3.)
	var high:=p.max(m).max(q)+Vector2.ONE*(w*2.+3.)
	if not _rw_box_ok((low+high)*.5,(high-low)*.5):return
	if layer==_painter.back_canvas:
		_painter._stroke(p,m,q,w,ink,light,a)
	else:
		_painter._g24_flow(layer,p,p.lerp(m,.75),q.lerp(m,.75),q,w,ink,light,a,fposmod(_frame._clock*.58,1.))


func _wraith_dial(layer:Node2D,a:float) -> void:
	# The planted plane has a constant y; rotate in its local plane FIRST,
	# then compress the projected height. A different multiply order tilts
	# the ellipse as it spins and causes an apparent skating foot contact.
	var center:=Vector2(0.,-10.)
	var spin:=_frame._clock*.23
	var bounds:=_rw_limits()
	var width:=minf(212.,minf(-bounds.x,bounds.y)*2.-8.)
	width=maxf(100.,width)
	var matrix:=Transform2D(0.,Vector2(1.,0.34),0.,center)*Transform2D(spin,Vector2.ZERO)
	layer.draw_set_transform_matrix(matrix)
	layer.draw_texture_rect_region(LUNAR_DIAL,Rect2(-Vector2.ONE*width*.5,Vector2.ONE*width),LUNAR_REGION,Color(.91,1.02,1.09,a*.96),false,true)
	layer.draw_set_transform(Vector2.ZERO)


func _rw_wraith(layer:Node2D,a:float,front:bool) -> void:
	if a<.005:return
	if not front:_wraith_dial(layer,a)
	var clock:=_frame._clock
	var cold:=Color("9acddd")
	for i in (2 if front else 3):
		var side:float= -1. if i%2==0 else 1.
		var pos:=Vector2(side*(76.+8*cos(clock*.68+i)), -21.-float(i)*13.)
		var dims:=Vector2(49.,39.)*_rw_scale(side)
		pos=_rw_anchor(pos,dims,-.16*side,side)
		_rw_stamp(layer,FOG,pos,dims,-.16*side,a*(.23 if front else .32),cold)
	# Six total lights, four behind and two at the forward edge. Offset
	# phases let each expire and restart invisibly, never moving the dial.
	for i in (2 if front else 4):
		var n:=i+(4 if front else 0)
		var side:float=-1. if n%2==0 else 1.
		var t:=fposmod(clock*(.31+.027*n)+.173*n,1.)
		var p:=Vector2(side*(70.+11*sin(n*3.1+t*2.)), -12.-58.*t)
		p.x*= _rw_scale(side)
		var v:=a*sin(PI*t)
		_rw_glow(layer,p,9.+4.*sin(PI*t),cold,.45*v)
		_rw_dust(layer,p,1.4+1.2*sin(PI*t),Color("c6e7ed"),.78*v)


func _rw_thorns(layer:Node2D,a:float,front:bool) -> void:
	if a<.005:return
	var response:=_frame._herald("abrasive")
	var sway:=sin(_frame._clock*1.52)
	var scale0:=minf(_rw_scale(-1.),_rw_scale(1.))
	# Both signed branches retain their native 3.58:1 silhouette. The returning
	# front sweep is shorter/darker; inclination alone separates the planes.
	var belt:=Vector2(clampf(_frame._belt.x,-15.,18.),clampf(_frame._belt.y,-142.,-116.))
	var p:=belt+Vector2(5. if front else -18.,33. if front else 6.+2.*sway)
	var extent:=Vector2(-190.,54.)*scale0 if front else Vector2(216.,61.)*scale0
	var angle:=deg_to_rad(-22.)+.019*sway if front else deg_to_rad(-10.)+.016*sway
	p=_rw_anchor(p,extent,angle,1. if front else -1.)
	var tone:=Color("b79876").lerp(Color("eec58c"),.56*response) if front else Color(1.04,.98,.91).lerp(Color("f0dcad"),.42*response)
	_motif(layer,BRIAR_HD,BRIAR_REGION,p,extent,angle,a*(.91 if front else .94),tone)
	# Asymmetric quartz points catch the gold only on a confirmed benefit.
	for i in (2 if front else 3):
		var u:float= -.35+.32*i
		var q:=p+Vector2(extent.x*u,-extent.y*.17+5.*sin(i*2.+sway)).rotated(angle)
		var dims:=Vector2(15.+3.*response,31.+5.*response)*scale0
		_rw_stamp(layer,THORN,q,dims,angle+(-.25 if i%2==0 else .43),a*(.64+.29*response),Color("b69a72") if front else Color("eccd93"))
		if response>.005:
			_rw_glow(layer,q,11.*scale0,Color("f2c873"),a*response*.58)
			_rw_ink(layer,7,q,13.*scale0,angle,response*a,Color("f2d294"))


func _rw_sneaky(layer:Node2D,a:float) -> void:
	if a<.005:return
	var z:=_rw_scale(-1.)
	var t:=_frame._clock
	var breath:=sin(t*1.83)
	var hop:=7.*_frame._herald("sneaky")
	var size:=Vector2(126.*(1.-.010*breath),80.*(1.+.03*breath))*z
	var roll:=.035*sin(t*1.32)
	var foot:=Vector2(-123.*z-3.*sin(t*.67),-7.-hop)
	var p:=_rw_anchor(foot+Vector2(0.,-.5*size.y).rotated(roll),size,roll,-1.)
	_motif(layer,SHADOW_CAT,CAT_REGION,p,size,roll,a,Color.WHITE)
	# Signed eye and tail landmarks in the original 1024 x 768 watercolour.
	var close:=pow(maxf(0.,cos(t*1.57-.4)),92.)
	if close>.015:
		for e in [Vector2(590.,483.),Vector2(732.,478.)]:
			var eye:=p+(((Vector2(e)-CAT_REGION.position)/CAT_REGION.size-Vector2(.5,.5))*size).rotated(roll)
			if _rw_box_ok(eye,Vector2(3.5,2.5)*z):
				layer.draw_set_transform(eye,roll,Vector2(3.5*z,2.2*z*close))
				layer.draw_circle(Vector2.ZERO,1.,Color(Color("31223c"),a*close*.91),true,-1.,true)
				layer.draw_set_transform(Vector2.ZERO)
	var tail:=p+(Vector2(-.38,-.31)*size).rotated(roll)
	for i in 3:
		var f:=fposmod(t*.43+i/3.,1.)
		_rw_ink(layer,7,tail+Vector2(-6.+10.*sin(i*2.1+f),-18.*f)*z,(4.3+2.*sin(PI*f))*z,roll,a*.72*sin(PI*f),Color("ddbbdb"))


func _rw_speedster(layer:Node2D,a:float) -> void:
	if a<.005:return
	var z:=_rw_scale(-1.)
	var t:=_frame._clock
	var heel:=Vector2(minf(_frame._boot.x,_frame._instep.x)-19.*z,-13.)
	for i in 3:
		var wave:=sin(t*(1.65+.18*i)+i*1.8)
		var home:Vector2=[Vector2(-112,-26),Vector2(-136,-86),Vector2(-108,-174)][i]
		var size:Vector2=[Vector2(148,32),Vector2(172,42),Vector2(122,26)][i]*z
		var angle:=deg_to_rad(float([-7,-17,-24][i]))+.014*wave
		var p:=_rw_anchor(Vector2(home.x*z-3.*wave,home.y+2.*wave),size,angle,-1.)
		_motif(layer,STATUS_B,SPEEDSTER_REGION,p,size,angle,a*(.95-.08*i),Color(.88,1.08,1.14) if i!=1 else Color(.99,.93,1.14))
	for i in 4:
		var f:=fposmod(t*(.74+.04*i)+i*.25,1.)
		var p:=heel+Vector2(-25.-68.*f,-1.-5.*i)*z
		_rw_flow(layer,p-Vector2(33.,-4.)*z,p+Vector2(-4.,0.)*z,p+Vector2(18.,-5.)*z,1.2,Color("7ebdd9"),Color("cfecf4"),a*sin(PI*f))
		_rw_dust(layer,p+Vector2(-3.,-3.-7.*f),1.65*z,Color("a2e1eb"),a*sin(PI*f))


func _rw_planner(layer:Node2D,a:float) -> void:
	if a<.005:return
	var z:=_rw_scale(-1.)
	var t:=_frame._clock
	var belt:=Vector2(clampf(_frame._belt.x,-16.,18.),clampf(_frame._belt.y,-142.,-116.))
	var clip:=belt+Vector2(-15.*z,2.)
	var swing:=sin(t*1.19)
	var angle:=.075*swing
	var dims:=Vector2(46.,44.)*z
	var key:=_rw_anchor(clip+Vector2(-34.*z+2.4*swing,26.+1.2*cos(t*1.19)),dims,angle,-1.)
	var crown:=key+Vector2(10.,-15.).rotated(angle)*z
	# The clip and crown follow the same live belt: no density-dependent jump
	# into the hair. A fine suspended gold chain is part of the front ornament.
	for i in 2:
		var d:=Vector2(0.,1.7*float(i)*z)
		_rw_flow(layer,clip+d,clip.lerp(crown,.47)+Vector2(0.,10.*z)+d,crown+d,.85-.24*i,Color("967045"),Color("f4d499"),a*(.94-.26*i))
	_rw_ink(layer,7,clip,7.*z,.12,a*.97,Color("edc782"))
	_rw_glow(layer,key,22.*z,Color("d1a368"),a*.24)
	var rad:=Vector2(26.,9.)*z
	for j in 12:
		var f:=TAU*j/12.+t*.28
		var p:=key+Vector2(cos(f),sin(f))*rad
		var m:=key+Vector2(cos(f+PI/24.),sin(f+PI/24.))*rad*1.01
		var q:=key+Vector2(cos(f+PI/12.),sin(f+PI/12.))*rad
		_rw_flow(layer,p,m,q,.58,Color("b39465"),Color("e7cb94"),a*.54)
	_motif(layer,STATUS_A,PLANNER_REGION,key,dims,angle,a,Color(1.06,1.02,.94))


func _rw_blade_pair(i:int,allow_action:=false) -> PackedVector2Array:
	if (_frame._gear_rest() or (allow_action and _frame._posed)) and _frame._holds_edge[i]:
		var base:Vector2=_frame._steel[i*2]
		var tip:Vector2=_frame._steel[i*2+1]
		var length:=base.distance_to(tip)
		if length>5. and length<130.:return PackedVector2Array([base,tip])
	# No invented sword: only a live visible attachment can own a steel effect.
	# The facade continuously samples the film/flame states during actions.
	return PackedVector2Array()


func _rw_burst(layer:Node2D,a:float) -> void:
	if a<.005:return
	var clock:=_frame._clock
	for i in 2:
		var side:float=-1. if i==0 else 1.
		var phase:=sin(clock*2.31+i*PI)
		var z:=_rw_scale(side)
		var bone:=_frame._shoulder if i==0 else _frame._elbow
		var rest:=Vector2(-7.,-199.) if i==0 else Vector2(37.,-180.)
		var p:=Vector2(-116.,-192.) if i==0 else Vector2(115.,-185.)
		p+=(bone-rest).limit_length(22.)*.45
		var dims:=Vector2.ONE*(59.+phase)*z
		p=_rw_anchor(p,dims,side*clock*.32,side)
		var tint:=Color(1.07,1.05,.91) if i==0 else Color(1.06,.98,1.03)
		_motif(layer,STATUS_B,BURST_REGION,p,dims,side*clock*.32,a*(.96+.04*phase),tint)
		var blade:=_rw_blade_pair(1-i)
		var grip:=_frame._other if i==0 else _frame._hand
		if blade.size()==2:grip=blade[0]
		var q:=grip+Vector2(side*3.,6.)
		# Pull the left-hand endpoint safely below the eye line when a pose
		# brings it near the face. The visible arc still tends to the hilt.
		if not _rw_box_ok(q,Vector2.ONE*7.):q.y=maxf(q.y,_rw_face().end.y+11.)
		var start:=p+Vector2(side*3.,dims.y*.30)
		var m:=start.lerp(q,.49)+Vector2(side*18.,14.)
		var f:=fposmod(clock*.69+.5*i,1.)
		_rw_flow(layer,start,m,q,2.45,Color("ad8852"),Color("ebc780"),a*.94)
		var star:=start.lerp(m,f).lerp(m.lerp(q,f),f)
		_rw_ink(layer,7,star,10.*z,side*phase,a*.88,Color("e8c87e"))


func _rw_fan(layer:Node2D,a:float) -> void:
	if a<.005:return
	var t:=_frame._clock
	var z:=_rw_scale(1.)
	var center:=Vector2(88.*z,-186.)
	# Keep the inner crescent clear of the real held tip; under Accuracy
	# leave additional room for its immutable sight without moving that cue.
	center.x+=(12.+19.*_frame._lit("accuracy"))*z
	var arc_r:=45.*z
	var tops:=Vector2(INF,INF)
	var ends:=Vector2(-INF,-INF)
	var angles:=PackedFloat32Array()
	var sizes:=PackedVector2Array()
	var roots:=PackedVector2Array()
	# Guard-to-guard separation is set by the crescent, not blade aspect.
	# Clamp the coherent constellation as a whole, including all pommels.
	for i in 5:
		var k:=float(i-2)
		var angle:=deg_to_rad(8.+21.5*i)+.014*sin(t*1.55+i*.85)
		var dir:=Vector2.UP.rotated(angle)
		var length:=(55.-2.6*absf(k))*z
		var size:=Vector2(.28,1.)*(length/.61)
		var root:=dir*(arc_r+2.2*z*sin(t*1.55+i*.85))
		var mid:=root+dir*(size.y*.134)
		var half:=_rw_half(size,angle)
		tops=tops.min(mid-half)
		ends=ends.max(mid+half)
		angles.append(angle)
		sizes.append(size)
		roots.append(root)
	var offset:=(tops+ends)*.5
	center=_rw_anchor(center+offset,ends-tops,0.,1.)-offset
	for j in 2:
		var radius:=arc_r*(.86-.14*j)
		for i in 4:
			var u:=angles[i]
			var v:=angles[i+1]
			var p:=center+Vector2.UP.rotated(u)*radius
			var m:=center+Vector2.UP.rotated((u+v)*.5)*radius*1.02
			var q:=center+Vector2.UP.rotated(v)*radius
			_rw_flow(layer,p,m,q,.85-.18*j,Color("827baa") if j==0 else Color("7298ba"),Color("dcd2ea") if j==0 else Color("c0e1f2"),a*(.85-.18*j))
	for i in [0,2,4]:
		var p:=center+Vector2.UP.rotated(angles[i])*(arc_r*.71)
		_rw_ink(layer,7,p,(5.+1.4*sin(t*1.8+i))*z,angles[i],a*.79,Color("cfcbe9"))
	for i in 5:
		var ang:=angles[i]
		var dir:=Vector2.UP.rotated(ang)
		var rect:=sizes[i]
		var cell:=posmod(floori(t*6.)+3*i,16)
		var tile:=Rect2((cell%4)*256.,floorf(cell*.25)*640.,256.,640.)
		var p:=center+roots[i]+dir*(rect.y*.134)
		_motif(layer,Paint.SILVER_PROP,tile,p,rect,ang,a,Color(.98,1.03,1.09))


func _rw_infinite(layer:Node2D,a:float) -> void:
	if a<.005:return
	var t:=_frame._clock
	var z:=_rw_scale(-1.)
	var c:=clampf(maxf(_frame._crowd,maxf(_frame._lit("serpent_form"),_frame._lit("sneaky"))),0.,1.)
	var angle:=deg_to_rad(-14.)+.018*sin(t*1.55)
	var size:=Vector2(76.,108.)*z*(1.+.018*sin(t*1.82))
	var p:=_rw_anchor(Vector2(lerpf(-172.,-166.,c)*z,lerpf(-162.,-220.,c)+2.*sin(t*1.55)),size,angle,-1.)
	_rw_glow(layer,p,42.*z,Color("7d71ca"),a*.30)
	_motif(layer,STATUS_A,INFINITE_REGION,p,size,angle,a,Color(.98,1.06,1.12))
	var dir:=Vector2.RIGHT.rotated(-.46+angle)
	var roll:=dir.angle()+PI*.5
	var f:=fposmod(t*.56,1.)
	var root:=p+Vector2(-5.,4.).rotated(angle)*z+dir*((8.+30.*f)*z)
	var blade:=Vector2(.27,1.)*(42.*z/.61)
	var cell:=posmod(floori(t*6.)+4,16)
	var tile:=Rect2((cell%4)*256.,floorf(cell*.25)*640.,256.,640.)
	var visible_blade:=smoothstep(0.,.18,f)*(1.-smoothstep(.70,1.,f))
	_motif(layer,Paint.SILVER_PROP,tile,root+dir*(blade.y*.134),blade,roll,a*visible_blade,Color(.94,1.03,1.14))
	for i in 4:
		var u:=fposmod(t*.41+i*.25,1.)
		var q:=p+dir*((14.+53.*u)*z)+dir.orthogonal()*sin(i*2.7+u*2.)*8.*z
		_rw_ink(layer,7,q,(5.+4.*sin(PI*u))*z,roll,a*sin(PI*u)*.87,Color("d4e4f6"))


func _rw_accuracy(layer:Node2D,a:float) -> void:
	if a<.005:return
	var blade:=_rw_blade_pair(0)
	if blade.size()!=2:return
	var tip:=blade[1]
	var axis:=(tip-blade[0]).normalized()
	var p:=tip+axis*7.
	var focus:=_frame._herald("accuracy")
	var radius:=23.+3.*sin(_frame._clock*2.6)+6.*focus
	var tint:=Color("ffd67a")
	# The main right edge alone carries the sight; the bright left hair
	# never becomes a second light source.
	if p.x<_frame._eyes.x+46. or not _rw_box_ok(p,Vector2.ONE*(radius+3.)):return
	_rw_stamp(layer,GLINT,p,Vector2.ONE*radius*1.73,.17*axis.angle(),a*.92,tint)
	_rw_flow(layer,p-Vector2(radius,0.),p,p+Vector2(radius,0.),1.4,Color("ba8b49"),tint,a*.92)
	_rw_flow(layer,p-Vector2(0.,radius),p,p+Vector2(0.,radius),1.4,Color("ba8b49"),tint,a*.92)
	for i in 4:
		var dir:=Vector2.RIGHT.rotated(i*PI*.5+PI*.25)
		_rw_flow(layer,p+dir*radius*.91,p+dir*radius,p+dir*radius*1.09,1.05,Color("c49b69"),tint,a*.57)


func _rw_blade_face() -> Rect2:
	# Compact eye/nose/mouth exclusion in the steel sampler's native space.
	# The general costume guard stays wider and unchanged for every other pass.
	return Rect2(_frame._eyes-Vector2(27.,24.),Vector2(54.,48.))


func _rw_ray_interval(p:Vector2,q:Vector2,box:Rect2) -> Vector2:
	# Liang-Barsky interval of this short span, not its diagonal bounding box.
	var d:=q-p
	var lo:=0.
	var hi:=1.
	for k in 2:
		if absf(d[k])<.00001:
			if p[k]<box.position[k] or p[k]>box.end[k]:return Vector2(1.,0.)
		else:
			var t0:float=(box.position[k]-p[k])/d[k]
			var t1:float=(box.end[k]-p[k])/d[k]
			lo=maxf(lo,minf(t0,t1))
			hi=minf(hi,maxf(t0,t1))
	return Vector2(lo,hi)


func _rw_blade_flow(layer:Node2D,p:Vector2,n:Vector2,q:Vector2,w:float,c:Color,h:Color,a:float) -> void:
	if a<.004:return
	var margin:=1.6*w+1.5+n.length()
	var bounds:=_rw_limits()
	var lane:=Rect2(Vector2(bounds.x+margin,-599.),Vector2(bounds.y-bounds.x-2.*margin,1099.))
	var draw:=_rw_ray_interval(p,q,lane)
	if draw.y<=draw.x:return
	var blocked:=_rw_ray_interval(p,q,_rw_blade_face().grow(margin))
	var spans:=[draw]
	if blocked.y>=blocked.x:
		spans=[Vector2(draw.x,minf(draw.y,blocked.x)),Vector2(maxf(draw.x,blocked.y),draw.y)]
	for part in spans:
		var span:Vector2=part
		if span.y<=span.x:continue
		var start:=p.lerp(q,span.x)
		var end:=p.lerp(q,span.y)
		var mid:=start.lerp(end,.5)+n*(span.y-span.x)
		_painter._g24_flow(layer,start,start.lerp(mid,.72),end.lerp(mid,.72),end,w,c,h,a,fposmod(_frame._clock*.73,1.))


func _rw_blade_slide(p:Vector2,half:Vector2,away:Vector2) -> Vector2:
	# Project the ornament out of the Minkowski-expanded face along the
	# outward normal/tip. At first contact penetration and translation are zero.
	var f:=_rw_blade_face().grow_individual(half.x+1.,half.y+1.,half.x+1.,half.y+1.)
	var lane:=_rw_limits()
	p.x=clampf(p.x,lane.x+half.x+2.,lane.y-half.x-2.)
	if f.has_point(p):
		var dx:=(f.end.x-p.x)/away.x if away.x>.001 else ((f.position.x-p.x)/away.x if away.x<-.001 else INF)
		var dy:=(f.end.y-p.y)/away.y if away.y>.001 else ((f.position.y-p.y)/away.y if away.y<-.001 else INF)
		p+=away*(minf(dx,dy)+.15)
		p.x=clampf(p.x,lane.x+half.x+2.,lane.y-half.x-2.)
		if f.has_point(p):p.y=f.end.y+.15 if away.y>=0. else f.position.y-.15
	return p


func _rw_steel(layer:Node2D,green:float,fire:float) -> void:
	if maxf(green,fire)<.005:return
	var ease:=(1.-.21*_frame._turn_fade)*(1.-.16*_frame._clearance)
	green*=ease
	fire*=ease
	for i in 2:
		var blade:=_rw_blade_pair(i,true)
		if blade.size()!=2:continue
		var hilt:=blade[0]
		var tip:=blade[1]
		var axis:=(tip-hilt).normalized()
		var center:=hilt.lerp(tip,.57)
		# When the eye crosses the blade's infinite line, transition through
		# the tip rather than flipping the ornament to the other side in one tick.
		var normal:=axis.orthogonal()
		var pick:=tanh(normal.dot(center-_frame._eyes)/12.)
		var away:=(normal*pick+axis*(1.10-absf(pick)*.84)).normalized()
		var heel:=hilt.lerp(tip,.09)
		var beat:=sin(_frame._clock*2.58+i*.98)
		var phase:=fposmod(_frame._clock*.91+i*.47,1.)
		if fire>.004:
			var length:=clampf(hilt.distance_to(tip),22.,72.)
			var size:=Vector2(length*1.12,length*.34)*(1.+.03*beat)
			var angle:=axis.angle()
			var p:=center+away*(1.6+.7*beat)
			var half:=_rw_half(size,angle)
			var f:=_rw_blade_face()
			var closest:=Vector2(clampf(p.x,f.position.x,f.end.x),clampf(p.y,f.position.y,f.end.y))
			var shrink:=lerpf(.62,1.,smoothstep(0.,maxf(half.x,half.y)+9.,p.distance_to(closest)))
			size*=shrink
			p=_rw_blade_slide(p,_rw_half(size,angle),away)
			# Straighten the original diagonal chord first, compress the bow
			# perpendicular to the chord SECOND, then align to the live steel.
			# Cross-fade mirror orientations when the face crosses the axis so
			# the narrow burning sheath never collapses at a zero scale.
			var orient:=Transform2D(angle,p)
			var mix:=smoothstep(-.28,.28,orient.y.dot(away))
			var norm:=(DOUBLE_REGION.size.x+DOUBLE_REGION.size.y)/sqrt(2.)
			for side_index in 2:
				var sy_sign:=1. if side_index==0 else -1.
				var weight:=mix if side_index==0 else 1.-mix
				if weight<=.004:continue
				var squeeze:=Transform2D(Vector2(size.x/norm,0.),Vector2(0.,sy_sign*size.y/norm),Vector2.ZERO)
				var tx:=orient*squeeze*Transform2D(PI*.25,Vector2.ZERO)
				layer.draw_set_transform_matrix(tx)
				layer.draw_texture_rect_region(STATUS_B,Rect2(-DOUBLE_REGION.size*.5,DOUBLE_REGION.size),DOUBLE_REGION,Color(1.06,1.01,.91,minf(1.,fire*(.94+.05*beat)*weight)),false,true)
			layer.draw_set_transform(Vector2.ZERO)
		# Each mounted blade owns three independently face-clipped wet strokes.
		# Short overlap between spans keeps a continuous root-to-tip film.
		for j in 3:
			var u:=maxf(0.,(j-.14)/3.)
			var v:=minf(1.,(j+1.14)/3.)
			var p:=heel.lerp(tip,u)
			var q:=heel.lerp(tip,v)
			if fire>.004:
				var root:=hilt.lerp(tip,.06)
				var tip_ext:=tip+axis*5.
				var start:=root.lerp(tip_ext,u)
				var end:=root.lerp(tip_ext,v)
				_rw_blade_flow(layer,start+away*.6,away*.6,end+away*.6,4.3,Color("c42820"),Color("ff6a28"),fire)
				_rw_blade_flow(layer,start,Vector2.ZERO,end,2.,Color("ff9e36"),Color("ffe58a"),fire)
			if green>.004:_rw_blade_flow(layer,p-away*1.6,-away*1.3,q-away*1.6,3.25,Color("337953"),Color("8ee6a2"),green)
		if green>.004:
			var dew:=tip+Vector2(1.,2.+16.*phase*phase)
			var size:=Vector2(10.+2.*phase,14.+3.*phase)
			dew=_rw_blade_slide(dew,_rw_half(size,.06),away)
			_painter._stamp(layer,DROPLET,dew,size,.06,green*(.90-.34*phase)*(1.-smoothstep(.81,1.,phase)),Color("71d699"))
		if fire>.004:
			for star in 3:
				var f:=fposmod(phase+star/3.,1.)
				var glint:=heel.lerp(tip+axis*5.,f)+away*(2.+3.*sin(PI*f))
				glint=_rw_blade_slide(glint,Vector2.ONE*4.,away)
				_painter._ink(layer,7,glint,4.5+.9*sin(PI*f),.09,fire*sin(PI*f)*.85,Color("fbd39a"))


func _rw_accelerant(layer:Node2D,a:float) -> void:
	if a<.005:return
	var p:=_frame._glass_socket
	var tilt:=_frame._flask_lean
	var active:=1.
	var z:=lerpf(.82,1.,smoothstep(.10,.95,_frame._vial_scale*.56))
	if _frame._packed_party():
		p=_frame._pendant(2)
		z=.83 if _frame._packed_above() else .79
		tilt=_frame._angles[1]-.15
	elif not _frame._gear_rest():
		# The original equipment hand handles cast-time potion. Fade the
		# permanent ornament during that transfer rather than duplicating it.
		active=1.-.84*_frame._clearance
	z*= _rw_scale(1.)
	var dims:=Vector2(50.,46.)*z
	var offset:=Vector2(-8.,-10.) if _frame._gear_rest() and not _frame._packed_party() else Vector2(7.,2.)
	p=_rw_anchor(p+offset,dims,tilt,1.)
	# Keep the bottle a waist charm, not a second prop in front of the leg.
	_rw_stamp(layer,Paint.SAND,p,dims,tilt,a*active*.96,Color("aec6e4"))
	_rw_glow(layer,p,25.*z,Color("8cbca5"),a*active*.25)
	for ring in 2:
		var phase:=_frame._clock*(.78 if ring==0 else -.62)+.93*ring
		var radius:=Vector2(29.+4.*ring,9.+2.*ring)*z
		var slant:=tilt+(-.32 if ring==0 else .25)
		for j in 4:
			var f:=phase+j*.61
			var v0:=p+(Vector2(cos(f),sin(f))*radius).rotated(slant)
			var v1:=p+(Vector2(cos(f+.305),sin(f+.305))*radius*1.06).rotated(slant)
			var v2:=p+(Vector2(cos(f+.61),sin(f+.61))*radius).rotated(slant)
			_rw_flow(layer,v0,v1,v2,.97,Color("957953") if ring==0 else Color("528d79"),Color("e0c483") if ring==0 else Color("a9daba"),a*active*.85)
	var cork:=p-Vector2(0.,dims.y*.34).rotated(tilt)
	for i in (8 if _frame._high else 6):
		var t:=fposmod(_frame._clock*(.43+.024*i)+float(i)/8.,1.)
		var side:float=-1. if i%2==0 else 1.
		var q:=cork+Vector2(side*(12.+6.*sin(_frame._clock*1.31+i)+10.*t),-47.*t+3.)*z
		var r:=(2.9+.6*(i%3)+1.4*sin(PI*t))*z
		var hue:=Color("a99bd4") if i%2==0 else Color("8bd5a5")
		var val:=a*active*sin(PI*t)*.92
		_rw_glow(layer,q,r*2.3,hue,val*.37)
		if _rw_box_ok(q,Vector2.ONE*(r+3.)):
			layer.draw_arc(q,r,0.,TAU,16,Color(hue,val),maxf(1.,z*1.15),true)
			_rw_dust(layer,q+Vector2(-r*.34,-r*.41),r*.36,Color("d4d4ca"),val*.75)


func _rw_corrosion(layer:Node2D,a:float) -> void:
	if a<.005:return
	var t:=_frame._clock
	var z:=_rw_scale(1.)
	var size:=Vector2(224.,43.)*z
	var p:=_rw_anchor(Vector2(90.*z,-15.*z),size,0.,1.)
	var surge:=sin(t*1.74)
	var secondary:=Vector2(165.,31.)*z
	var echo:=_rw_anchor(p+Vector2(-19.+10.*surge,-5.+1.4*surge)*z,secondary,0.,1.)
	_motif(layer,CORROSIVE_HD,WAVE_REGION,echo,secondary,0.,a*.45,Color(.78,.96,.93))
	_motif(layer,CORROSIVE_HD,WAVE_REGION,p,size,0.,a,Color(.97,1.04,.97))
	for i in 6:
		var f:=fposmod(t*(.43+i*.022)+i*.17,1.)
		var x:=-85.+32.*i+9.*f
		var q:=p+Vector2(x,-8.-(10.+4.*(i%3))*sin(PI*f))*z
		var r:=(1.65+.63*(i%3))*z
		var hue:=Color("88dfb6") if i%2==0 else Color("d7d98b")
		_rw_dust(layer,q,r,hue,a*sin(PI*f)*.83)
		_rw_dust(layer,q+Vector2(-.5,-.7)*r,r*.41,Color("e2efd2"),a*sin(PI*f))
	for i in 3:
		var q:=p+Vector2(-63.+55.*i,12.+sin(t*1.5+i))*z
		_rw_flow(layer,q-Vector2(15.*z,0.),q+Vector2(0.,2.*z),q+Vector2(21.*z,0.),.8,Color("579f8a"),Color("d2dab0"),a*(.46+.21*sin(t*2.+i)))


func _rw_anticipate(layer:Node2D,a:float) -> void:
	if a<.005:return
	var z:=_rw_scale(1.)
	var clock:=_frame._clock
	var wave:=sin(clock*1.83)
	var dims:=Vector2(76.,82.)*z
	var angle:=deg_to_rad(12.)+.02*wave
	var p:=_rw_anchor(Vector2(100.,-119.+3.*wave),dims,angle,1.)
	_rw_stamp(layer,WARD,p,dims,angle,a*(.95+.05*wave),Color(.93,1.18,1.22))
	_rw_ink(layer,7,p+Vector2(18.,-18.)*z,13.*z,-angle,a*.74,Color("b7e3ea"))
	var ground:=_rw_anchor(Vector2(103.,-11.),Vector2(66.,18.)*Vector2(z,1.),0.,1.)
	for i in 2:
		var r:=Vector2(32.-7.*i,0.)*z
		var y:=Vector2(0.,4.*i)
		_rw_flow(layer,ground-r+y,ground+Vector2(0.,9.-3.*i),ground+r+y,1.26,Color("569cba") if i==0 else Color("a99869"),Color("b7e6ed") if i==0 else Color("ddcc96"),a*.86)
		_rw_ink(layer,7,ground+r+y,7.*z,0.,a*.71,Color("d6e3b9"))
	_rw_ink(layer,7,ground+Vector2(1.,2.),15.*z,0.,a*.91,Color("a8dce7"))


func _rw_phase(layer:Node2D,inv:float,shadow:float,front:bool) -> void:
	if maxf(inv,shadow)<.004:return
	var t:=_frame._clock
	if inv>.004 and not front:
		for i in 2:
			var side:float=-1. if i==0 else 1.
			var z:=_rw_scale(side)
			var drift:=Vector2(4.*sin(t*1.11+i),7.*cos(t*.76+i))
			var rad:=deg_to_rad(-65. if i==0 else -110.)+.04*sin(t*.97+i)
			var dims:=Vector2(79.,18.)*z
			var p:=_rw_anchor(Vector2(side*(61.+10.*i)*z,-89.-18.*i)+drift,dims,rad,side)
			_motif(layer,STATUS_B,SPEEDSTER_REGION,p,dims,rad,inv*.40,Color(.84,1.06,1.17))
			_rw_flow(layer,p+Vector2(side*4.,37.)*z,p+Vector2(side*18.,-1.)*z,p+Vector2(-side*7.,-40.)*z,1.25,Color("8bc2d5"),Color("def1f4"),inv*.67)
			for j in 3:
				var f:=fposmod(t*.32+j/3.+.19*i,1.)
				var q:=p+Vector2(side*(13.+6.*sin(f*3.+j)),28.-66.*f)*z
				_rw_ink(layer,7,q,(5.+4.*sin(PI*f))*z,.14,inv*sin(PI*f)*.77,Color("cdecf1"))
	if shadow<.004:return
	var z:=minf(_rw_scale(-1.),_rw_scale(1.))
	if not front:
		var p:=_rw_anchor(Vector2(0.,-5.),Vector2(220.,52.)*z,0.,1.)
		_rw_stamp(layer,_painter._light,p,Vector2(224.,54.)*z,0.,shadow*.72,Color("5e4aa8"))
		if _rw_box_ok(p,Vector2(96.,21.)*z+Vector2.ONE*2.):
			# Keep the exact 96x21 and 66x13 semiaxes. Draw at real radius
			# and compress only Y: scaling a unit circle stretches its AA fringe.
			layer.draw_set_transform(p,0.,Vector2(1.,21./96.))
			layer.draw_circle(Vector2.ZERO,96.*z,Color(.025,.015,.065,shadow*.90),true,-1.,true)
			layer.draw_set_transform(p,0.,Vector2(1.,13./66.))
			layer.draw_circle(Vector2.ZERO,66.*z,Color(.01,.005,.03,shadow*.95),true,-1.,true)
			layer.draw_set_transform(Vector2.ZERO)
		for i in 2:
			var rad:=Vector2(98.+7.*i,19.+4.*i)*z
			var shift:=t*.28+.7*i
			for j in 4:
				var u:=shift+TAU*j/4.
				var v:=u+PI*.39
				var q0:=p+Vector2(cos(u),sin(u))*rad
				var mid:=p+Vector2(cos((u+v)*.5),sin((u+v)*.5))*rad*1.08
				var q1:=p+Vector2(cos(v),sin(v))*rad
				_rw_flow(layer,q0,mid,q1,1.37-.38*i,Color("513f91"),Color("9a85e2"),shadow*.78)
	for j in (2 if front else 3):
		var s:=(-1. if j%2==0 else 1.)
		var k:=j+(3 if front else 0)
		var p:=Vector2(s*(26.+11.*j+6.*cos(t*.8+k))*z,-8.-(5. if front else 8.)*j+2.*sin(t*1.1+k))
		var size:=Vector2(66.-5.*j,22.+4.*j)*z
		var rot:=.13*s+.025*sin(t+k)
		p=_rw_anchor(p,size,rot,s)
		_rw_stamp(layer,FOG,p,size,rot,shadow*(.56 if front else .74),Color("745fb0") if front else Color("3d2d6b"))
	if front:
		for i in 3:
			var f:=fposmod(t*(.38+.04*i)+i/3.,1.)
			var pos:=Vector2((-44.+44.*i+5.*sin(t+i))*z,-6.-19.*f)
			_rw_dust(layer,pos,(1.5+.8*sin(PI*f))*z,Color("836bb8"),shadow*sin(PI*f)*.65)


func _rw_turn(layer:Node2D) -> void:
	var a:=_rw_power("no_draw")
	var z:=_rw_scale(-1.)
	if a>.004:
		var clock:=_frame._clock
		var angle:=.1*sin(clock*1.72)
		var dims:=Vector2(61.,70.)*z
		var p:=_rw_anchor(Vector2(-169.,-110.+3.*sin(clock*1.57)),dims,angle,-1.)
		_rw_glow(layer,p,38.*z,Color("8c78b4"),a*.58)
		_rw_stamp(layer,LEAF,p,dims,angle,a*1.16,Color(1.10,.98,1.16))
		_rw_ink(layer,0,p,42.*z,angle,a*.97,Color("dec5f2"))
		# Sealed star-card becomes visually legible without writing an icon
		# over the face or introducing a textual gameplay promise.
		var r:=Vector2(23.,0.)*z
		_rw_flow(layer,p-r,p+Vector2(3.,2.),p+r,2.6,Color("56496f"),Color("bea4db"),a*.93)
		_rw_ink(layer,7,p,14.*z,angle,a*.95,Color("c3a8e8"))
	# The nonpacked library/fleeting pass retains its original timing.
	# Tight formation uses compact badges in separate slots.
	if _frame._packed_party():
		var page:=_rw_power("draw_cards_next_turn")
		var free:=_rw_power("free_skill")
		var energy:=_rw_power("energy_next_turn")
		for i in 3:
			var value:float=[page,free,energy][i]
			if value<.004:continue
			var pos:=_rw_anchor(Vector2(-70.+65.*i,-333.-19.*i),Vector2(39.,46.),0.,-1. if i==0 else 1.)
			if i==2:_rw_ink(layer,7,pos,29.,.12,value,Color("ebbd7b"))
			else:
				_rw_stamp(layer,LEAF,pos,Vector2(31.,43.),-.15 if i==0 else .15,value,Color("b5cbe7"))
				_rw_ink(layer,0 if i==1 else 6,pos,24.,0.,value,Color("d7c4e4"))


func _status_rework(front:bool) -> void:
	var layer:=_painter.front_canvas if front else _painter.back_canvas
	if not is_instance_valid(layer):return
	if not _painter._wet_points.is_empty():_painter._flush_wash(layer.get_canvas_item())
	_rw_wraith(layer,_rw_power("wraith_form"),front)
	_rw_thorns(layer,_rw_power("abrasive"),front)
	if front:
		_rw_phase(layer,0.,_rw_power("shadowmeld"),true)
		_rw_burst(layer,_rw_power("burst"))
		_rw_fan(layer,_rw_power("fan_of_knives"))
		_rw_steel(layer,_rw_power("envenom"),_rw_power("double_damage"))
		_rw_accuracy(layer,_rw_power("accuracy"))
		_rw_planner(layer,_rw_power("master_planner"))
		_rw_accelerant(layer,_rw_power("accelerant"))
		_rw_anticipate(layer,_rw_power("anticipate"))
	else:
		_rw_sneaky(layer,_rw_power("sneaky"))
		_rw_speedster(layer,_rw_power("speedster"))
		_rw_infinite(layer,_rw_power("infinite_blades"))
		_rw_corrosion(layer,_rw_power("corrosive_wave"))
		_rw_phase(layer,_rw_power("intangible"),_rw_power("shadowmeld"),false)
		_rw_turn(layer)

extends RefCounted

## Low-level painter and reusable geometry buffers. Canvases are borrowed only
## for the duration of the original rear or front draw signal.

const State := preload("res://gemini_silent/scripts/hakimi_constellation_state.gd")
var _frame: State


func _init(frame_in: State) -> void:
	_frame = frame_in

var back_canvas: Node2D
var front_canvas: Node2D


func begin_pass(back: Node2D, front: Node2D) -> void:
	back_canvas = back
	front_canvas = front


func end_pass() -> void:
	back_canvas = null
	front_canvas = null

const PEARL := Color("fff0cb")
var _light: GradientTexture2D

# Submit adjacent brushes and glows as a single triangle list in painter order.
# The top-left 96x96 texels reproduce _light. The last corner is opaque white for
# vertex-coloured geometry. The transparent gap isolates both under linear filtering.
var _wash:GradientTexture2D
var _painting:=false
var _wet_points:=PackedVector2Array()
var _wet_colors:=PackedColorArray()
var _wet_uv:=PackedVector2Array()
var _wet_tri:=PackedInt32Array()
var _solid_uv:Array[PackedVector2Array]=[]
var _brush_cursor:=0
const _GLOW_REGION:=96.0/145.0
const _GLOW_UV:=[Vector2.ZERO,Vector2(_GLOW_REGION,0),Vector2(0,_GLOW_REGION),Vector2.ONE*_GLOW_REGION]


func _prepare_wash() -> void:
	_wash=GradientTexture2D.new()
	_wash.width=145
	_wash.height=145
	_wash.fill=GradientTexture2D.FILL_RADIAL
	_wash.fill_from=Vector2(47.5,47.5)/144.
	_wash.fill_to=Vector2(142.5,47.5)/144.
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0,.07,.20,.36,.5,.73,.74,1])
	ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.74),Color(1,1,1,.29),Color(1,1,1,.05),Color(1,1,1,0),Color(1,1,1,0),Color.WHITE,Color.WHITE])
	_wash.gradient=ramp
	for n in 14:
		var solid:=PackedVector2Array()
		solid.resize((n+1)*4)
		solid.fill(Vector2(.96,.96))
		_solid_uv.append(solid)


func _flush_wash(canvas:RID=RID()) -> void:
	if _wet_points.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(canvas if canvas.is_valid() else back_canvas.get_canvas_item(),_wet_tri,_wet_points,_wet_colors,_wet_uv,PackedInt32Array(),PackedFloat32Array(),_wash.get_rid())
	_wet_points.clear()
	_wet_colors.clear()
	_wet_uv.clear()
	_wet_tri.clear()

# Small filled lights use the Godot 4.5.1 64-segment disk and 1.25-unit
# feather. Reuse the inner edge and unit directions across all of them.
# Preserve the source order in the existing indexed brush batch.
var _ring:=PackedVector2Array()
var _light_core:=PackedColorArray()
var _light_edge:=PackedColorArray()
var _light_uv:=PackedVector2Array()
var _disk_indices:Dictionary={}


func _prepare_disks() -> void:
	var step:=Vector2(TAU/64.,0).x
	for i in 65:
		var angle:=Vector2(step*i,0).x
		_ring.append(Vector2(cos(angle),sin(angle)))
	_light_core.resize(66)
	_light_edge.resize(65)
	_light_uv.resize(131)
	_light_uv.fill(Vector2(.96,.96))


func _disk_index(first:int) -> PackedInt32Array:
	if _disk_indices.has(first):
		return _disk_indices[first]
	var faces:=PackedInt32Array()
	faces.resize(576)
	for j in 64:
		var i:=first+1+j
		var k:=j*3
		faces[k]=first
		faces[k+1]=i
		faces[k+2]=i+1
		var v:=192+j*6
		faces[v]=i
		faces[v+1]=i+65
		faces[v+2]=i+1
		faces[v+3]=i+1
		faces[v+4]=i+65
		faces[v+5]=i+66
	if _disk_indices.size()>=512:
		_disk_indices.clear()
	_disk_indices[first]=faces
	return faces


func _disk(center:Vector2,radius:float,tint:Color) -> void:
	_wet_tri.append_array(_disk_index(_wet_points.size()))
	_wet_points.append(center)
	var r:=Vector2(radius,0).x
	var edge:=r+1.25*minf(r,1.) if r<.5 else r+1.25
	_wet_points.append_array(Transform2D(0.,Vector2(r,r),0.,center)*_ring)
	_wet_points.append_array(Transform2D(0.,Vector2(edge,edge),0.,center)*_ring)
	_light_core.fill(tint)
	_light_edge.fill(Color(tint,0.))
	_wet_colors.append_array(_light_core)
	_wet_colors.append_array(_light_edge)
	_wet_uv.append_array(_light_uv)


func _wash_light(p:Vector2,r:float,tint:Color) -> void:
	var first:=_wet_points.size()
	_wet_tri.append_array(_grid_index(1,1,first))
	_wet_points.append(p-Vector2(r,r))
	_wet_points.append(p+Vector2(r,-r))
	_wet_points.append(p+Vector2(-r,r))
	_wet_points.append(p+Vector2(r,r))
	for i in 4:
		_wet_colors.append(tint)
		_wet_uv.append(_GLOW_UV[i])


# Cache geometry in local space only when the exact relative control points,
# width and subdivision match. Colour is independently invalidated by each fade.
class _Brush:
	var _ctrl:=Vector2.ZERO
	var _end:=Vector2.ZERO
	var _width:=0.
	var _steps:=-1
	var _a:=Color.TRANSPARENT
	var _b:=Color.TRANSPARENT
	var _strength:=-1.
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()

	func update(ctrl:Vector2,tip:Vector2,width:float,c1:Color,c2:Color,opacity:float,count:int) -> void:
		var geometry:=_steps!=count or ctrl!=_ctrl or tip!=_end or width!=_width
		var shade:=_steps!=count or _a!=c1 or _b!=c2 or opacity!=_strength
		if not geometry and not shade:
			return
		if count!=_steps:
			points.resize((count+1)*4)
			colors.resize((count+1)*4)
			_steps=count
		_ctrl=ctrl
		_end=tip
		_width=width
		_a=c1
		_b=c2
		_strength=opacity
		for i in range(count+1):
			var u:=float(i)/count
			var a:=maxf(0.,sin(u*PI))
			var j:=4*i
			if geometry:
				var de:=ctrl*u
				var df:=ctrl.lerp(tip,u)
				var p:=de.lerp(df,u)
				var side:=(df-de).orthogonal().normalized()
				var w:=.2+width*a*(1.33-u*.66)
				var fringe:=side*(w+1.3)
				points[j]=p-fringe
				points[j+1]=p-side*w*.58
				points[j+2]=p+side*w*.38
				points[j+3]=p+fringe
			if shade:
				var col:=c1.lerp(c2,u)
				colors[j]=Color(col,0)
				colors[j+1]=Color(col,opacity*sqrt(a))
				colors[j+2]=Color(col,opacity*a)
				colors[j+3]=Color(col,0)

var _brushes:Array[_Brush]=[]


func _wash_stroke(start:Vector2,ctrl:Vector2,tip:Vector2,width:float,c1:Color,c2:Color,opacity:float,count:int) -> void:
	if _brush_cursor>=_brushes.size():
		_brushes.append(_Brush.new())
	var brush:=_brushes[_brush_cursor]
	_brush_cursor+=1
	brush.update(ctrl-start,tip-start,width,c1,c2,opacity,count)
	_wet_tri.append_array(_grid_index(count,3,_wet_points.size()))
	_wet_points.append_array(Transform2D(0.,start)*brush.points)
	_wet_uv.append_array(_solid_uv[count])
	_wet_colors.append_array(brush.colors)


func _glow(p: Vector2, radius: float, color: Color, opacity: float) -> void:
	if _painting and not _wet_points.is_empty():
		_wash_light(p,radius,Color(color,opacity))
		return
	back_canvas.draw_texture_rect(_light, Rect2(p - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(color, opacity))


func _star(p: Vector2, r: float, tint: Color, power: float, tilt := 0.0) -> void:
	if r < 0.35 or power < 0.005:
		return
	var v := Vector2.UP.rotated(tilt) * r
	var u := v.orthogonal() * 0.8
	_glow(p, r * 2.5, tint, 0.53 * power)
	var pts := PackedVector2Array([p+v, p+(v+u)*0.21, p+u, p+(u-v)*0.21, p-v, p-(u+v)*0.21, p-u, p+(v-u)*0.21])
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_colored_polygon(pts, Color(tint.lerp(PEARL, 0.32), power))
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_line(p-v*0.55, p+v*0.55, Color(PEARL, power), maxf(0.8, r*0.17), true)

## A tapered quadratic brush with translucent shoulders. One triangle list per
## brush, no additive white outlines, no tessellation of self-crossing polygons.
var _indices:Dictionary={}


func _grid_index(cols:int,rows:int,first:int=0) -> PackedInt32Array:
	var hash_key:=first*65536+cols*256+rows
	if _indices.has(hash_key):
		return _indices[hash_key]
	var tri:=PackedInt32Array()
	tri.resize(6*cols*rows)
	var cursor:=0
	for i in cols:
		for j in rows:
			var k:=first+i*(rows+1)+j
			var h:=k+rows+1
			tri[cursor]=k
			tri[cursor+1]=k+1
			tri[cursor+2]=h
			tri[cursor+3]=h
			tri[cursor+4]=k+1
			tri[cursor+5]=h+1
			cursor+=6
	_indices[hash_key]=tri
	return tri


func _stroke(start: Vector2, ctrl: Vector2, end: Vector2, width: float, c1: Color, c2: Color, opacity: float) -> void:
	if opacity<=.002:
		return
	var count:=clampi(int((start.distance_to(ctrl)+ctrl.distance_to(end))*.082)+3,4,13 if _frame._high else 7)
	if _painting:
		_wash_stroke(start,ctrl,end,width,c1,c2,opacity,count)
		return
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	var indices:=_grid_index(count,3)
	pts.resize((count+1)*4)
	colors.resize(pts.size())
	for i in range(count+1):
		var u:=float(i)/count
		var de:=start.lerp(ctrl,u)
		var df:=ctrl.lerp(end,u)
		var p:=de.lerp(df,u)
		var side:=(df-de).orthogonal().normalized()
		var a:=maxf(0.,sin(u*PI))
		var w:=.2+width*a*(1.33-u*.66)
		var col:=c1.lerp(c2,u)
		var j:=4*i
		var fringe:=side*(w+1.3)
		pts[j]=p-fringe
		pts[j+1]=p-side*w*.58
		pts[j+2]=p+side*w*.38
		pts[j+3]=p+fringe
		colors[j]=Color(col,0)
		colors[j+1]=Color(col,opacity*sqrt(a))
		colors[j+2]=Color(col,opacity*a)
		colors[j+3]=Color(col,0)
	RenderingServer.canvas_item_add_triangle_array(back_canvas.get_canvas_item(),indices,pts,colors)


func _stamp(canvas: Node2D, tex: Texture2D, point: Vector2, size: Vector2, rot: float, strength: float, tint := Color.WHITE) -> void:
	if strength <= 0.004:
		return
	canvas.draw_set_transform(point,rot,Vector2(signf(size.x),signf(size.y)))
	size = size.abs()
	canvas.draw_texture_rect(tex,Rect2(-size/2.0,size),false,Color(tint,minf(1.0,strength)))
	canvas.draw_set_transform(Vector2.ZERO)

# One illuminated manuscript. A status is a mark on a carrier, not an extra object.
const FOLIO := preload("res://gemini_silent/vfx_hd/hakimi_star_folio.png")
const REGIONS := [Rect2(8,24,411,380),Rect2(439,31,395,355),Rect2(869,38,362,356),Rect2(8,451,399,319),Rect2(413,434,421,361),Rect2(858,435,374,361),Rect2(26,833,387,387),Rect2(444,833,367,387),Rect2(865,831,348,370)]


func _ink(node: Node2D,cell: int,center: Vector2,diam: float,tilt: float,opacity: float,tint:=Color.WHITE) -> void:
	if opacity<0.005:
		return
	var uv: Rect2=REGIONS[cell]
	var dims:=uv.size*(diam/maxf(uv.size.x,uv.size.y))
	node.draw_set_transform(center,tilt)
	node.draw_texture_rect_region(FOLIO,Rect2(-dims*0.5,dims),uv,Color(tint,minf(1.0,opacity)))
	node.draw_set_transform(Vector2.ZERO)

const HARBOR := preload("res://gemini_silent/vfx_hd/hakimi_harbor.png")
const LAKE := Rect2(6,699,1520,273)
const VOYAGE := preload("res://gemini_silent/vfx_hd/hakimi_voyage.png")
const LACE := Color("f4c997")


func _tex(uv: Rect2, center: Vector2, size: Vector2, tilt: float, value: float, tone:=Color.WHITE) -> void:
	if value<0.005:
		return
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_set_transform(center,tilt)
	back_canvas.draw_texture_rect_region(HARBOR if uv==LAKE else VOYAGE,Rect2(-0.5*size,size),uv,Color(tone,value))
	back_canvas.draw_set_transform(Vector2.ZERO)

# Coordinates in costume space. The brooches are points on the same curved
# silk strip that is drawn. The springs use the change in support velocity.
const RIDGE := preload("res://gemini_silent/vfx_hd/hakimi_viaduct.png")


func _plane(uv:Rect2,at:Vector2,size:Vector2,tilt:float,alpha:float,tone:Color) -> void:
	if alpha<.004:
		return
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_set_transform(at,tilt)
	back_canvas.draw_texture_rect_region(RIDGE,Rect2(-size*.5,size),uv,Color(tone,alpha))
	back_canvas.draw_set_transform(Vector2.ZERO)


func _rope(p:Vector2,q:Vector2,a:float) -> void:
	var cross:=(p-q).normalized().orthogonal()
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_line(p,q,Color("352340",.88*a),3.28,true)
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_line(p+cross*.52,q+cross*.52,Color("98577b",.96*a),2.43,true)
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_line(p,q,Color("f4d9ae",.97*a),.81,true)
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_circle(p.lerp(q,.41),2.03,Color("f3ca91",.93*a))
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_circle(q,2.46,Color(LACE,a))


func _pin(p:Vector2,a:float) -> void:
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_circle(p,6.12,Color("533357",.95*a))
	if not _wet_points.is_empty(): _flush_wash()
	back_canvas.draw_arc(p,4.6,0,TAU,16,Color(LACE,a),1.09,true)
	_star(p,6.22,LACE,a,.05)
	for i in 2:
		var flutter:=sin(2.5*_frame._clock+i*2.28)
		var tip:=p+Vector2(-14.-8.*i+4.*flutter,13.+i*2.+4.*flutter)
		_stroke(p,p+Vector2(-9.,-1.+flutter*5.),tip,3.7,Color("ffd9a3"),Color("bc80b1"),.95*a)

# The blade pockets are part of the moving cloth. Atlas coordinates in the
# wrapped middle stay almost rigid while the two ends flex independently.
const WEFT := preload("res://gemini_silent/vfx_hd/hakimi_weft.png")
const STAMPS := [Rect2(2,463,516,522),Rect2(522,463,502,522),Rect2(1036,463,495,522)]


func _swatch(i:int,p:Vector2,size:Vector2,theta:float,a:float) -> void:
	if a<.006:
		return
	back_canvas.draw_set_transform(p,theta)
	back_canvas.draw_texture_rect_region(WEFT,Rect2(-size*.5,size),STAMPS[i],Color(1,1,1,a))
	back_canvas.draw_set_transform(Vector2.ZERO)

const SAND := preload("res://gemini_silent/vfx_hd/vfx_hd_13_accelerant_hourglass.png")

# Single view of a rolling silver prop. The armature, cloth and stage silhouettes
# remain independent. Pose 7 is the flat engraving; poses 0..14 span -42..42 deg.
const SILVER_PROP := preload("res://gemini_silent/vfx_hd/hakimi_moonsteel.png")


# R20 inlaid steel. Existing opening locations use the center of the silhouette.
func _silver_center(center:Vector2, span:float, rot:float, roll:float, alpha:float) -> void:
	_silver_at(center+Vector2(0.,.134*span).rotated(rot),span,rot,roll,alpha)


func _silver_at(hilt:Vector2, length_px:float, rot:float, roll:float, opacity:float) -> void:
	if opacity<.004:
		return
	var pose:=clampi(roundi(7.+7.*roll),0,14)
	var tile:=Rect2((pose%4)*256.,floorf(pose*.25)*640.,256.,640.)
	var size:=Vector2(.4,1.)*length_px
	back_canvas.draw_set_transform(hilt,rot)
	back_canvas.draw_texture_rect_region(SILVER_PROP,Rect2(-size*Vector2(.5,.634),size),tile,Color(1.,1.,1.,opacity))
	back_canvas.draw_set_transform(Vector2.ZERO)

# R22. The pin and the split front and rear sections all use coat_l_1.
const EQUINOX:=preload("res://gemini_silent/vfx_hd/hakimi_equinox.png")
const CUTS:=[Rect2(112,468,378,369),Rect2(635,477,590,351),Rect2(159,837,284,416),Rect2(553,842,697,404)]


func _cameo(layer:Node2D,index:int,pos:Vector2,dims:Vector2,r:float,a:float,tint:=Color.WHITE) -> void:
	if a<.004:return
	layer.draw_set_transform(pos,r)
	layer.draw_texture_rect_region(EQUINOX,Rect2(-dims*.5,dims),CUTS[index],Color(tint,clampf(a,0.,1.)))
	layer.draw_set_transform(Vector2.ZERO)


# R24: one watercolour stroke for the trail in the air and for wet metal.
# The fine inner vein rides the same normals as the translucent outer wash.
func _g24_flow(layer:Node2D,p:Vector2,c1:Vector2,c2:Vector2,q:Vector2,r:float,ink:Color,end_ink:Color,power:float,phase:float) -> void:
	if power<=.004 or p.distance_squared_to(q)<9.:return
	var n:=14 if _frame._high else 9
	var points:=PackedVector2Array()
	var paint:=PackedColorArray()
	points.resize((n+1)*6)
	paint.resize(points.size())
	for i in range(n+1):
		var t:=float(i)/n
		var mid:=p.bezier_interpolate(c1,c2,q,t)
		var direction:=(c1-p)*((1.-t)*(1.-t))+(c2-c1)*(2.*t*(1.-t))+(q-c2)*(t*t)
		var side:=direction.normalized().orthogonal()
		var ebb:=maxf(0.,sin(PI*t))
		var light:=.5+.5*cos(TAU*(t-phase))
		var peak:=light*light*light
		var thickness:=.32+r*(.22+.78*sqrt(ebb))*(.88+.18*light)
		var tint:=ink.lerp(end_ink,t)
		var a:=power*smoothstep(.0,.09,t)*(1.-smoothstep(.82,1.,t))
		var j:=i*6
		points[j]=mid-side*(thickness*1.36)
		points[j+1]=mid-side*(thickness*.52)
		points[j+2]=mid-side*(thickness*.23)
		points[j+3]=mid+side*(thickness*.035)
		points[j+4]=mid+side*(thickness*.54)
		points[j+5]=mid+side*(thickness*1.31)
		paint[j]=Color(tint,0.)
		paint[j+1]=Color(tint,a*.35)
		paint[j+2]=Color(tint.lerp(Color("e8ffec"),.43+.49*peak),a*(.74+.26*peak))
		paint[j+3]=Color(tint,a*.81)
		paint[j+4]=Color(tint.lerp(Color("9163cd"),.54),a*.36)
		paint[j+5]=Color(tint,0.)
	RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(),_grid_index(n,5),points,paint)


# The old 86 x 78 silhouette and pivot remain intact. A cool reflection
# replaces the brass cast on the glass, with honey reserved for the pump.
func _g32_glass(layer:Node2D,p:Vector2,size:Vector2,tilt:float,a:float,kick:float) -> void:
	if a<.004:return
	var axis:=Vector2(0.,1.).rotated(tilt)
	var right:=Vector2(axis.y,-axis.x)
	var t:=size.y/78.
	var tone:=Color(.72,.80,1.39).lerp(Color(.94,.91,1.19),.54*kick)
	_stamp(layer,SAND,p,size,tilt,a*.93,tone)
	var moon:=p+axis*(14.5*t)
	_g24_flow(layer,moon-right*11.*t,moon+(-right*14.+axis*11.)*t,moon+(right*4.+axis*15.)*t,moon+(right*10.+axis*9.)*t,3.5*t,Color("a8cdff"),Color("d2a6f6"),a*.73,.49)
	var glint:=p+(right*8.-axis*13.)*t
	_ink(layer,6,glint,12.6*t,.11,a*(.67+.13*sin(2.15*_frame._clock)),Color("e9efff"))

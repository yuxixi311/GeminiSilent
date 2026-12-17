extends Node2D
## A true poison increment supplies one short travelling crest. Origin is the
## safe ground just above the HUD. Nothing here reads or mutates combat state.
const SURF := preload("res://gemini_silent/vfx_hd/vfx_hd_04_poison_nebula_wave.png")
const WATER := preload("res://gemini_silent/vfx_hd/hakimi_harbor.png")
const LAKE := Rect2(6,699,1520,273)
const LAGOON := Color("4bbeb8")
const JADE := Color("aff9ba")
const PEARL := Color("fef1ca")

var _width:=0.
var _height:=0.
var _span:=.72
var _age:=0.
var _solo:=false
var _high:=false
var _strength:=1.
var _faces:=PackedInt32Array()
var _pts:=PackedVector2Array()
var _uv:=PackedVector2Array()
var _tint:=PackedColorArray()
var _columns:=12
const ROWS:=4

func setup_tide(width:float, height:float, tier:int, delta:int, crowded:bool) -> bool:
	if _width>0. or tier not in [1,2] or delta<=0 or not is_finite(width) or not is_finite(height):
		return false
	if minf(width,height)<6. or maxf(width,height)>2200.:
		return false
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_width=width
	_height=minf(height,width*.46)
	_solo=not crowded
	_high=tier==2
	_span=.72 if _solo else .63
	_strength=clampf(.88+.06*delta,.89,1.08)
	if _solo and _high:_columns=20
	var total:=(_columns+1)*(ROWS+1)
	_pts.resize(total)
	_tint.resize(total)
	_uv.resize(total)
	for i in _columns+1:
		for j in ROWS+1:
			var k:=i*(ROWS+1)+j
			_uv[k]=Vector2(float(i)/_columns,float(j)/ROWS)
			if i==_columns or j==ROWS:continue
			var h:=k+ROWS+1
			_faces.append_array(PackedInt32Array([k,k+1,h,h,k+1,h+1]))
	set_process(true)
	queue_redraw()
	return true

func _process(dt:float) -> void:
	if _width<=0.:return
	_age+=dt
	if _age>=_span:
		set_process(false)
		queue_free()
	else:
		queue_redraw()

# The foot of the wave spreads over an ellipse. The upper lip moves faster
# than its base and folds down into a shallow, wider wash.
func _break(t:float, rise:float, sweep:float, shine:float) -> void:
	var breadth:=.45+.26*smoothstep(0.,.46,t)+.08*sweep
	var anchor:=lerpf(-.254,.089,sweep)
	var roll:=.5+.5*cos((t-.45)*TAU)
	for i in _columns+1:
		var u:=float(i)/_columns
		var flank:=sin(PI*u)
		var bed:=.084+.145*pow(2.*u-1.,2.)
		var ridge:=sin(u*8.8-7.2*t)
		var power:=.71+.13*flank+.08*ridge
		var curl:=.064*rise*flank
		var x:=anchor+breadth*(u-.5)
		for j in ROWS+1:
			var k:=i*(ROWS+1)+j
			var v:=float(j)/ROWS
			var high:=1.-v
			var fold:=.15+.85*rise
			var y:=bed+power*high*fold*_strength+.027*sin(11.*u-t*TAU+v)*flank
			var drift:=curl*high*(high*2.6-1.36)+.02*flank*ridge*v
			_pts[k]=Vector2(clampf(x+drift,-.5,.5)*_width,-_height*clampf(y,.02,.99))
			var tone:=Color(.57,.57,1.02).lerp(Color(1.14,1.51,1.02),high)
			_tint[k]=Color(tone,shine*(.74+.26*high)*(.87+.13*roll))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),_faces,_pts,_tint,_uv,PackedInt32Array(),PackedFloat32Array(),SURF.get_rid())

func _shard(center:Vector2, r:float, color:Color, a:float, tilt:float) -> void:
	if r<.1 or a<.008:return
	var pts:=PackedVector2Array()
	var colors:=PackedColorArray()
	for i in 8:
		var q:=Vector2.from_angle(PI*i*.25)*Vector2(.69,1.)*r*(1. if i%2==0 else .27)
		pts.append(center+q.rotated(tilt))
		colors.append(Color(color,a*(1.-.14*cos(PI*i*.25))))
	draw_polygon(pts,colors)

func _draw() -> void:
	if _width<=0.:return
	var t:=clampf(_age/_span,0.,1.)
	var sweep:=smoothstep(.07,.85,t)
	var rise:=smoothstep(.05,.44,t)*(1.-smoothstep(.51,.92,t))
	var shine:=smoothstep(.01,.20,t)*(1.-smoothstep(.55,.98,t))
	if shine<.003:return
	# Use the same broken violet reflection as the mantle. No flat outline.
	var across:=_width*(.61+.38*smoothstep(.0,.6,t))
	var deep:=_height*(.28+.095*rise)
	var under:=Rect2(-.5*across,-deep,across,deep)
	draw_texture_rect_region(WATER,under,LAKE,Color(.73,1.12,1.22,shine*.75))
	_break(t,rise,sweep,shine)
	# Drops leave the roll, arc forwards and return to the water. Their
	# angle follows the velocity so neighbouring foes never share a halo.
	var n:=6 if (_solo and _high) else (3 if _high else 2)
	for i in n:
		var u:=float(i)/n
		var step:=clampf((t-.11-.24*u)/.54,0.,1.)
		var arch:=4.*step*(1.-step)
		if arch<=.025:continue
		var dx:=.19+.084*cos(i*3.2)
		var x:=(-.32+.51*u)+step*dx
		var y:=.18+(.58+.16*sin(14.3*u))*arch
		var loc:=Vector2(x*_width,-y*_height)
		var r:=_height*(.056+.025*absf(sin(15.*u)))*arch
		var dye:=PEARL if i==1 else JADE.lerp(LAGOON,u*.8)
		var theta:=atan2(dx*_width,(1.-2.*step)*_height*2.5)
		_shard(loc,r,dye,shine*arch,theta)

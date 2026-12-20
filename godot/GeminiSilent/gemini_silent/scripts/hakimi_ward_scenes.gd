extends RefCounted
## Local front canvas only. Both wards signify the gesture of guarding.
## The hand selection, block amount and Sly keyword belong to the game.

const ThreadFX := preload("res://gemini_silent/scripts/hakimi_step_scenes.gd")
const PLUM := Color("52376d")
const VIOLET := Color("8b72cb")
const ROSE := Color("f38fa3")
const GOLD := Color("ffca79")
const CREAM := Color("fff1cd")
const DEEP := Color("283b78")
const TIDE := Color("458bc3")
const JADE := Color("67edda")
const MIST := Color("dbfbff")

static func paint(c:Node2D, key:String, t:float, dur:float, tier:int, reach:float, rear:float=0.) -> void:
	if tier <= 0 or not is_instance_valid(c) or not is_finite(t) or not is_finite(dur):
		return
	if dur <= 0. or t <= 0. or t >= dur or not is_finite(reach) or reach < 520.:
		return
	var u := t / dur
	# Keep every fold on the caster's own side of the measured gap.
	var k := minf(1., (reach-204.)/728.)
	var fine := tier > 1
	if key == "hand_trick":
		_fold(c, u, k, fine)
	elif key == "untouchable":
		_slip(c, u, k, fine, rear > 0.)

static func _face(c:Node2D, a:Vector2, b:Vector2, d:Vector2, ca:Color, cb:Color, cd:Color) -> void:
	c.draw_polygon(PackedVector2Array([a,b,d]), PackedColorArray([ca,cb,cd]))

# One pleated sheet pivots at the wrist. The turned corner stays attached,
# so the gesture remains valid even when no skill is available to choose.
static func _fold(c:Node2D, u:float, k:float, fine:bool) -> void:
	var a := ThreadFX._gate(u, .008,.133,.665,.94)
	if a < .005: return
	var open := smoothstep(.012,.285,u)
	var close := smoothstep(.61,.947,u)
	var hinge := smoothstep(.135,.434,u) * (1.-smoothstep(.565,.83,u))
	var pulse := sin(PI*open)
	var tilt := -.41+.50*open-.22*close+.08*pulse
	var x := 204.+(288.+107.*open-112.*close)*k
	var pos := Vector2(x,-391.-74.*open-40.*pulse+112.*close)
	var scale_x := k*(.27+.73*open+.165*pulse)*(1.-.67*close)
	var scale_y := (.71+.29*k)*(.56+.44*open)*(1.-.32*close)
	var mat := Transform2D(tilt,Vector2(scale_x,scale_y),0.,pos)
	var crown := mat*Vector2(0.,-248.)
	var left := mat*Vector2(-206.,-163.)
	var knee := mat*Vector2(-170.,96.)
	var tip := mat*Vector2(0.,245.)
	var right := mat*Vector2(176.,94.)
	var cut := mat*Vector2(206.,-62.)
	var tab := mat*Vector2(66.,-221.)
	var ridge := mat*Vector2(-14.+25.*open,-15.)
	var ink := Color(PLUM,.91*a)
	var shade := Color(VIOLET,.77*a)
	var rose := Color(ROSE,.83*a)
	var warm := Color(GOLD,.94*a)
	var pearl := Color(CREAM,.98*a)
	# Indigo lacquer on the lower planes, pearly light along the paper ridge.
	_face(c,crown,left,ridge,warm,shade,ink)
	_face(c,left,knee,ridge,shade,ink,Color(ROSE,.58*a))
	_face(c,knee,tip,ridge,ink,rose,shade)
	_face(c,ridge,tip,right,ink,warm,Color(PLUM,.78*a))
	_face(c,ridge,right,cut,shade,ink,rose)
	_face(c,ridge,cut,tab,rose,shade,ink)
	_face(c,ridge,tab,crown,ink,shade,warm)
	var rim := PackedVector2Array([tab,crown,left,knee,tip,right,cut])
	c.draw_polyline(rim,Color(PLUM,.69*a),9.*k,true)
	c.draw_polyline(rim,warm,4.8*k,true)
	c.draw_line(crown,tip,Color(CREAM,.45*a),3.2*k,true)
	# Rotate the dog-ear about its diagonal crease. At edge-on only the seam shows.
	var corner := mat*Vector2(206.,-166.)
	var axis := (cut-tab).normalized()
	var pivot := tab+axis*(corner-tab).dot(axis)
	var turn := cos(PI*hinge)
	var ear := pivot+(corner-pivot)*turn
	if absf(turn) > .014:
		_face(c,tab,ear,cut,warm,pearl if turn < 0. else rose,rose if turn < 0. else shade)
		c.draw_polyline(PackedVector2Array([tab,ear,cut]),pearl,4.7*k,true)
	c.draw_line(tab,cut,pearl,5.3*k,true)
	if fine:
		var seam := PackedVector2Array()
		for point in rim:
			seam.append(point.lerp(ridge,.104))
		c.draw_polyline(seam,Color(CREAM,.43*a),2.7*k,true)
		for j in 3:
			var notch := ridge.lerp(tip,.4+.15*j)
			var wing := mat.x*(33.-j*6.)
			c.draw_polyline(PackedVector2Array([notch-wing,notch+mat.y*16.,notch+wing]),warm,4.*k,true)
	# A single calligraphic sweep follows the wrist back into the cuff.
	var line := ThreadFX._gate(u,.014,.146,.445,.749)
	var lead := smoothstep(.012,.36,u)
	ThreadFX._silk(c,Vector2(204.+60.*k,-386.),knee+mat.y*148.,right+mat.x*148.,cut,30.*k,line,ROSE,CREAM,lead,16 if fine else 10)
	ThreadFX._star(c,ridge, (132.+45.*hinge)*k,tilt+.28*(1.-open),a)
	ThreadFX._star(c,ear, (49.+50.*sin(PI*hinge))*k,tilt+hinge,.9*a)

# A slanted, gently bowed sheet slides back with the shoulder. One moving
# highlight skims along the *same* rim. There is no incoming or outgoing hit.
static func _slip(c:Node2D, u:float, k:float, fine:bool, crowded:bool) -> void:
	var a := ThreadFX._gate(u,.004,.109,.56,.904)
	if a < .005: return
	var brace := smoothstep(.009,.259,u)
	var release := smoothstep(.415,.888,u)
	var sweep := smoothstep(.041,.676,u)
	var slip := brace-release
	var center := Vector2(204.+(374.-82.*slip)*k,-379.-82.*brace-61.*release)
	var half_h := (188.+171.*brace-85.*release)*(.74+.26*k)
	var lean := k*(119.+51.*slip)
	var low := center+Vector2(-lean,half_h)
	var high := center+Vector2(lean,-half_h)
	var q := center+Vector2(138.*k,.57*half_h)
	var r := center+Vector2(213.*k,-.37*half_h)
	var width := (64.+93.*slip)*k
	var n := 22 if fine else 13
	var xy := PackedVector2Array()
	var cc := PackedColorArray()
	var idx := PackedInt32Array()
	# The dark inside bevel keeps the translucent glass legible in bright rooms.
	for i in n+1:
		var f := float(i)/n
		var edge := low.bezier_interpolate(q,r,high,f)
		var light := exp(-68.*(f-sweep)*(f-sweep))
		var taper := maxf(0.,sin(PI*f))
		var v := Vector2(-width*(.018+sqrt(taper)), -22.*k*taper)
		var opacity := a*minf(1.,taper*4.)
		xy.append(edge+v)
		xy.append(edge+v*.79)
		xy.append(edge+v*.29)
		xy.append(edge)
		cc.append(Color(VIOLET,.06*opacity))
		cc.append(Color(DEEP,.73*opacity))
		cc.append(Color(TIDE.lerp(JADE,light),(.44+.34*light)*opacity))
		cc.append(Color(MIST,.9*opacity))
		if i < n:
			for j in 3:
				var b := i*4+j
				idx.append_array(PackedInt32Array([b,b+1,b+4,b+1,b+5,b+4]))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),idx,xy,cc)
	ThreadFX._silk(c,low,q,r,high,29.*k,a,TIDE,MIST,1.,n)
	var offset := Vector2(56.*k,-13.)
	ThreadFX._silk(c,low+offset,q+offset*1.82,r+offset,high-offset*.53,19.*k,a*.85,VIOLET,JADE,sweep,n)
	if fine and not crowded:
		ThreadFX._silk(c,low,q+offset*2.9,r+offset*2.13,high+offset,9.*k,a*.61,JADE,MIST,sweep,15)
	var glint := low.bezier_interpolate(q,r,high,sweep)
	var shine := a*maxf(0.,sin(PI*sweep))
	ThreadFX._star(c,glint,147.*k,-.29+u*.41,shine,true)
	if fine:
		for j in 3:
			var f := sweep-.081*(j+1)
			if f <= 0.: continue
			var p := low.bezier_interpolate(q,r,high,f)
			ThreadFX._star(c,p+offset*(.32+.21*j),(56.-j*11.)*k,.71,shine*.81,true)

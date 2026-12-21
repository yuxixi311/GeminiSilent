extends RefCounted
## Local front canvas only. Both wards signify the gesture of guarding.
## The hand selection, block amount and Sly keyword belong to the game.

const ThreadFX := preload("res://gemini_silent/scripts/hakimi_step_scenes.gd")
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const MOTIFS := preload("res://gemini_silent/vfx_hd/hakimi_four_motifs.png")
const HEM := preload("res://gemini_silent/vfx_hd/hakimi_equinox.png")
const WING_IN := Rect2(635,652,308,596)
const WING_OUT := Rect2(943,652,310,596)
const CLOTH := Rect2(4,2,1245,464)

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

# Two creases share one moving fingertip. The near leaf turns over the
# far one; neither leaves the hand or implies an eligible card exists.
static func _fold(c:Node2D,u:float,k:float,fine:bool) -> void:
	var a := ThreadFX._gate(u,.01,.104,.585,.853)
	if a<.006:return
	var draw := smoothstep(.012,.209,u)
	var flip := smoothstep(.166,.377,u)
	var tuck := smoothstep(.478,.785,u)
	var touch := ThreadFX.palm(c)+Vector2(94.+49.*flip,78.-66.*draw+53.*tuck)*k
	var turn := -.97+1.19*draw+.45*flip-.78*tuck
	var height := (210.+236.*draw-182.*tuck)*k
	var near := 1.-1.77*flip+1.05*tuck
	var far := (.15+.85*draw)*(1.-.75*tuck)
	# In the source image the small gold star spans the common fold.
	Art.image(c,MOTIFS,WING_OUT,touch,Vector2(274.*far*k,height),turn,a,Vector2(0.,.338))
	Art.image(c,MOTIFS,WING_IN,touch,Vector2(247.*near*k,height),turn-.48*(1.-flip),a,Vector2(1.,.338))
	if fine:
		var press := sin(PI*smoothstep(.219,.552,u))
		Art.streak(c,touch+Vector2(90.,-38.).rotated(turn)*k,316.*k*press,48.*k,turn-.6,a*press,1)
	ThreadFX._star(c,touch,(63.+60.*flip)*k,turn*.49,a)

# Turn the hem up along the wrist to take the pressure. Keep the grip
# at the gathered end while the free end lags behind on the way down.
static func _slip(c:Node2D,u:float,k:float,fine:bool,crowded:bool) -> void:
	var a := ThreadFX._gate(u,.008,.111,.564,.862)
	if a<.005:return
	var rise := smoothstep(.018,.298,u)
	var brace := smoothstep(.278,.409,u)
	var settle := smoothstep(.485,.843,u)
	var press := sin(PI*smoothstep(.194,.514,u))
	var wrist := ThreadFX.palm(c)
	var boot := Vector2(113. if crowded else 45.,-72.)
	var grip := wrist+Vector2(147.-74.*brace,-87.)*k
	var top := Vector2(489.*k,-126.).lerp(grip,rise).lerp(wrist+Vector2(56.,165.)*k,settle)
	var bottom := boot+Vector2((85.*rise+147.*brace)*k,-77.*settle)
	var n := 16 if fine else 10
	var xy := PackedVector2Array()
	var uv := PackedVector2Array()
	xy.resize((n+1)*5)
	uv.resize(xy.size())
	var origin := CLOTH.position/HEM.get_size()
	var uv_size := CLOTH.size/HEM.get_size()
	var width := (147.+172.*rise-84.*brace-83.*settle)*k
	var arch := (119.+68.*rise-89.*press-101.*settle)*k
	for i in n+1:
		var v := float(i)/n
		var mid := sin(PI*v)
		var center := bottom.lerp(top,v)+Vector2(arch*mid,-49.*mid*(1.-rise))
		var normal := (top-bottom+Vector2(arch*PI*cos(PI*v),0.)).normalized().orthogonal()
		for j in 5:
			var across := float(j)*.25
			xy[i*5+j]=center-normal*width*(across-.38)*(1.-.29*press*mid)
			uv[i*5+j]=origin+uv_size*Vector2(v,across)
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(),ThreadFX.rails(n),xy,PackedColorArray([Color(1.,1.,1.,a)]),uv,PackedInt32Array(),PackedFloat32Array(),HEM.get_rid())
	if fine and press>.01:
		var ridge := bottom.lerp(top,.54)+Vector2(arch+104.*k,0.)
		Art.streak(c,ridge,398.*k*press,59.*k,(top-bottom).angle(),a*press)

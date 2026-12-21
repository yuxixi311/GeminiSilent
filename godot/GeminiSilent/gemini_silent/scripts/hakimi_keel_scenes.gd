@static_unload
extends RefCounted
## Motifs sit in the space between the caster and the native card display.
## Only real shiv grants release blades. The trap never invents a victim.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const SHEET := preload("res://gemini_silent/vfx_hd/hakimi_keel_atlas.png")
const BOAT := Rect2(38,120,461,290)
const TRAP := Rect2(556,73,439,371)
const SHEATH := Rect2(1090,24,412,440)
const NIGHT_TRAIN := preload("res://gemini_silent/vfx_hd/hakimi_mantle.png")
const Deal := preload("res://gemini_silent/scripts/hakimi_deal_scenes.gd")


static func paint(c:Node2D,key:String,t:float,tier:int,targets:Array[Vector2],grants:Array[float],anchor:=Vector2.ZERO) -> void:
	if tier<1 or t<=0. or t>=1.85: return
	var u := smoothstep(0.,.53,t)
	var a := smoothstep(.015,.13,t)*(1.-smoothstep(.48,.81,t))
	match key:
		"neutral_voyage":
			var p := Vector2(376.+497.*u,-295.-110.*u-52.*sin(u*TAU))
			var roll := -.155- .135*cos(u*TAU)
			var size := Vector2(492.,308.)*(.73+.27*u)
			Art.streak(c,p+Vector2(-135.,108.),502.+124.*u,66.,-.085,.68*a)
			if tier>1:
				Art.image(c,SHEET,BOAT,p+Vector2(-4.,175.),Vector2(size.x,-size.y*.44),-roll*.32,.22*a)
			Art.image(c,SHEET,BOAT,p,size,roll,a)
		"hidden_daggers":
			_pocket38(c,t,grants)
		"storm_of_steel":
			_forge(c,key,t,u,a,grants)
		"knife_trap":
			if targets.is_empty() or not targets[0].is_finite():return
			_spring(c,targets[0],t)
		"shadow_step":
			# The trailing cloth tears away from the toe, folds back under
			# the heel and stays loaded there. No discard or damage claim.
			var retreat := smoothstep(.048,.376,t)
			var coil := smoothstep(.289,.582,t)
			var settle := smoothstep(.643,1.06,t)
			var ink := smoothstep(.006,.112,t)*(1.-settle)
			if ink<.006:return
			var heel := Vector2(156.-391.*retreat,-33.-14.*coil)
			var fall := sin(PI*retreat)
			var sweep := Vector2(576.+404.*fall-176.*coil,197.+289.*fall+96.*coil)
			var angle := -.38+.74*retreat-.29*coil
			var cinch := sin(PI*coil)
			if cinch>.01:
				Art.streak(c,heel+Vector2(90.,-40.*cinch),370.+265.*cinch,49.,-.16-.08*coil,ink*cinch,0)
			Art.image(c,Art.PAPER,Art.INK,heel,sweep,angle,ink,Vector2(.47,.81))
			var width := 528.+345.*retreat-158.*coil
			var height := 148.+227.*retreat+138.*coil-121.*settle
			var at := heel+Vector2(71.+123.*coil,-26.*fall)
			Art.image(c,NIGHT_TRAIN,Rect2(0,0,1774,887),at,Vector2(width,height),.31*fall-.14*coil,ink,Vector2(.58,.90))
			if tier>1:
				Art.streak(c,heel+Vector2(160.,-24.),893.*fall,128.,-.067,ink*fall,2)
		"reflex":
			# Snatch back a falling page at the top of the jump; the second
			# page follows the first under the elbow, away from the face.
			var grip:=Vector2(268.,-435.) if anchor.is_zero_approx() else anchor
			grip.x=clampf(grip.x,242.,361.)
			grip.y=clampf(grip.y,-537.,-352.)
			for i in 2:
				var at:=t-.098*i
				var pull:=smoothstep(.0,.261,at)
				var fling:=smoothstep(.235,.579,at)
				var ink:=smoothstep(.0,.065,at)*(1.-smoothstep(.393,.621,at))
				var tip:=Vector2(981.,-87.).lerp(grip,pull)+Vector2(76.*i,-217.*sin(PI*pull))
				tip+=Vector2(-516.*fling,364.*fling+96.*i)
				Art.streak(c,tip+Vector2(152.,63.),508.,102.,.61-pull*.63,ink*sin(PI*pull))
				Deal._packet(c,tip,331.-95.*fling,1.61-2.1*pull-.35*i,ink,PI*pull)
		"tactician":
			var heel:=Vector2(135.,-42.) if anchor.is_zero_approx() else anchor
			var plant:=smoothstep(.0,.217,t)
			var p:=Vector2(634.,-397.).lerp(heel,plant)
			Deal._packet(c,p,399.-105.*plant,.18+1.2*plant,smoothstep(0.,.04,t)*(1.-smoothstep(.72,1.,plant)),plant*.86)
			Deal.current(c,heel,t-.087,smoothstep(.076,.136,t)*(1.-smoothstep(.536,.777,t)),false)


# Draw from a slit at the hip. The returning fold is decorative. There is
# no extra discard count, and no blade until ink_gift records a real shiv.
static func _pocket38(c:Node2D,t:float,grants:Array[float]) -> void:
	var host:Object = c.get("owner_vfx")
	var hip := Vector2(13.,-418.)
	var palm := Vector2(208.,-437.)
	if is_instance_valid(host) and host.has_method("_blade_wrist"):
		var sprite:Object = host.get("_spine_sprite")
		if is_instance_valid(sprite) and host.has_method("_tap_point28"):
			var pin:Vector2 = host.call("_tap_point28","hip",Vector2(34.,-9.))
			if pin.is_finite():hip = pin
		var now:Vector2 = host.call("_blade_wrist")
		if now.is_finite():palm = now
	var slit := hip+Vector2(38.,62.)
	var fold := smoothstep(.0,.183,t)
	var weight := smoothstep(.0,.07,t)*(1.-smoothstep(.33,.54,t))
	if weight>.01:
		var crease := slit+Vector2(282.*(1.-fold),164.*(1.-fold))
		Art.streak(c,crease,282.-113.*fold,36.,.59-1.21*fold,weight*.86,1)
	for i in grants.size():
		var age := t-maxf(.094,grants[i])-.067*i
		if age<=0. or age>.648:continue
		var draw := smoothstep(.0,.24,age)
		var return_hand := smoothstep(.209,.603,age)
		var k := float(i%3)
		# The grip comes out first. Tip clears the hem before it turns.
		var hilt := slit.bezier_interpolate(slit+Vector2(162.,-12.),palm+Vector2(114.,109.+44.*k),palm+Vector2(78.,64.*k+17.),draw)
		var bottom := Vector2(291.+128.*k,18.)
		hilt = hilt.bezier_interpolate(hilt+Vector2(193.,39.),bottom+Vector2(68.,-201.),bottom,return_hand)
		var clear := smoothstep(.08,.26,age)
		var angle := 2.94-.87*clear-.84*return_hand-.24*k
		var len_px := (91.+372.*clear)*(1.-.59*return_hand)
		var opacity := smoothstep(.0,.07,age)*(1.-smoothstep(.399,.625,age))
		var glint := sin(PI*clear)
		if glint>.015:
			Art.streak(c,slit+Vector2(98.,14.),266.*glint,43.,-.17,glint*.85)
		Art.blade(c,hilt+Vector2.from_angle(angle)*.32*len_px,angle,len_px,.8-1.56*draw,draw,opacity,i%2==0)


static func _forge(c:Node2D,key:String,t:float,u:float,a:float,grants:Array[float]) -> void:
	var vault := key=="hidden_daggers"
	var center := Vector2(595.,-410.)
	if vault:
		Art.image(c,SHEET,SHEATH,center,Vector2(462.,494.),.18-.37*u,a)
	else:
		for j in range(2):
			var theta := .2+u*3.4+j*PI
			Art.streak(c,center+Vector2(196.*cos(theta),125.*sin(theta)),447.,79.,theta+PI*.5,a*.84,j)
	for i in range(grants.size()):
		var age := t-grants[i]-.026*i
		if age<=0. or age>=.54:continue
		var fly := smoothstep(.0,.52,age)
		var clip := smoothstep(.0,.047,age)*(1.-smoothstep(.28,.535,age))
		var theta := -.88+.31*i if vault else -2.3+TAU*i/float(maxi(3,grants.size()))+fly*1.92
		var p := center+Vector2(cos(theta),.80*sin(theta))*(75.+267.*fly)
		Art.blade(c,p,theta,270.+84.*sin(PI*fly),cos(fly*TAU),fly,clip,(i%2)==0)

# The two rows of teeth fold towards a fixed axle. The gold clasp
# stays on the lower jaw. Contact is a visual accent at the target.
static func _spring(c:Node2D,hit:Vector2,t:float) -> void:
	var a := smoothstep(.008,.094,t)*(1.-smoothstep(.46,.79,t))
	if a<.01:return
	var set_down := smoothstep(.015,.212,t)
	var snap := smoothstep(.278,.361,t)
	var tension := snap-.26*smoothstep(.366,.459,t)+.11*smoothstep(.466,.536,t)
	var axis := hit+Vector2(0.,56.-47.*set_down+32.*snap)
	var scale_xy := Vector2(1.54,1.40)*(.84+.16*set_down)
	var turn := -.22+.18*set_down
	var at := Vector2(775.,265.)
	var glint := sin(PI*smoothstep(.311,.487,t))
	# Split through the gap. The teeth are rigid, the outside corners
	# retreat with depth as each jaw rolls forward.
	for row in 2:
		var upper := row==0
		var edge := 73. if upper else 265.
		var end := 265. if upper else 444.
		var depth := 1.-.32*tension if upper else 1.-.17*tension
		var stroke := (48. if upper else -32.)*tension
		for i in 12:
			var pts := PackedVector2Array()
			var uv := PackedVector2Array()
			for corner in 4:
				var f := (i+int(corner==1 or corner==2))/12.
				var pixel := Vector2(TRAP.position.x+f*TRAP.size.x,edge if corner<2 else end)
				var q := pixel-at
				if upper:
					q.x*=1.+.09*(1.-tension)
					q.y-=21.*(1.-tension)
				q.y=q.y*depth+stroke*sin(PI*f)
				pts.append(axis+(q*scale_xy).rotated(turn))
				uv.append(pixel/SHEET.get_size())
			c.draw_polygon(pts,PackedColorArray([Color(1.,1.,1.,a)]),uv,SHEET)
	if glint>.01:Art.streak(c,axis,613.*glint,49.,turn,a*glint,0)

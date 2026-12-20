@static_unload
extends RefCounted
## Motifs sit in the space between the caster and the native card display.
## Only real shiv grants release blades. The trap never invents a victim.
const Art := preload("res://gemini_silent/scripts/hakimi_relics.gd")
const SHEET := preload("res://gemini_silent/vfx_hd/hakimi_keel_atlas.png")
const BOAT := Rect2(38,120,461,290)
const TRAP := Rect2(556,73,439,371)
const SHEATH := Rect2(1090,24,412,440)
const PAW := Rect2(49,557,437,402)
const FEATHER := Rect2(534,522,464,462)
const COMPASS := Rect2(1080,519,389,472)


static func paint(c:Node2D,key:String,t:float,tier:int,targets:Array[Vector2],grants:Array[float]) -> void:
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
		"hidden_daggers","storm_of_steel":
			_forge(c,key,t,u,a,grants)
		"knife_trap":
			if targets.is_empty() or not targets[0].is_finite():return
			var p := targets[0]+Vector2(0.,65.-62.*sin(PI*u))
			var width := 420.+203.*smoothstep(.02,.22,t)-68.*smoothstep(.22,.32,t)
			Art.image(c,SHEET,TRAP,p,Vector2(width,width*.84),-.23+.30*u,a)
		"shadow_step":
			for i in range(3):
				var b := t-.105*i
				var ink := smoothstep(.0,.096,b)*(1.-smoothstep(.23,.54,b))
				var p := Vector2(279.+186.*i,-85.-89.*i-69.*(i%2))
				var edge := 240.+57.*(1.-smoothstep(.005,.091,b))
				Art.image(c,SHEET,PAW,p,Vector2(edge,edge*.92),.64+.39*(i%2),ink)
		"reflex":
			var p := Vector2(487.+164.*sin(PI*u),-288.-269.*u)
			Art.image(c,SHEET,FEATHER,p,Vector2(394.,395.),.75-1.12*u,a)
		"tactician":
			var fall := smoothstep(.237,.682,t)
			var p := Vector2(609.-417.*fall,-373.-119.*sin(PI*u)+312.*fall)
			var size := 402.-204.*fall
			Art.image(c,SHEET,COMPASS,p,Vector2(size,size*.89),.25-1.02*u,a)
			var r := p+Vector2(-56.-53.*fall,62.+36.*fall)
			Art.streak(c,r,194.*u,42.,-.62,.78*a,1)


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

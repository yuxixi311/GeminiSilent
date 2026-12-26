extends SceneTree
## Run in an isolated imported Godot core fixture; not inside the installed game.
## Independent stage entry + pixel checks. Optional WO005_CUE_GRID saves unlabeled
## raw cue canvases (not a substitute for the full combat QA board).
# Lower bounds for opaque ink pixels at the 0.32 fixture scale. Hairline
# glows or a long bounding box alone cannot make a small motif pass.
const FOCUS := {"scrawl":4200,"rolling_boulder":3000,"bolas":1500,"secret_weapon":2700,"dark_shackles":2200}
const SMALL := {"believe_in_you":720,"coordinate":1000,"panache":850,"prep_time":950,"prowess":900}
var hit_callbacks:=0
var failures:Array[String]=[]
var checks:=0
var stage
var vp:SubViewport
var base_hash:int
var frame_hashes:Dictionary={}

func expect(ok:bool,title:String) -> void:
	checks+=1
	if not ok:failures.append(title)

func _initialize() -> void:
	call_deferred("run")

func pixels() -> Image:
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()

func ink_count(img:Image) -> int:
	var box:=img.get_used_rect()
	var count:=0
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			if img.get_pixel(x,y).a>=.5:count+=1
	return count

func run() -> void:
	vp=SubViewport.new()
	vp.size=Vector2i(700,360)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var holder:=Node2D.new()
	holder.position=Vector2(248,268)
	holder.scale=Vector2(.32,.32)
	vp.add_child(holder)
	var layers:Array[Node2D]=[]
	for i in 3:
		var layer:=Node2D.new()
		holder.add_child(layer)
		layers.append(layer)
	var cls=load("res://gemini_silent/scripts/hakimi_cinema_stage_vfx.gd")
	if cls==null or not cls.can_instantiate():
		printerr("ColorlessCues FAIL: stage failed to load")
		quit(2)
		return
	stage=cls.new()
	holder.add_child(stage)
	stage.setup_stage_vfx(layers[0],layers[1],layers[2],null,null,2)
	stage.set_enemy_hit_callback(func(_index,_tint):hit_callbacks+=1)
	stage.clear_active()
	var initial:=await pixels()
	base_hash=hash(initial.get_data())
	var json=JSON.parse_string(FileAccess.get_file_as_string("res://gemini_silent/data/card_action_routes.json"))
	var routes:Dictionary=json.colorless_routes
	var dir:=OS.get_environment("WO005_CUE_GRID")
	var request:=[Vector2(566,228)]
	var enemy:=[Vector2(530,206),Vector2(599,221)]
	var party:=[Vector2(54,277),Vector2(367,263)]
	for key:String in routes:
		var route:Dictionary=routes[key].duplicate()
		route["card_key"]=key
		var mode:String=route.target_mode
		var ally:=mode in ["party_one","party_all"]
		var picked:Array=party if ally else request
		stage.trigger_for_route(route,picked,enemy,false)
		stage.update_stage_vfx(.38)
		var state:Dictionary=stage.get_debug_state()
		expect(state.active_card_key==key and state.active_effect=="colorless_scene",key+" dedicated scene")
		expect(state.enemy_hit_count==0,key+" no fabricated damage")
		var expected:=0
		if mode in ["single_enemy","party_one","debuff_one"]:expected=1
		if mode=="all_enemies":expected=enemy.size()
		if mode=="party_all":expected=party.size()
		expect(state.colorless_anchor_count==expected,key+" real anchor count")
		if expected>0:
			var source:Array=enemy if mode=="all_enemies" else picked
			for j in expected:
				expect(layers[0].to_global(stage._cast_points[j]).distance_to(source[j])<.01,key+" real location")
		if not route.enemy_hit_allowed:
			expect(not state.enemy_hit_allowed and state.resolved_target_count==0,key+" P-006")
		var img:=await pixels()
		var signature:=hash(img.get_data())
		expect(signature!=base_hash,key+" paints a visible independent motif")
		expect(not frame_hashes.has(signature),key+" unique cast pixels")
		if FOCUS.has(key) or SMALL.has(key):
			var count:=ink_count(img)
			print(key," ink_px=",count)
			expect(count>=FOCUS.get(key,SMALL.get(key,0)),key+" readable ink at battle scale")
		frame_hashes[signature]=key
		if not dir.is_empty():img.save_png(dir.path_join(key+".png"))
		stage.update_stage_vfx(.8)
		expect(stage.get_debug_state().active_card_key=="",key+" retires on time")
		var cleared:=await pixels()
		expect(hash(cleared.get_data())==base_hash,key+" zero residue")
		if mode!="self":
			# An unrelated enemy must not become a missing single/party target.
			stage.trigger_for_route(route,[],[] if mode=="all_enemies" else enemy,false)
			stage.update_stage_vfx(.38)
			var empty:=await pixels()
			expect(hash(empty.get_data())==base_hash,key+" missing target draws nothing")
			expect(stage.get_debug_state().resolved_target_count==0,key+" no substitute target")
			stage.clear_active()
	stage.set_quality_tier(1)
	for key:String in routes:
		var route:Dictionary=routes[key].duplicate()
		route.card_key=key
		var mode:String=route.target_mode
		var picked:Array=party if mode in ["party_one","party_all"] else request
		stage.trigger_for_route(route,picked,enemy,false)
		stage.update_stage_vfx(.38)
		var medium:=await pixels()
		expect(hash(medium.get_data())!=base_hash,key+" medium visible")
		if not route.enemy_hit_allowed:
			var state:Dictionary=stage.get_debug_state()
			expect(state.enemy_hit_count==0 and state.resolved_target_count==0,key+" medium P-006")
		stage.set_quality_tier(0)
		stage.update_stage_vfx(.016)
		var off:=await pixels()
		expect(hash(off.get_data())==base_hash,key+" tier zero while playing")
		stage.trigger_for_route(route,picked,enemy,false)
		stage.update_stage_vfx(.38)
		off=await pixels()
		expect(hash(off.get_data())==base_hash,key+" tier zero on entry")
		stage.clear_active()
		stage.set_quality_tier(1)
		if mode!="self":
			# No falling through to a different creature for a bad socket.
			var bad:=[null,Vector2(NAN,1.),Vector2(2.,INF)]
			stage.trigger_for_route(route,bad,bad if mode=="all_enemies" else enemy,false)
			stage.update_stage_vfx(.38)
			off=await pixels()
			expect(stage.get_debug_state().colorless_anchor_count==0 and hash(off.get_data())==base_hash,key+" invalid sockets")
			stage.clear_active()
	stage.set_quality_tier(2)
	for key:String in FOCUS:
		var route:Dictionary=routes[key].duplicate()
		route.card_key=key
		stage.set_party_seats(175.,160.)
		stage.trigger_for_route(route,request,enemy,false)
		stage.update_stage_vfx(.38)
		var tight:=await pixels()
		expect(hash(tight.get_data())!=base_hash,key+" crowded formation visible")
		if key in ["scrawl","secret_weapon"]:
			var feet:=tight.get_used_rect()
			expect(feet.end.y>=240 and feet.end.y<=268,key+" keep clear of hair and floor UI")
			stage.set_party_seats(0.,160.)
			stage.trigger_for_route(route,request,enemy,false)
			stage.update_stage_vfx(.38)
			var rear:=await pixels()
			expect(rear.get_used_rect().has_area() and rear.get_used_rect().position.x>0 and rear.get_used_rect().end.x<holder.position.x,key+" use clear rear lane")
		stage.set_extended_vfx_enabled(false)
		var disabled:=await pixels()
		expect(hash(disabled.get_data())==base_hash,key+" disable mid-animation clears canvas")
		stage.set_extended_vfx_enabled(true)
		stage.update_stage_vfx(.1)
		var restored:=await pixels()
		expect(hash(restored.get_data())==base_hash,key+" re-enable never replays a stale cue")
		stage.set_party_seats(0.,0.)
	expect(hit_callbacks==0,"no route fabricated an impact callback")
	vp.queue_free()
	await process_frame
	await process_frame
	print("ColorlessCues ", checks-failures.size(),"/",checks,"; unique images ",frame_hashes.size(),"/",routes.size())
	for failure in failures:printerr("FAIL ",failure)
	quit(0 if failures.is_empty() else 1)

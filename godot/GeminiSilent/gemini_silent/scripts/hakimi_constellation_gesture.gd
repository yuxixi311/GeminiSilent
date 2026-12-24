extends RefCounted

## Per-rig pose restoration, short gesture queue, and animation callbacks.
## The facade owns the actual signal connections.

const State := preload("res://gemini_silent/scripts/hakimi_constellation_state.gd")
var _frame: State


func _init(frame_in: State) -> void:
	_frame = frame_in

const DOUBLE := "burst"
const ECHO := "blur"

# Add short responses after Spine evaluates its clip, then restore the original
# values before the next apply. Never add offsets on top of the previous sample.
var _rest: Dictionary = {}


func _restore_pose(sprite: Node) -> void:
	_release_axes()
	if _rest.is_empty() or not is_instance_valid(sprite):
		return
	var sk = sprite.call("get_skeleton")
	if is_instance_valid(sk):
		for key in _rest:
			var bone = sk.call("find_bone", key)
			if is_instance_valid(bone):
				bone.call("set_rotation", _rest[key])
	_rest.clear()


func _turn(sk: Object, key: String, degrees: float) -> void:
	var bone = sk.call("find_bone",key)
	if is_instance_valid(bone):
		var original := float(bone.call("get_rotation"))
		if not _rest.has(key):
			_rest[key] = original
		bone.call("set_rotation",original+degrees)


# Only add stance to an actual idle track. The entry clock fades it back
# after a card. Spine's next apply restores the authored local rotations.
func _stance(current: Object, sk: Object) -> void:
	var gate := smoothstep(0.04,0.36,float(current.call("get_track_time")))
	if gate<0.001:
		return
	# The original jewel contracts into the waist clasp only while the
	# side flask is worn. The next Spine apply restores both axes.
	var bottle:=_frame._show(2)*gate if not _frame._packed_party() else 0.
	_frame._vial_scale=1.+.78*bottle
	if bottle>.002:
		_axis(sk,"potion_flask_hip","scale_x",-.32*bottle)
		_axis(sk,"potion_flask_hip","scale_y",-.43*bottle)
	var mind := maxf(_frame._weight(State.PLAN),_frame._weight("master_planner"))
	var sight := maxf(_frame._weight(State.TRACK),_frame._weight("accuracy"))
	var swift := maxf(_frame._weight(ECHO),_frame._weight("speedster"))
	var shadow := maxf(_frame._weight("wraith_form"),maxf(_frame._weight("sneaky"),_frame._weight("shadow_step")))
	var bloom := maxf(_frame._weight("envenom"),maxf(_frame._weight("noxious_fumes"),_frame._weight("accelerant")))
	var blades_pose := maxf(_frame._weight("fan_of_knives"),maxf(_frame._weight("infinite_blades"),_frame._weight("phantom_blades")))
	var surge := _frame._weight(DOUBLE)
	var wall := maxf(_frame._weight("intercept"),_frame._weight("covered"))
	var mix := maxf(1.0,(mind+sight+swift+shadow+bloom+blades_pose+surge+wall)*0.38)
	var k := gate/mix
	var pulse := 0.74+0.26*sin(_frame._clock*2.4)
	_turn(sk,"chest",clampf(k*(-2.5*sight+2.3*mind+3.9*surge+2.7*bloom-3.9*swift-2.3*shadow-1.5*blades_pose),-5.0,5.0))
	_turn(sk,"head",clampf(k*(3.7*sight-6.4*mind+2.8*surge+5.3*bloom-3.4*blades_pose+5.4*shadow),-7.5,7.5))
	_turn(sk,"arm_l_upper",clampf(k*(7.4*sight+5.5*mind+14.0*surge-8.0*bloom-6.3*swift+10.0*blades_pose+7.0*wall),-12.0,18.0))
	_turn(sk,"arm_l_forearm",clampf(k*(4.0*sight+7.0*mind+6.0*surge-5.0*swift+6.0*wall),-7.0,10.0))
	_turn(sk,"hand_l",k*(-4.0*sight-6.0*mind+3.0*surge+5.0*blades_pose-5.0*shadow)*pulse)
	_turn(sk,"arm_r_upper",clampf(k*(6.5*mind-9.0*bloom+5.7*sight-6.7*surge+8.2*shadow-9.0*swift-6.2*wall),-12.0,12.0))
	_turn(sk,"arm_r_forearm",clampf(k*(4.0*mind-6.2*bloom+4.7*blades_pose+3.6*shadow),-6.0,6.0))
	_turn(sk,"hand_r",k*(8.0*bloom-6.0*mind+3.0*surge+5.0*swift)*pulse)
	_turn(sk,"tail_2",k*(6.5*shadow+8.0*swift-6.0*bloom+3.8*wall)*pulse)
	_turn(sk,"ear_cat_l",k*(6.0*mind-8.0*sight+8.0*bloom-6.5*swift)*pulse)
	_turn(sk,"ear_cat_r",k*(-5.0*mind+8.0*shadow+7.0*blades_pose+5.6*surge)*pulse)

# One short-lived intention. Carriers respond at settlement, body only at an idle
# opening. Never write a Spine track, gameplay timer, mix length or animation event.
const MOTIF := {
	"automation":"catch", "prep_time":"resolve", "stratagem":"plan", "nostalgia":"muse", "entropy":"muse",
	"plating":"parry", "fasten":"resolve", "beacon_of_hope":"lantern",
	"panache":"sweep", "calamity":"draw", "strength":"point", "rolling_boulder":"rush", "mayhem":"bloom",
	"wraith_form":"cost", "intangible":"veil", "abrasive":"parry", "sneaky":"parry",
	"tracking":"lock", "accuracy":"point", "phantom_blades":"draw", "fan_of_knives":"sweep",
	"infinite_blades":"catch", "envenom":"smirk", "accelerant":"reverse", "noxious_fumes":"bloom", "corrosive_wave":"sweep",
	"footwork":"parry", "afterimage":"echo", "speedster":"rush", "serpent_form":"rush",
	"well_laid_plans":"plan", "master_planner":"plan", "tools_of_the_trade":"catch"
}

# Event salience is independent of callback order.
const RANK := ["corrosive_wave","strength","plating","fasten","stratagem","calamity","rolling_boulder","automation","mayhem","nostalgia","entropy","panache","prep_time","beacon_of_hope","afterimage","footwork","sneaky","master_planner","tools_of_the_trade",
	"accuracy","fan_of_knives","envenom","speedster","noxious_fumes","accelerant","serpent_form",
	"well_laid_plans","infinite_blades","abrasive","phantom_blades","tracking","intangible","wraith_form"]

var _pending:=""
var _acting:=""
var _acted:=0
var _wait_age:=0.
var _gesture_age:=0.

# One late power damage can arrive in the middle of a successful Shiv
# reaction. Transfer the existing pose rather than adding a second track.
var _hunt28:=10.
var _signals_now:={}
var _ensemble:=false
var _turns:Array=[]


func _forget_gesture() -> void:
	_hunt28=10.
	_acting=""
	_pending=""
	_signals_now.clear()
	_ensemble=false


func _hear(key:String) -> void:
	if not MOTIF.has(key):
		return
	if not _acting.is_empty():
		if _gesture_age<.20:
			_signals_now[key]=true
			_ensemble=_signals_now.size()>1
		# A second carrier can still respond. Don't extend the current beat.
		return
	if _pending.is_empty():
		_wait_age=0.
		_signals_now.clear()
	_signals_now[key]=true
	if _pending.is_empty() or RANK.find(key)>RANK.find(_pending):
		_pending=key


func _listen(dt:float,prior:String,prior_time:float,tier:int) -> void:
	if _pending.is_empty() and _acting.is_empty():
		return
	if tier<=0 or _frame._chapter in ["","die","low_health_loop","relaxed_loop"]:
		_forget_gesture()
		return
	if not _acting.is_empty():
		_gesture_age+=dt
		_hunt28=minf(10.,_hunt28+dt)
		if _frame._chapter!="idle_loop" or (_gesture_age>=.70 and _hunt28>=.57):
			_forget_gesture()
		return
	_wait_age+=dt
	if _wait_age>1.42:
		_forget_gesture()
		return
	# The director invalidates pending beats synchronously on a new action.
	# Also detect track changes made from outside the director.
	if _frame._chapter!="idle_loop":
		if _wait_age>dt and (_frame._chapter!=prior or _frame._time+.03<prior_time):
			_forget_gesture()
		return
	if _frame._time<.052 or _wait_age<.052:
		return
	_acting=_pending
	if _signals_now.has("serpent_form"):_hunt28=0.
	_pending=""
	_gesture_age=0.
	_ensemble=_signals_now.size()>1
	_acted+=1
	if _frame._trace_gesture:
		print("[Living] ms=",Time.get_ticks_msec()," count=",_acted," pose=",_acting," combo=",_signals_now.keys()," track=",_frame._chapter," wait=",snappedf(_wait_age,.001))


func _axis(sk:Object,key:String,axis:String,amount:float) -> void:
	if absf(amount)<.001:
		return
	var bone=sk.call("find_bone",key)
	if not is_instance_valid(bone):
		return
	var value:=float(bone.call("get_"+axis))
	var method:="set_"+axis
	_turns.append([bone,method,value])
	bone.call(method,value+amount)


func _grin(sk:Object) -> void:
	var mouth=sk.call("find_slot","mouth_rig")
	if not is_instance_valid(mouth):
		return
	var old=mouth.call("get_attachment")
	if not is_instance_valid(old):
		return
	var smile=sk.call("get_attachment_by_slot_name","mouth_rig","mouth_02_grin_fierce")
	if is_instance_valid(smile):
		_turns.append([mouth,"set_attachment",old])
		mouth.call("set_attachment",smile)


func _release_axes() -> void:
	for change in _turns:
		if is_instance_valid(change[0]):
			change[0].call(change[1],change[2])
	_turns.clear()

# R20 figures. See cues.py for the two-pose timing and channel order.
# plant/land: hip travel and compression. torso/turn: pelvis, spine, chin.
# near/far: upper arm, elbow, wrist. fold: elbow recovery. ears: ears and tail.
# face: gaze and brow. eyes: lid compression and grin. timing: peak and turn.
const REACTIONS20 := {
	"tracking":{ # 低身前探，视线先锁住目标，伸直手臂后急停
		"plant":Vector2(75.0,66.0),
		"land":Vector2(52.0,48.0),
		"torso":Vector3(-9.0,-17.0,10.0),
		"turn":Vector3(3.0,8.0,-11.0),
		"near":Vector3(47.0,30.0,-37.0),
		"far":Vector3(27.0,-9.0,16.0),
		"fold":Vector2(-26.0,20.0),
		"ears":Vector3(-23.0,-17.0,8.0),
		"face":Vector3(3.0,1.0,-12.0),
		"eyes":Vector3(0.67,0.08,-0.24),
		"timing":Vector2(0.143,0.351),
	},
	"well_laid_plans":{ # 伏低身子仔细读过，再提腕合页、低头拍板
		"plant":Vector2(-27.0,86.0),
		"land":Vector2(24.0,50.0),
		"torso":Vector3(4.0,4.0,-23.0),
		"turn":Vector3(-5.0,2.0,28.0),
		"near":Vector3(13.0,39.0,-44.0),
		"far":Vector3(29.0,19.0,-35.0),
		"fold":Vector2(-46.0,-22.0),
		"ears":Vector3(20.0,-13.0,-11.0),
		"face":Vector3(-3.0,-2.0,5.0),
		"eyes":Vector3(0.19,0.55,0.34),
		"timing":Vector2(0.164,0.325),
	},
	"envenom":{ # 侧身探出手腕，挑眉往后一抽，眨着右眼得意地笑
		"plant":Vector2(24.0,18.0),
		"land":Vector2(-76.0,56.0),
		"torso":Vector3(-5.0,-10.0,-7.0),
		"turn":Vector3(15.0,21.0,17.0),
		"near":Vector3(-29.0,-4.0,39.0),
		"far":Vector3(-16.0,31.0,-22.0),
		"fold":Vector2(56.0,-32.0),
		"ears":Vector3(27.0,-19.0,-24.0),
		"face":Vector3(3.0,-1.0,10.0),
		"eyes":Vector3(0.02,0.99,1.0),
		"timing":Vector2(0.154,0.329),
	},
	"infinite_blades":{ # 向前压身，目光往上追，一手急抬接住，再收腕确认
		"plant":Vector2(44.0,83.0),
		"land":Vector2(34.0,13.0),
		"torso":Vector3(-7.0,-10.0,22.0),
		"turn":Vector3(2.0,19.0,-19.0),
		"near":Vector3(20.0,1.0,-31.0),
		"far":Vector3(28.0,-11.0,-18.0),
		"fold":Vector2(61.0,15.0),
		"ears":Vector3(19.0,-19.0,-21.0),
		"face":Vector3(2.0,3.0,12.0),
		"eyes":Vector3(-0.12,-0.12,0.85),
		"timing":Vector2(0.112,0.235),
	},
	"accuracy":{ # 身体偏向前侧，眯眼沿手臂望过去，手腕微调
		"plant":Vector2(48.0,27.0),
		"land":Vector2(62.0,43.0),
		"torso":Vector3(-6.0,-10.0,13.0),
		"turn":Vector3(-3.0,-7.0,-4.0),
		"near":Vector3(53.0,14.0,-38.0),
		"far":Vector3(13.0,-13.0,-5.0),
		"fold":Vector2(-8.0,-15.0),
		"ears":Vector3(-21.0,10.0,-15.0),
		"face":Vector3(3.0,2.0,-10.0),
		"eyes":Vector3(0.93,0.08,-0.3),
		"timing":Vector2(0.136,0.335),
	},
	"phantom_blades":{ # 后撤蓄力，双肩反拧，重心和长袖一起甩回前侧
		"plant":Vector2(-55.0,55.0),
		"land":Vector2(50.0,46.0),
		"torso":Vector3(9.0,-9.0,-16.0),
		"turn":Vector3(-16.0,-6.0,31.0),
		"near":Vector3(-31.0,6.0,29.0),
		"far":Vector3(-30.0,29.0,-24.0),
		"fold":Vector2(48.0,-27.0),
		"ears":Vector3(16.0,-17.0,25.0),
		"face":Vector3(3.0,1.0,-10.0),
		"eyes":Vector3(0.23,0.29,1.0),
		"timing":Vector2(0.14,0.238),
	},
	"fan_of_knives":{ # 两臂向相反方向展开，再以大弧线收回
		"plant":Vector2(38.0,48.0),
		"land":Vector2(-18.0,26.0),
		"torso":Vector3(-9.0,8.0,-15.0),
		"turn":Vector3(12.0,-3.0,14.0),
		"near":Vector3(53.0,31.0,-33.0),
		"far":Vector3(-41.0,9.0,20.0),
		"fold":Vector2(-47.0,24.0),
		"ears":Vector3(23.0,24.0,-24.0),
		"face":Vector3(3.0,0.0,-6.0),
		"eyes":Vector3(0.28,0.07,0.52),
		"timing":Vector2(0.18,0.342),
	},
	"wraith_form":{ # 身体突然一沉，双臂松下来，迟一拍才勉强睁眼抬头
		"plant":Vector2(14.0,99.0),
		"land":Vector2(-18.0,84.0),
		"torso":Vector3(-4.0,-14.0,-11.0),
		"turn":Vector3(7.0,5.0,20.0),
		"near":Vector3(-22.0,-13.0,11.0),
		"far":Vector3(21.0,-9.0,16.0),
		"fold":Vector2(-3.0,-8.0),
		"ears":Vector3(-29.0,-30.0,16.0),
		"face":Vector3(0.0,-2.0,-10.0),
		"eyes":Vector3(0.99,0.99,-0.95),
		"timing":Vector2(0.14,0.358),
	},
	"intangible":{ # 缩肩躲进披风，头偏向后方，再从肩后探出
		"plant":Vector2(-42.0,54.0),
		"land":Vector2(-7.0,25.0),
		"torso":Vector3(6.0,4.0,-20.0),
		"turn":Vector3(-5.0,-8.0,20.0),
		"near":Vector3(-17.0,18.0,-19.0),
		"far":Vector3(23.0,18.0,21.0),
		"fold":Vector2(23.0,-18.0),
		"ears":Vector3(-21.0,-16.0,22.0),
		"face":Vector3(0.0,-1.0,-6.0),
		"eyes":Vector3(0.9,0.65,-0.28),
		"timing":Vector2(0.177,0.314),
	},
	"abrasive":{ # 双臂护住身体，压低后立刻往前顶回去
		"plant":Vector2(-22.0,56.0),
		"land":Vector2(59.0,35.0),
		"torso":Vector3(7.0,-8.0,11.0),
		"turn":Vector3(-13.0,-5.0,-6.0),
		"near":Vector3(22.0,-24.0,4.0),
		"far":Vector3(28.0,16.0,-16.0),
		"fold":Vector2(43.0,-28.0),
		"ears":Vector3(-19.0,12.0,20.0),
		"face":Vector3(2.0,1.0,-10.0),
		"eyes":Vector3(0.44,0.12,0.08),
		"timing":Vector2(0.124,0.235),
	},
	"sneaky":{ # 后撤藏起肩膀，从低处斜眼偷看队友
		"plant":Vector2(-62.0,79.0),
		"land":Vector2(-54.0,45.0),
		"torso":Vector3(10.0,-7.0,16.0),
		"turn":Vector3(-5.0,12.0,-6.0),
		"near":Vector3(-26.0,10.0,27.0),
		"far":Vector3(24.0,14.0,-21.0),
		"fold":Vector2(11.0,15.0),
		"ears":Vector3(-23.0,19.0,-24.0),
		"face":Vector3(-3.0,2.0,6.0),
		"eyes":Vector3(0.11,0.82,0.83),
		"timing":Vector2(0.16,0.292),
	},
	"footwork":{ # 轻快后闪后左右换重心，张开两臂，耳朵跟着弹两次
		"plant":Vector2(-72.0,39.0),
		"land":Vector2(78.0,45.0),
		"torso":Vector3(10.0,4.0,-6.0),
		"turn":Vector3(-21.0,-13.0,15.0),
		"near":Vector3(47.0,21.0,5.0),
		"far":Vector3(-33.0,18.0,-32.0),
		"fold":Vector2(-12.0,10.0),
		"ears":Vector3(21.0,-15.0,-22.0),
		"face":Vector3(3.0,1.0,6.0),
		"eyes":Vector3(0.13,0.35,0.82),
		"timing":Vector2(0.108,0.176),
	},
	"plating":{ # 双肘收紧，平稳下沉，挺胸稳住
		"plant":Vector2(6.0,86.0),
		"land":Vector2(6.0,52.0),
		"torso":Vector3(-3.0,-4.0,13.0),
		"turn":Vector3(2.0,9.0,-7.0),
		"near":Vector3(33.0,-30.0,-12.0),
		"far":Vector3(34.0,5.0,-13.0),
		"fold":Vector2(16.0,-16.0),
		"ears":Vector3(-13.0,-17.0,8.0),
		"face":Vector3(1.0,1.0,-5.0),
		"eyes":Vector3(0.38,0.38,-0.2),
		"timing":Vector2(0.201,0.354),
	},
	"accelerant":{ # 锁住第二跳，抬掌接回毒液，手腕翻过再收向胸前
		"plant":Vector2(38.0,44.0),
		"land":Vector2(-26.0,19.0),
		"torso":Vector3(-5.0,-9.0,-7.0),
		"turn":Vector3(8.0,15.0,14.0),
		"near":Vector3(32.0,27.0,-32.0),
		"far":Vector3(-24.0,7.0,14.0),
		"fold":Vector2(-46.0,23.0),
		"ears":Vector3(-16.0,11.0,19.0),
		"face":Vector3(4.1,-1.2,-9.0),
		"eyes":Vector3(0.46,0.16,0.75),
		"timing":Vector2(0.145,0.257),
	},
	"noxious_fumes":{ # 先屏息下沉，肩膀舒展抬起，下颌和耳尖最后跟随雾气
		"plant":Vector2(-19.0,79.0),
		"land":Vector2(-47.0,21.0),
		"torso":Vector3(3.0,-4.0,-10.0),
		"turn":Vector3(4.0,16.0,20.0),
		"near":Vector3(-16.0,22.0,-12.0),
		"far":Vector3(-35.0,11.0,-12.0),
		"fold":Vector2(22.0,-19.0),
		"ears":Vector3(11.0,15.0,21.0),
		"face":Vector3(-0.4,1.4,3.5),
		"eyes":Vector3(0.29,0.31,0.35),
		"timing":Vector2(0.176,0.234),
	},
	"corrosive_wave":{ # 随抽牌从后侧压身，沿低处向前拂开，短促回腕
		"plant":Vector2(-47.0,43.0),
		"land":Vector2(55.0,53.0),
		"torso":Vector3(7.0,4.0,-11.0),
		"turn":Vector3(-14.0,-17.0,16.0),
		"near":Vector3(-9.0,13.0,-9.0),
		"far":Vector3(21.0,12.0,-16.0),
		"fold":Vector2(53.0,-41.0),
		"ears":Vector3(-9.0,15.0,-16.0),
		"face":Vector3(3.0,-2.0,-5.0),
		"eyes":Vector3(0.29,0.14,0.28),
		"timing":Vector2(0.127,0.219),
	},
	"afterimage":{ # 往后侧身闪开，尾梢和头发稍迟回正
		"plant":Vector2(-74.0,49.0),
		"land":Vector2(23.0,42.0),
		"torso":Vector3(10.0,2.0,-18.0),
		"turn":Vector3(-14.0,2.0,9.0),
		"near":Vector3(-16.0,22.0,-6.0),
		"far":Vector3(-10.0,17.0,25.0),
		"fold":Vector2(38.0,-13.0),
		"ears":Vector3(18.0,-22.0,26.0),
		"face":Vector3(-2.0,2.0,5.0),
		"eyes":Vector3(0.12,0.94,0.9),
		"timing":Vector2(0.119,0.291),
	},
	"speedster":{ # 向前急冲，手肘向后带，耳朵贴下再弹起
		"plant":Vector2(80.0,62.0),
		"land":Vector2(14.0,23.0),
		"torso":Vector3(-11.0,-18.0,14.0),
		"turn":Vector3(7.0,12.0,-2.0),
		"near":Vector3(-20.0,4.0,-23.0),
		"far":Vector3(-28.0,9.0,-14.0),
		"fold":Vector2(29.0,8.0),
		"ears":Vector3(-26.0,-26.0,18.0),
		"face":Vector3(3.0,0.0,-7.0),
		"eyes":Vector3(0.1,0.18,0.84),
		"timing":Vector2(0.11,0.27),
	},
	"serpent_form":{ # 肩膀绕腰画出 S 形，尾巴反向摆动
		"plant":Vector2(-32.0,49.0),
		"land":Vector2(44.0,31.0),
		"torso":Vector3(11.0,11.0,-8.0),
		"turn":Vector3(-21.0,-26.0,17.0),
		"near":Vector3(31.0,17.0,8.0),
		"far":Vector3(-24.0,-7.0,11.0),
		"fold":Vector2(-40.0,29.0),
		"ears":Vector3(13.0,-9.0,-29.0),
		"face":Vector3(-2.0,0.0,-5.0),
		"eyes":Vector3(0.5,0.18,0.97),
		"timing":Vector2(0.151,0.239),
	},
	"master_planner":{ # 昂首提腕，眼神偏向上方，随后稳稳落笔
		"plant":Vector2(17.0,14.0),
		"land":Vector2(32.0,45.0),
		"torso":Vector3(-4.0,3.0,16.0),
		"turn":Vector3(-2.0,-12.0,-23.0),
		"near":Vector3(48.0,35.0,-50.0),
		"far":Vector3(8.0,13.0,-12.0),
		"fold":Vector2(-44.0,14.0),
		"ears":Vector3(23.0,-18.0,-12.0),
		"face":Vector3(2.0,3.0,10.0),
		"eyes":Vector3(0.05,0.18,0.58),
		"timing":Vector2(0.18,0.307),
	},
	"tools_of_the_trade":{ # 左右手一高一低交换位置，目光追随
		"plant":Vector2(33.0,31.0),
		"land":Vector2(-38.0,38.0),
		"torso":Vector3(-6.0,8.0,-5.0),
		"turn":Vector3(12.0,-13.0,8.0),
		"near":Vector3(26.0,37.0,-24.0),
		"far":Vector3(21.0,-5.0,-27.0),
		"fold":Vector2(-47.0,29.0),
		"ears":Vector3(-9.0,17.0,22.0),
		"face":Vector3(3.0,1.0,8.0),
		"eyes":Vector3(0.31,0.12,0.95),
		"timing":Vector2(0.154,0.29),
	},
	"automation":{ # 手肘分两段抬起，腕部短促反转，头保持平稳
		"plant":Vector2(4.0,36.0),
		"land":Vector2(-7.0,13.0),
		"torso":Vector3(-4.0,-4.0,3.0),
		"turn":Vector3(8.0,7.0,-5.0),
		"near":Vector3(8.0,17.0,-35.0),
		"far":Vector3(-22.0,9.0,28.0),
		"fold":Vector2(31.0,-24.0),
		"ears":Vector3(16.0,16.0,-12.0),
		"face":Vector3(0.0,2.0,8.0),
		"eyes":Vector3(0.07,0.07,0.41),
		"timing":Vector2(0.102,0.302),
	},
	"beacon_of_hope":{ # 朝同伴方向倾身，抬手张开，双耳竖起
		"plant":Vector2(-53.0,27.0),
		"land":Vector2(-23.0,11.0),
		"torso":Vector3(6.0,10.0,11.0),
		"turn":Vector3(-4.0,-2.0,-7.0),
		"near":Vector3(47.0,28.0,-17.0),
		"far":Vector3(-28.0,11.0,-7.0),
		"fold":Vector2(-16.0,-9.0),
		"ears":Vector3(26.0,24.0,-20.0),
		"face":Vector3(-3.0,2.0,12.0),
		"eyes":Vector3(0.49,0.49,1.0),
		"timing":Vector2(0.2,0.365),
	},
	"calamity":{ # 一侧肩膀先抬起，手臂从侧边猛然向外打开
		"plant":Vector2(31.0,61.0),
		"land":Vector2(-49.0,36.0),
		"torso":Vector3(-8.0,-12.0,-7.0),
		"turn":Vector3(16.0,15.0,19.0),
		"near":Vector3(-13.0,16.0,21.0),
		"far":Vector3(-33.0,35.0,-20.0),
		"fold":Vector2(54.0,-28.0),
		"ears":Vector3(-14.0,13.0,21.0),
		"face":Vector3(3.0,-1.0,-8.0),
		"eyes":Vector3(0.15,0.65,0.97),
		"timing":Vector2(0.132,0.256),
	},
	"entropy":{ # 歪头追着变化，手心向两边翻开
		"plant":Vector2(9.0,19.0),
		"land":Vector2(-30.0,43.0),
		"torso":Vector3(-4.0,-1.0,19.0),
		"turn":Vector3(9.0,8.0,-35.0),
		"near":Vector3(8.0,28.0,-15.0),
		"far":Vector3(-10.0,22.0,27.0),
		"fold":Vector2(-27.0,-33.0),
		"ears":Vector3(23.0,-24.0,7.0),
		"face":Vector3(-1.0,3.0,9.0),
		"eyes":Vector3(0.06,0.08,0.12),
		"timing":Vector2(0.141,0.264),
	},
	"fasten":{ # 双肘向腰间猛扣，低头确认后挑起一边耳朵
		"plant":Vector2(12.0,50.0),
		"land":Vector2(27.0,30.0),
		"torso":Vector3(-3.0,-8.0,-17.0),
		"turn":Vector3(-3.0,6.0,23.0),
		"near":Vector3(-5.0,-14.0,10.0),
		"far":Vector3(26.0,-11.0,-22.0),
		"fold":Vector2(27.0,19.0),
		"ears":Vector3(-12.0,21.0,-18.0),
		"face":Vector3(1.0,-2.0,-5.0),
		"eyes":Vector3(0.34,0.43,0.4),
		"timing":Vector2(0.129,0.336),
	},
	"mayhem":{ # 后仰张开双臂，眯起双眼笑两声，再歪向一边
		"plant":Vector2(-59.0,27.0),
		"land":Vector2(-76.0,68.0),
		"torso":Vector3(11.0,14.0,6.0),
		"turn":Vector3(-2.0,-16.0,-20.0),
		"near":Vector3(47.0,22.0,13.0),
		"far":Vector3(-39.0,6.0,22.0),
		"fold":Vector2(-12.0,12.0),
		"ears":Vector3(24.0,21.0,-26.0),
		"face":Vector3(-1.0,2.0,11.0),
		"eyes":Vector3(0.96,0.96,1.0),
		"timing":Vector2(0.191,0.336),
	},
	"nostalgia":{ # 后靠回望，缓慢低头，小幅收回手臂
		"plant":Vector2(-49.0,37.0),
		"land":Vector2(-52.0,50.0),
		"torso":Vector3(7.0,9.0,7.0),
		"turn":Vector3(0.0,-6.0,-20.0),
		"near":Vector3(6.0,9.0,16.0),
		"far":Vector3(13.0,11.0,-28.0),
		"fold":Vector2(-21.0,-14.0),
		"ears":Vector3(4.0,19.0,-17.0),
		"face":Vector3(-3.0,1.0,6.0),
		"eyes":Vector3(0.22,0.42,0.28),
		"timing":Vector2(0.209,0.384),
	},
	"panache":{ # 先压身后昂首，双臂向上舒展，尾巴扬起
		"plant":Vector2(32.0,72.0),
		"land":Vector2(-20.0,16.0),
		"torso":Vector3(-8.0,-5.0,-10.0),
		"turn":Vector3(13.0,19.0,19.0),
		"near":Vector3(26.0,-7.0,-12.0),
		"far":Vector3(8.0,14.0,25.0),
		"fold":Vector2(43.0,-25.0),
		"ears":Vector3(21.0,21.0,-23.0),
		"face":Vector3(2.0,1.0,6.0),
		"eyes":Vector3(0.4,0.43,0.94),
		"timing":Vector2(0.127,0.23),
	},
	"prep_time":{ # 蓄势下蹲，握紧手腕，向前探出半步
		"plant":Vector2(-27.0,78.0),
		"land":Vector2(46.0,52.0),
		"torso":Vector3(6.0,-10.0,10.0),
		"turn":Vector3(-14.0,-4.0,-4.0),
		"near":Vector3(-14.0,-6.0,28.0),
		"far":Vector3(13.0,19.0,-27.0),
		"fold":Vector2(39.0,-23.0),
		"ears":Vector3(-13.0,14.0,21.0),
		"face":Vector3(2.0,-1.0,-8.0),
		"eyes":Vector3(0.48,0.15,-0.1),
		"timing":Vector2(0.185,0.346),
	},
	"strength":{ # 挺胸向目标迈进，前臂扬起后稳住
		"plant":Vector2(55.0,30.0),
		"land":Vector2(29.0,56.0),
		"torso":Vector3(-8.0,7.0,8.0),
		"turn":Vector3(3.0,-12.0,-9.0),
		"near":Vector3(31.0,25.0,-17.0),
		"far":Vector3(-21.0,-4.0,10.0),
		"fold":Vector2(-28.0,24.0),
		"ears":Vector3(18.0,16.0,13.0),
		"face":Vector3(3.0,2.0,-9.0),
		"eyes":Vector3(0.27,0.08,0.78),
		"timing":Vector2(0.171,0.325),
	},
	"rolling_boulder":{ # 重心向前滚落，肩膀在下落后回弹
		"plant":Vector2(36.0,86.0),
		"land":Vector2(58.0,43.0),
		"torso":Vector3(-7.0,-13.0,1.0),
		"turn":Vector3(-2.0,15.0,8.0),
		"near":Vector3(14.0,-18.0,-21.0),
		"far":Vector3(26.0,4.0,12.0),
		"fold":Vector2(41.0,-14.0),
		"ears":Vector3(-23.0,-16.0,23.0),
		"face":Vector3(2.0,-1.0,-7.0),
		"eyes":Vector3(0.18,0.28,0.37),
		"timing":Vector2(0.16,0.248),
	},
	"stratagem":{ # 左右快速扫视，头一偏，前腕指向选中的牌
		"plant":Vector2(-12.0,39.0),
		"land":Vector2(41.0,24.0),
		"torso":Vector3(5.0,4.0,-14.0),
		"turn":Vector3(-12.0,-8.0,23.0),
		"near":Vector3(18.0,24.0,-17.0),
		"far":Vector3(-4.0,26.0,-13.0),
		"fold":Vector2(16.0,-31.0),
		"ears":Vector3(8.0,19.0,-15.0),
		"face":Vector3(-3.0,0.0,7.0),
		"eyes":Vector3(0.56,0.07,0.57),
		"timing":Vector2(0.13,0.248),
	},
}


# The Spine IK solver rotates the shin when the hips travel. Cancel that rotation
# at the boot with the analytic two-bone solution in root space, not a world-space pin.
func _calf(a:Vector2,b:Vector2,upper:float,lower:float) -> float:
	var d:=b-a
	var n:=maxf(.01,d.length())
	return d.angle()-acos(clampf((n*n+lower*lower-upper*upper)/(2.*n*lower),-1.,1.))


func _shift(sk:Object,dx:float,dy:float,roll:float) -> void:
	var shift:=Vector2(dx,dy)
	var core=sk.call("find_bone","body_root")
	var pelvis=sk.call("find_bone","hip")
	if not is_instance_valid(core) or not is_instance_valid(pelvis):return
	var center:=Vector2(core.call("get_x"),core.call("get_y"))
	var radians:=deg_to_rad(float(pelvis.call("get_rotation")))
	for j in 2:
		var point:Vector2=Vector2(8.868,-26.2) if j==0 else Vector2(-46.353,-20.154)
		var stem:=center+point.rotated(radians)
		var goal=sk.call("find_bone","ik_foot_l" if j==0 else "ik_foot_r")
		if not is_instance_valid(goal):continue
		var sole:=Vector2(goal.call("get_x"),goal.call("get_y"))
		var thigh:=165.334 if j==0 else 158.005
		var shin:=162.658 if j==0 else 208.844
		var angle:=_calf(stem,sole,thigh,shin)
		var now:=_calf(center+shift+point.rotated(radians+deg_to_rad(roll)),sole,thigh,shin)
		_turn(sk,"leg_l_foot" if j==0 else "leg_r_foot",rad_to_deg(angle-now))
	_axis(sk,"body_root","x",dx)
	_axis(sk,"body_root","y",dy)


# Use the character's real closed lid. The existing axis restore clears these
# temporary attachments before the next animation is evaluated, including a cut.
func _close_lid(sk:Object,eye:String) -> bool:
	var lid=sk.call("find_slot",eye+"_lid_closed")
	if not is_instance_valid(lid):
		return false
	if is_instance_valid(lid.call("get_attachment")):
		return true
	var lash=sk.call("get_attachment_by_slot_name",eye+"_lid_closed",eye+"_lid_closed")
	if not is_instance_valid(lash):
		return false
	for part in ["_white","_clip","_iris","_lash_open"]:
		var slot=sk.call("find_slot",eye+str(part))
		if is_instance_valid(slot):
			var att=slot.call("get_attachment")
			if is_instance_valid(att):
				_turns.append([slot,"set_attachment",att])
				slot.call("set_attachment",null)
	_turns.append([lid,"set_attachment",null])
	lid.call("set_attachment",lash)
	return true


# A native blink may already have reduced the eyelid height. Scale the remaining
# height instead of subtracting a fixed amount, which could invert the clip.
func _eyelid(sk:Object,eye:String,squeeze:float) -> void:
	var lid=sk.call("find_bone",eye+"_lid")
	if not is_instance_valid(lid):return
	var current:=float(lid.call("get_scale_y"))
	if current<.08:return
	if squeeze>.79 and _close_lid(sk,eye):return
	var change:=clampf(current*(1.-squeeze),.11,1.14)-current
	_axis(sk,eye+"_lid","scale_y",change)
	_axis(sk,eye+"_lid","y",-change*8.3)


# Only while a real extra poison tick owns this idle beat. The palm is a
# native alternative to all three knife/grip layers, never an extra hand.
func _reverse_palm31(sk:Object) -> void:
	var palm=sk.call("find_slot","hand_l_swap")
	if not is_instance_valid(palm) or is_instance_valid(palm.call("get_attachment")):return
	var opened=sk.call("get_attachment_by_slot_name","hand_l_swap","hand_l_open_palm")
	if not is_instance_valid(opened):return
	var grip_parts:Array=[]
	for key in ["hand_l_back","dagger_l","hand_l_fingers_front"]:
		var part=sk.call("find_slot",key)
		if not is_instance_valid(part):return
		var old=part.call("get_attachment")
		if not is_instance_valid(old):return
		grip_parts.append([part,"set_attachment",old])
	for change in grip_parts:
		_turns.append(change)
		change[0].call("set_attachment",null)
	_turns.append([palm,"set_attachment",null])
	palm.call("set_attachment",opened)
	_frame._holds_edge[0]=false


# Restore each local change before the next evaluation. Spine retains the
# authored action, attachment and mix timelines, including native blinks.
func _gesture(sk:Object) -> void:
	var t:=_gesture_age
	var cue:Dictionary=REACTIONS20[_acting]
	var strike:Vector2=cue.timing
	var wind:=sin(PI*clampf(t/(strike.x*.79),0.,1.))
	var plant:=smoothstep(.02,strike.x,t)
	var transfer:=smoothstep(strike.y,strike.y+.127,t)
	var rest:=1.-smoothstep(.486,.668,t)
	var hold:=plant*rest
	var carry:=transfer*hold
	var lift:=hold-.19*wind
	var second:=smoothstep(strike.y+.025,strike.y+.129,t)*(1.-smoothstep(.469,.666,t))
	var drag:=smoothstep(.06,strike.x+.056,t)*(1.-smoothstep(.499,.689,t))
	var snap:=sin(PI*clampf((t-.422)/.255,0.,1.))
	var early:=smoothstep(.003,.089,t)*(1.-smoothstep(.397,.641,t))
	var accent:=sin(PI*clampf((t-strike.y+.042)/.205,0.,1.))
	var chorus:=accent if _ensemble else 0.
	var echo:=snap if _ensemble else 0.
	var start:Vector2=cue.plant
	var finish:Vector2=cue.land
	var body:Vector3=cue.torso
	var answer:Vector3=cue.turn
	var arm_a:Vector3=cue.near
	var arm_b:Vector3=cue.far
	var fold:Vector2=cue.fold
	var ears:Vector3=cue.ears
	var face:Vector3=cue.face
	var eyes:Vector3=cue.eyes
	var swing:=1. if start.x<0. else -1.
	var travel:=start.lerp(finish,transfer)*hold
	var dx:=travel.x+swing*(13.*wind+14.*chorus)
	var dy:=-travel.y-16.*wind-13.*chorus
	var roll:=body.x*lift+answer.x*carry+swing*3.*chorus
	var torso:=body.y*lift+answer.y*carry+3.*swing*chorus
	var chin:=body.z*(early-.28*wind)+answer.z*second
	var arm_lead:=lift+.087*accent
	var grip:=drag-.24*wind-.13*snap
	var wriggle:=sin(TAU*clampf((t-.124)/.413,0.,1.))*drag
	var gaze:=Vector2(face.x,face.y)*early
	var brows:=face.z*early
	var cant:=.49*(ears.x-ears.y)*.37*early
	var lid:=smoothstep(.055,.155,t)*(1.-smoothstep(.32,.459,t))
	var grin:=smoothstep(.059,.146,t)*(1.-smoothstep(.382,.541,t))
	var left:=eyes.x*lid
	var right:=eyes.y*lid
	var joy:=eyes.z
	var curl:=4.*joy*early
	var twitch:=6.*wriggle
	var tail:=ears.z*(hold-.57*second-.32*snap)
	var wrist_a:=arm_a.z*grip+7.*wriggle-9.*chorus
	var wrist_b:=arm_b.z*grip-6.*wriggle+8.*chorus
	match _acting:
		"tracking":
			# Fix the gaze before the shoulders move. A concurrent poison gets a wink.
			chin+=5.7*wind-3.2*accent
			gaze=Vector2(3.45,1.6)*early
			if _signals_now.has("envenom"):left=.97*lid
			cant=-4.5*hold
			wrist_a+=9.*accent
			twitch-=10.*accent
		"well_laid_plans":
			# The gaze leads the reading. Pull the hands in and nod once the page closes.
			var read_across:=smoothstep(.148,.282,t)*(1.-smoothstep(.381,.548,t))
			var nod:=sin(PI*clampf((t-.401)/.178,0.,1.))
			gaze+=Vector2(6.*read_across,2.6*second)
			chin+=5.*wind-14.*nod
			twitch+=11.*nod
			left+=.96*nod
			right+=.96*nod
			wrist_a+=36.*second
			wrist_b-=21.*second
			curl+=6.*second
		"envenom":
			# Look over the wrist before the backward flick. Delay the wink to the recoil.
			var flick:=smoothstep(.244,.352,t)*(1.-smoothstep(.469,.578,t))
			gaze-=Vector2(5.5*flick,-1.9*second)
			right=.99*flick
			twitch+=10.*flick-12.*snap
			curl=10.*flick
			wrist_a-=54.*second
			wrist_b+=21.*accent
			tail-=12.*accent
			grin=smoothstep(.209,.301,t)*(1.-smoothstep(.43,.565,t))
		"infinite_blades":
			# Look up during the dip, follow the hand down once the catch has landed.
			var caught:=sin(PI*clampf((t-.299)/.181,0.,1.))
			gaze+=Vector2(1.*second,-5.7*second)
			left+=1.02*caught
			chin-=9.*caught
			twitch-=15.*caught
			wrist_a+=16.*accent-18.*second
			wrist_b+=13.*accent
			grin=smoothstep(.312,.371,t)*(1.-smoothstep(.449,.574,t))
		"mayhem":
			# Two short laughs while the feet stay still and both hands stay open.
			var laugh:=sin(TAU*clampf((t-.133)/.194,0.,2.))*hold
			chin+=6.5*laugh
			twitch+=10.*laugh
			wrist_a+=15.*laugh
			wrist_b-=13.*laugh
			left=.97*smoothstep(.11,.168,t)*(1.-smoothstep(.385,.509,t))
			right=left
			grin=smoothstep(.106,.164,t)*(1.-smoothstep(.43,.584,t))
			curl+=4.*laugh
		"footwork":
			var bounce:=sin(PI*clampf((t-.283)/.141,0.,1.))
			var return_beat:=sin(PI*clampf((t-.41)/.203,0.,1.))
			chin-=9.*bounce-5.*return_beat
			tail+=11.*accent-12.*return_beat
			twitch-=14.*wind-12.*bounce+9.*return_beat
			gaze.x-=5.6*return_beat
			left+=.87*bounce
			wrist_a-=27.*bounce
			wrist_b+=31.*return_beat
		"wraith_form":
			# Keep the collapsed silhouette, then lift one ear with the first open eye.
			left=.99*smoothstep(.035,.115,t)*(1.-smoothstep(.38,.507,t))
			right=.98*smoothstep(.02,.079,t)*(1.-smoothstep(.294,.43,t))
			cant=-8.*snap
			twitch=-6.*lift+18.*snap
			curl=-10.*hold
			chin-=6.*accent
		"accuracy":
			wrist_a+=13.*accent-7.*snap
			gaze.x+=.4*early
			twitch-=7.*accent
		"phantom_blades":
			wrist_a-=36.*second
			wrist_b+=24.*second
			twitch-=14.*accent
			gaze.x-=4.*wind
			right+=.5*accent
		"fan_of_knives":
			wrist_a+=24.*second
			wrist_b-=23.*second
			tail-=11.*accent
			chin+=7.*wind
		"intangible":
			chin+=7.*wind-6.*snap
			twitch+=8.*second
		"accelerant":
			# The extra damage is the cue. Lead with the eyes, lift the wrist,
			# and turn the palm inward as the hips draw back. No extra track.
			var draw_back:=smoothstep(.175,.278,t)*(1.-smoothstep(.308,.459,t))
			var fold_in:=smoothstep(.289,.391,t)*(1.-smoothstep(.424,.577,t))
			var confirm:=sin(PI*clampf((t-.384)/.221,0.,1.))
			gaze=Vector2(4.1*early-4.7*fold_in,-1.2*early+3.4*draw_back-1.8*fold_in)
			chin+=6.5*draw_back-9.3*confirm
			brows+=9.*draw_back+4.*fold_in
			cant=-5.*early+8.*fold_in
			left+=.14*early-.25*draw_back
			right+=.12*fold_in
			grin=smoothstep(.286,.369,t)*(1.-smoothstep(.458,.568,t))
			curl=-5.*early+12.*fold_in
			arm_a.x+=17.*draw_back-5.*fold_in
			arm_a.y+=8.*draw_back-14.*fold_in
			wrist_a=-25.*drag+52.*draw_back-26.*fold_in+13.*confirm
			wrist_b+=18.*draw_back-31.*fold_in
			twitch+=19.*draw_back-12.*fold_in+8.*confirm
			tail-=15.*draw_back-12.*fold_in
			if t>=.085 and t<.574 and _hunt28>=.57:
				_reverse_palm31(sk)
		"noxious_fumes":
			# Breathe out with the widening mist. A quiet blink precedes the lift.
			var inhale:=sin(PI*clampf((t-.019)/.22,0.,1.))
			var air:=smoothstep(.169,.359,t)*(1.-smoothstep(.395,.646,t))
			var drift:=sin(PI*clampf((t-.325)/.336,0.,1.))
			gaze=Vector2(2.6*air,2.4*air-1.4*inhale)
			left=.99*inhale+.22*air
			right=.98*inhale+.15*air
			chin+=4.*air-6.*drift
			twitch=-9.*inhale+11.*drift
			arm_a.x+=10.*air
			arm_b.x-=9.*air
			wrist_a+=21.*inhale-27.*air
			wrist_b+=17.*air
			curl+=5.*drift
			tail+=9.*air-13.*drift
		"corrosive_wave":
			# Existing scheduler folds a run of draws into one idle follow-through.
			var sweep:=smoothstep(.127,.315,t)*(1.-smoothstep(.399,.577,t))
			var return_hand:=sin(PI*clampf((t-.369)/.267,0.,1.))
			gaze=Vector2(4.6*sweep-1.2*early,-2.4*early+3.8*sweep)
			arm_a.x+=21.*sweep-9.*return_hand
			wrist_a-=36.*sweep-28.*return_hand
			wrist_b+=31.*sweep
			chin+=6.*sweep-7.*return_hand
			cant=6.*sweep
			left+=.24*sweep
			twitch-=14.*sweep-12.*return_hand
			tail+=13.*sweep-7.*return_hand
		"tools_of_the_trade","stratagem","entropy","serpent_form":
			gaze.x-=2.*face.x*second
			wrist_a-=17.*wriggle
			wrist_b+=18.*wriggle
			twitch+=8.*accent
		"speedster","afterimage":
			tail-=12.*swing*accent
			twitch-=14.*wind-12.*snap
		"abrasive","fasten","rolling_boulder":
			twitch+=12.*accent
			chin+=6.*wind-5.*accent
		"beacon_of_hope","panache":
			left+=.36*accent
			right+=.36*accent
			twitch+=11.*snap
	if _ensemble and _acting not in ["wraith_form","intangible","accelerant","noxious_fumes","corrosive_wave"]:
		joy=1.
		chin+=6.3*chorus-5.5*echo
		twitch+=12.*chorus-9.*echo
		tail-=9.*swing*chorus
		brows+=5.*echo
	# Draw the shoulders back as the leading head coils, then let the
	# weight fall forward. The blade stays below the mouth throughout.
	if _hunt28<.57:
		var h:=_hunt28
		# Eyes catch the prey before the shoulders go forward. The smaller
		# second movement is a look back over the raised blade.
		var lead:=smoothstep(.0,.045,h)*(1.-smoothstep(.30,.51,h))
		var relish:=sin(PI*clampf((h-.248)/.298,0.,1.))
		var coil:=sin(PI*clampf(h/.141,0.,1.))
		var bite:=smoothstep(.072,.177,h)*(1.-smoothstep(.281,.541,h))
		var settle:=sin(PI*clampf((h-.253)/.31,0.,1.))
		var seize:=smoothstep(.0,.048,h)
		var intent:=smoothstep(.005,.069,h)*(1.-smoothstep(.315,.54,h))
		var bias:=float(_frame._fang-1)
		dx=lerpf(dx,-21.*coil+(55.+4.*bias)*bite-10.*settle,seize)
		dy=lerpf(dy,8.*coil-(46.+bias*5.)*bite+6.*settle,seize)
		roll=lerpf(roll,3.*coil-4.*bite,seize)
		torso=lerpf(torso,9.*coil-16.*bite+5.*settle,seize)
		chin=lerpf(chin,-4.*coil+14.*bite+6.*relish-6.*settle,seize)
		arm_a=arm_a.lerp(Vector3(57.+5.*bias,6.,0.),seize)
		arm_b=arm_b.lerp(Vector3(-28.,-23.,0.),seize)
		arm_lead=lerpf(arm_lead,bite-.25*coil,seize)
		lift=lerpf(lift,bite-.36*coil,seize)
		grip=lerpf(grip,bite-.45*coil,seize)
		fold=fold.lerp(Vector2.ZERO,seize)
		wrist_a=lerpf(wrist_a,-61.*bite+14.*coil+16.*settle,seize)
		wrist_b=lerpf(wrist_b,19.*bite-14.*coil,seize)
		twitch=lerpf(twitch,12.*bite-9.*coil-7.*settle,seize)
		tail=lerpf(tail,-22.*coil+27.*bite-13.*settle,seize)
		ears=ears.lerp(Vector3(17.,-13.,-21.),seize)
		gaze=gaze.lerp(Vector2(5.9*lead-1.9*relish,(.4+1.32*bias)*intent+1.7*relish),seize)
		brows=lerpf(brows,-10.*lead+5.2*relish,seize)
		cant=lerpf(cant,(6.8+bias*1.1)*lead+7.6*relish,seize)
		left=lerpf(left,.59*bite+.29*coil+.19*relish,seize)
		right=lerpf(right,.095*bite+.08*coil+.34*relish,seize)
		joy=lerpf(joy,1.,seize)
		grin=lerpf(grin,smoothstep(.042,.133,h)*(1.-smoothstep(.371,.523,h)),seize)
		curl=lerpf(curl,-11.*bite-5.*relish,seize)
		early=lerpf(early,intent,seize)
		_axis(sk,"mouth_rig","x",1.85*bite+1.45*relish)
		_turn(sk,"hair_back_c2",4.*coil-10.*bite+4.*settle)
		_turn(sk,"hair_back_root",3.*coil-6.*bite)
		_turn(sk,"ribbon_r_3",9.*coil-17.*bite+6.*settle)
	_shift(sk,dx,dy,roll)
	_turn(sk,"hip",roll)
	_turn(sk,"spine_lower",torso*.4-roll*.70)
	_turn(sk,"chest",torso*.6)
	_turn(sk,"neck",chin*.29)
	_turn(sk,"head",chin*.71)
	_turn(sk,"arm_l_upper",arm_a.x*arm_lead+.31*fold.x*carry)
	_turn(sk,"arm_l_forearm",arm_a.y*grip+.69*fold.x*second)
	_turn(sk,"hand_l",wrist_a)
	_turn(sk,"arm_r_upper",arm_b.x*lift+.22*fold.y*carry)
	_turn(sk,"arm_r_forearm",arm_b.y*grip+.78*fold.y*second)
	_turn(sk,"hand_r",wrist_b)
	_turn(sk,"ear_cat_l",ears.x*(early-.24*snap)+twitch)
	_turn(sk,"ear_cat_r",ears.y*(early-.29*snap)-.72*twitch+5.*echo)
	_turn(sk,"tail_1",tail)
	_turn(sk,"tail_2",ears.z*(.65*drag-.61*accent))
	_turn(sk,"tail_3",-ears.z*(.55*drag-.86*snap))
	_turn(sk,"tail_4",.41*ears.z*(accent-snap))
	_turn(sk,"tail_5",-.67*ears.z*snap)
	_turn(sk,"coat_l_2",ears.z*.49*drag)
	_turn(sk,"coat_r_2",-ears.z*.53*(drag-.67*snap))
	_turn(sk,"skirt_apron",-roll*.62*drag)
	_turn(sk,"hair_back_c3",-body.y*.58*(drag-.82*snap))
	_turn(sk,"hair_back_u2",body.z*.42*(drag-.7*snap))
	_turn(sk,"ahoge",-.62*chin-.53*twitch)
	_turn(sk,"ribbon_l_2",ears.z*(.41*drag-.36*snap))
	_turn(sk,"ribbon_r_1",-body.y*drag+.48*tail)
	for side in ["l","r"]:
		var near_eye:bool=side=="r"
		var eye:="eye_"+str(side)
		_eyelid(sk,eye,right if near_eye else left)
		_axis(sk,eye+"_iris","x",gaze.x*(1. if near_eye else .78))
		_axis(sk,eye+"_iris","y",gaze.y)
		var raise:=brows+(cant if near_eye else -cant)
		_axis(sk,"brow_"+str(side),"y",clampf(raise*.36,-4.,4.4))
		_turn(sk,"brow_"+str(side),clampf(raise,-14.,14.)*(1. if near_eye else -1.))
	_turn(sk,"mouth_rig",curl)
	if joy>.62 and grin>.48:
		_grin(sk)
		# Apply a single scale change per axis so restoring a pose cannot
		# carry a previous grin to the next frame.
		var fang_smile:=smoothstep(.05,.17,_hunt28)*(1.-smoothstep(.28,.48,_hunt28))
		_axis(sk,"mouth_rig","scale_x",.09*grin+.06*chorus+.29*fang_smile)
		_axis(sk,"mouth_rig","scale_y",-.17+.18*grin+.09*accent+.34*fang_smile)
		_axis(sk,"mouth_rig","y",1.45*grin)
	else:
		_axis(sk,"mouth_rig","scale_x",joy*early*.26)
		_axis(sk,"mouth_rig","scale_y",joy*early*.31)


func _respond(sprite: Node, costume_visible: bool) -> void:
	if not is_instance_valid(sprite) or not _rest.is_empty():
		return
	# A long first Spine step can reach the card attachments before advance()
	# wakes this canvas. Read this play's limit even when the canvas was hidden.
	var capacity:=int(sprite.get_meta("hakimi_star_capacity",2))
	if not costume_visible and capacity >= 2:
		return
	var sk = sprite.call("get_skeleton")
	if not is_instance_valid(sk):
		return
	# Check the current track here as well as at advance(). A card can start
	# after the previous director tick and before this very Spine callback.
	var state=sprite.call("get_animation_state")
	if not is_instance_valid(state):
		return
	var entry=state.call("get_current",0)
	if not is_instance_valid(entry):
		return
	var current=entry.call("get_animation")
	if capacity < 2 and is_instance_valid(current) and str(current.call("get_name"))=="card_backflip_star":
		# Spine reapplies attachments every frame. Restore them before the
		# next apply, even if a queued action interrupts the somersault.
		for name in ["vfx_card_01","vfx_card_02","vfx_star_burst"]:
			if capacity == 1 and name == "vfx_card_01":
				continue
			var slot=sk.call("find_slot",name)
			if is_instance_valid(slot):
				var ink=slot.call("get_attachment")
				if is_instance_valid(ink):
					_turns.append([slot,"set_attachment",ink])
					slot.call("set_attachment",null)
	if not costume_visible:
		return
	if is_instance_valid(current) and str(current.call("get_name"))=="cast" and _frame.neutral_card_cast():
		# A generic PowerUp sometimes borrows the poison clip. Hide only its
		# three poison pictures for a confirmed colorless power, keeping its track.
		for name in ["vfx_back_vortex_a","vfx_poison_stream","vfx_poison_vortex_front"]:
			var slot=sk.call("find_slot",name)
			if is_instance_valid(slot):
				var ink=slot.call("get_attachment")
				if is_instance_valid(ink):
					_turns.append([slot,"set_attachment",ink])
					slot.call("set_attachment",null)
	if not is_instance_valid(current) or str(current.call("get_name"))!="idle_loop":
		return
	_stance(entry,sk)
	if not _acting.is_empty():
		_gesture(sk)
		return
	if _frame._heat()<=0.001:
		return
	var lift := _frame._heat()
	var recoil := lift * sin(_frame._age*8.5-0.2)
	match _frame._lead:
		State.TRACK:
			_turn(sk,"ear_cat_l",-17.0*lift)
			_turn(sk,"ear_cat_r",-9.0*lift-6.0*recoil)
			_turn(sk,"ahoge",-13.0*recoil)
		State.PLAN:
			_turn(sk,"ear_cat_r",13.0*recoil)
			_turn(sk,"ribbon_r_1",-16.0*lift)
			_turn(sk,"ribbon_r_2",11.0*recoil)
			_turn(sk,"tail_2",-9.0*lift)
		DOUBLE:
			_turn(sk,"ear_cat_l",-12.0*recoil)
			_turn(sk,"ear_cat_r",12.0*recoil)
			_turn(sk,"ribbon_l_1",16.0*lift)
			_turn(sk,"ribbon_r_1",-16.0*lift)
		ECHO:
			_turn(sk,"coat_r_2",-9.0*lift)
			_turn(sk,"coat_l_2",8.0*recoil)
			_turn(sk,"tail_2",14.0*recoil)
			_turn(sk,"tail_3",-11.0*lift)

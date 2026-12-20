@static_unload
extends RefCounted
## The silhouettes, grain and highlights come from the painted sheets.
## Rectangles are padded regions in the original transparent atlas.
const VIOLET := preload("res://gemini_silent/vfx_hd/hakimi_violet_atlas.png")
const FORGE := preload("res://gemini_silent/vfx_hd/hakimi_ink_relic.png")
const PAPER := preload("res://gemini_silent/vfx_hd/hakimi_ink_atlas.png")
const BRUSH := preload("res://gemini_silent/vfx_hd/hakimi_ink_stroke.png")
const SILVER := Rect2(1,238,1534,249)
const ROSE := Rect2(1,489,1534,264)
const DARK := Rect2(1,755,1534,268)
const ARROW := Rect2(1,20,1534,211)
const ALCHEMY := preload("res://gemini_silent/vfx_hd/hakimi_venom_sand.png")
const GLASS := Rect2(180,6,317,609)
const EDGE := Rect2(652,204,552,222)
const FANG := Rect2(93,655,426,536)
const VENOM := Rect2(753,677,349,519)
const RAVEN := Rect2(602,0,652,625)
const PEN := Rect2(631,760,623,133)
const INK := Rect2(632,894,622,295)
const FAN := Rect2(0,703,628,470)


static func image(c:Node2D, texture:Texture2D, rect:Rect2, p:Vector2, size:Vector2, angle:float, a:float, pivot:=Vector2(.5,.5), tint:=Color.WHITE) -> void:
	if a<.008 or absf(size.x)<1. or absf(size.y)<1.: return
	c.draw_set_transform(p,angle,Vector2(signf(size.x),signf(size.y)))
	var extent := size.abs()
	c.draw_texture_rect_region(texture,Rect2(-pivot*extent,extent),rect,Color(tint,clampf(a,0.,1.)))
	c.draw_set_transform(Vector2.ZERO,0.)


static func seal(c:Node2D,p:Vector2,width:float,angle:float,alpha:float) -> void:
	# The stone's lower plane is the pivot, not the end of the tassel.
	image(c,VIOLET,Rect2(1,1,505,494),p,Vector2(width,width*.978),angle,alpha,Vector2(.55,.958))


static func blade(c:Node2D,center:Vector2,angle:float,length:float,roll:float,flash:float,alpha:float,cold:bool) -> void:
	var rect := Rect2(809,1,341,1019) if cold else Rect2(1180,1,341,1019)
	var tilt := clampf(roll,-1.,1.)
	var breadth := length*(.31-.081*absf(tilt))
	var sheen := .945+.112*maxf(0.,sin(flash*PI))
	image(c,FORGE,rect,center,Vector2(breadth,length),angle-PI*.5,alpha,Vector2(.5,.5),Color(sheen,sheen,sheen))


static func streak(c:Node2D,center:Vector2,length:float,height:float,angle:float,alpha:float,kind:int=0,flip:bool=false) -> void:
	var rect := SILVER if kind==0 else (ROSE if kind==1 else DARK)
	image(c,BRUSH,rect,center,Vector2(length,-height if flip else height),angle,alpha)

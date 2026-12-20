extends Control
const HALLS := [preload("res://art/interiors/manor_0.png"), preload("res://art/interiors/manor_1.png"), preload("res://art/interiors/manor_2.png")]
var style := 0
var clock := 0.0

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	size = Vector2(240,200)
	scale = Vector2(3,3)

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	for x in [67,151]:
		draw_rect(Rect2(x,16,22,29),Color("2d4862"))
		draw_circle(Vector2(x+7,23),4,Color("f9e7ab"))
		for j in 12:
			draw_rect(Rect2(x+posmod(j*7,21),32+sin(j+clock)*2+j%6,2,10),Color("162734"))
	draw_texture(HALLS[style],Vector2.ZERO)
	draw_rect(Rect2(8,56,224,124),Color("24173149"))
	for i in 7:
		var h := 4+roundi(3*sin(clock*6+i*5)+4*sin(i*0.5))
		draw_rect(Rect2(187+i*2,71-h,3,h),Color("e56637"))
		draw_rect(Rect2(187+i*2,72-h*0.5,2,h*0.5),Color("ffdb79"))
	for i in range(1,10):
		draw_circle(Vector2(194,67),i*4+sin(clock*3),Color("ff983609"))
	for i in 45:
		var p := Vector2(18+i*31%204+sin(clock+i)*4,28+fposmod(i*51-clock*4,142))
		draw_rect(Rect2(p.round(),Vector2.ONE),Color(1,0.89,0.58,0.32+0.28*sin(clock*2+i)))

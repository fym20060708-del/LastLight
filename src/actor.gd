extends Node2D

var step := 0.0
var moving := false
var face := 1.0
var raised := 1.0
var bend := 0.0
var speaking := false
var parts: Array[AtlasTexture] = []
var upper: AtlasTexture
var lower: AtlasTexture

func _ready() -> void:
	var tex: Texture2D = load("res://assets/rig.png")
	var img := tex.get_image()
	var cell := Vector2i(img.get_width()/4,img.get_height()/2)
	for i in range(8):
		var region := Rect2i(Vector2i(i%4,i/4)*cell+Vector2i(12,12),cell-Vector2i(24,24))
		var lo := region.end
		var hi := region.position
		for y in range(region.position.y,region.end.y):
			for x in range(region.position.x,region.end.x):
				var c := img.get_pixel(x,y)
				if c.a>0.1 and minf(c.r,minf(c.g,c.b))<0.77:
					lo = Vector2i(mini(lo.x,x),mini(lo.y,y))
					hi = Vector2i(maxi(hi.x,x),maxi(hi.y,y))
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(lo,hi-lo+Vector2i.ONE)
		parts.append(atlas)
	upper=AtlasTexture.new()
	upper.atlas=tex
	upper.region=parts[3].region
	upper.region.size.y*=0.48
	lower=AtlasTexture.new()
	lower.atlas=tex
	lower.region=parts[3].region
	lower.region.position.y+=upper.region.size.y
	lower.region.size.y-=upper.region.size.y
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; void fragment(){vec4 c=texture(TEXTURE,UV)*COLOR; float w=min(c.r,min(c.g,c.b)); c.a*=1.0-smoothstep(0.80,0.97,w); COLOR=c;}"
	var mat := ShaderMaterial.new()
	mat.shader=shader
	material=mat

func limb(i: int,p: Vector2,size: Vector2,angle: float) -> void:
	draw_set_transform(p,angle)
	draw_texture_rect(parts[i],Rect2(-size.x/2,0,size.x,size.y),false)

func _draw() -> void:
	if parts.is_empty():return
	var speed := sin(step) if moving else 0.0
	var base := Vector2(0,-65+bend*24)
	var leg := speed*0.38
	# Individual thighs, knees and feet move; the coat does not hide all leg motion.
	limb(6,Vector2(8,-73),Vector2(22,35),-leg*face)
	limb(7,Vector2(8+sin(leg)*32*face,-40),Vector2(25,42),maxf(0,-speed)*0.35*face)
	limb(4,Vector2(-8,-73),Vector2(22,35),leg*face)
	limb(5,Vector2(-8-sin(leg)*32*face,-40),Vector2(25,42),maxf(0,speed)*0.35*face)
	draw_set_transform(base, -bend*0.48*face,Vector2(face,1))
	draw_texture_rect(parts[1],Rect2(-31,-98,62,106),false)
	draw_texture_rect(parts[0],Rect2(-25,-148+(sin(step*0.5)*1.2 if moving else 0),43,55),false)
	if speaking:
		draw_line(Vector2(15,-112),Vector2(21,-112+sin(Time.get_ticks_msec()*0.02)*1.2),Color("754e40"),1.5)
	draw_set_transform(base+Vector2(-20,-91),sin(step)*0.16 if moving else 0,Vector2(face,1))
	draw_texture_rect(parts[2],Rect2(-9,0,18,80),false)
	var shoulder:=base+Vector2(21*face,-91)
	var a: float=raised*0.8+(speed*0.15 if raised<0.1 else 0)
	var elbow: Vector2=shoulder+Vector2(sin(a)*40*face,cos(a)*40)
	draw_set_transform(shoulder,-a*face,Vector2(face,1))
	draw_texture_rect(upper,Rect2(-10,0,20,40),false)
	draw_set_transform(elbow,-raised*1.95*face,Vector2(face,1))
	draw_texture_rect(lower,Rect2(-10,0,20,42),false)
	draw_set_transform(Vector2.ZERO)

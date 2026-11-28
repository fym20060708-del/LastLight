extends Node2D

var step:=0.0
var moving:=false
var face:=1.0
var raised:=1.0
var bend:=0.0
var speaking:=false
var reaching:=false
var reach_world:=Vector2.ZERO
var parts: Array[AtlasTexture]=[]
var arm_parts: Array[AtlasTexture]=[]

func _ready() -> void:
	var tex: Texture2D=load("res://assets/rig-v3.png")
	var img:=tex.get_image()
	var cell:=Vector2i(img.get_width()/4,img.get_height()/2)
	for i in range(8):
		var region:=Rect2i(Vector2i(i%4,i/4)*cell+Vector2i(4,4),cell-Vector2i(8,8))
		var lo:=region.end
		var hi:=region.position
		for y in range(region.position.y,region.end.y):
			for x in range(region.position.x,region.end.x):
				var c:=img.get_pixel(x,y)
				if c.a>0.15 and minf(c.r,minf(c.g,c.b))<0.9:
					lo=Vector2i(mini(lo.x,x),mini(lo.y,y))
					hi=Vector2i(maxi(hi.x,x),maxi(hi.y,y))
		var atlas:=AtlasTexture.new()
		atlas.atlas=tex
		atlas.region=Rect2(lo,hi-lo+Vector2i.ONE)
		parts.append(atlas)
	for i in [2,3]:
		for half in [0,1]:
			var a:=AtlasTexture.new()
			a.atlas=tex
			a.region=parts[i].region
			a.region.position.y+=a.region.size.y*0.47*half
			a.region.size.y*=0.47 if half==0 else 0.53
			arm_parts.append(a)

func mirror() -> Transform2D:
	return Transform2D(Vector2(face,0),Vector2(0,1),Vector2.ZERO)

func two_bone(root: Vector2,end: Vector2,l1: float,l2: float,side: float) -> Vector2:
	var delta:=end-root
	var d:=clampf(delta.length(),0.001,l1+l2-0.001)
	var dir:=delta.normalized()
	var along: float=(l1*l1-l2*l2+d*d)/(2*d)
	var height:=sqrt(maxf(0,l1*l1-along*along))
	return root+dir*along+Vector2(-dir.y,dir.x)*height*side

func pose() -> Dictionary:
	var gait:=sin(step) if moving else 0.0
	var hip:=Vector2(0,-120+bend*29)
	var body:=Transform2D(bend*0.67,hip)
	var near_foot:=Vector2(-7+gait*16,-maxf(0,gait)*6)
	var far_foot:=Vector2(7-gait*16,-maxf(0,-gait)*6)
	var near_hip:=hip+Vector2(-7,0)
	var far_hip:=hip+Vector2(7,0)
	var shoulder: Vector2=body*Vector2(-13,-90)
	var hand: Vector2=body*Vector2(-7,8).lerp(Vector2(70,-70),raised)
	if reaching:
		hand=mirror().affine_inverse()*to_local(reach_world)
	var arm_delta:=hand-shoulder
	hand=shoulder+arm_delta.limit_length(96)
	var elbow:=two_bone(shoulder,hand,47,51,1)
	var back_shoulder: Vector2=body*Vector2(12,-87)
	var back_hand: Vector2=body*Vector2(12+gait*10,8)
	return {"body":body,"hip":hip,"near_hip":near_hip,"far_hip":far_hip,"near_foot":near_foot,"far_foot":far_foot,"near_knee":two_bone(near_hip,near_foot,62,62,-1),"far_knee":two_bone(far_hip,far_foot,62,62,-1),"shoulder":shoulder,"elbow":elbow,"hand":hand,"back_shoulder":back_shoulder,"back_elbow":two_bone(back_shoulder,back_hand,47,51,1),"back_hand":back_hand}

func grip_global() -> Vector2:
	return to_global(mirror()*pose().hand)

func piece(tex: Texture2D,root: Vector2,end: Vector2,width: float) -> void:
	var v:=end-root
	var tr:=Transform2D(v.angle()-PI/2,root)
	draw_set_transform_matrix(mirror()*tr)
	# A small overlap covers rotating cut edges at the joints.
	draw_texture_rect(tex,Rect2(-width/2,-3,width,v.length()+6),false)

func _draw() -> void:
	if parts.is_empty():return
	var p:=pose()
	# The textured cutouts have tapered transparent edges. A continuous trouser
	# mesh underneath prevents the room showing through the hem/knee seams.
	draw_set_transform_matrix(mirror())
	for prefix in ["far","near"]:
		var hip: Vector2=p[prefix+"_hip"]
		var knee: Vector2=p[prefix+"_knee"]
		var ankle: Vector2=p[prefix+"_foot"]+Vector2(0,-10)
		var cloth:=Color("3d3531") if prefix=="near" else Color("332e2b")
		draw_line(hip,knee,cloth,14,true)
		draw_circle(knee,7,cloth)
		draw_line(knee,ankle,cloth,14,true)
	piece(parts[6],p.far_hip,p.far_knee,24)
	piece(parts[7],p.far_knee,p.far_foot,29)
	piece(arm_parts[0],p.back_shoulder,p.back_elbow,20)
	piece(arm_parts[1],p.back_elbow,p.back_hand,19)
	piece(parts[4],p.near_hip,p.near_knee,25)
	piece(parts[5],p.near_knee,p.near_foot,30)
	draw_set_transform_matrix(mirror()*p.body)
	draw_texture_rect(parts[1],Rect2(-34,-104,68,166),false)
	draw_texture_rect(parts[0],Rect2(-21,-149,46,54),false)
	if speaking:draw_line(Vector2(16,-117),Vector2(20,-117+sin(Time.get_ticks_msec()*0.018)),Color("845f51"),1)
	piece(arm_parts[2],p.shoulder,p.elbow,21)
	piece(arm_parts[3],p.elbow,p.hand,20)
	draw_set_transform_matrix(Transform2D.IDENTITY)

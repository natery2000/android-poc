extends RefCounted
# Compact authored mesh kit. Individual modules are assembled from low-poly
# forms and then batched by shared material; no external meshes or textures.
const GEO=preload("res://scripts/geometry.gd")
const KILN=preload("res://scripts/models/kiln.gd")

static func limb(parent:Node3D,a:Vector3,b:Vector3,radius:float,mat:Material,tip:=0.02,segments:=7)->void:
	var line:=b-a
	if line.length()<0.02: return
	var n:=GEO.cylinder(parent,radius,line.length(),mat,(a+b)*0.5,segments,tip)
	n.quaternion=Quaternion(Vector3.UP,line.normalized())

# Long, layered fabric with sewn-in folds rather than a flat polygon.
static func cloak(parent:Node3D,mat:StandardMaterial3D,pos:Vector3,width:float,height:float,lean:=0.25)->MeshInstance3D:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material:=mat.duplicate() as StandardMaterial3D
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo=true
	var points:Array[Vector3]=[]
	for row in 7:
		var t:=float(row)/6
		for col in 9:
			var u:=float(col)/8
			var fold:=cos(u*TAU*3.0)*0.064*(0.35+t)
			var hem:=0.07*sin(u*15.0)*pow(t,5)
			points.append(Vector3((u-0.5)*width*(0.74+t*0.32),height*(0.5-t)+hem,lean*t+fold+0.15*sin(t*PI)*(1.0-absf(u-0.5)*2.0)))
	for row in 6:
		for col in 8:
			for index in [row*9+col,row*9+col+1,(row+1)*9+col+1,row*9+col,(row+1)*9+col+1,(row+1)*9+col]:
				var p:=points[index]
				var shade:=0.74+0.23*cos(float(index%9)*TAU*3/8.0)
				s.set_color(Color(shade,shade,shade))
				s.set_uv(Vector2(float(index%9)/8,float(index/9)/6))
				s.add_vertex(p)
	s.generate_normals()
	return GEO.instance(parent,s.commit(),material,pos)

# A beveled, extruded heater shield with a central raised boss and bronze rim.
static func shield(parent:Node3D,at:Vector3,mat:Material,rim:Material,scale:=1.0)->Node3D:
	var n:=Node3D.new();parent.add_child(n);n.position=at;n.scale=Vector3.ONE*scale
	var points:=[Vector2(-0.31,0.31),Vector2(0.31,0.31),Vector2(0.29,-0.04),Vector2(0.0,-0.38),Vector2(-0.29,-0.04)]
	var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var a:Vector2=points[i];var b:Vector2=points[(i+1)%points.size()]
		for p in [Vector3(0,0,-0.13),Vector3(a.x,a.y,-0.055),Vector3(b.x,b.y,-0.055),Vector3(0,0,0.05),Vector3(b.x,b.y,0.05),Vector3(a.x,a.y,0.05),Vector3(a.x,a.y,-0.055),Vector3(a.x,a.y,0.05),Vector3(b.x,b.y,0.05),Vector3(a.x,a.y,-0.055),Vector3(b.x,b.y,0.05),Vector3(b.x,b.y,-0.055)]:
			s.add_vertex(p)
	s.generate_normals()
	GEO.instance(n,s.commit(),mat,Vector3.ZERO)
	for i in points.size():
		var a:Vector2=points[i];var b:Vector2=points[(i+1)%points.size()]
		limb(n,Vector3(a.x,a.y,-0.065),Vector3(b.x,b.y,-0.065),0.026,rim,0.026,5)
	GEO.sphere(n,0.12,rim,Vector3(0,0.01,-0.13))
	GEO.batch_visuals(n)
	return n

# Forged, ridged steel blade: tapered diamond cross-section with point.
static func blade(parent:Node3D,at:Vector3,length:float,width:float,steel:Material,edge:Material)->void:
	var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base:=[Vector3(-width,0,0),Vector3(0,0.047,0),Vector3(width,0,0),Vector3(0,-0.047,0)]
	var taper:=[Vector3(-width*0.60,0,-length*0.77),Vector3(0,0.034,-length*0.77),Vector3(width*0.60,0,-length*0.77),Vector3(0,-0.034,-length*0.77)]
	for i in 4:
		var j:=(i+1)%4
		for p in [base[i],base[j],taper[j],base[i],taper[j],taper[i],taper[i],taper[j],Vector3(0,0,-length)]: s.add_vertex(p)
	s.generate_normals()
	GEO.instance(parent,s.commit(),steel,at)
	GEO.box(parent,Vector3(width*0.35,0.012,length*0.82),edge,at+Vector3(0,0.049,-length*0.42))

static func arch(parent:Node3D,at:Vector3,m:Dictionary,scale:=1.0)->void:
	var n:=Node3D.new();parent.add_child(n);n.position=at;n.scale=Vector3.ONE*scale
	for side in [-1.0,1.0]:
		GEO.box(n,Vector3(0.64,0.27,0.83),m.dark,Vector3(side*0.82,0.14,0))
		for course in 4:
			GEO.box(n,Vector3(0.46,0.35,0.53),m.stone,Vector3(side*0.82,0.44+course*0.37,0))
		GEO.box(n,Vector3(0.63,0.11,0.72),m.edge,Vector3(side*0.82,1.84,0))
	# Two converging curved runs of voussoirs form a pointed medieval arch.
	for side in [-1.0,1.0]:
		for i in 4:
			var a:=float(i)*PI/8
			var p:=Vector3(side*(0.83*cos(a)-0.15*sin(a)),1.85+sin(a)*0.88,0)
			var block:=GEO.box(n,Vector3(0.43,0.39,0.50),m.stone,p)
			block.rotation.z=side*a*0.75
	GEO.box(n,Vector3(0.32,0.42,0.61),m.edge,Vector3(0,2.76,0)).rotation.z=PI/4
	GEO.batch_visuals(n)

static func barrel(parent:Node3D,at:Vector3,m:Dictionary,scale:=1.0)->void:
	var n:=Node3D.new();parent.add_child(n);n.position=at;n.scale=Vector3.ONE*scale
	GEO.profile_mesh(n,[Vector2(0.34,0),Vector2(0.39,0.18),Vector2(0.43,0.42),Vector2(0.39,0.68),Vector2(0.34,0.80),Vector2(0,0.80)],m.wood,Vector3.ZERO,12)
	for h in [0.10,0.39,0.70]:
		GEO.cylinder(n,0.421 if h==0.39 else 0.372,0.055,m.iron,Vector3(0,h,0),12)
	GEO.batch_visuals(n)

static func dead_tree(parent:Node3D,at:Vector3,m:Dictionary,rng:RandomNumberGenerator)->void:
	var trunk:=[Vector3.ZERO,Vector3(0.13,0.8,0.08),Vector3(-0.12,1.75,0.10),Vector3(-0.32,2.65,0.17)]
	for i in 3:
		limb(parent,at+trunk[i],at+trunk[i+1],0.20-i*0.04,m.wood,0.16-i*0.04)
	for i in 6:
		var angle:=TAU*i/6+0.32
		var d:=Vector3(cos(angle),0,sin(angle))
		limb(parent,at+Vector3(0,0.18,0),at+d*0.72+Vector3(0,0.06,0),0.11,m.wood,0.015)
		var origin:Vector3=at+trunk[1+i%2]+Vector3.UP*0.15
		var tip:Vector3=origin+d*rng.randf_range(0.51,0.92)+Vector3.UP*rng.randf_range(0.55,1.05)
		limb(parent,origin,tip,0.10,m.wood,0.035)
		limb(parent,tip,tip+d*0.31+Vector3.UP*0.47,0.035,m.wood,0.005)
		limb(parent,tip,tip+d.rotated(Vector3.UP,0.65)*0.45+Vector3.UP*0.23,0.038,m.wood,0.005)

static func tomb(parent:Node3D,at:Vector3,m:Dictionary)->void:
	GEO.box(parent,Vector3(1.13,0.19,1.94),m.dark,at+Vector3(0,0.10,0))
	GEO.box(parent,Vector3(0.87,0.49,1.65),m.stone,at+Vector3(0,0.43,0))
	for z in [-0.68,0.68]: GEO.box(parent,Vector3(0.98,0.52,0.12),m.edge,at+Vector3(0,0.43,z))
	GEO.box(parent,Vector3(1.0,0.15,1.78),m.edge,at+Vector3(0,0.75,0.045))
	GEO.box(parent,Vector3(0.17,0.035,0.92),m.dark,at+Vector3(0,0.84,0.06))
	GEO.box(parent,Vector3(0.58,0.035,0.13),m.dark,at+Vector3(0,0.84,-0.15))
	GEO.cylinder(parent,0.13,0.22,m.bronze,at+Vector3(0.45,0.18,-0.92),7)
	GEO.cylinder(parent,0.065,0.10,m.amber,at+Vector3(0.45,0.34,-0.92),6,0.005)

static func prop(parent:Node3D,at:Vector3,biome:String,m:Dictionary,rng:RandomNumberGenerator)->void:
	match biome:
		"ossuary","bell","threadless":
			tomb(parent,at,m)
		"cloister","sanctuary":
			arch(parent,at,m,0.82)
			GEO.box(parent,Vector3(1.15,0.25,0.95),m.dark,at+Vector3(0,0.13,0.45))
			GEO.box(parent,Vector3(0.70,0.66,0.63),m.stone,at+Vector3(0,0.57,0.45))
			GEO.box(parent,Vector3(1.18,0.14,0.90),m.edge,at+Vector3(0,0.98,0.45))
			for x in [-0.37,0.37]:
				GEO.cylinder(parent,0.08,0.22,m.bronze,at+Vector3(x,1.15,0.5),6)
				GEO.cylinder(parent,0.055,0.14,m.amber,at+Vector3(x,1.32,0.5),5,0.005)
		"causeway":
			# Broken roadside mileposts and iron hooks on the ancient raised road.
			GEO.rounded_block(parent,Vector3(1.05,0.30,0.85),m.dark,at+Vector3.UP*0.15)
			GEO.rounded_block(parent,Vector3(0.55,1.30,0.48),m.stone,at+Vector3.UP*0.88,Vector3(0,rng.randf_range(-0.22,0.22),0.06))
			GEO.rounded_block(parent,Vector3(0.75,0.18,0.65),m.edge,at+Vector3.UP*1.55)
			GEO.box(parent,Vector3(0.31,0.36,0.06),m.iron,at+Vector3(0,1.19,0.26))
		"fen","ravine":
			dead_tree(parent,at,m,rng)
			for i in 7:
				var a:=i*2.399
				var p:=at+Vector3(cos(a)*0.55,0,sin(a)*0.55)
				limb(parent,p,p+Vector3(0.13,0.52+0.33*rng.randf(),0.11),0.034,m.banner,0.004,4)
		"frost","hart":
			for i in 5:
				var a:=i*2.399
				var rock:=GEO.cylinder(parent,0.28+float(i%2)*0.12,0.62+rng.randf()*0.42,m.stone,at+Vector3(cos(a)*0.52,0.28,sin(a)*0.52),6,0.13)
				rock.rotation.z=sin(a)*0.40
				var shard:=GEO.cylinder(parent,0.16,0.8+rng.randf()*0.65,m.teal,at+Vector3(cos(a)*0.36,0.74,sin(a)*0.36),5,0.008)
				shard.rotation.z=sin(a)*0.23
		"forge":
			GEO.box(parent,Vector3(1.47,0.22,1.23),m.dark,at+Vector3(0,0.11,0))
			GEO.profile_mesh(parent,[Vector2(0.63,0),Vector2(0.61,0.25),Vector2(0.46,0.83),Vector2(0.38,1.52),Vector2(0.30,1.68)],m.stone,at,10)
			GEO.box(parent,Vector3(0.58,0.46,0.08),m.iron,at+Vector3(0,0.47,0.56))
			GEO.box(parent,Vector3(0.44,0.15,0.09),m.flame,at+Vector3(0,0.31,0.62))
			GEO.cylinder(parent,0.33,0.50,m.iron,at+Vector3(0,1.84,0),10,0.28)
			for i in 4: GEO.box(parent,Vector3(0.14,0.5,0.06),m.iron,at+Vector3((i-1.5)*0.14,0.53,0.65))
		"keep","hideout":
			GEO.box(parent,Vector3(1.35,0.12,0.70),m.wood,at+Vector3(0,0.18,0))
			for x in [-0.58,0.58]:
				GEO.box(parent,Vector3(0.15,1.80,0.18),m.wood,at+Vector3(x,0.96,0))
			GEO.box(parent,Vector3(1.34,0.12,0.19),m.wood,at+Vector3(0,1.74,0))
			for x in [-0.35,0,0.35]:
				limb(parent,at+Vector3(x,0.16,0.17),at+Vector3(x+0.04,1.8,0.08),0.037,m.wood,0.029,6)
				GEO.cylinder(parent,0.11,0.30,m.iron,at+Vector3(x+0.04,1.90,0.08),4,0.006)
			var guard:=shield(parent,at+Vector3(0,0.87,0.24),m.banner,m.bronze,1.38)
			guard.rotation.y=PI
			barrel(parent,at+Vector3(1.00,0,-0.26),m,0.78)

static func kiln(parent:Node3D,at:Vector3,family:int,m:Dictionary)->Node3D:
	var node:=Node3D.new();parent.add_child(node);node.position=at
	var metal:=GEO.material(KILN.COLORS[family].darkened(0.32),0.15,0.45)
	var ember:=GEO.material(KILN.COLORS[family],0.82)
	GEO.cylinder(node,0.86,0.16,m.dark,Vector3(0,0.06,0),10)
	GEO.profile_mesh(node,[Vector2(0.43,0),Vector2(0.40,0.21),Vector2(0.63,0.65),Vector2(0.63,0.79),Vector2(0.52,0.83)],metal,Vector3.ZERO,10)
	GEO.cylinder(node,0.47,0.075,ember,Vector3(0,0.77,0),10)
	for i in 6:
		var a:=TAU*i/6.0
		var p:=Vector3(cos(a)*0.54,0.77,sin(a)*0.54)
		limb(node,p,p+Vector3(cos(a)*0.06,0.39,sin(a)*0.06),0.075,m.iron,0.025)
	for j in 3:
		var p:=Vector3((j-1)*0.20,0.85,sin(j*2.4)*0.20)
		GEO.cylinder(node,0.13,0.34+0.13*j,ember,p+Vector3.UP*0.12,5,0.008).rotation.z=0.12*j
	GEO.batch_visuals(node)
	var label:=Label3D.new()
	label.text=KILN.FAMILIES[family].to_upper()+" KILN"
	label.font_size=28;label.pixel_size=0.012;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=Vector3(0,1.56,0);label.modulate=KILN.COLORS[family].lightened(0.30);node.add_child(label)
	return node

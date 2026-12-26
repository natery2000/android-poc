extends RefCounted
# All spell art is original geometry, one unlit mesh per effect. No dynamic
# lights, physics, particles, real-time shadows, or simulation RNG changes.
static var projectile_cache:Dictionary={}
const LIGHT=preload("res://art/shaders/spell_light.gdshader")
const COLORS:={"arc":Color("#e4cba3"),"maul":Color("#d1a779"),"rime":Color("#75cbff"),"cinder":Color("#ff752b"),"fault":Color("#f3b264"),"censer":Color("#ed8962"),"storm":Color("#eddfa3"),"lance":Color("#ff7929"),"barbs":Color("#a9cb90"),"gloam":Color("#bb78ed"),"stormglass":Color("#75c6f5"),"kilnspite":Color("#ff9b43"),"dash":Color("#918ede"),"tonic":Color("#8ae0ae")}
static func builder()->SurfaceTool:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s

static func tri(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,ca:Color,cb:Color,cc:Color)->void:
	for pair in [[a,ca],[b,cb],[c,cc]]:
		s.set_color(pair[1]); s.set_uv(Vector2(pair[0].x,pair[0].z)); s.add_vertex(pair[0])

static func alpha(c:Color,v:float)->Color:
	return Color(c.r,c.g,c.b,v)

static func quad(s:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,outer:Color)->void:
	tri(s,a,b,c,col,col,outer)
	tri(s,a,c,d,col,outer,outer)

static func radial(a:float,r:float,y:=0.0)->Vector3:
	return Vector3(cos(a)*r,y,sin(a)*r)

static func ribbon(s:SurfaceTool,a:Vector3,b:Vector3,width:float,col:Color)->void:
	var across:=Vector3(-(b.z-a.z),0,b.x-a.x).normalized()*width
	if across.length_squared()<0.001: across=Vector3.RIGHT*width
	quad(s,a,b,b+across,a+across,col,alpha(col,0))
	quad(s,b,a,a-across,b-across,col,alpha(col,0))

static func band(s:SurfaceTool,r:float,w:float,col:Color,start:=0.0,angle:=TAU,segments:=36,y:=0.0)->void:
	for i in segments:
		var a:=start+angle*i/segments
		var b:=start+angle*(i+1)/segments
		quad(s,radial(a,r,y),radial(b,r,y),radial(b,r+w,y),radial(a,r+w,y),col,alpha(col,0))
		quad(s,radial(b,r,y),radial(a,r,y),radial(a,maxf(0,r-w),y),radial(b,maxf(0,r-w),y),col,alpha(col,0))

static func spark(s:SurfaceTool,at:Vector3,d:Vector3,length:float,width:float,c:Color)->void:
	var side:=Vector3(-d.z,0,d.x).normalized()*width
	tri(s,at-side,at+side,at+d*length,alpha(c,0.84),alpha(c,0.84),alpha(c,0))
	tri(s,at-Vector3.UP*width,at+Vector3.UP*width,at+d*length,alpha(c,0.76),alpha(c,0.76),alpha(c,0))

static func mesh(parent:Node3D,s:SurfaceTool,pos:Vector3,flicker:=0.0)->MeshInstance3D:
	var fx:=MeshInstance3D.new()
	fx.mesh=s.commit()
	var mat:=ShaderMaterial.new();mat.shader=LIGHT;mat.set_shader_parameter("flicker",flicker)
	fx.material_override=mat
	fx.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.position=pos
	parent.add_child(fx)
	return fx

static func expire(fx:MeshInstance3D,seconds:float,from_scale:=Vector3.ONE,to_scale:=Vector3.ONE)->void:
	fx.scale=from_scale
	var tween:=fx.create_tween().set_parallel(true)
	tween.tween_property(fx,"scale",to_scale,seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var material:=fx.material_override as ShaderMaterial
	tween.tween_method(func(value:float): material.set_shader_parameter("fade",value),1.0,0.0,seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(fx.queue_free)

static func pulse(parent:Node3D,pos:Vector3,r:float,color:Color)->MeshInstance3D:
	var s:=builder()
	band(s,r*0.90,r*0.11,alpha(color,0.65))
	band(s,r*0.98,r*0.025,alpha(color.lightened(0.4),0.9))
	for i in 12:
		var a:=TAU*i/12.0
		spark(s,radial(a,r*0.60,0.14),radial(a,1,0.25),r*0.33,0.07,alpha(color,0.8))
	var fx:=mesh(parent,s,Vector3(pos.x,0.14,pos.z))
	expire(fx,0.36,Vector3(0.4,1,0.4),Vector3.ONE)
	return fx

static func area(parent:Node3D,pos:Vector3,id:String,r:float,direction:Vector3)->MeshInstance3D:
	var s:=builder()
	var c:Color=COLORS.get(id,Color("#dac1a0"))
	var pale:=c.lightened(0.58)
	var angle:=atan2(direction.z,direction.x)
	if id=="arc":
		# Directional swept steel crescent: actual hit sector, not a full circle.
		band(s,r*0.79,r*0.22,alpha(c,0.52),angle-1.66,3.32,28,0.62)
		band(s,r*0.96,r*0.045,alpha(pale,0.95),angle-1.65,3.30,30,0.75)
		for i in 9:
			var a:=angle-1.5+i*0.375
			spark(s,radial(a,r*0.62,0.72),radial(a+0.4,1.0,0.2),r*0.40,0.09,c)
	elif id=="maul":
		band(s,r*0.93,r*0.07,alpha(pale,0.86))
		for i in 13:
			var a:=TAU*i/13
			var p:=radial(a,0.1,0.015)
			for j in 3:
				var q:=radial(a+sin(i*1.65+j*2.5)*0.15,r*(j+1)*0.32,0.025)
				ribbon(s,p,q,0.12*(1.0-j*0.25),alpha(c,0.8))
				p=q
			spark(s,radial(a,r*0.68,0.12),radial(a,0.7,0.9),0.7,0.14,pale)
	elif id=="rime":
		band(s,r*0.86,r*0.14,alpha(c,0.42))
		for i in 18:
			var a:=TAU*i/18
			var base:=radial(a,r*(0.35+0.33*fmod(i*0.618,1.0)),0.05)
			var tip:=base+radial(a,0.6+0.3*sin(i*2.0),0.85+0.36*sin(i*1.55))
			var side:=radial(a+PI/2,0.13)
			tri(s,base-side,base+side,tip,alpha(c,0.26),alpha(c,0.64),alpha(pale,0.94))
			tri(s,base,base+Vector3.UP*0.18,tip,alpha(pale,0.9),alpha(c,0.75),alpha(pale,0.65))
			ribbon(s,radial(a,r*0.08),radial(a,r*0.96),0.095,alpha(c,0.63))
	elif id=="cinder" or id=="censer":
		band(s,r*0.86,r*0.17,alpha(c,0.64))
		band(s,r*0.69,r*0.045,alpha(pale,0.55))
		for i in 20:
			var a:=TAU*i/20
			var foot:=radial(a,r*0.73,0.02)
			var twist:=radial(a+0.26,r*0.89,0.65+0.5*fmod(i*0.618,1.0))
			var side:=radial(a+PI/2,0.18)
			tri(s,foot-side,foot+side,twist,alpha(c,0.7),alpha(pale,0.86),alpha(c,0))
			spark(s,radial(a,r*0.66,0.17),radial(a+0.5,0.8,1.0),r*0.38,0.065,pale)
	else: return pulse(parent,pos,r,c)
	var fx:=mesh(parent,s,Vector3(pos.x,0.12,pos.z),0.4 if id in ["cinder","censer"] else 0.0)
	expire(fx,0.42 if id=="arc" else 0.50,Vector3(0.62,0.75,0.62),Vector3.ONE)
	return fx

static func projectile(parent:Node3D,id:String)->MeshInstance3D:
	if projectile_cache.has(id):
		var fx:=MeshInstance3D.new()
		fx.mesh=projectile_cache[id].mesh
		fx.material_override=projectile_cache[id].material
		fx.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(fx)
		return fx
	var s:=builder()
	var c:Color=COLORS.get(id,Color("#f2b15d"))
	var pale:=c.lightened(0.78)
	if id=="stormglass":
		# A jagged aurora mote and long forked tail, not a glowing sphere.
		for j in 3:
			var a:=TAU*j/3
			var p:=radial(a,0.15,0.01)
			ribbon(s,p,Vector3(sin(j*2.6)*0.21,0.08*j,0.75),0.12,alpha(c,0.75))
		band(s,0.10,0.20,alpha(pale,0.8),0,TAU,12)
		spark(s,Vector3(0,0,-0.12),Vector3(0,0,1),0.65,0.16,pale)
	elif id=="gloam":
		for j in 3:
			band(s,0.14+j*0.075,0.055,alpha(c,0.62),j*1.3,TAU*0.77,18,0.03*j)
		spark(s,Vector3.ZERO,Vector3(0,0,1),0.8,0.24,c)
	elif id=="barbs":
		spark(s,Vector3(0,0,0.55),Vector3(0,0,-1),0.78,0.11,c)
		for j in [-1,1]: ribbon(s,Vector3(0,0,-0.16),Vector3(j*0.21,0,0.30),0.065,alpha(pale,0.9))
	else:
		var len:=1.22 if id=="lance" else 0.95
		var width:=0.22 if id=="lance" else 0.105
		spark(s,Vector3(0,0,-0.20),Vector3(0,0,1),len,width,c)
		spark(s,Vector3(0,0,-0.18),Vector3(0,0,1),len*0.62,width*0.38,pale)
		for j in [-1,1]:
			ribbon(s,Vector3(0,0,0.02),Vector3(j*width*0.8,0.08,0.7),width*0.6,alpha(c,0.6))
		if id=="kilnspite":
			tri(s,Vector3(-0.09,0,0.16),Vector3(0.09,0,0.16),Vector3(0,0,-0.30),alpha(c,0.95),alpha(pale,0.9),pale)
	var fx:=mesh(parent,s,Vector3.ZERO,0.75 if id in ["stormglass","lance","kilnspite"] else 0.0)
	projectile_cache[id]={"mesh":fx.mesh,"material":fx.material_override}
	return fx

static func beam(parent:Node3D,a:Vector3,b:Vector3)->MeshInstance3D:
	var s:=builder()
	var d:=b-a
	var side:=Vector3(-d.z,0,d.x).normalized()
	var c:=Color("#e6b957")
	var pale:=Color("#fff7d0")
	var start:=Vector3(0,1.0,0)
	var count:=clampi(ceili(d.length()*3),4,24)
	var prev:=start
	for i in range(1,count+1):
		var t:=float(i)/count
		var at:=start+d*t+side*sin(i*7.39)*0.32*sin(t*PI)+Vector3.UP*sin(i*3.4)*0.29*sin(t*PI)
		ribbon(s,prev,at,0.24,alpha(c,0.62))
		ribbon(s,prev,at,0.060,alpha(pale,0.98))
		if i%4==2: ribbon(s,at,at+side*0.43+d.normalized()*0.30,0.055,alpha(c,0.72))
		prev=at
	var fx:=mesh(parent,s,a,0.8)
	expire(fx,0.24)
	return fx

static func fissure(parent:Node3D,a:Vector3,b:Vector3,width:float)->MeshInstance3D:
	var s:=builder()
	var d:=b-a
	var side:=Vector3(-d.z,0,d.x).normalized()
	var c:=Color("#f19346")
	var count:=maxi(2,ceili(d.length()/0.55))
	var prev:=Vector3.ZERO
	for i in range(1,count+1):
		var at:=d*float(i)/count+side*sin(float(i)*2.6)*width*0.24
		ribbon(s,prev,at,width*0.62,alpha(c,0.42))
		ribbon(s,prev,at,0.09,Color("#ffe3a1"))
		if i%2==0:
			var branch:=at+side*width*(1 if i%4==0 else -1)
			ribbon(s,at,branch+0.17*d.normalized(),0.14,alpha(c,0.85))
			spark(s,at,Vector3.UP+side*0.2,0.7,0.1,c)
		prev=at
	var fx:=mesh(parent,s,a+Vector3(0,0.065,0))
	expire(fx,0.47)
	return fx

static func field(parent:Node3D,r:float)->MeshInstance3D:
	var s:=builder()
	var c:=Color("#e49a65")
	band(s,r*0.97,0.12,alpha(c,0.85))
	band(s,r*0.74,0.07,alpha(c,0.60))
	for i in 8:
		var a:=TAU*i/8
		ribbon(s,radial(a,r*0.78),radial(a+0.22,r*0.94),0.07,alpha(c,0.83))
		ribbon(s,radial(a,r*0.78),radial(a-0.22,r*0.94),0.07,alpha(c,0.83))
		ribbon(s,radial(a,r*0.38),radial(a+0.7,r*0.74),0.06,alpha(c,0.48))
	return mesh(parent,s,Vector3(0,0.02,0),0.30)

static func impact(parent:Node3D,pos:Vector3,id:String)->MeshInstance3D:
	var s:=builder()
	var c:Color=COLORS.get(id,Color("#dfc7a6"))
	for i in 7:
		var a:=TAU*i/7.0
		spark(s,radial(a,0.07,0.2),radial(a,0.65,0.45),0.80,0.06,c.lightened(0.4))
	var fx:=mesh(parent,s,pos+Vector3(0,0.62,0))
	expire(fx,0.20,Vector3(0.4,0.4,0.4),Vector3.ONE)
	return fx

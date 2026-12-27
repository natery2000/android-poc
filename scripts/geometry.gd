extends RefCounted

static var _bevel_mesh:ArrayMesh
static var _surface_normals:Dictionary={}

static func material(color: Color, emission := 0.0, metallic := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.76
	mat.metallic = metallic
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	return mat

static func instance(parent: Node3D, shape: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = shape
	item.material_override = mat
	item.position = pos
	item.rotation = rot
	parent.add_child(item)
	return item

static func box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3, solid := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var item := instance(parent, shape, mat, pos, rot)
	if solid:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = size
		collision.shape = bounds
		body.add_child(collision)
		item.add_child(body)
	return item

static func cylinder(parent: Node3D, radius: float, height: float, mat: Material, pos: Vector3, segments := 12, top_radius := -1.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius if top_radius < 0.0 else top_radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = maxi(segments,16 if radius>=0.12 else 10)
	shape.rings = 1
	return instance(parent, shape, mat, pos)

static func sphere(parent: Node3D, radius: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 24 if radius>=0.15 else 16
	shape.rings = 12 if radius>=0.15 else 8
	return instance(parent, shape, mat, pos)

static func textured(color:Color,texture:Texture2D,scale:=1.0,metallic:=0.0)->StandardMaterial3D:
	var mat:=material(color,0.0,metallic)
	mat.albedo_texture=texture
	mat.uv1_scale=Vector3(scale,scale,scale)
	mat.roughness=0.84
	# Shared inexpensive fine normal detail instead of a flat albedo surface.
	var key: String=texture.resource_path.get_file()
	if key not in _surface_normals:
		var noise:=FastNoiseLite.new()
		noise.seed=key.hash()
		noise.frequency=0.14 if "iron" in key else 0.075
		noise.fractal_octaves=3
		var detail:=NoiseTexture2D.new()
		detail.width=128;detail.height=128;detail.seamless=true
		detail.noise=noise;detail.as_normal_map=true;detail.bump_strength=2.8 if "iron" in key else 5.0
		_surface_normals[key]=detail
	mat.normal_enabled=true
	mat.normal_texture=_surface_normals[key]
	mat.normal_scale=0.48 if "iron" in key else 0.66
	return mat

# A small hand-shaped chamfered slate with planar top UV and faceted edges.
# Reused by all courtyard flagstones as one MultiMesh.
static func flagstone_mesh()->ArrayMesh:
	var corners: Array[Vector2]=[Vector2(-0.49,-0.35),Vector2(-0.36,-0.48),Vector2(0.39,-0.47),Vector2(0.50,-0.33),Vector2(0.48,0.36),Vector2(0.34,0.49),Vector2(-0.36,0.47),Vector2(-0.50,0.31)]
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var j:=(i+1)%8
		var a:=corners[i]*0.90
		var b:=corners[j]*0.90
		for point in [Vector2.ZERO,a,b]:
			surface.set_normal(Vector3.UP)
			surface.set_uv(point+Vector2(0.5,0.5))
			surface.add_vertex(Vector3(point.x,0.055,point.y))
		var edge_normal:=Vector3((a.x+b.x),0.60,(a.y+b.y)).normalized()
		var verts:Array[Vector3]=[Vector3(a.x,0.055,a.y),Vector3(corners[i].x,0.006,corners[i].y),Vector3(corners[j].x,0.006,corners[j].y),Vector3(b.x,0.055,b.y)]
		for index in [0,1,2,0,2,3]:
			var v:=verts[index]
			surface.set_normal(edge_normal)
			surface.set_uv(Vector2(v.x+0.5,v.z+0.5))
			surface.add_vertex(v)
	surface.generate_tangents()
	return surface.commit()

# Draped cloak / hanging banner, deliberately asymmetrical hem. Both faces render.
static func cloth_panel(parent:Node3D,mat:StandardMaterial3D,pos:Vector3,width:float,height:float,lean:=0.22)->MeshInstance3D:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v:Array[Vector3]=[Vector3(-width*0.38,height*0.50,0),Vector3(width*0.38,height*0.50,0),Vector3(width*0.50,-height*0.44,lean),Vector3(width*0.20,-height*0.36,lean*1.15),Vector3(0,-height*0.51,lean),Vector3(-width*0.50,-height*0.43,lean*0.9)]
	var middle:=Vector3(0,0,lean*0.24)
	for i in v.size():
		for point in [middle,v[i],v[(i+1)%v.size()]]:
			surface.set_normal(Vector3(0,0,1))
			surface.set_uv(Vector2(point.x/width+0.5,0.5-point.y/height))
			surface.add_vertex(point)
	var two_sided:=mat.duplicate() as StandardMaterial3D
	two_sided.cull_mode=BaseMaterial3D.CULL_DISABLED
	return instance(parent,surface.commit(),two_sided,pos)

# Bake stationary child meshes into material groups. Keep animated subtrees,
# collision-containing meshes and non-mesh nodes untouched.
static func batch_visuals(parent:Node3D)->void:
	var groups:Dictionary={}
	for child in parent.get_children():
		if not child is MeshInstance3D or child.get_child_count()!=0 or child.mesh==null: continue
		if child.material_override==null or child.mesh.get_surface_count()!=1: continue
		var key:=str(child.material_override.get_instance_id())+":"+str(child.cast_shadow)
		if not groups.has(key): groups[key]=[]
		groups[key].append(child)
	for group in groups.values():
		if group.size()<2: continue
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var mat:Material=group[0].material_override
		var shadow:int=group[0].cast_shadow
		for part in group:
			surface.append_from(part.mesh,0,part.transform)
		var merged:=instance(parent,surface.commit(),mat,Vector3.ZERO)
		merged.cast_shadow=shadow
		for part in group:
			parent.remove_child(part)
			part.queue_free()


# Rounded ashlar and prop geometry. Six gridded surfaces projected onto a
# bevelled box make real corner highlights instead of razor-sharp cubes.
static func rounded_block(parent:Node3D,dimensions:Vector3,mat:Material,pos:Vector3,rot:=Vector3.ZERO)->MeshInstance3D:
	if _bevel_mesh==null:
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var grid:=[-0.5,-0.39,0.39,0.5]
		for normal in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
			var n:Vector3=normal
			var u:=Vector3.UP.cross(n).normalized() if absf(n.y)<0.5 else Vector3.RIGHT
			var v:=n.cross(u)
			for row in 3:
				for col in 3:
					for corner in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
						var a:float=grid[col+corner.x];var b:float=grid[row+corner.y]
						var p:=n*0.5+u*a+v*b
						var core:=p.clamp(Vector3.ONE*-0.39,Vector3.ONE*0.39)
						var outward:Vector3=(p-core).normalized()
						surface.set_normal(outward)
						surface.set_uv(Vector2(a+0.5,b+0.5))
						surface.add_vertex(core+outward*0.11)
		surface.generate_tangents()
		_bevel_mesh=surface.commit()
	var item:=instance(parent,_bevel_mesh,mat,pos,rot)
	item.scale=dimensions
	return item

# Rounded profile with analytic outward normals. A continuous surface with
# interpolated rings avoids the polygonal helmet/limb silhouettes and seams
# caused by building each face as a separate hard-shaded triangle.
static func profile_mesh(parent:Node3D,rings:Array,mat:Material,pos:Vector3,segments:=12,depth_scale:=1.0)->MeshInstance3D:
	var profile:Array[Vector2]=[]
	for j in range(rings.size()-1):
		var a:Vector2=rings[j];var b:Vector2=rings[j+1]
		profile.append(a)
		if b.y-a.y>0.06 and segments>=12:
			var prev:Vector2=rings[maxi(0,j-1)]
			var next:Vector2=rings[mini(rings.size()-1,j+2)]
			var middle:=a.cubic_interpolate(b,prev,next,0.5)
			middle.x=clampf(middle.x,minf(a.x,b.x),maxf(a.x,b.x))
			middle.y=(a.y+b.y)*0.5
			profile.append(middle)
	profile.append(rings[-1])
	segments=maxi(18,segments)
	var normal_slopes:Array[float]=[]
	for j in profile.size():
		var prev:Vector2=profile[maxi(0,j-1)]
		var next:Vector2=profile[mini(profile.size()-1,j+1)]
		normal_slopes.append(clampf((next.x-prev.x)/maxf(0.001,next.y-prev.y),-12.0,12.0))
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(profile.size()-1):
		for i in segments:
			for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var row:int=j+corner.y
				var u:=float(i+corner.x)/segments
				var angle:=TAU*u
				var ring:Vector2=profile[row]
				surface.set_normal(Vector3(cos(angle),-normal_slopes[row],sin(angle)/depth_scale).normalized())
				surface.set_uv(Vector2(u,ring.y))
				surface.add_vertex(Vector3(cos(angle)*ring.x,ring.y,sin(angle)*ring.x*depth_scale))
	surface.generate_tangents()
	return instance(parent,surface.commit(),mat,pos)

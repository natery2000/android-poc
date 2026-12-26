extends RefCounted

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
	shape.radial_segments = segments
	shape.rings = 1
	return instance(parent, shape, mat, pos)

static func sphere(parent: Node3D, radius: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 12
	shape.rings = 6
	return instance(parent, shape, mat, pos)

static func textured(color:Color,texture:Texture2D,scale:=1.0,metallic:=0.0)->StandardMaterial3D:
	var mat:=material(color,0.0,metallic)
	mat.albedo_texture=texture
	mat.uv1_scale=Vector3(scale,scale,scale)
	mat.roughness=0.92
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


# Profiled metal/leather forms: rings are independently shaped to create
# tapered silhouettes rather than the cylinders of the first prototype.
static func profile_mesh(parent:Node3D,rings:Array,mat:Material,pos:Vector3,segments:=12,depth_scale:=1.0)->MeshInstance3D:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(rings.size()-1):
		for i in segments:
			var a:=TAU*float(i)/segments
			var b:=TAU*float(i+1)/segments
			var vertices:Array[Vector3]=[
				Vector3(cos(a)*float(rings[j].x),float(rings[j].y),sin(a)*float(rings[j].x)*depth_scale),
				Vector3(cos(b)*float(rings[j].x),float(rings[j].y),sin(b)*float(rings[j].x)*depth_scale),
				Vector3(cos(b)*float(rings[j+1].x),float(rings[j+1].y),sin(b)*float(rings[j+1].x)*depth_scale),
				Vector3(cos(a)*float(rings[j+1].x),float(rings[j+1].y),sin(a)*float(rings[j+1].x)*depth_scale)]
			for index in [0,2,1,0,3,2]:
				var v:=vertices[index]
				surface.set_uv(Vector2(atan2(v.z,v.x)/TAU+0.5,v.y))
				surface.add_vertex(v)
	surface.generate_normals()
	return instance(parent,surface.commit(),mat,pos)

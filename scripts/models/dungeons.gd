extends RefCounted
# Deterministic expedition geometry, separate from difficulty and rewards.
# Architectural maps use rectangular rooms; natural terrain uses continuous contours.
const TILE:=2.0
const SPACING:=7
const STEP:=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const GRID_SIZE:=5
const START_ROOM:=Vector2i(2,4)
const ROUTES:=[
	{"name":"Charted","desc":"Standard enemy strength; normal rewards.","health":1.0,"damage":1.0,"speed":1.0,"loot":1.0,"xp":1.0,"level":0,"elites":0,"pack":0},
	{"name":"Forsaken","desc":"+25% enemy life, +15% damage, more elites. +35% loot, +20% XP.","health":1.25,"damage":1.15,"speed":1.0,"loot":1.35,"xp":1.20,"level":0,"elites":2,"pack":1},
	{"name":"Accursed","desc":"+55% enemy life, +30% damage, +12% speed, dense elite packs. +75% loot, +40% XP.","health":1.55,"damage":1.30,"speed":1.12,"loot":1.75,"xp":1.40,"level":0,"elites":4,"pack":2},
]
const BIOMES:=[
	{"id":"ossuary","name":"The Sunken Ossuary","floor":"#4f5351","stone":"#575951","accent":"#7a9e89","enemy":"warden","boss":"ossuary","styles":[0,2]},
	{"id":"cloister","name":"The Hollow Cloister","floor":"#62634d","stone":"#646452","accent":"#a3a681","enemy":"marksman","boss":"cloister","styles":[-1,0]},
	{"id":"forge","name":"The Ashen Bastion","floor":"#53443e","stone":"#65514b","accent":"#dc9861","enemy":"brute","boss":"forge","styles":[-1]},
	{"id":"fen","name":"The Drowned Fen","floor":"#566452","stone":"#4d5749","accent":"#8eaf75","enemy":"stalker","boss":"ossuary","styles":[1]},
	{"id":"sanctuary","name":"The Broken Sanctuary","floor":"#6b6255","stone":"#65635b","accent":"#c3b395","enemy":"warden","boss":"cloister","styles":[0,2]},
	{"id":"frost","name":"The Frostbitten Ruins","floor":"#607079","stone":"#47585b","accent":"#a1c6d4","enemy":"caster","boss":"forge","styles":[1,2]},
	{"id":"keep","name":"The Ironhold Keep","floor":"#5c5b54","stone":"#555a59","accent":"#9d654c","enemy":"marksman","boss":"castellan","styles":[-1]},
	{"id":"causeway","name":"The Saltbound Causeway","floor":"#777568","stone":"#62645d","accent":"#b3a98a","enemy":"marksman","boss":"castellan","styles":[3]},
	{"id":"ravine","name":"The Mourning Ravine","floor":"#464d42","stone":"#484e42","accent":"#a9a782","enemy":"stalker","boss":"ossuary","styles":[4]},
]

# Separate seed stream; unrelated art/layout RNG cannot alter league cadence.
static func league_flags(seed_value:int,_depth:int,expedition:int)->Dictionary:
	var r:=RandomNumberGenerator.new()
	r.seed=seed_for(seed_value,expedition)+183179
	return {"oath":r.randf()<0.35,"hunt":r.randf()<0.45,"gravefault":r.randf()<0.35,"loom":r.randf()<0.40,"kiln":expedition==1 or r.randf()<0.50,"procession":true}

static func seed_for(seed_value:int,expedition:int)->int:
	# Same stream as the original first T1 map; subsequent layouts depend
	# exclusively on the character seed and expedition counter, never tier.
	return seed_value+3907+expedition*8191

static func map_theme(seed_value:int,expedition:int)->Dictionary:
	if expedition==1:
		return {"biome":BIOMES[0],"style":-1,"layout_style":"Entry crypt"}
	var r:=RandomNumberGenerator.new()
	r.seed=seed_for(seed_value,expedition)+355063
	var biome:Dictionary=BIOMES[r.randi_range(0,BIOMES.size()-1)]
	var options:Array=biome.styles
	var style:int=options[r.randi_range(0,options.size()-1)]
	var label:="Fortified halls" if biome.id in ["keep","forge"] else "Cloister courts"
	if style>=0: label=["Staggered ruins","Winding caverns","Splayed halls","Linear causeway","Linear ravine"][style]
	return {"biome":biome,"style":style,"layout_style":label}

static func world_pos(tile:Vector2i)->Vector3:
	return Vector3(tile.x*TILE,0.15,tile.y*TILE)

static func tile_at(pos:Vector3)->Vector2i:
	return Vector2i(roundi(pos.x/TILE),roundi(pos.z/TILE))

static func center(room:Vector2i)->Vector2i:
	return room*SPACING-Vector2i(14,14)

static func route_def(route:int)->Dictionary:
	return ROUTES[clampi(route,0,2)].duplicate()

# The entry crypt and constructed interiors may use cardinal adjacency;
# more organic terrain uses staggered adjacency and curved geometry.
static func neighbors(room:Vector2i,curved:bool)->Array[Vector2i]:
	var result:Array[Vector2i]=[]
	for step in STEP: result.append(room+step)
	if curved:
		var dx:=1 if room.y%2==1 else -1
		result.append(room+Vector2i(dx,-1))
		result.append(room+Vector2i(dx,1))
	return result.filter(func(r): return r.x>=0 and r.x<GRID_SIZE and r.y>=0 and r.y<GRID_SIZE)

static func _site(room:Vector2i,style:int,rng:RandomNumberGenerator)->Vector2:
	var p:=Vector2((room.x-2.0)*12.8+(float(room.y%2)-0.5)*6.4,(room.y-2.0)*13.4)
	# Three composition families, not just swapped textures: offset precincts,
	# winding ravines, and a splayed network with diagonal streets.
	if style==1: p.x+=sin(float(room.y)*1.65)*1.8; p.y+=sin(float(room.x)*1.55)*1.05
	elif style==2: p.x+=float(room.y-1)*1.0*(float(room.x)-1.5); p.y+=cos(float(room.x)*1.3)*1.55
	p+=Vector2(rng.randf_range(-0.65,0.65),rng.randf_range(-0.65,0.65))
	return p

static func _room_outline(p:Vector2,shape:int,special:bool,style:int,rng:RandomNumberGenerator)->PackedVector2Array:
	var vertices:=PackedVector2Array()
	var segments:=12 if style==1 else (10 if special else (8 if style==2 else 12))
	var radii:=Vector2(5.05,5.15) if special else Vector2(4.65+rng.randf_range(-0.2,0.3),4.75+rng.randf_range(-0.2,0.3))
	if not special and shape==1: radii=Vector2(5.35,4.2)
	elif not special and shape==2: radii=Vector2(4.2,5.3)
	var rotation:=rng.randf_range(-0.7,0.7)
	for i in segments:
		var a:=TAU*float(i)/segments
		var irregular:=1.0 if special else rng.randf_range(0.85,1.12)
		if shape==3 and not special and i%3==0: irregular*=0.83
		if shape==4 and not special and i%4==0: irregular*=1.08
		vertices.append(p+(Vector2(cos(a),sin(a))*radii*irregular).rotated(rotation))
	return vertices

static func _corridor(a:Vector2,b:Vector2,bend:float)->PackedVector2Array:
	var points:=PackedVector2Array()
	var normal:=(b-a).normalized().orthogonal()
	for i in 7:
		var t:=float(i)/6.0
		points.append(a.lerp(b,t)+normal*sin(t*TAU)*bend)
	return points

static func _strip(points:PackedVector2Array,half_width:float)->PackedVector2Array:
	var left:=PackedVector2Array();var right:=PackedVector2Array()
	for i in points.size():
		var tangent:=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var normal:=tangent.orthogonal()*half_width
		left.append(points[i]+normal)
		right.append(points[i]-normal)
	right.reverse()
	left.append_array(right)
	return left

static func _merge(a:PackedVector2Array,b:PackedVector2Array)->PackedVector2Array:
	if a.is_empty(): return b
	var merged:=Geometry2D.merge_polygons(a,b)
	# A valid tree of rooms has a single outside contour and no interior holes.
	if merged.size()==1: return merged[0]
	return PackedVector2Array()

static func _fault_chain(rooms:Array,edges:Array)->Array:
	var eligible:=rooms.filter(func(r): return r!=START_ROOM)
	# Pick a genuine consecutive three-room path entirely outside the entry.
	var candidates:Array=[]
	for middle in eligible:
		var adjacent:Array=[]
		for edge in edges:
			if middle in edge:
				var other:Vector2i=edge[1] if edge[0]==middle else edge[0]
				if other in eligible: adjacent.append(other)
		for a in range(adjacent.size()):
			for b in range(a+1,adjacent.size()): candidates.append([adjacent[a],middle,adjacent[b]])
	return candidates

static func _edge_key(a:Vector2i,b:Vector2i)->String:
	return str(a)+":"+str(b)

static func _position(v:Vector2,y:=0.15)->Vector3:
	return Vector3(v.x,y,v.y)

static func _snap_site(point:Vector2,tiles:Dictionary)->Vector2:
	var cell:=tile_at(_position(point))
	if tiles.has(cell): return point
	var best:=point;var dist:=INF
	for dx in range(-2,3):
		for dz in range(-2,3):
			var test:=cell+Vector2i(dx,dz)
			if not tiles.has(test): continue
			var at:=Vector2(test.x*TILE,test.y*TILE)
			var length:=at.distance_squared_to(point)
			if length<dist: best=at;dist=length
	return best

static func _fault_channel(a:Vector2i,b:Vector2i,paths:Dictionary,sites:Dictionary)->PackedVector3Array:
	var path:PackedVector2Array=paths.get(_edge_key(a,b),PackedVector2Array())
	if path.is_empty():
		path=paths.get(_edge_key(b,a),PackedVector2Array()).duplicate()
		path.reverse()
	if path.is_empty(): path=_corridor(sites[a],sites[b],0.5)
	var result:=PackedVector3Array()
	# Subdivide the real walkable corridor centerline and draw a crooked vein.
	for i in range(path.size()-1):
		var from:=path[i];var to:=path[i+1]
		var steps:=maxi(1,ceili(from.distance_to(to)/0.65))
		var normal:=(to-from).normalized().orthogonal()
		for k in steps:
			var t:=float(k)/steps
			var wiggle:=sin(float(result.size())*1.55)*0.33 if not result.is_empty() else 0.0
			result.append(_position(from.lerp(to,t)+normal*wiggle,0.045))
	result.append(_position(path[-1],0.045))
	return result

static func _bake_geometry(rooms:Array,edges:Array,shapes:Dictionary,special:Array,style:int,rng:RandomNumberGenerator)->Dictionary:
	var sites:Dictionary={}
	var polygons:Dictionary={}
	var paths:Dictionary={}
	for room in rooms:
		sites[room]=_site(room,style,rng)
		polygons[room]=_room_outline(sites[room],shapes[room],room in special,style,rng)
	var polygon:PackedVector2Array=polygons[rooms[0]]
	for edge in edges:
		var a:Vector2i=edge[0];var b:Vector2i=edge[1]
		var terminal:bool=b==rooms[-1] or b==rooms[-2]
		var bend:=0.0 if terminal else rng.randf_range(0.65,1.75)*(1 if rng.randf()<0.5 else -1)
		if style==1 and not terminal: bend*=1.28
		var path:=_corridor(sites[a],sites[b],bend)
		paths[_edge_key(a,b)]=path
		polygon=_merge(polygon,_strip(path,2.5))
		if polygon.is_empty(): return {}
		polygon=_merge(polygon,polygons[b])
		if polygon.is_empty(): return {}
	if Geometry2D.triangulate_polygon(polygon).is_empty(): return {}
	# The terminal passage must stay narrow enough for the rotated exit bar
	# to span its entire width, even if a neighboring footprint is close.
	var boss_pos:Vector2=sites[rooms[-2]]
	var exit_pos:Vector2=sites[rooms[-1]]
	var mid:=boss_pos.lerp(exit_pos,0.5)
	var normal:=(exit_pos-boss_pos).normalized().orthogonal()
	for side in [-1.0,1.0]:
		if Geometry2D.is_point_in_polygon(mid+normal*2.94*side,polygon): return {}
	return _raster_geometry(rooms,sites,polygon,paths)

# Two actual through-routes with a single connected contour, not a
# rectangular room graph painted with a different biome.
static func _bake_linear(rooms:Array,style:int,rng:RandomNumberGenerator)->Dictionary:
	var sites:Dictionary={}
	var paths:Dictionary={}
	var spine:=PackedVector2Array()
	var width:=PackedFloat32Array()
	var shift:=rng.randf_range(-1.0,1.0)
	var mirror:=1.0 if rng.randf()<0.5 else -1.0
	for i in rooms.size():
		var t:=0.86*float(i)/float(rooms.size()-2) if i<rooms.size()-1 else 1.0
		var x:float=(27.0-54.0*t) if style==3 else (12.0-24.0*t+11.0*sin(t*TAU*1.15))
		var site:=Vector2(x*mirror+shift,34.0-68.0*t)
		sites[rooms[i]]=site
		if i==0:
			spine.append(site+Vector2(0,4.5));width.append(4.6)
		else:
			var prior:Vector2=sites[rooms[i-1]]
			paths[_edge_key(rooms[i-1],rooms[i])]=PackedVector2Array([prior,site])
			spine.append(prior.lerp(site,0.5))
			width.append(2.35 if i==rooms.size()-1 else (5.1+0.6*sin(i*2.2) if style==3 else 4.9+0.9*sin(i*1.8)))
		spine.append(site)
		width.append(5.0 if i>=rooms.size()-2 else (6.4+0.65*sin(i*1.3) if style==3 else 5.9+1.25*sin(i*2.3)))
		if i==rooms.size()-1:
			spine.append(site+(site-Vector2(sites[rooms[i-1]])).normalized()*4.0);width.append(3.5)
	var left:=PackedVector2Array()
	var right:=PackedVector2Array()
	for i in spine.size():
		var tangent:=(spine[mini(i+1,spine.size()-1)]-spine[maxi(i-1,0)]).normalized()
		var across:=tangent.orthogonal()*width[i]
		left.append(spine[i]+across)
		right.append(spine[i]-across)
	right.reverse()
	left.append_array(right)
	if Geometry2D.triangulate_polygon(left).is_empty(): return {}
	return _raster_geometry(rooms,sites,left,paths)

static func _raster_geometry(rooms:Array,sites:Dictionary,polygon:PackedVector2Array,paths:Dictionary)->Dictionary:
	var tiles:Dictionary={}
	var interior:Dictionary={}
	for x in range(-21,22):
		for z in range(-21,22):
			var center:=Vector2(x*TILE,z*TILE)
			if not Geometry2D.is_point_in_polygon(center,polygon): continue
			var tile:=Vector2i(x,z)
			tiles[tile]=true
			var full:=true
			for dx in [-1.08,1.08]:
				for dz in [-1.08,1.08]:
					if not Geometry2D.is_point_in_polygon(center+Vector2(dx,dz),polygon): full=false
			if full: interior[tile]=true
	# Guarantee that cardinal A* sees one connected walkable region.
	var first:=tile_at(_position(sites[rooms[0]]))
	var seen:Dictionary={first:true}
	var frontier:Array[Vector2i]=[first]
	while not frontier.is_empty():
		var cell:Vector2i=frontier.pop_back()
		for step in STEP:
			var next:Vector2i=cell+step
			if tiles.has(next) and not seen.has(next):
				seen[next]=true;frontier.append(next)
	if seen.size()!=tiles.size(): return {}
	return {"sites":sites,"polygon":polygon,"paths":paths,"tiles":tiles,"interior":interior}

static func generate(seed_value:int,depth:int,expedition:int,route:int,force_orthogonal:=false)->Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_for(seed_value,expedition)
	var theme:=map_theme(seed_value,expedition)
	var biome:Dictionary=theme.biome
	var risk:=route_def(route)
	var style:int=theme.style
	var curved:=not force_orthogonal and style>=0
	var linear:=curved and style>=3
	var rooms:Array[Vector2i]=[START_ROOM]
	var edges:Array=[]
	var exit_room:=Vector2i(0 if rng.randi_range(0,1)==0 else 4,0)
	var boss_candidates:=neighbors(exit_room,curved)
	var boss_room:Vector2i=boss_candidates[rng.randi_range(0,boss_candidates.size()-1)]
	var approach:=START_ROOM
	if linear:
		# Labels preserve the existing room/event graph contract; world sites
		# follow the elongated physical contour instead of this label grid.
		var sequence:Array[Vector2i]=[Vector2i(2,4),Vector2i(2,3),Vector2i(1,3),Vector2i(0,3),Vector2i(0,2),Vector2i(1,2),Vector2i(2,2),Vector2i(3,2),Vector2i(4,2),Vector2i(4,1),Vector2i(3,1),Vector2i(2,1),Vector2i(1,1),Vector2i(0,1),Vector2i(0,0),Vector2i(1,0)]
		boss_room=sequence[-2];exit_room=sequence[-1]
		rooms.assign(sequence.slice(0,-2))
		for i in range(1,rooms.size()): edges.append([rooms[i-1],rooms[i]])
		approach=rooms[-1]
	else:
		# Retain an empty starting chamber and guaranteed forward lane.
		for step in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1)]:
			rooms.append(START_ROOM+step)
			edges.append([START_ROOM,START_ROOM+step])
		var target:=12 if expedition==1 else rng.randi_range(15,20)-2
		while rooms.size()<target or not rooms.any(func(room): return boss_room in neighbors(room,curved)):
			var frontier:Array=[]
			for room in rooms:
				if room==START_ROOM: continue
				for next in neighbors(room,curved):
					if next not in rooms and next!=boss_room and next!=exit_room: frontier.append([room,next])
			if frontier.is_empty(): break
			var edge:Array=frontier[rng.randi_range(0,frontier.size()-1)]
			rooms.append(edge[1]);edges.append(edge)
		var distance:Dictionary={START_ROOM:0}
		for edge in edges: distance[edge[1]]=int(distance[edge[0]])+1
		var approach_distance:=-1
		for room in rooms:
			if boss_room in neighbors(room,curved) and int(distance[room])>approach_distance:
				approach=room;approach_distance=int(distance[room])
	var flags:=league_flags(seed_value,depth,expedition)
	var trial_rooms:Array=rooms.filter(func(room): return room!=START_ROOM)
	var fault_rooms:Array=[]
	if flags.gravefault:
		var chains:=_fault_chain(rooms,edges)
		if not chains.is_empty(): fault_rooms=chains[rng.randi_range(0,chains.size()-1)].duplicate()
		if rng.randf()<0.5: fault_rooms.reverse()
	var event_rooms:Array=trial_rooms.filter(func(room): return room not in fault_rooms)
	var oath_room:Vector2i=event_rooms.pop_at(rng.randi_range(0,event_rooms.size()-1))
	var loom_room:Vector2i=event_rooms.pop_at(rng.randi_range(0,event_rooms.size()-1))
	var hunt_rooms:Array=trial_rooms.filter(func(room): return room!=oath_room and room!=loom_room)
	var selected_hunt:Array=[]
	if flags.hunt:
		for i in 3: selected_hunt.append(hunt_rooms.pop_at(rng.randi_range(0,hunt_rooms.size()-1)))
	rooms.append(boss_room);edges.append([approach,boss_room])
	rooms.append(exit_room);edges.append([boss_room,exit_room])
	var special:Array=[START_ROOM,boss_room,exit_room,oath_room,loom_room]+fault_rooms
	var room_shapes:Dictionary={}
	for room in rooms:
		if room in special: room_shapes[room]=0
		elif biome.id=="keep": room_shapes[room]=[0,5,6][rng.randi_range(0,2)]
		else: room_shapes[room]=rng.randi_range(0,4)
	var tiles:Dictionary={}
	var sites:Dictionary={}
	var paths:Dictionary={}
	var polygon:=PackedVector2Array()
	var interior:Dictionary={}
	if curved:
		for attempt in 12:
			var baked:=_bake_linear(rooms,style,rng) if linear else _bake_geometry(rooms,edges,room_shapes,special,style,rng)
			if baked.is_empty(): continue
			sites=baked.sites;polygon=baked.polygon;paths=baked.paths;tiles=baked.tiles;interior=baked.interior
			break
	# Conservative fallback preserves all map progression, even if a future
	# layout generator ever emits an invalid polygon. Rebuild an orthogonal
	# graph rather than rasterizing diagonal graph edges into broken corridors.
	if curved and polygon.is_empty():
		return _fallback(seed_value,depth,expedition,route)
	if not curved:
		for room in rooms:
			var origin:=center(room)
			sites[room]=Vector2(origin.x*TILE,origin.y*TILE)
			var shape:int=room_shapes[room]
			for x in range(-2,3):
				for y in range(-2,3):
					if shape==1 and absi(x)==2 and absi(y)==2: continue
					if shape==2 and (absi(x)==2 and y!=0 or absi(y)==2 and x!=0): continue
					if shape==3 and x==-2 and y in [-2,2] or shape==3 and x==2 and y==-2: continue
					if (shape==4 and absi(y)==2 and absi(x)==2) or (shape==4 and x==2 and y==1): continue
					if shape==5 and absi(y)==2 or shape==6 and absi(x)==2: continue
					tiles[origin+Vector2i(x,y)]=true
		for edge in edges:
			var a:=center(edge[0]);var b:=center(edge[1])
			var direction:=Vector2i(signi(b.x-a.x),signi(b.y-a.y))
			var across:=Vector2i(-direction.y,direction.x)
			for i in range(2,SPACING-1):
				for width in range(-1,2): tiles[a+direction*i+across*width]=true
			paths[_edge_key(edge[0],edge[1])]=_corridor(sites[edge[0]],sites[edge[1]],0.55)
	var spawn:Array[Dictionary]=[]
	var elite_candidates:Array[int]=[]
	for room in rooms:
		if room==START_ROOM or room==exit_room: continue
		var origin:Vector2=sites[room]
		var positions:=[Vector2(0,-2),Vector2(-2,0),Vector2(2,0),Vector2(-2,-2),Vector2(2,-2),Vector2(0,2),Vector2(-2,2),Vector2(2,2)]
		var amount:=4+mini(1,floori(float(depth)/4.0))+int(risk.pack)
		if room==boss_room: amount=2+int(risk.pack)
		for i in amount:
			var typ:String="stalker" if i%3==0 else (biome.enemy if i%3==1 else "caster")
			spawn.append({"pos":_position(_snap_site(origin+positions[i],tiles),0.08),"kind":typ,"elite":false,"boss_style":"","room":room})
			if room!=boss_room: elite_candidates.append(spawn.size()-1)
	var count:=mini(elite_candidates.size(),1+mini(3,floori(float(depth)/4.0))+int(risk.elites))
	for i in count:
		var index:=rng.randi_range(0,elite_candidates.size()-1)
		spawn[elite_candidates[index]].elite=true;elite_candidates.remove_at(index)
	spawn.append({"pos":_position(_snap_site(sites[boss_room]+Vector2(0,2),tiles),0.08),"kind":"guardian","elite":false,"boss_style":biome.boss,"room":boss_room})
	var start:=_position(_snap_site(sites[START_ROOM]+Vector2(0,2),tiles))
	var gate:=_position(sites[exit_room])
	var exit_lock:=_position(Vector2(sites[boss_room]).lerp(sites[exit_room],0.5))
	var exit_dir:Vector2=(Vector2(sites[exit_room])-Vector2(sites[boss_room])).normalized()
	var hunt_positions:Array[Vector3]=[]
	for room in selected_hunt: hunt_positions.append(_position(sites[room]))
	var fault_positions:Array[Vector3]=[]
	var fault_paths:Array=[]
	for i in fault_rooms.size():
		fault_positions.append(_position(sites[fault_rooms[i]]))
		if i>0: fault_paths.append(_fault_channel(fault_rooms[i-1],fault_rooms[i],paths,sites))
	# Dedicated selection RNG: stable family sites irrespective of tier/population.
	var kiln_rng:=RandomNumberGenerator.new()
	kiln_rng.seed=seed_for(seed_value,expedition)+438029
	var kiln_rooms:Array=trial_rooms.filter(func(room): return room!=loom_room and room!=oath_room and room not in fault_rooms and room not in selected_hunt)
	# Dense legacy events may share an ordinary room, but never the entry or guardian.
	var reserve:Array=trial_rooms.filter(func(room): return room not in kiln_rooms)
	var chosen_kilns:Array=[]
	var kiln_positions:Array[Vector3]=[]
	for family in (3 if flags.kiln else 0):
		var pool:=kiln_rooms if not kiln_rooms.is_empty() else reserve
		var room:Vector2i=pool.pop_at(kiln_rng.randi_range(0,pool.size()-1))
		chosen_kilns.append(room)
		kiln_positions.append(_position(sites[room]))
		var leader:=true
		for entry in spawn:
			if entry.room!=room: continue
			entry["kiln_family"]=family
			entry["kiln_leader"]=leader
			if leader: entry.elite=true
			leader=false
	var procession_candidates:Array=trial_rooms.filter(func(room): return room not in chosen_kilns and room!=oath_room and room!=loom_room and room not in fault_rooms and room not in selected_hunt)
	if procession_candidates.is_empty(): procession_candidates=trial_rooms.filter(func(room): return room not in chosen_kilns)
	var procession_room:Vector2i=procession_candidates[kiln_rng.randi_range(0,procession_candidates.size()-1)]
	var result:Dictionary={"procession_room":procession_room,"procession_pos":_position(sites[procession_room]),"kiln_rooms":chosen_kilns,"kiln_positions":kiln_positions,"room_shapes":room_shapes,"room_centers":sites,"geometry":polygon,"interior_tiles":interior,"layout_style":("Connected precinct" if force_orthogonal and style>=0 else theme.layout_style),"edge_paths":paths,"league_flags":flags,"loom_pos":_position(sites[loom_room]),"fault_rooms":fault_rooms,"fault_positions":fault_positions,"fault_paths":fault_paths,"rooms":rooms,"edges":edges,"tiles":tiles,"start":start,"gate":gate,"boss_room":boss_room,"exit_room":exit_room,"exit_lock":exit_lock,"exit_dir":exit_dir,"oath_room":oath_room,"oath_pos":_position(sites[oath_room]),"hunt_positions":hunt_positions,"spawn":spawn,"biome":biome,"risk":risk,"required":ceili(spawn.size()*0.75)}
	if not flags.oath: result.erase("oath_pos")
	if not flags.loom: result.erase("loom_pos")
	return result

static func _fallback(seed_value:int,depth:int,expedition:int,route:int)->Dictionary:
	# Preserve depth, seed and ecology if every continuous bake is invalid.
	return generate(seed_value,depth,expedition,route,true)

static func line_open(tiles:Dictionary,a:Vector3,b:Vector3)->bool:
	if tiles.is_empty(): return true
	var count:=maxi(1,ceili(Vector2(a.x-b.x,a.z-b.z).length()/0.40))
	for i in range(count+1):
		if not tiles.has(tile_at(a.lerp(b,float(i)/count))): return false
	return true

static func navigation(tiles:Dictionary)->AStarGrid2D:
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(-21,-21,43,43)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in range(-21,22):
		for y in range(-21,22):
			var cell:=Vector2i(x,y)
			grid.set_point_solid(cell,not tiles.has(cell))
	return grid

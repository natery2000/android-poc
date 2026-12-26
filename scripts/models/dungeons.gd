extends RefCounted
# Deterministic connected room graph. Rooms and 3-tile-wide corridors use one
# shared occupancy representation for rendering, collision, navigation and LOS.
const TILE:=2.0
const SPACING:=7
const STEP:=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const GRID_SIZE:=4
const START_ROOM:=Vector2i(1,3)
const ROUTES:=[
	{"name":"Charted","desc":"Standard enemy strength; normal rewards.","health":1.0,"damage":1.0,"speed":1.0,"loot":1.0,"xp":1.0,"level":0,"elites":0,"pack":0},
	{"name":"Forsaken","desc":"+25% enemy life, +15% damage, more elites. +35% loot, +20% XP.","health":1.25,"damage":1.15,"speed":1.0,"loot":1.35,"xp":1.20,"level":0,"elites":2,"pack":1},
	{"name":"Accursed","desc":"+55% enemy life, +30% damage, +12% speed, dense elite packs. +75% loot, +40% XP.","health":1.55,"damage":1.30,"speed":1.12,"loot":1.75,"xp":1.40,"level":0,"elites":4,"pack":2},
]
const BIOMES:=[
	{"id":"ossuary","name":"The Sunken Ossuary","floor":"#4f5351","stone":"#575951","accent":"#7a9e89","enemy":"warden","boss":"ossuary"},
	{"id":"cloister","name":"The Hollow Cloister","floor":"#62634d","stone":"#646452","accent":"#a3a681","enemy":"marksman","boss":"cloister"},
	{"id":"forge","name":"The Ashen Bastion","floor":"#53443e","stone":"#65514b","accent":"#dc9861","enemy":"brute","boss":"forge"},
	{"id":"fen","name":"The Drowned Fen","floor":"#566452","stone":"#4d5749","accent":"#8eaf75","enemy":"stalker","boss":"ossuary"},
	{"id":"sanctuary","name":"The Broken Sanctuary","floor":"#6b6255","stone":"#65635b","accent":"#c3b395","enemy":"warden","boss":"cloister"},
	{"id":"frost","name":"The Frostbitten Ruins","floor":"#607079","stone":"#47585b","accent":"#a1c6d4","enemy":"caster","boss":"forge"},
]

# Separate seed stream; unrelated art/layout RNG cannot alter league cadence.
static func league_flags(seed_value:int,depth:int,expedition:int)->Dictionary:
	var r:=RandomNumberGenerator.new()
	r.seed=seed_for(seed_value,depth,expedition)+183179
	return {"oath":r.randf()<0.35,"hunt":r.randf()<0.45,"gravefault":r.randf()<0.35,"loom":true}

static func seed_for(seed_value:int,depth:int,expedition:int)->int:
	return seed_value+depth*3907+expedition*8191

static func world_pos(tile:Vector2i)->Vector3:
	return Vector3(tile.x*TILE,0.15,tile.y*TILE)

static func tile_at(pos:Vector3)->Vector2i:
	return Vector2i(roundi(pos.x/TILE),roundi(pos.z/TILE))

static func center(room:Vector2i)->Vector2i:
	return room*SPACING-Vector2i(10,10)

static func route_def(route:int)->Dictionary:
	return ROUTES[clampi(route,0,2)].duplicate()

static func generate(seed_value:int,depth:int,expedition:int,route:int)->Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_for(seed_value,depth,expedition)
	var biome:Dictionary=BIOMES[posmod(depth-1,BIOMES.size())]
	var risk:=route_def(route)
	var rooms:Array[Vector2i]=[START_ROOM]
	var edges:Array=[]
	# Reserve a true terminal chamber and its guardian before growing the
	# exploration graph. Both are kept outside the ordinary room frontier.
	var exit_room:=Vector2i(0 if rng.randi_range(0,1)==0 else 3,0)
	var boss_room:=exit_room+Vector2i(1 if exit_room.x==0 else -1,0) if rng.randi_range(0,1)==0 else exit_room+Vector2i(0,1)
	for step in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1)]:
		rooms.append(START_ROOM+step)
		edges.append([START_ROOM,START_ROOM+step])
	var target:=clampi(10+floori(float(depth-1)/3.0)+int(route>0),10,16)-2
	while rooms.size()<target or not rooms.any(func(room): return (room-boss_room).length_squared()==1):
		var frontier:Array=[]
		for room in rooms:
			for step in STEP:
				var next:Vector2i=room+step
				if next.x>=0 and next.x<GRID_SIZE and next.y>=0 and next.y<GRID_SIZE and next not in rooms and next!=boss_room and next!=exit_room: frontier.append([room,next])
		if frontier.is_empty(): break
		var edge:Array=frontier[rng.randi_range(0,frontier.size()-1)]
		rooms.append(edge[1])
		edges.append(edge)
	var distance:Dictionary={START_ROOM:0}
	for edge in edges: distance[edge[1]]=int(distance[edge[0]])+1
	var approach:=START_ROOM
	var approach_distance:=-1
	for room in rooms:
		if (room-boss_room).length_squared()==1 and int(distance[room])>approach_distance:
			approach=room
			approach_distance=int(distance[room])
	# Keep the guardian and exit as a distinct terminal branch.
	var trial_rooms:Array=rooms.filter(func(room): return room!=START_ROOM)
	var oath_room:Vector2i=trial_rooms[rng.randi_range(0,trial_rooms.size()-1)]
	var hunt_rooms:Array=trial_rooms.filter(func(room): return room!=oath_room)
	var hunt_positions:Array[Vector3]=[]
	for i in 3:
		var selected:int=rng.randi_range(0,hunt_rooms.size()-1)
		hunt_positions.append(world_pos(center(hunt_rooms.pop_at(selected))))
	var flags:=league_flags(seed_value,depth,expedition)
	var loom_room:Vector2i=hunt_rooms[rng.randi_range(0,hunt_rooms.size()-1)]
	var fault_rooms:Array=trial_rooms.filter(func(room): return room!=oath_room and room!=loom_room)
	var fault_positions:Array[Vector3]=[]
	if flags.gravefault:
		for i in 3:
			var selected:int=rng.randi_range(0,fault_rooms.size()-1)
			fault_positions.append(world_pos(center(fault_rooms.pop_at(selected))))
	if not flags.hunt: hunt_positions.clear()
	rooms.append(boss_room)
	edges.append([approach,boss_room])
	rooms.append(exit_room)
	edges.append([boss_room,exit_room])
	var tiles:Dictionary={}
	var room_shapes:Dictionary={}
	for room in rooms:
		var origin:=center(room)
		var shape:int=0 if room in [START_ROOM,boss_room,exit_room,oath_room,loom_room] or world_pos(origin) in fault_positions else rng.randi_range(0,4)
		room_shapes[room]=shape
		for x in range(-2,3):
			for y in range(-2,3):
				# All inner nine tiles retain spawn clearance. Edge doors
				# always have cardinal lanes; irregular corners distinguish rooms.
				if shape==1 and absi(x)==2 and absi(y)==2: continue
				if shape==2 and (absi(x)==2 and y!=0 or absi(y)==2 and x!=0): continue
				if shape==3 and x==-2 and y in [-2,2] or shape==3 and x==2 and y==-2: continue
				if shape==4 and absi(y)==2 and absi(x)==2 or shape==4 and x==2 and y==1: continue
				tiles[origin+Vector2i(x,y)]=true
	for edge in edges:
		var a:=center(edge[0])
		var b:=center(edge[1])
		var direction:=Vector2i(signi(b.x-a.x),signi(b.y-a.y))
		var across:=Vector2i(-direction.y,direction.x)
		for i in range(2,SPACING-1):
			for width in range(-1,2): tiles[a+direction*i+across*width]=true
	var spawn:Array[Dictionary]=[]
	var elite_candidates:Array[int]=[]
	for room in rooms:
		if room==START_ROOM or room==exit_room: continue
		var origin:=center(room)
		var positions:=[Vector2i(0,-1),Vector2i(-1,0),Vector2i(1,0),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(0,1),Vector2i(-1,1),Vector2i(1,1)]
		var amount:=4+mini(1,floori(float(depth)/4.0))+int(risk.pack)
		if room==boss_room: amount=2+int(risk.pack)
		for i in amount:
			var typ:String="stalker" if i%3==0 else (biome.enemy if i%3==1 else "caster")
			var pos:=world_pos(origin+positions[i])
			pos.y=0.08
			spawn.append({"pos":pos,"kind":typ,"elite":false,"boss_style":"","room":room})
			if room!=START_ROOM and room!=boss_room: elite_candidates.append(spawn.size()-1)
	# Explicit seed-driven elite selection; no ambient random state.
	var count:=mini(elite_candidates.size(),1+mini(3,floori(float(depth)/4.0))+int(risk.elites))
	for i in count:
		var index:=rng.randi_range(0,elite_candidates.size()-1)
		spawn[elite_candidates[index]].elite=true
		elite_candidates.remove_at(index)
	var boss_pos:=world_pos(center(boss_room)+Vector2i(0,1))
	boss_pos.y=0.08
	spawn.append({"pos":boss_pos,"kind":"guardian","elite":false,"boss_style":biome.boss,"room":boss_room})
	var start:=world_pos(center(START_ROOM)+Vector2i(0,1))
	var gate:=world_pos(center(exit_room))
	var oath_pos:=world_pos(center(oath_room))
	var exit_lock:=world_pos(center(boss_room)).lerp(world_pos(center(exit_room)),0.5)
	var exit_dir:=exit_room-boss_room
	var result:Dictionary={"room_shapes":room_shapes,"league_flags":flags,"loom_pos":world_pos(center(loom_room)),"fault_positions":fault_positions,"rooms":rooms,"edges":edges,"tiles":tiles,"start":start,"gate":gate,"boss_room":boss_room,"exit_room":exit_room,"exit_lock":exit_lock,"exit_dir":exit_dir,"oath_room":oath_room,"oath_pos":oath_pos,"hunt_positions":hunt_positions,"spawn":spawn,"biome":biome,"risk":risk,"required":ceili(spawn.size()*0.75)}
	if not flags.oath: result.erase("oath_pos")
	return result

static func line_open(tiles:Dictionary,a:Vector3,b:Vector3)->bool:
	if tiles.is_empty(): return true
	var count:=maxi(1,ceili(Vector2(a.x-b.x,a.z-b.z).length()/0.40))
	for i in range(count+1):
		if not tiles.has(tile_at(a.lerp(b,float(i)/count))): return false
	return true

static func navigation(tiles:Dictionary)->AStarGrid2D:
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(-14,-14,29,29)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in range(-14,15):
		for y in range(-14,15):
			var cell:=Vector2i(x,y)
			grid.set_point_solid(cell,not tiles.has(cell))
	return grid

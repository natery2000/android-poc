extends RefCounted
# Deterministic connected room graph. Rooms and 3-tile-wide corridors use one
# shared occupancy representation for rendering, collision, navigation and LOS.
const TILE:=2.0
const SPACING:=7
const STEP:=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const START_ROOM:=Vector2i(1,2)
const ROUTES:=[
	{"name":"Charted","desc":"Standard enemy strength; normal rewards.","health":1.0,"damage":1.0,"speed":1.0,"loot":1.0,"xp":1.0,"level":0,"elites":0,"pack":0},
	{"name":"Forsaken","desc":"+25% enemy life, +15% damage, more elites. +35% loot, +20% XP; +1 item level.","health":1.25,"damage":1.15,"speed":1.0,"loot":1.35,"xp":1.20,"level":1,"elites":2,"pack":1},
	{"name":"Accursed","desc":"+55% enemy life, +30% damage, +12% speed, dense elite packs. +75% loot, +40% XP; +2 item levels.","health":1.55,"damage":1.30,"speed":1.12,"loot":1.75,"xp":1.40,"level":2,"elites":4,"pack":2},
]
const BIOMES:=[
	{"id":"ossuary","name":"The Sunken Ossuary","floor":"#4f5351","stone":"#575951","accent":"#7a9e89","enemy":"warden","boss":"ossuary"},
	{"id":"cloister","name":"The Hollow Cloister","floor":"#62634d","stone":"#646452","accent":"#a3a681","enemy":"marksman","boss":"cloister"},
	{"id":"forge","name":"The Ashen Bastion","floor":"#53443e","stone":"#65514b","accent":"#dc9861","enemy":"brute","boss":"forge"},
]

static func seed_for(seed_value:int,depth:int,expedition:int)->int:
	return seed_value+depth*3907+expedition*8191

static func world_pos(tile:Vector2i)->Vector3:
	return Vector3(tile.x*TILE,0.15,tile.y*TILE)

static func tile_at(pos:Vector3)->Vector2i:
	return Vector2i(roundi(pos.x/TILE),roundi(pos.z/TILE))

static func center(room:Vector2i)->Vector2i:
	return (room-Vector2i(1,1))*SPACING

static func route_def(route:int)->Dictionary:
	return ROUTES[clampi(route,0,2)].duplicate()

static func generate(seed_value:int,depth:int,expedition:int,route:int)->Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_for(seed_value,depth,expedition)
	var biome:Dictionary=BIOMES[posmod(depth-2+expedition,BIOMES.size())]
	var risk:=route_def(route)
	var rooms:Array[Vector2i]=[START_ROOM]
	var edges:Array=[]
	# Reserve a true terminal chamber and its guardian before growing the
	# exploration graph. Both are kept outside the ordinary room frontier.
	var exit_room:=Vector2i(0 if rng.randi_range(0,1)==0 else 2,0)
	var boss_room:=Vector2i(1,0) if rng.randi_range(0,1)==0 else exit_room+Vector2i(0,1)
	for step in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1)]:
		rooms.append(START_ROOM+step)
		edges.append([START_ROOM,START_ROOM+step])
	var target:=clampi(7+floori(float(depth-2)/3.0)+int(route>0),7,9)-2
	while rooms.size()<target:
		var frontier:Array=[]
		for room in rooms:
			for step in STEP:
				var next:Vector2i=room+step
				if next.x>=0 and next.x<3 and next.y>=0 and next.y<3 and next not in rooms and next!=boss_room and next!=exit_room: frontier.append([room,next])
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
	# At least one of the guaranteed initial branches borders the boss.
	var trial_rooms:Array=rooms.filter(func(room): return room!=START_ROOM)
	var oath_room:Vector2i=trial_rooms[rng.randi_range(0,trial_rooms.size()-1)]
	rooms.append(boss_room)
	edges.append([approach,boss_room])
	rooms.append(exit_room)
	edges.append([boss_room,exit_room])
	var tiles:Dictionary={}
	for room in rooms:
		var origin:=center(room)
		for x in range(-2,3):
			for y in range(-2,3): tiles[origin+Vector2i(x,y)]=true
	for edge in edges:
		var a:=center(edge[0])
		var b:=center(edge[1])
		var direction:=Vector2i(signi(b.x-a.x),signi(b.y-a.y))
		var across:=Vector2i(-direction.y,direction.x)
		for i in range(3,SPACING-2):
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
	return {"rooms":rooms,"edges":edges,"tiles":tiles,"start":start,"gate":gate,"boss_room":boss_room,"exit_room":exit_room,"exit_lock":exit_lock,"exit_dir":exit_dir,"oath_room":oath_room,"oath_pos":oath_pos,"spawn":spawn,"biome":biome,"risk":risk,"required":ceili(spawn.size()*0.75)}

static func line_open(tiles:Dictionary,a:Vector3,b:Vector3)->bool:
	if tiles.is_empty(): return true
	var count:=maxi(1,ceili(Vector2(a.x-b.x,a.z-b.z).length()/0.40))
	for i in range(count+1):
		if not tiles.has(tile_at(a.lerp(b,float(i)/count))): return false
	return true

static func navigation(tiles:Dictionary)->AStarGrid2D:
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(-10,-10,21,21)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in range(-10,11):
		for y in range(-10,11):
			var cell:=Vector2i(x,y)
			grid.set_point_solid(cell,not tiles.has(cell))
	return grid

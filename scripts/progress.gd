extends RefCounted

const NODE_COUNT := 12
const CAPACITY := 4
const STAGE_SIZE := 4
const STAGES := 3

var collected_mask: int = 0
var cargo: int = 0
var delivered: int = 0

func collected(index: int) -> bool:
	return index >= 0 and index < NODE_COUNT and (collected_mask & (1 << index)) != 0

func collect(index: int) -> bool:
	if index < 0 or index >= NODE_COUNT or cargo >= CAPACITY or collected(index):
		return false
	collected_mask |= 1 << index
	cargo += 1
	return true

func deposit() -> int:
	var amount := cargo
	delivered += amount
	cargo = 0
	return amount

func stage() -> int:
	return mini(STAGES, floori(float(delivered) / STAGE_SIZE))

func complete() -> bool:
	return delivered == NODE_COUNT

func reset() -> void:
	collected_mask = 0
	cargo = 0
	delivered = 0

func to_dict() -> Dictionary:
	return {"mask": collected_mask, "cargo": cargo, "delivered": delivered}

func restore(data: Dictionary) -> bool:
	# JSON numbers are floats in Godot. Reject invalid values and inconsistent totals.
	for key in ["mask", "cargo", "delivered"]:
		if not data.has(key) or not (data[key] is int or data[key] is float):
			return false
		if float(data[key]) != floorf(float(data[key])) or float(data[key]) < 0.0 or float(data[key]) > float((1 << NODE_COUNT) - 1):
			return false
	var mask := int(data["mask"])
	var loaded_cargo := int(data["cargo"])
	var loaded_delivered := int(data["delivered"])
	if loaded_cargo > CAPACITY or loaded_delivered > NODE_COUNT:
		return false
	var count := 0
	for i in NODE_COUNT:
		if (mask & (1 << i)) != 0:
			count += 1
	if count != loaded_cargo + loaded_delivered:
		return false
	collected_mask = mask
	cargo = loaded_cargo
	delivered = loaded_delivered
	return true

func save_to(path: String) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	file.close()
	return DirAccess.rename_absolute(temp, path) == OK

func load_from(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data is Dictionary and restore(data)

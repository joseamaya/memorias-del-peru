extends RefCounted
## Quién conversa con quién (F4 4.2.5): parejas por ancla, sin ausentes ni gente
## dentro de casa, y puestos uno al lado del otro.


func test_pairs_by_anchor() -> bool:
	var posts: NpcPosts = _posts([])
	var ok: bool = posts.get_partner(&"a") == &"b" and posts.get_partner(&"b") == &"a"
	# El tercero de la plaza y quien trabaja se quedan sin pareja.
	ok = ok and posts.get_partner(&"c") == &"" and posts.get_partner(&"d") == &""
	return ok and posts.get_activity(&"d") == &"work" and posts.get_anchor(&"d") == &"plaza"


func test_absent_leaves_the_pair() -> bool:
	var posts: NpcPosts = _posts([&"b"])
	return posts.get_partner(&"a") == &"c" and posts.get_partner(&"b") == &""


func test_indoors_does_not_pair() -> bool:
	var posts: NpcPosts = _posts([])
	return posts.get_partner(&"e") == &"" and posts.get_partner(&"f") == &""


func test_partner_stands_beside() -> bool:
	var anchors: NpcAnchors = _anchors()
	for index: int in 30:
		var distance: float = anchors.goal_for(index, &"plaza").distance_to(
			anchors.goal_beside(index, &"plaza")
		)
		if absf(distance - NpcAnchors.TALK_DISTANCE) > 0.01:
			return false
	return true


func test_unknown_activity_has_a_gesture() -> bool:
	return (
		NpcGestures.gesture_for(&"no_existe") == NpcGestures.IDLE
		and NpcGestures.gesture_for(&"work") == &"work"
	)


func _posts(absent_ids: Array[StringName]) -> NpcPosts:
	var definitions: Array[NpcDefinition] = [
		_npc(&"a", &"plaza", &"converse"),
		_npc(&"b", &"plaza", &"converse"),
		_npc(&"d", &"plaza", &"work"),
		_npc(&"c", &"plaza", &"converse"),
		_npc(&"e", &"casa", &"converse"),
		_npc(&"f", &"casa", &"converse"),
	]
	var absent: Dictionary[StringName, bool] = {}
	for id: StringName in absent_ids:
		absent[id] = true
	var posts: NpcPosts = NpcPosts.new()
	posts.setup(_anchors())
	posts.update(definitions, 600, {}, absent)
	return posts


func _anchors() -> NpcAnchors:
	var points: Dictionary[StringName, Vector3] = {
		&"plaza": Vector3.ZERO, &"casa": Vector3(20.0, 0.0, 0.0)
	}
	var anchors: NpcAnchors = NpcAnchors.new()
	anchors.setup(points, [&"casa"])
	return anchors


func _npc(id: StringName, anchor: StringName, activity: StringName) -> NpcDefinition:
	var entry: ScheduleEntry = ScheduleEntry.new()
	entry.anchor_id = anchor
	entry.activity = activity
	var npc: NpcDefinition = NpcDefinition.new()
	npc.id = id
	npc.home_anchor = anchor
	npc.schedule = [entry]
	return npc

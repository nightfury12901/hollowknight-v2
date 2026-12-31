extends Node
## What a player does, for the tests of the far regions: runs, hops, uses things. Coordinates are the region's own.
var t                      # far_lab.gd
var g
var Z: float:
	get: return g.far.Z0
var god := true            # these tests are about the way, not the fighting

func _physics_process(_d: float) -> void:
	if god and g != null and is_instance_valid(g) and not g.player_dead:
		g.player_health = 100.0

func on(f: String) -> bool: return GameState.has_flag(f)
func pos() -> Vector3: return t.pos() - Vector3(0, 0, Z)
func ok(what: String, good: bool, more := "") -> bool:
	t.check(what, good, more)
	return good
func secs(s: float) -> void: await t._wait(s)
func frames(n: int) -> void: await t._frames(n)
func V(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z + Z)

func put(x: float, y: float, z: float, yaw := PI) -> void:
	g._place_player(V(x, y + 1.0, z), yaw)
	g.last_safe_pos = V(x, y + 1.0, z)
	await frames(24)

func ground(x: float, z: float) -> float: return g.far.terrain.height_at(x, z + Z)

## Runs through the points [x, z]; hops when it stops getting nearer, as a player would.
func go(what: String, points: Array, near := 1.1, run := true, tries := 1) -> bool:
	for i in tries:      # a course of jumps may take more than one
		if await _go(what, points, near, run, i == tries - 1):
			return true
		print("VT   again: ", what)
		await secs(6.0)
	return false

func _go(what: String, points: Array, near: float, run: bool, last: bool) -> bool:
	if run:
		t.key(KEY_SHIFT, true)
	t.key(KEY_W, true)
	var good := true
	var was := pos()
	for q in points:
		var to := Vector2(q[0], q[1])
		var best := INF
		var stall := 0
		var n := 0
		var hop: bool = q.size() > 2      # [x, z, 1]: arrive there by a jump
		var k: int = points.find(q)
		var from := pos() if k == 0 else Vector3(points[k - 1][0], 0, points[k - 1][1])      # the middle of what he stands on
		while true:
			if hop and Vector2(pos().x - from.x, pos().z - from.z).length() > float(q[2]):
				hop = false
				t.key(KEY_SPACE, true)
				await frames(3)
				t.key(KEY_SPACE, false)
			var d := to - Vector2(pos().x, pos().z)
			if d.length() < near:
				if q.size() > 2:      # lands before he thinks of the next one
					t.key(KEY_W, false)
					for w in 30:
						await get_tree().physics_frame
						if g.player.is_on_floor(): break
					t.key(KEY_W, true)
				was = pos()
				break
			g.camera_yaw = atan2(-d.x, -d.y)
			await get_tree().physics_frame
			n += 1
			if OS.get_cmdline_user_args().has("--steps") and n % 3 == 0: print("VT   . ", pos().snapped(Vector3.ONE * 0.1), " v ", g.player.velocity.snapped(Vector3.ONE * 0.1), " floor ", g.player.is_on_floor(), " to ", to, " stun ", g.combat.stun_t)
			if g.motion_lock or g.dialogue_ui.active:
				stall = 0
				if n > 3000: break
				continue
			if d.length() < best - 0.05:
				best = d.length()
				stall = 0
			else:
				stall += 1
			if stall == 25 or stall == 60:
				t.key(KEY_SPACE, true)
				await frames(3)
				t.key(KEY_SPACE, false)
			var fell := not last and pos().distance_to(was) > 1.5
			was = pos()
			if fell and OS.get_cmdline_user_args().has("--trace"): print("VT   fell on the way to ", to)
			if stall > 130 or n > 3000 or fell:
				good = false
				break
		if not good and last:
			var hit := []
			for i in g.player.get_slide_collision_count():
				var c: Object = g.player.get_slide_collision(i).get_collider()
				if is_instance_valid(c):
					hit.append(str((c as Node).get_path()).right(70) + str(((c as Node3D).global_position - Vector3(0, 0, Z)).snapped(Vector3.ONE * 0.1)))
			ok(what, false, "stuck at %s on the way to %s, against %s" % [pos().snapped(Vector3.ONE * 0.1), to, hit])
		if not good:
			break
	t.key(KEY_W, false)
	t.key(KEY_SHIFT, false)
	await frames(10)
	if good:
		ok(what, true)
	return good

## Walks up to a thing and presses F until it answers.
func act(id: String, near := 0.9) -> bool:
	var n = t.it(id)
	if n == null:
		return ok("found " + id, false)
	for tries in 5:
		var p: Vector3 = n.global_position - Vector3(0, 0, Z)
		var best := INF
		var stall := 0
		t.key(KEY_W, true)
		for i in 300:
			var d := Vector2(p.x - pos().x, p.z - pos().z)
			if d.length() < minf(near, float(n.radius) * 0.6):
				break
			g.camera_yaw = atan2(-d.x, -d.y)
			await get_tree().physics_frame
			stall = 0 if d.length() < best - 0.03 else stall + 1
			best = minf(best, d.length())
			if stall > 40:
				break
		t.key(KEY_W, false)
		await frames(8)
		var hits := [0]
		var cb := func(_n): hits[0] += 1
		if not is_instance_valid(n):
			return true
		n.used.connect(cb)
		t.key(KEY_F, true)
		await frames(4)
		t.key(KEY_F, false)
		await frames(6)
		if is_instance_valid(n) and n.used.is_connected(cb):
			n.used.disconnect(cb)
		if hits[0] > 0:
			return true
		await secs(0.3)
	return ok("used " + id, false, "standing at %s, it is at %s" % [pos().snapped(Vector3.ONE * 0.1), (n.global_position - Vector3(0, 0, Z)).snapped(Vector3.ONE * 0.1)])

## Presses F through whatever is being said until everything is quiet, scenes included.
func hush(limit := 60.0) -> void:
	var n := 0.0
	var calm := 0
	while n < limit and calm < 12:
		if g.dialogue_ui.active:
			var k: int = KEY_1 if g.dialogue_ui._choices_box.get_child_count() > 0 else KEY_F      # always the first answer
			t.key(k, true)
			await frames(2)
			t.key(k, false)
			await frames(3)
			calm = 0
		elif talking():
			t.key(KEY_ENTER, true)
			await frames(2)
			t.key(KEY_ENTER, false)
			await secs(0.3)
			calm = 0
		elif g.motion_lock:
			calm = 0
		else:
			calm += 1
		await frames(3)
		n += 0.06
	ok("everything goes quiet again", calm >= 12, "locked %s, talking %s" % [g.motion_lock, g.dialogue_ui.active])

func talking() -> bool: return g.story != null and g.story.c != null and g.story.c.active

func calm_foes() -> void:
	g.combat_dir.clear_all()

func until(what: String, f: Callable, limit := 10.0) -> bool:
	var n := 0.0
	while n < limit:
		if f.call():
			return ok(what, true)
		await get_tree().physics_frame
		n += 1.0 / 60.0
	return ok(what, false, "at %s" % pos().snapped(Vector3.ONE * 0.1))

## What the player sees now (windowed runs only): saved as the next still.
var _shots := 0
func shot(yaw := 999.0, pitch := 999.0) -> void:
	if yaw < 900.0:
		g.camera_yaw = deg_to_rad(yaw)
	await secs(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(t.arg("stills") + "/%02d.jpg" % _shots, 0.9)
	_shots += 1

## A still from a lens of its own: from `a` looking at `b`, world metres.
func snap(a: Vector3, b: Vector3) -> void:
	var xf := Transform3D(Basis.IDENTITY, a).looking_at(b)
	for i in 3:      # the game sets its own lens every frame: this goes in after it
		await RenderingServer.frame_pre_draw
		RenderingServer.camera_set_transform(g.camera.get_camera_rid(), xf)
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(t.arg("stills") + "/%02d.jpg" % _shots, 0.9)
	_shots += 1

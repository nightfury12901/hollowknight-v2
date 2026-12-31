extends RefCounted
## Panels that only touch leave a crack a man can sink into and hang in. Each shared edge gets a
## strip two cells wide laid over it (same heights), run on past its ends where the ground does.
static func strips(panels: Array[Rect2i], holes: Array, land: Rect2i) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for a in panels:
		for b in panels:
			var strip := Rect2i()
			var on := Vector2i()
			if a.end.x == b.position.x:
				var lo := maxi(a.position.y, b.position.y)
				var hi := mini(a.end.y, b.end.y)
				if hi > lo: strip = Rect2i(b.position.x - 1, lo, 2, hi - lo)
				on = Vector2i(0, 1)
			elif a.end.y == b.position.y:
				var lo := maxi(a.position.x, b.position.x)
				var hi := mini(a.end.x, b.end.x)
				if hi > lo: strip = Rect2i(lo, b.position.y - 1, hi - lo, 2)
				on = Vector2i(1, 0)
			if not strip.has_area(): continue
			for longer: Rect2i in [Rect2i(strip.position - on, strip.size + on), Rect2i(strip.position, strip.size + on)]:
				var grown := strip.merge(longer)
				if land.encloses(grown) and not holes.any(func(h: Rect2i) -> bool: return h.intersects(grown)): strip = grown
			out.append(strip)
	return out

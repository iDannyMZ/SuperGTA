--!nocheck
local Rails = {}
local TRAIN = 32
local GONE = 400
function Rails.setup(o)
	local nat = o.nat
	local train = o.careful("VEHICLE::IS_THIS_MODEL_A_TRAIN", "u64->b")
	local loose = o.careful("VEHICLE::_SET_TRAIN_DESTRUCTION_ENABLED", "h,b->")
	local cruise, pace = o.careful("VEHICLE::SET_TRAIN_CRUISE_SPEED", "h,f32->"), o.careful("VEHICLE::SET_TRAIN_SPEED", "h,f32->")
	local kinds, off = {}, {}
	function Rails.on(e)
		local model = nat("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
		if not model then return false end
		if kinds[model] == nil then kinds[model] = train(model) == true end
		return kinds[model]
	end
	local last = nil
	local function apart(a, b) return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2) end
	function Rails.blow(e, now)
		local at = o.coords(e)
		if not at then return 1 end
		local n = last and now - last.t < 30 and apart(at, last.at) < TRAIN + 15 * (now - last.t) and last.n + 1 or 1
		last = n < 3 and {at = at, n = n, t = now} or nil
		return n
	end
	function Rails.all_off(e, dir, speed, list)
		local at = o.coords(e)
		for v in pairs(list) do
			local p = v ~= e and o.exists(v) and Rails.on(v) and not off[v] and o.coords(v)
			if p and at and apart(p, at) < TRAIN then Rails.off(v, dir, speed * 0.7) end
		end
		Rails.off(e, dir, speed)
	end
	function Rails.is_off(e) return off[e] ~= nil end
	function Rails.off(e, dir, speed)
		local at, size = o.coords(e), o.size(e)
		local fx, fy, fz = nat("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", e)
		local rx, ry, rz = nat("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", e, 2)
		local vx, vy = nat("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", e, -1)
		if not (at and fz and rz) then return end
		local T = off[e]
		local side = dir[1] * fy - dir[2] * fx
		if T then
			T.v[1] += dir[1] * speed T.v[2] += dir[2] * speed T.v[3] = 3 T.down, T.t = false, 0
			return
		end
		side = side < 0 and -1 or 1
		local out = 0.5 * speed * (1 - math.abs(dir[1] * fy - dir[2] * fx))
		off[e] = {p = at, r = {rx, ry, rz}, roll = 0, side = side, size = size, t = 0, down = false,
			v = {dir[1] * speed + fy * side * out + (vx or 0) * 0.8, dir[2] * speed - fx * side * out + (vy or 0) * 0.8, 4}}
		loose(e, true) cruise(e, 0) pace(e, 0)
		nat("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", e, false)
		vise.log(string.format("superman: a tram is off its rails, to its %s at %.0f m/s", side > 0 and "right" or "left", speed))
	end
	local function under(size, a)
		local s, c, low = math.sin(a), math.cos(a), 0
		for _, x in ipairs({size[1][1], size[2][1]}) do for _, z in ipairs({size[1][3], size[2][3]}) do low = math.min(low, z * c - x * s) end end
		return -low
	end
	function Rails.tick(dt)
		for e, T in pairs(off) do
			local me = o.me()
			if not o.exists(e) or me and math.sqrt((T.p[1] - me[1]) ^ 2 + (T.p[2] - me[2]) ^ 2) > GONE then off[e] = nil
			else
				local p, v = T.p, T.v
				T.t += dt
				v[3] -= 9.8 * dt
				local to = {p[1] + v[1] * dt, p[2] + v[2] * dt, p[3] + v[3] * dt}
				local flat = math.sqrt(v[1] * v[1] + v[2] * v[2])
				if flat > 1 then
					local k = (T.size[2][1] + flat * dt) / flat
					local hit, n = o.cast({p[1], p[2], p[3] + 1.5}, {p[1] + v[1] * k, p[2] + v[2] * k, p[3] + 1.5}, e)
					if hit and n and math.abs(n[3]) < 0.5 and v[1] * n[1] + v[2] * n[2] < 0 then
						if flat > 8 then o.smash(hit, n, flat) end
						local b = 1.2 * (v[1] * n[1] + v[2] * n[2])
						v[1], v[2] = (v[1] - b * n[1]) * 0.4, (v[2] - b * n[2]) * 0.4
						to[1], to[2] = p[1], p[2]
					end
				end
				T.roll = math.min(math.pi / 2, T.roll + dt * (0.7 + 2.4 * T.roll))
				local g = o.ground({to[1], to[2], p[3] + 2})
				local floor = g and g + under(T.size, T.roll * T.side)
				if floor and to[3] <= floor then
					if not T.down and v[3] < -4 then o.smash({to[1], to[2], g}, {0, 0, 1}, math.min(30, -v[3] * 1.5)) end
					T.down, to[3], v[3] = true, floor, 0
					local slow = math.exp(-1.1 * dt)
					v[1], v[2] = v[1] * slow, v[2] * slow
					if flat < 0.6 then v[1], v[2] = 0, 0 end
				end
				T.p = to
				nat("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", e, to[1], to[2], to[3], false, false, false, 0.0)
				nat("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", e, T.r[1], T.r[2] + T.roll * T.side / math.pi * o.half(), T.r[3], 2, true)
				nat("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", e, v[1], v[2], v[3])
			end
		end
	end
	function Rails.clear() table.clear(off) last = nil end
end
return Rails

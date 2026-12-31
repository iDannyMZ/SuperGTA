--!nocheck
local Heavy = {}
local Flow = require("@/flow")
local GRIP = 0.92
local FASTEST, WINDS = 10.9, 3.6
local HARDEST = 3.5
local LEAST, ROUND = 5, 4.2
local OUT, STAYS = 0.9, 0.3
local FAR, HOLDS = 5, 0.75
local HOLD = 0.3
local SHORT = {[tonumber(vise.mm3_64("jet"))] = 0.6}
local LONG = 12
local DROOP, LIFTED, DRAGS, LEANS, TILTED, SPRING = 0.34, 3.5, 0.11, 0.2, 0.11, 4.5
local BACK, INTO = 15, 9
local nat, cast, size, Carry, is_heli, is_air, Grip
local spin, after
local zoom, zoomed, wall, wall_t = 1, nil, nil, 0
local clock = 0
local was, gripped, back = nil, false, 0
function Heavy.setup(o) nat, cast, size, Carry, is_heli, is_air, Grip = o.nat, o.cast, o.size, o.carry, o.is_heli, o.is_air or o.is_heli, o.grip end
local function long(e) local s = size(e) return s[2][2] - s[1][2] end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function out_of(e, x, y, z)
	local a, b, c = nat("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, x, y, z)
	return a and {a, b, c} or nil
end
local function into(e, p) return nat("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", e, p[1], p[2], p[3]) end
local function half(e, y, z, wide)
	local a, b = out_of(e, -wide, y, z), out_of(e, 0, y, z)
	local p, who, _ = nil, nil, nil
	if a and b then p, _, who = cast(a, b) end
	local x = p and who == e and into(e, p)
	return x and -x or nil
end
local function tail(e)
	local s = size(e)
	local lo, hi = s[1], s[2]
	if not is_heli(e) then
		for i = 0, 34 do
			local y = lo[2] + i * 0.01 * (hi[2] - lo[2])
			local a, b = out_of(e, 0, y, lo[3] - 0.5), out_of(e, 0, y, hi[3])
			local p, who, _ = nil, nil, nil
			if a and b then p, _, who = cast(a, b) end
			local z = p and who == e and select(3, into(e, p))
			local best, high
			for _, up in ipairs({0.2, 0.4, 0.6}) do
				local w = z and z < hi[3] * 0.5 and half(e, y, z + up, 1.2)
				if w and w > 0.07 and w < 0.62 and (not best or w > best + 0.03) then best, high = w, z + up end
			end
			if best then return y + (SHORT[tonumber(nat("ENTITY::GET_ENTITY_MODEL", "h->u64", e) or 0)] or 0), high, best end
		end
		return lo[2] * GRIP, (lo[3] + hi[3]) / 2, 0.2
	end
	for _, k in ipairs({GRIP, 0.84, 0.72}) do
		local a, b = out_of(e, 0, lo[2] * k, lo[3] - 0.5), out_of(e, 0, lo[2] * k, hi[3])
		local p, _, who = nil, nil, nil
		if a and b then p, _, who = cast(a, b) end
		if p and who == e then
			local _, y, z = into(e, p)
			if z then return y, z + 0.12 end
		end
	end
	return lo[2] * GRIP, (lo[3] + hi[3]) / 2
end
function Heavy.spot(e, me, hit)
	if not is_air(e) then return false end
	local lo = size(e)[1][2]
	local _, y = nil, nil
	if hit then _, y = into(e, hit) if y and y < lo * (is_heli(e) and 0.35 or 0.55) then return true end end
	local x, b = into(e, me)
	return b ~= nil and b < lo * 0.9 and math.abs(x) < math.abs(b) * 0.5
end
local marked
function Heavy.mark(e)
	if not marked or marked.e ~= e then local y, z = tail(e) marked = {e = e, y = y, z = z} end
	return out_of(e, 0, marked.y, marked.z)
end
function Heavy.goal(e)
	local y, z = tail(e)
	return out_of(e, 0, y - 0.55, z - 0.45)
end
local function bumper(e, me)
	local s = size(e)
	local lo, hi, on = s[1], s[2], me[2] > 0 and 1 or -1
	local reach, y, z = on > 0 and hi[2] or -lo[2], nil, nil
	for i = 1, 6 do
		local up = lo[3] + (hi[3] - lo[3]) * i * 0.09
		local a, b = out_of(e, 0.25, on * (reach + 0.5), up), out_of(e, 0.25, 0, up)
		local p, who, _ = nil, nil, nil
		if a and b then p, _, who = cast(a, b) end
		local at = p and who == e and select(2, into(e, p))
		if at and (not y or at * on > y * on + 0.03) then y, z = at, up end
	end
	return y or on * reach * 0.97, z or lo[3] + (hi[3] - lo[3]) * 0.35, hi[1] < 0.65 and 0.13 or 0.27
end
local function has(h, e, y, z, w, b, p, r, a)
	local H, u = Carry.held, math.pi / (Carry.half_turn or math.pi)
	if not p then p, r, a = nat("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", e, 2) end
	b = b and b / u or select(3, nat("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", h, 2))
	local on = y > 0 and -1 or 1
	H.tail, H.nose, H.wide, H.long, H.age = {y, z}, y > 0, math.clamp(w + 0.04, 0.1, 0.46), long(e) / LONG, 0
	H.low = Grip and 0.25 or 0
	H.sway = {{(p or 0) * u * on, (r or 0) * u * on, wrap(((a or 0) - (b or 0)) * u + (y > 0 and math.pi or 0))}, {0, 0, 0}}
	Heavy.had, spin, after, back = e, nil, nil, FAR + long(e)
	vise.log(string.format("superman: has it by its end, %.1f m from its middle, %.2f m wide there", math.abs(y), w * 2))
end
function Heavy.take(h, e, yaw)
	local y, z, w = tail(e)
	local p, r, a = nat("ENTITY::GET_ENTITY_ROTATION", "h,i32->v3", e, 2)
	if not Carry.grab(h, e) then return false end
	has(h, e, y, z, w or 0.12, yaw, p, r, a)
	return true
end
function Heavy.hold(h, down)
	local H = Carry.held
	if not down then was = nil return false end
	was = was or H or true
	if not H or H == was or H.ped or H.tail or H.swing or H.age < HOLD or is_air(H.e) then return false end
	local x, y, z = into(H.e, {nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)})
	has(h, H.e, bumper(H.e, {x or 0, y or 0, z or 0}))
	return true
end
function Heavy.wind() if not spin then spin = {t = 0, rate = 0, round = 0} end end
local function sway(H, dt, rate, gains, yaw, high)
	H.sway = H.sway or {{0, 0, 0}, {0, 0, 0}}
	local at, v = H.sway[1], H.sway[2]
	local k, SPRING = math.min(rate / 6, 1), SPRING * math.max(H.long or 1, 0.5) ^ -0.25
	local to = {-DROOP * math.exp(-rate / LIFTED) * math.clamp((high - 4) / (5 * (H.long or 1)), 0, 1) + TILTED * k * math.sin(yaw), -LEANS * k * (1 - 0.65 * math.clamp((rate - 6) / 3, 0, 1)), -math.clamp(gains * DRAGS, 0, 0.35) - 0.05 * k}
	for i = 1, 3 do
		v[i] += ((to[i] - at[i]) * SPRING ^ 2 - 2 * 0.8 * SPRING * v[i]) * dt
		at[i] += v[i] * dt
	end
end
function Heavy.tick(h, dt, down, yaw)
	local H = Carry.held
	Heavy.low = false
	if after then
		after.t += dt
		local k = math.min(after.t / after.over, 1)
		Heavy.yaw = wrap(after.from + after.left * (1 - (1 - k) ^ 2))
		Heavy.state = "tailoff"
		Flow.soft = {}
		if gripped then Grip.off(h) gripped = false end
		if k >= 1 then after, Heavy.yaw, Heavy.state = nil, nil, nil end
		return after ~= nil
	end
	if not (H and H.tail) then
		if gripped then Grip.off(h) gripped = false end
		spin, Heavy.yaw, Heavy.state = nil, nil, nil
		return false
	end
	Heavy.state = "tail"
	local high = nat("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND", "h,b->f32", h, true) or 9
	Heavy.low = high < math.max(5, 3.5 + H.tail[2] - size(H.e)[1][3])
	if Grip and H.age > (H.lay and 1 or 0.4) then
		local on = H.grip and Carry.sides(H)
		if on then Grip.tick(h, dt, {la = out_of(h, table.unpack(on[1])), ra = out_of(h, table.unpack(on[2]))}) gripped = true end
	end
	H.lay = H.lay or H.age < 0.2 and Flow.turn and math.abs(Flow.turn[4]) < 0.9
	Flow.soft = {arms = true, slow = H.lay, on = gripped and Grip.has and Grip.has()}
	local k = H.long or 1
	local fastest, winds, hardest = FASTEST * k ^ (k > 1 and -0.4 or -0.12), math.min(WINDS * k ^ 0.5, 7.5), HARDEST * k ^ -0.5
	local LEAST = math.min(LEAST, fastest * 0.6)
	if not spin then Heavy.yaw = nil sway(H, dt, 0, 0, yaw, high) return false end
	spin.t += dt
	spin.go = spin.go or not down
	local want = fastest * (1 - math.exp(-(spin.t / winds) ^ 1.8))
	if spin.go then want = math.max(want, LEAST) end
	local gains = math.min((want - spin.rate) * 6, hardest)
	spin.rate += gains * dt
	local full, pulls = math.min(spin.rate / fastest, 1), math.clamp(gains / hardest, 0, 1)
	Flow.lean, Flow.whirl = {BACK * full + 5 * pulls, -INTO * full, 0}, 0.7 * full + 0.3 * pulls
	local at, by = Heavy.yaw or yaw, spin.rate * dt
	H.swung = true
	sway(H, dt, spin.rate, gains, at, high)
	Heavy.yaw = wrap(at + by)
	spin.round += by
	local to = spin.go and spin.round > ROUND and spin.rate > LEAST * 0.8 and Carry.aim()
	if to then
		local x, y = nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
		local left = wrap(math.atan2(-(to[1] - x), to[2] - y) - math.pi / 2 - at)
		if left >= 0 and left <= by * 1.5 then
			vise.log(string.format("superman: throws it by its end after %.1f turns at %.1f rad/s", spin.round / 2 / math.pi, spin.rate))
			Carry.sling(to, Carry.cfg.throw_speed * (0.8 + 0.1 * spin.rate), spin.rate)
			local on = (left - by + math.pi / 2) % (2 * math.pi)
			if 2 * on / spin.rate < OUT then on += 2 * math.pi end
			after, spin = {t = 0, from = Heavy.yaw, left = on, over = 2 * on / spin.rate}, nil
		end
	end
	return true
end
function Heavy.wheel()
	if not Carry.held or Carry.held.ped then return end
	for name, by in pairs({INPUT_NEXT_WEAPON = 1.2, INPUT_PREV_WEAPON = 1 / 1.2}) do
		local k = vise.joaat(name)
		nat("PAD::ENABLE_CONTROL_ACTION", "i32,u32->", 0, k)
		if nat("PAD::IS_CONTROL_JUST_PRESSED", "i32,u32->b", 0, k) == true then zoom = math.clamp(zoom * by, 0.35, 3) end
	end
end
function Heavy.cam(way, me, dir)
	local H = Carry.held
	if not H or H.ped or not me then
		zoomed = nil
		return after and after.t < STAYS and (way > 0 and way or 501) + 400000 * math.floor(back * 10) or way
	end
	if zoomed ~= H.e then zoomed, zoom, wall, wall_t = H.e, 1, nil, 0 end
	local s = size(H.e)
	local lo, hi = s[1], s[2]
	local far = (H.tail and (spin and FAR + long(H.e) or math.max(HOLDS * long(H.e), 5)) or math.max(-lo[2], hi[2]) + 1.4 * math.max(hi[1], hi[3] - lo[3])) * zoom
	clock += 1
	if clock >= wall_t then
		wall_t = clock + 6
		local k = far + 4.5
		local p = cast(me, {me[1] - dir[1] * k, me[2] - dir[2] * k, me[3] - dir[3] * k}, 81, H.e)
		wall = p and math.sqrt((p[1] - me[1]) ^ 2 + (p[2] - me[2]) ^ 2 + (p[3] - me[3]) ^ 2) - 4.5 or nil
	end
	far = math.clamp(math.min(far, wall or far), 0, 500)
	return (way > 0 and way or 501) + 400000 * math.floor(far * 10 + 0.5)
end
return Heavy

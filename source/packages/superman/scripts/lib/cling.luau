--!nocheck
local Cling = {}
local Grip = require("@/grip")
local Flow = require("@/flow")
local Pummel = require("@/pummel")
local SIT, STAND, HANG = 0.25, 0.93, 1.08
local DOOR = 0.38
local ASTRIDE = {lazer = 3.1, mallard = 1.0}
local DOORS = {
	shamal = {x = -0.95, at = {4.38, -0.18}, la = {4.87, 0.42, in_ = 0.02}, ra = {4.54, 0.03, in_ = 0.02}},
	nimbus = {x = -0.90, at = {4.29, -0.20}, la = {4.78, 0.40}, ra = {4.44, 0.02}},
	["216cstreamer"] = {x = -0.90, at = {3.19, -0.60}, la = {3.68, 0.02}, ra = {3.36, -0.38}},
	mammatus = {x = -0.75, at = {0.33, 0.12}, la = {0.82, 0.74}, ra = {0.46, 0.38}},
	jet = {kind = "crouch", away = 0.5, face = {0.985, -0.17, 0}, bare = true, x = -2.36, at = {29.78, -1.93}, la = {30.10, -1.42, x = -1.94, flat = true}, ra = {29.36, -1.14, x = -2.02, flat = true},
		ll = {30.08, -2.70, x = -2.50}, rl = {29.42, -2.64, x = -2.66}},
	jet2 = {kind = "crouch", away = 0.5, face = {0.97, -0.24, 0}, x = -1.70, at = {18.72, 0.78}, la = {19.04, 1.27, flat = true}, ra = {18.46, 1.55, flat = true}, ll = {18.98, 0.05, wall = true}, rl = {18.40, 0.12, wall = true}},
	dodo = {x = -0.65, at = {0.08, 0.17}, la = {0.38, 0.69, in_ = 0.02}, ra = {0.20, 0.40, rim = true}, ll = {0.38, -0.58, x = -1.08}, rl = {-0.03, -0.58, x = -1.08}},
	duster = {x = -0.48, at = {-0.06, 0.33}, la = {0.30, 0.47, rim = true}, ra = {0.0, 0.45, rim = true}, ll = {0.24, -0.23, x = -0.88}, rl = {-0.18, -0.33, x = -0.88}},
	duster2 = {x = -0.60, at = {-1.02, 0.60}, la = {-0.66, 1.08, rim = true}, ra = {-1.20, 0.78, rim = true}, ll = {-0.76, -0.14, x = -0.92}, rl = {-1.08, -0.24, x = -0.92}},
}
for _, t in ipairs({ASTRIDE, DOORS}) do
	local names = {}
	for k in pairs(t) do table.insert(names, k) end
	for _, k in ipairs(names) do t[tonumber(vise.mm3_64(k))], t[k] = t[k], nil end
end
local WALL, STEP, AHEAD = 0.31, 0.30, 0.314
local HITS, OUT, DONE = {0.4, 0.82, 1.24}, 2.05, 3.4
local TIPS = {{0, 0}, {0.12, -0.5}, {0.42, -0.55}, {0.72, -1}, {0.95, -1.5}, {1.2, -2}}
local DRAWN = {{0, 0}, {0.12, -0.5}, {0.5, -0.5}, {1, 0}}
local BLOWS = 3
local SPOTS = {cross = {-0.03, 0.36}, hammer = {-0.07, 0.44}, swing = {0.05, 0.3}, both = {0, 0.4}}
local REST = {cross = 0.085, hammer = 0.05, swing = 0.08, both = 0.06}
local LIMBS = {cling = {"la", "ll", "rl"}, hang = {"la"}}
local EASE = 9
local nat, cast, size, anchor, quat, unquat, pilot, ripped, heli
local is_air, speed, water, blind
local wreck
local pull
local door
local kind, away = "door", DOOR
local swung, blown, held_t = nil, 0, 0
local blow, again, done, hit_e, pins, shut_t, struck
local jolt, loose = {0, 0}, 0
local p, n, under, face, q, at, sent
function Cling.setup(o) nat, cast, size, anchor, quat, unquat, pilot, ripped, heli = o.nat, o.cast, o.size, o.anchor, o.quat, o.unquat, o.pilot, o.ripped, o.heli is_air, speed, water, blind, struck = o.is_air, o.speed, o.water, o.blind, o.struck Grip.setup(nat) end
local function add(a, b) return {a[1] + b[1], a[2] + b[2], a[3] + b[3]} end
local function sub(a, b) return {a[1] - b[1], a[2] - b[2], a[3] - b[3]} end
local function mul(a, k) return {a[1] * k, a[2] * k, a[3] * k} end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function cross(a, b) return {a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1]} end
local function len(a) return math.sqrt(dot(a, a)) end
local function unit(a) local l = len(a) return l > 1e-4 and mul(a, 1 / l) or nil end
local function v3(x, y, z) return x and {x, y or 0, z or 0} or nil end
local function coords(e) return v3(nat("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, true)) end
local function out_of(e, o) return v3(nat("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, o[1], o[2], o[3])) end
local function into(e, w) return v3(nat("ENTITY::GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS", "h,v3->v3", e, w[1], w[2], w[3])) end
local function way_in(e, d)
	local c = coords(e)
	local a, b = c and into(e, c), c and into(e, add(c, d))
	return a and b and unit(sub(b, a)) or nil
end
local function turned(f, u)
	local x = cross(f, u)
	return quat(math.asin(math.clamp(f[3], -1, 1)), math.atan2(-f[1], f[2]), math.atan2(-x[3], u[3]))
end
local function flat(d, u)
	return unit(sub(d, mul(u, dot(d, u))))
end
local function skin(e, a, b, me)
	local wa, wb = out_of(e, a), out_of(e, b)
	if not (wa and wb) then return end
	local w, m, who, back = cast(wa, wb, me, {anchor.object() or false}, 2)
	if not w or who ~= e or back then return end
	local g, o = into(e, w), into(e, add(w, m))
	local way = g and o and unit(sub(o, g))
	if way then return g, way end
end
function Cling.flies(e)
	if not (e and nat("ENTITY::IS_ENTITY_A_VEHICLE", "h->b", e) == true and is_air(e)) then return false end
	local at, high, v = coords(e), nat("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND", "h,b->f32", e, true) or 0, speed(e)
	local w, deep, lo = at and water(at), math.max(6, -v[3] * 0.6), size(e)[1][3]
	if high <= deep or nat("ENTITY::IS_ENTITY_IN_AIR", "h->b", e) ~= true and len(v) < 8 then
		if not at or blind() or cast({at[1], at[2], at[3] + math.min(0, lo + 1.5)}, {at[1], at[2], at[3] + lo - deep}, nat("PLAYER::PLAYER_PED_ID", "->h"), nil, 1) then return false end
		high = deep + 1
	end
	return math.min(high, w and at[3] - w or high) > deep
end
local function axes(h)
	local c = coords(h)
	local f, u = c and out_of(h, {0, 1, 0}), c and out_of(h, {0, 0, 1})
	return c, f and unit(sub(f, c)), u and unit(sub(u, c))
end
local function bone(e, name)
	local k = vise.joaat(name)
	k = nat("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,i32->i32", e, k >= 2 ^ 31 and k - 2 ^ 32 or k)
	local w = k and k > 0 and v3(nat("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", e, k))
	return w and into(e, w) or nil
end
local function controls(e)
	local c = pilot(e)
	c = c and coords(c)
	return c and into(e, c) or bone(e, "seat_dside_f")
end
local function model(e) return tonumber(nat("ENTITY::GET_ENTITY_MODEL", "h->u64", e) or 0) end
function Cling.by_door(e) return not ASTRIDE[model(e)] end
local function spot(e, hi)
	local c, by = controls(e), ASTRIDE[model(e)]
	if c and by then return c[2] - by end
	return c and c[2] > 0 and c[2] < hi[2] and c[2] - 3.1 or hi[2] * 0.4
end
local function doorway(e, me)
	local c, k, lo, hi = controls(e), bone(e, "handle_dside_f"), table.unpack(size(e))
	local plane = not heli(e)
	if plane then k = k or bone(e, "door_dside_f") c = k or c end
	local y, z = k and k[2] + (plane and 0.05 or 0.25) or c and c[2] or hi[2] * 0.35, c and c[3] or 0
	for i = 0, 8 do
		local a, b = skin(e, {math.max(lo[1], -4) - 0.3, y - i * 0.25, z + 0.25}, {0, y - i * 0.25, z + 0.25}, me)
		if a and b[1] < -0.5 then
			local s = plane and k and skin(e, {a[1] - 1, k[2], k[3]}, {0, k[2], k[3]}, me)
			if plane and k then k = {math.min(k[1], s and s[1] or a[1]), k[2], k[3]} end
			return {a[1], a[2], z}, unit({b[1], b[2], 0}), k or {a[1], a[2] - 0.25, z - 0.1}
		end
	end
end
local function holds(e, me, g, k)
	local x, y, z = g[1], g[2], g[3]
	local function hull(dy, h) return skin(e, {x - 2, y + dy, h}, {0, y + dy, h}, me) end
	local function roof(dy)
		local up = {}
		for i = 0, 16 do
			local s = hull(dy, z + 0.45 + i * 0.05)
			if not s or #up > 0 and (s[1] - up[#up][1] > 0.08 or s[1] - up[#up][1] < -0.3) then break end
			up[#up + 1] = s
		end
		return up
	end
	local up, step, wide = roof(0.28), nil, nil
	for i = 0, 8 do
		local s = skin(e, {x - 0.08 - i * 0.06, y, z - 0.35}, {x - 0.08 - i * 0.06, y, z - 2.2}, me)
		if s and (not step or s[3] > step[3] + 0.05) then step, wide = s, s[1]
		elseif s and math.abs(s[3] - step[3]) < 0.05 then wide = s[1] end
	end
	local mid = math.clamp(#up > 0 and up[#up][3] - 0.9 or z - 0.15, k[3] - 0.12, k[3])
	if step then mid = math.min(mid, math.max(mid - 0.2, step[3] + 0.52)) end
	local on = {ra = {k[1] - 0.09, k[2], k[3] + 0.03}}
	local arm = {x - DOOR, y + 0.2, mid + 0.5}
	for _, dy in ipairs({0.28, 0.14, 0}) do
		local r = dy == 0.28 and up or roof(dy)
		for i = #r, 1, -1 do
			local w = {r[i][1] - 0.05, r[i][2], r[i][3] - 0.03}
			if len(sub(w, arm)) < 0.56 then
				if not on.la or w[3] > on.la[3] + 0.04 then on.la = w end
				break
			end
		end
	end
	if step and mid - step[3] > 0.45 and mid - step[3] < 0.86 then
		on.ll, on.rl = {(step[1] + wide) / 2, y + 0.15, step[3] + 0.09}, {(step[1] + wide) / 2, y - 0.15, step[3] + 0.09}
	else
		for i = 0, 8 do
			local a, b = hull(0.15, mid - 0.72 + i * 0.05), hull(-0.15, mid - 0.72 + i * 0.05)
			if a and b and math.max(a[1], b[1]) < x + 0.3 then on.ll, on.rl = {a[1] - 0.13, a[2], a[3]}, {b[1] - 0.13, b[2], b[3]} break end
		end
	end
	return mid, on
end
local function fitted(e, d, me)
	local function on(w)
		if w.x then return w.x end
		local s = skin(e, {d.x - 1, w[1], w[2]}, {0, w[1], w[2]}, me)
		return s and math.abs(s[1] - d.x) < 0.35 and s[1] or d.x
	end
	local x = d.kind and on(d.at) or math.min(on(d.at), on(d.la), on(d.ra))
	local function foot(w)
		if not w or w.x then return w and {w.x, w[1], w[2] + 0.09} end
		if w.wall then return {on(w) - 0.13, w[1], w[2] + 0.09} end
		for i = 2, 6 do
			local s = skin(e, {x - i * 0.08, w[1], w[2] + 0.3}, {x - i * 0.08, w[1], w[2] - 0.3}, me)
			if s and math.abs(s[3] - w[2]) < 0.15 then return {s[1] + (w.in_ or 0), w[1], s[3] + 0.09} end
		end
		return {on(w) - 0.12, w[1], w[2] + 0.09}
	end
	local function hand(w, off)
		if w.rim then return {on({w[1], w[2] - 0.08}) - 0.02, w[1], w[2] + 0.05, f = {0.94, 0.25, -0.22}, p = {-0.2, 0, -1}} end
		return {on(w) - off - (w.flat and 0.02 or 0) + (w.in_ or 0), w[1], w[2], f = w.flat and {0.4, 0.1, 0.91} or nil, p = w.flat and {0.91, 0, -0.4} or nil}
	end
	return {x, d.at[1], d.at[2]}, {-1, 0, 0}, {la = hand(d.la, 0.038), ra = hand(d.ra, 0.04), ll = foot(d.ll), rl = foot(d.rl)}
end
function Cling.goal(h, e, by, below)
	local c = coords(h)
	local me, lo, hi = c and into(e, c), table.unpack(size(e))
	if not me then return end
	if by and not below then
		local d = DOORS[model(e)]
		if d then return out_of(e, {d.x - 0.9, d.la[1], d.at[2]}) end
		local a, b = doorway(e, h)
		if a then return out_of(e, add(a, mul(b, DOOR + 0.3))) end
		if heli(e) then return out_of(e, {-math.min(hi[1], 2), hi[2] * 0.35, 0}) end
	end
	if not below and me[3] < hi[3] * 0.6 then return out_of(e, {(me[1] < 0 and -1 or 1) * math.min(hi[1], 4), spot(e, hi) + 1, hi[3] * 0.6 + 1.5}) end
	return out_of(e, {0, below and math.clamp(me[2], lo[2] * 0.3, hi[2] * 0.6) or spot(e, hi), below and lo[3] - HANG or hi[3] * 0.6 + 0.8})
end
function Cling.round(h, g, from)
	local e = g.e
	local t = DOORS[model(e)]
	local at = t and t.bare and into(e, from)
	if at and at[1] > t.x - 0.2 then
		g.to = out_of(e, at[3] < 2.3 and {at[1] * 0.6, t.at[1], 3.5} or {t.x - 4, t.at[1], 2.5})
		return true
	end
	local function free(to)
		local w, _, who = cast(from, to, h, {anchor.object() or false}, 2)
		return not w or who ~= e
	end
	local me, d, lo, hi = into(e, from), into(e, g.to), table.unpack(size(e))
	if not (me and d) or free(g.to) then return false end
	for _, o in ipairs({{d[1] - 4, d[2], d[3]}, {d[1] - 4, d[2], hi[3] + 2}, {d[1] - 4, d[2], lo[3] - 2}, {d[1] - 4, hi[2] + 3, d[3]}, {me[1], me[2], hi[3] + 2}}) do
		local w = out_of(e, o)
		if w and len(sub(o, me)) > 1.5 then
			g.to = w
			if free(w) then break end
		end
	end
	return true
end
function Cling.hides(h, eye)
	local c = coords(h)
	local _, _, who = cast(c, eye, h, {anchor.object() or false}, 2)
	return who ~= nil and who == Cling.e
end
function Cling.comes(go)
	go.flat = go.flat or go.d > 7
	return (go.over or go.flat and go.d > (go.tail and 0 or 4.5)) and "reach" or "near"
end
local LEAD = {la = 0, ll = 0.3, rl = 0.4, ra = 0.5}
function Cling.start(h, e, by, below, vel)
	local c, f, u = axes(h)
	local me = c and into(e, c)
	if not (me and f and u) then return false end
	local lo, hi = table.unpack(size(e))
	local mid = (lo[3] + hi[3]) / 2
	under = below
	if under == nil then under = me[3] < mid - 0.5 end
	local from, till = math.clamp(me[2], lo[2] * 0.4, hi[2] * 0.6), hi[2] * 0.6
	if not under then from = spot(e, hi) till = from - 3 end
	local top, foot = heli(e) and math.min(hi[3], 1.1) or hi[3] + 0.5, lo[3] - 0.5
	local g, m, k
	door, kind, away, swung = nil, "door", DOOR, nil
	local d = by and not under and DOORS[model(e)]
	if d then
		g, m, door = fitted(e, d, h)
		kind, away, swung = d.kind or d.ll and "step" or "wall", d.away or d.ll and STEP or WALL, {0, 0, 0}
		held_t = 0
		local v = vel and sub(vel, speed(e))
		local w = v and len(v) > 0.1 and way_in(e, v)
		if w then swung = mul(w, math.min(len(v), 3.2)) end
	elseif by and not under then
		g, m, k = doorway(e, h)
		if g then g[3], door = holds(e, h, g, k) end
	end
	for i = 0, door and -1 or 24 do
		local y = i > 12 and from * (24 - i) / 12 or from + (till - from) * i / 12
		g, m = skin(e, {0, y, under and foot or top}, {0, y, under and top or foot}, h)
		if g and math.abs(m[3]) > 0.35 then break end
		g = nil
	end
	if not g then return false end
	local lf, lu = way_in(e, f), way_in(e, u)
	if not (lf and lu) then return false end
	Cling.e, Cling.mine, p, n, at, q, sent, pull = e, nil, g, m, me, turned(lf, lu), nil, nil
	blow, again, pins, jolt, loose = nil, nil, nil, {0, 0}, 0
	if hit_e ~= e then hit_e, done = e, 0 end
	under, wreck = m[3] < 0, nat("ENTITY::IS_ENTITY_DEAD", "h->b", e) == true
	face = d and d.face or d and {math.cos(AHEAD), math.sin(AHEAD), 0} or door and mul(n, -1) or flat(under and lf or {0, 1, 0}, n) or {0, 1, 0}
	return true
end
function Cling.rip(who)
	if not Cling.e or under or pull or Cling.mine or not who then return false end
	blow, again = nil, nil
	pull = {t = 0, who = who}
	return true
end
local function ways()
	if under then return mul(n, -1), {0, 0, 0}, {0, 0, 0} end
	local to = door and mul(n, -1) or flat(face, n) or face
	local up = door and {0, 0, 1} or n
	return to, cross(up, to), up
end
local ORDER, LOW = {"cross", "hammer", "swing"}, {"cross", "swing"}
local turn_ = 0
local function begin(h)
	local e, k = Cling.e, door and kind or under and "hang" or "cling"
	local over = add(at, {0, 0, 0.7})
	local low = door and (skin(e, over, add(over, {0, 0, 0.9}), h) or skin(e, add(over, {0, 0, 0.9}), over, h)) ~= nil
	if done > BLOWS and not wreck then done = 0 end
	local last = not wreck and done == BLOWS
	local set = low and LOW or ORDER
	turn_ += 1
	local name = set[(low and done or turn_) % #set + 1]
	local final = not low and (not door or door.ll) and Pummel.has(k, "both") and "both" or "swing"
	if last then name = final elseif done == BLOWS - 1 and name == final then name = "cross" end
	local B = Pummel.start(k, name, blow)
	local to, left, up = ways()
	local s = SPOTS[name]
	B.last, B.to, B.spots = last, to, {}
	for _, l in ipairs(name == "both" and {"ra", "la"} or {"ra"}) do
		local side = s[1] + (name == "both" and (l == "la" and 0.07 or -0.07) or 0)
		local c = under and add(add(at, {0, 0, 0.45}), mul(face, 0.16)) or add(add(at, mul(left, side)), door and mul(up, s[2]) or add(mul(to, 0.5), mul(up, 0.4)))
		local way = (door or under) and to or mul(up, -1)
		local w = skin(e, sub(c, mul(way, 0.3)), add(c, mul(way, 1.2)), h)
		if door and (not w or math.abs(dot(sub(w, p), n)) > 0.3) then w = sub(c, mul(n, dot(sub(c, p), n))) end
		B.spots[l] = {w or add(c, mul(way, under and 0.55 or 0.4 + SIT)), way}
	end
	blow, again = B, nil
	done += 1
	vise.log("superman: " .. name .. " from where he hangs" .. (last and ", the last one" or ""))
end
function Cling.strike()
	if not Cling.e or pull or Cling.mine or blow and blow.last and not wreck then return false end
	again = true
	return true
end
local function burst() wreck, jolt[2], loose = true, jolt[2] + 3.4, 0.9 end
local function strikes(h, dt, late)
	if again and (not blow or Pummel.free(blow)) and (Grip.has() or not vise.anim) then begin(h) end
	if not blow then return end
	local e, B = Cling.e, blow
	if not door and not pins then
		pins = {}
		for _, l in ipairs(LIMBS[under and "hang" or "cling"]) do pins[l] = into(e, sub(Grip.at(h, l), late)) end
	end
	local bones, tilt, away, hold, there, hit = Pummel.tick(B, dt)
	local limbs, trunk, hands = {}, {}, {}
	for b, r in pairs(bones) do
		local limb = string.find(b, "arm") or string.find(b, "hand") or string.find(b, "thigh") or string.find(b, "calf") or string.find(b, "foot")
		if limb then limbs[b] = r else trunk[b] = r end
	end
	Flow.blow = trunk
	for l, s in pairs(B.spots) do
		if there > 0 then hands[l] = {o = sub(s[1], mul(s[2], REST[B.name] - 0.03 * there)), w = there, fist = true} else hands[l] = {w = hold} end
	end
	if B.name == "swing" and not under then hands.rl = {w = B.t < B.R.at[2] and 1 - math.min(B.t / 0.12, 1) or math.clamp((B.t - B.len + 0.35) / 0.3, 0, 1)} end
	shut_t = (shut_t or 0) - dt
	if shut_t <= 0 then
		shut_t = 0.1
		local rows, k = {}, math.clamp(math.min(B.t, B.len - 0.1 - B.t) / 0.15, 0, 1)
		for b, r in pairs(Pummel.shut(B.kind)) do
			if B.name == "both" or string.find(b, "_r_") then
				local a = math.sqrt(r[1] ^ 2 + r[2] ^ 2 + r[3] ^ 2)
				local s = math.sin(math.rad(a * k) / 2) / a
				rows[b] = {rot = {x = r[1] * s, y = r[2] * s, z = r[3] * s, w = math.cos(math.rad(a * k) / 2)}}
			end
		end
		if next(rows) then pcall(Grip.put, h, rows, {additive = true, weight = 1, ttl = 250}) end
	end
	if hit then
		jolt[2] += 0.45
		local s, c = B.spots.ra, coords(e)
		local w, d = out_of(e, s[1]), unit(sub(out_of(e, s[2]), c))
		if w and struck then struck(e, w, d, done, B.last) end
	end
	if B.t >= B.len then blow = nil end
	local to, left, up = ways()
	local k = under and 0.4 or door and 1 or 0.7
	return limbs, tilt, add(add(mul(to, -away[1] * k), mul(left, away[2] * k)), mul(up, away[3] * k)), hands
end
function Cling.tick(h, dt, stands)
	local e = Cling.e
	if not e or nat("ENTITY::DOES_ENTITY_EXIST", "h->b", e) ~= true then return nil end
	if not wreck and nat("ENTITY::IS_ENTITY_DEAD", "h->b", e) == true then burst() end
	if pull then
		local was = pull.t
		pull.t += dt
		for _, t in ipairs(HITS) do if was < t and pull.t >= t then ripped("glass", h, e, pull.who) end end
		if was < OUT and pull.t >= OUT then Cling.mine = ripped("out", h, e, pull.who) and pull.who or nil end
		if Cling.mine then
			local s, tip, tips = pull.t - OUT, nil, door and DRAWN or TIPS
			for i = 2, #tips do
				local a, b = tips[i - 1], tips[i]
				if s < b[1] then tip = a[2] + (b[2] - a[2]) * math.max(s - a[1], 0) / (b[1] - a[1]) break end
			end
			ripped("tip", h, e, tip)
		end
		if pull.t >= DONE then pull = nil end
	end
	local k = 1 - math.exp(-EASE * dt)
	local up = pull and pull.t > OUT + 0.15 or not pull and (stands or Cling.mine)
	local over = not under and (up or door) and {0, 0, 1} or n
	local goal = add(p, mul(door and n or over, door and away or under and HANG or up and STAND or SIT))
	if swung then
		blown += dt
		held_t += dt
		local wind = math.clamp(len(speed(e)) / 40, 0.55, 1)
		goal = add(goal, {0.018 * wind * math.sin(blown * 5.9), -0.05 * wind + 0.035 * wind * math.sin(blown * 2.3), 0.025 * wind * math.sin(blown * 2.9 + 1)})
		local s = math.min(dt, 0.05)
		for i = 1, 3 do swung[i] += (sub(goal, at)[i] * 90 - swung[i] * 11.5) * s end
		at = add(at, mul(swung, s))
		local deep = dot(sub(at, p), n) - away + 0.09
		if deep < 0 then at = sub(at, mul(n, deep)) swung = sub(swung, mul(n, math.min(dot(swung, n), 0))) end
	else
		at = add(at, mul(sub(goal, at), k))
	end
	local to, s = turned(flat(face, over) or face, under and mul(n, -1) or over), 0
	for i = 1, 4 do s += q[i] * to[i] end
	s = s < 0 and -1 or 1
	local l = 0
	for i = 1, 4 do q[i] += (to[i] * s - q[i]) * k l += q[i] * q[i] end
	for i = 1, 4 do q[i] /= math.sqrt(l) end
	local late = sub(coords(h), out_of(e, sent and sent[1] or at))
	local limbs, tilt, off, hands = strikes(h, dt, late)
	local here, r = at, q
	if off then
		here = add(at, off)
		r = Flow.times({q[2], q[3], q[4], q[1]}, tilt)
		r = {r[4], r[1], r[2], r[3]}
	end
	for i = 1, 2 do jolt[2] += (-70 * jolt[1] - 9 * jolt[2]) * math.min(dt, 0.05) / 2 jolt[1] += jolt[2] * math.min(dt, 0.05) / 2 end
	loose = math.max(0, loose - dt)
	if math.abs(jolt[1]) > 0.001 then here = sub(here, mul((ways()), jolt[1] * (under and 0.3 or 1))) end
	local a, b, c = unquat(r)
	if not sent or len(sub(here, sent[1])) > 0.002 or math.abs(a - sent[2]) + math.abs(b - sent[3]) + math.abs(c - sent[4]) > 0.002 then
		anchor.hang(e, here, a, b, c)
		sent = {here, a, b, c}
	end
	anchor.ready()
	local fixed = door ~= nil or blow ~= nil
	Flow.soft = {arms = fixed, legs = fixed, on = Grip.has()}
	if not (door or blow) then pins = nil Grip.tick(h, dt, {}) end
	if door or blow then
		local on = {}
		for l, o in pairs(door or pins or {}) do if (l ~= "ra" or not (pull or Cling.mine)) and not (swung and held_t < LEAD[l]) and not (loose > 0 and loose < 0.8 and (l == "ll" or l == "rl")) then
			local w = add(out_of(e, o), late)
			if o.f then local c = coords(e) w.f, w.p = unit(sub(out_of(e, o.f), c)), unit(sub(out_of(e, o.p), c)) end
			on[l] = w
		end end
		for l, s in pairs(hands or {}) do
			local w = s.o and add(out_of(e, s.o), late) or on[l]
			if w then w.w, w.fist = s.w, s.fist on[l] = w end
		end
		Grip.tick(h, dt, on, swung and 0.05, limbs)
	end
	if door then return kind .. (pull and "_pull" or Cling.mine and "_have" or "") end
	return pull and "pull" or Cling.mine and "have" or under and "hang" or "cling"
end
function Cling.off(h)
	local e = Cling.e
	Cling.e, Cling.mine, pull, blow, again, pins = nil, nil, nil, nil, nil, nil
	Grip.off(h)
	local c, f, u = axes(h)
	local mid = e and coords(e)
	local w = mid and out_of(e, n)
	return f and u and turned(f, u), w and unit(sub(w, mid)) or {0, 0, 1}
end
return Cling

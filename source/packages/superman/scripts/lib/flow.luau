--!nocheck
local Flow = {}
local Layers = require("@/layers")
local Air = require("@/airposes")
local api = vise.anim and vise.anim.pose
local PARTS = {chest = {13, 0.85}, arms = {8, 0.8}, thighs = {5.5, 0.78}, calves = {4.2, 0.76}, feet = {3.5, 0.76}}
local SIGNALS = {"lat", "vert", "push", "ahead", "side", "lift", "spin", "fast", "k", "bank", "climb", "carve", "skim", "swim", "brace", "still", "open", "whirl"}
local OPEN, AHEAD = 3.5, 4
local GIVE = 0.32
local at, still, t, told = {}, true, 0, false
Flow.sent, Flow.last = 0, {}
for p in pairs(PARTS) do at[p] = {} for _, s in ipairs(SIGNALS) do at[p][s] = {0, 0} end end
local function clamp(v, m) return math.clamp(v, -m, m) end
local function spring(s, to, w, z, dt)
	local n = math.max(1, math.ceil(dt * w * 4))
	for _ = 1, n do
		s[2] += ((to - s[1]) * w * w - 2 * z * w * s[2]) * dt / n
		s[1] += s[2] * dt / n
	end
end
local SPRINGS = {spine = {10.5, 0.9}, neck = {12, 0.95}, head = {12, 0.95}, clavicle = {9, 0.86}, upperarm = {8.2, 0.8}, forearm = {7.2, 0.75}, hand = {6.6, 0.72}, thigh = {7, 0.8}, calf = {5.9, 0.75}, foot = {5.2, 0.72}}
local LIES, LEAVES, SWINGS, EARLY = {6.8, 0.92}, {20, 1}, {5.4, 0.62}, 0.12
local ONE = {0, 0, 0, 1}
local function times(a, b)
	return {a[4] * b[1] + a[1] * b[4] + a[2] * b[3] - a[3] * b[2], a[4] * b[2] - a[1] * b[3] + a[2] * b[4] + a[3] * b[1], a[4] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[4], a[4] * b[4] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3]}
end
local function by(x, y, z)
	local a = math.sqrt(x * x + y * y + z * z)
	if a < 1e-4 then return ONE end
	local s = math.sin(math.rad(a) / 2) / a
	return {x * s, y * s, z * s, math.cos(math.rad(a) / 2)}
end
local function pull(r, to, k, z, dt)
	local n = math.max(1, math.ceil(dt * k * 3))
	local s = dt / n
	for _ = 1, n do
		local q, v = r.q, r.v
		local d = times({-q[1], -q[2], -q[3], q[4]}, to)
		if d[4] < 0 then d = {-d[1], -d[2], -d[3], -d[4]} end
		local l = math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
		local a = (l > 1e-6 and 2 * math.atan2(l, d[4]) / l or 2) * k * k
		for i = 1, 3 do v[i] += (d[i] * a - 2 * z * k * v[i]) * s end
		q = times(q, by(math.deg(v[1] * s), math.deg(v[2] * s), math.deg(v[3] * s)))
		l = math.sqrt(q[1] * q[1] + q[2] * q[2] + q[3] * q[3] + q[4] * q[4])
		r.q = {q[1] / l, q[2] / l, q[3] / l, q[4] / l}
	end
end
local rig, lies, hands, shut_t, rigged = {}, {q = ONE, v = {0, 0, 0}}, {0, 0}, 0, false
for i, bone in ipairs(Air.bones) do
	local how
	for name, x in pairs(SPRINGS) do if string.find(bone, name) then how = x end end
	rig[i] = {bone = bone, q = ONE, v = {0, 0, 0}, how = how}
end
Flow.rig, Flow.lies = rig, lies
local function place(P, list, i, n, at)
	local x = math.clamp((at + EARLY) * Air.rate, 0, P.n - 1)
	local k = math.min(math.floor(x), math.max(P.n - 2, 0))
	local j, w = P.n > 1 and k + 1 or k, x - k
	local a, b = k * n + i, j * n + i
	return list[a] * (1 - w) + list[b] * w, (list[a + 1] or 0) * (1 - w) + (list[b + 1] or 0) * w, (list[a + 2] or 0) * (1 - w) + (list[b + 2] or 0) * w
end
local function holds(soft, bone)
	if not soft then return false end
	return soft.arms and (string.find(bone, "arm") or string.find(bone, "hand")) or soft.legs and (string.find(bone, "thigh") or string.find(bone, "calf") or string.find(bone, "foot"))
end
local function strive(air, at, dt, soft, lean)
	local P = air and Air[air]
	if not (P or rigged or lean) then return false end
	local most = 0
	local function go(r, to, how)
		pull(r, to, how[1], how[2], dt)
		most = math.max(most, 1 - math.abs(r.q[4]), math.abs(r.v[1]) + math.abs(r.v[2]) + math.abs(r.v[3]))
	end
	for i, r in ipairs(rig) do go(r, P and by(place(P, P.turns, i * 3 - 2, #rig * 3, at)) or ONE, (P or soft and not holds(soft, r.bone)) and r.how or soft and soft.slow and SWINGS or LEAVES) end
	go(lies, P and by(place(P, P.tilt, 1, 3, at)) or lean and by(lean[1], lean[2], lean[3]) or ONE, P and LIES or soft and SWINGS or LEAVES)
	local l, r = 0.5, 0.5
	if P then l, r = place(P, P.fists, 1, 2, at) end
	for i, x in ipairs({l, r}) do hands[i] += ((x - 0.5) * 2 - hands[i]) * (1 - math.exp(-9 * dt)) end
	rigged = P ~= nil or lean ~= nil or most > 0.01
	if not rigged then
		for _, r in ipairs(rig) do r.q, r.v = ONE, {0, 0, 0} end
		lies.q, lies.v, hands[1], hands[2] = ONE, {0, 0, 0}, 0, 0
	end
	return true
end
Flow.times = times
function Flow.spun(q, v)
	local r = times(times(q, {v[1], v[2], v[3], 0}), {-q[1], -q[2], -q[3], q[4]})
	return {r[1], r[2], r[3]}
end
function Flow.tilted(q, yaw)
	local r = {q[2], q[3], q[4], q[1]}
	if rigged then r = times(r, lies.q) end
	local a = (yaw or 0) / 2
	Flow.turn = times({0, 0, -math.sin(a), math.cos(a)}, r)
	if not rigged then return q end
	return {r[4], r[1], r[2], r[3]}
end
local bumps, beat = {}, 0
local touched = {}
local function part(bone)
	return (string.find(bone, "arm") or string.find(bone, "clav") or string.find(bone, "hand")) and "arms" or string.find(bone, "thigh") and "thighs" or string.find(bone, "calf") and "calves"
		or string.find(bone, "foot") and "feet" or "chest"
end
local OF = {}
for _, L in pairs(Layers) do for bone in pairs(L.bones) do OF[bone] = part(bone) end end
function Flow.lay(put, name, weight, at_s, m)
	local L = Layers[name]
	local x = at_s * L.rate
	x = L.loop and x % L.n or math.min(x, L.n - 1)
	local i = math.floor(x)
	local f, j = x - i, L.loop and (i + 1) % L.n or math.min(i + 1, L.n - 1)
	for bone, r in pairs(L.bones) do
		local p = OF[bone]
		if p ~= "arms" or name == "brace" or m.pose == 1 or m.pose == 2 and string.find(bone, "_r_") then
			local w = weight(p)
			local function v(k) return (r[i * 3 + k] * (1 - f) + r[j * 3 + k] * f) * w end
			touched[bone] = true
			put(bone, v(1), v(2), v(3))
		end
	end
end
function Flow.bump(side, k)
	if #bumps > 2 then table.remove(bumps, 1) end
	table.insert(bumps, {side = side, k = k, t = 0})
end
local function shape(v, m)
	local b, c, a, l, k, f = {}, v.chest, v.arms, v.thighs, v.calves, v.feet
	local function put(name, x, y, z)
		local r = b[name]
		if r then r[1] += x r[2] += y r[3] += z else b[name] = {x, y, z} end
	end
	for _, n in ipairs({"skel_spine1", "skel_spine3", "skel_spine5"}) do put(n, 2.5 * c.lat + 1 * c.bank, -9.5 * c.lat, -5 * c.vert - 1.5 * math.max(0, c.climb)) end
	put("skel_neck1", 7 * c.lat + 9 * c.bank, -9 * c.lat, -11 * c.vert) put("skel_head", 9 * c.lat + 12 * c.bank, -12 * c.lat, -11 * c.vert)
	put("skel_l_thigh", 0, 16 * l.lat, 10 * math.max(0, l.vert) - 8 * math.min(0, l.vert) + 7 * math.max(0, l.push) - 3 * math.min(0, l.push)) put("skel_r_thigh", 0, 16 * l.lat, 12 * math.max(0, l.vert) - 8 * math.min(0, l.vert) + 7 * math.max(0, l.push) - 3 * math.min(0, l.push))
	local kick = 1.5 * math.min(1, math.abs(l.lat) * 1.6) * math.sin(t * 3.4)
	put("skel_l_thigh", 0, 0, kick) put("skel_r_thigh", 0, 0, -kick)
	local give = 8 * math.min(1.6, math.sqrt(k.lat * k.lat + 0.25 * k.vert * k.vert)) + 16 * math.max(0, -k.push)
	put("skel_l_calf", 0, 0, -give * (1 + 0.15 * clamp(k.bank, 1))) put("skel_r_calf", 0, 0, -give * (1 - 0.15 * clamp(k.bank, 1)))
	put("skel_l_foot", 0, 7 * f.lat, -3 * f.vert) put("skel_r_foot", 0, 7 * f.lat, -4 * f.vert)
	local shut = 4.5 * math.min(1, 1.3 * math.abs(l.bank))
	local rises, dives = math.max(0, l.climb), math.max(0, -l.climb)
	put("skel_l_thigh", 0, -shut, l.bank - 10 * rises) put("skel_r_thigh", 0, shut, -l.bank - 8 * rises)
	put("skel_l_calf", 0, 0, -9 * math.max(0, k.climb) + 4 * math.max(0, -k.climb)) put("skel_r_calf", 0, 0, -14 * math.max(0, k.climb) + 8 * math.max(0, -k.climb))
	local lead_l, lead_r = m.pose == 1, m.pose == 1 or m.pose == 2
	local open = 7 * math.min(1.6, math.sqrt(a.lat * a.lat + a.vert * a.vert)) + 12 * math.max(0, -a.push)
	for s, lead in pairs({l = lead_l, r = lead_r}) do
		local out = s == "l" and 1 or -1
		if lead then
			put("skel_" .. s .. "_upperarm", 0, 11 * a.lat - 5 * out * math.max(0, -a.climb), 9 * a.vert - 6 * out * a.bank + 9 * math.max(0, a.climb)) put("skel_" .. s .. "_forearm", 0, 0, 11 * math.abs(a.lat))
		elseif m.pose ~= 4 then
			local wide = math.max(0, -out * a.bank)
			put("skel_" .. s .. "_upperarm", 0, (0.5 * open + 62 * wide) * out, -6 * a.vert) put("skel_" .. s .. "_forearm", 0, 0, 0.5 * open + 38 * wide)
		end
	end
	local loose, taut = v.thighs.fast * (1 - v.thighs.k), v.thighs.k
	if loose + taut > 0.01 then
		local function drift(p, o) return math.sin(t * p + o) end
		local live = 1 - 0.8 * taut
		put("skel_l_thigh", 0, -1.5 * taut, 3 * loose + 3.2 * live * v.thighs.fast * drift(1.9, 0)) put("skel_r_thigh", 0, 1.5 * taut, -2 * loose - 3.2 * live * v.thighs.fast * drift(1.9, 0.5))
		put("skel_l_calf", 0, 0, -4 * loose - 2.2 * live * v.thighs.fast * (1 + drift(1.9, -0.9))) put("skel_r_calf", 0, 0, -2 * loose - 2.2 * live * v.thighs.fast * (1 - drift(1.9, -0.6)))
		for i, n in ipairs({"skel_spine1", "skel_spine3", "skel_spine5"}) do put(n, 2.4 * live * v.chest.fast * drift(1.1, -0.4 * i), 1.8 * live * v.chest.fast * drift(0.8, 1 - 0.4 * i), 0) end
		for s, lead in pairs({l = lead_l, r = lead_r}) do
			local out = s == "l" and 1 or -1
			if lead then put("skel_" .. s .. "_upperarm", 0, out * (5 * loose - 8 * taut), 3 * live * v.arms.fast * drift(1.3, out)) put("skel_" .. s .. "_forearm", 0, 0, 3 * loose) end
		end
	end
	local w = v.thighs.fast * (0.35 + 0.65 * v.thighs.k)
	if w > 0.01 then
		local function shake(p, q, o) return math.sin(t * p + o) * 0.6 + math.sin(t * q + o * 1.7) * 0.4 end
		put("skel_l_calf", 0, 0, -1.6 * w * (1 + shake(9.1, 14.3, 0))) put("skel_r_calf", 0, 0, -1.6 * w * (1 + shake(8.3, 15.1, 2.1)))
		put("skel_l_foot", 0, 1.5 * w * shake(7.7, 13.1, 4), 3 * w * shake(9.1, 14.3, -0.9)) put("skel_r_foot", 0, 1.5 * w * shake(8.9, 12.2, 1), 3 * w * shake(8.3, 15.1, 1.2))
	end
	for s, sides in pairs({carve = true, skim = false, swim = false, brace = false}) do
		if math.abs(v.chest[s]) + math.abs(v.arms[s]) + math.abs(v.thighs[s]) + math.abs(v.calves[s]) + math.abs(v.feet[s]) > 0.005 then
			if sides then
				Flow.lay(put, s .. "_l", function(p) return math.max(0, v[p][s]) end, 0, m) Flow.lay(put, s .. "_r", function(p) return math.max(0, -v[p][s]) end, 0, m)
			else Flow.lay(put, s, function(p) return v[p][s] end, s == "swim" and beat or 0, m) end
		end
	end
	for _, x in ipairs(bumps) do Flow.lay(put, x.side > 0 and "bump_l" or "bump_r", function() return x.k end, x.t, m) end
	local back, fore = math.max(0, l.ahead), math.max(0, -l.ahead)
	local down, up = math.max(0, -l.lift), math.max(0, l.lift)
	for s, out in pairs({l = 1, r = -1}) do
		put("skel_" .. s .. "_thigh", 0, 15 * l.side + (OPEN + AHEAD * back) * l.open * out, -20 * back + 17 * fore + 13 * down - 6 * up + 6 * l.spin * out)
		put("skel_" .. s .. "_calf", 0, 0, -15 * math.max(0, k.ahead) - 6 * math.abs(k.side) - 20 * math.max(0, -k.lift) + 8 * math.max(0, k.lift) - (out == 1 and 6 or 0) * math.abs(k.spin))
		put("skel_" .. s .. "_foot", 0, 6 * f.side, -9 * math.max(0, f.ahead) - 8 * math.max(0, f.lift) + 9 * math.max(0, -f.lift))
		put("skel_" .. s .. "_upperarm", 0, 9 * a.side + out * (11 * math.max(0, -a.lift) - 5 * math.max(0, a.lift) + 6 * math.abs(a.spin)), -11 * a.ahead + 4 * a.spin * out)
		put("skel_" .. s .. "_forearm", 0, 0, 5 * math.abs(a.ahead) + 5 * math.max(0, -a.lift))
	end
	put("skel_spine3", 7 * c.whirl, 0, 0)
	for s, out in pairs({l = 1, r = -1}) do
		put("skel_" .. s .. "_thigh", 0, (-15 + 5 * out) * l.whirl, -9 * l.whirl) put("skel_" .. s .. "_calf", 0, 0, (-20 + 8 * out) * k.whirl) put("skel_" .. s .. "_foot", 0, -5 * f.whirl, -8 * f.whirl)
	end
	local free = 1 - math.clamp(a.still, 0, 1)
	if free < 1 then for bone, r in pairs(b) do if part(bone) == "arms" then b[bone] = {r[1] * free, r[2] * free, r[3] * free} end end end
	return b
end
Flow.shape = shape
function Flow.tick(h, dt, m, over, air, since)
	local look, busy = Flow.look, Flow.busy
	local soft, lean, whirl, blow = Flow.soft, Flow.lean, Flow.whirl, Flow.blow
	Flow.look, Flow.busy, Flow.soft, Flow.lean, Flow.whirl, Flow.blow = nil, nil, nil, nil, nil, nil
	if not api then return end
	t += dt
	local posed = strive(air, since or 0, dt, soft, lean)
	m = m or whirl and {whirl = whirl} or nil
	local function kept(bone) return busy and (string.find(bone, "neck") or bone == "skel_head") or soft and soft.on and holds(soft, bone) end
	local want = {}
	for i = #bumps, 1, -1 do
		bumps[i].t += dt
		if bumps[i].t > 0.7 or not m then table.remove(bumps, i) end
	end
	if m then
		want.carve, want.skim, want.swim, want.brace = m.carve, m.skim, m.swim, m.brace
		beat = (beat + dt * (0.9 + math.min(1.1, (m.v or 0) / 60))) % 1
		local r = m.roll or 0
		want.whirl = m.whirl
		want.still, want.open = m.still and 1 or 0, m.open and not m.fast and 1 or 0
		if m.fast then
			want.fast, want.k = 1, math.clamp(m.k or 0, 0, 1)
			want.lat = GIVE * clamp((m.turn or 0) * (0.5 + 0.5 * math.cos(r)) + (m.tilt or 0) * math.sin(r), 1.7)
			want.vert = GIVE * clamp((m.tilt or 0) * math.cos(r) - (m.turn or 0) * math.sin(r), 1.7)
			want.vert += 0.35 * clamp(m.dip or 0, 1.5)
			want.push, want.bank, want.climb = clamp(m.push or 0, 1), GIVE * clamp(m.turn or 0, 1.7), clamp(m.climb or 0, 1)
		else want.ahead, want.side, want.lift, want.spin = clamp(m.ahead or 0, 1), clamp(m.side or 0, 1), clamp(m.lift or 0, 1), clamp(m.spin or 0, 1.5) want.push = m.brakes and clamp(m.push or 0, 1) or nil end
	elseif still and not posed and not blow then return end
	local most, v = 0, {}
	for p, how in pairs(PARTS) do
		v[p] = {}
		for _, s in ipairs(SIGNALS) do
			local x = at[p][s]
			spring(x, want[s] or 0, m and how[1] or 14, m and how[2] or 1, dt)
			v[p][s] = x[1]
			most = math.max(most, math.abs(x[1]), math.abs(x[2]) / how[1])
		end
	end
	still = not m and not rigged and not blow and (over or most < 0.004)
	if still then for _, p in pairs(at) do for _, x in pairs(p) do x[1], x[2] = 0, 0 end end end
	local set, bones = {}, shape(v, m or {})
	if posed then for _, r in ipairs(rig) do touched[r.bone] = true end end
	for bone in pairs(blow or {}) do touched[bone] = true end
	for bone in pairs(touched) do bones[bone] = bones[bone] or {0, 0, 0} end
	Flow.sent, Flow.last = Flow.sent + 1, bones
	if still then
		for bone in pairs(bones) do
			bones[bone] = {0, 0, 0}
			if not kept(bone) then pcall(api.clear, h, bone) end
		end
		return
	end
	local own = {}
	if posed then for _, r in ipairs(rig) do own[r.bone] = r.q end end
	for bone, q in pairs(blow or {}) do own[bone] = own[bone] and times(own[bone], q) or q end
	for bone, r in pairs(bones) do
		if not kept(bone) then
			local q = by(r[1], r[2], r[3])
			if own[bone] then q = times(own[bone], q) end
			if look and (bone == "skel_neck1" or bone == "skel_head") then q = times(q, by(look[1], 0, look[2])) end
			set[bone] = {rot = {x = q[1], y = q[2], z = q[3], w = q[4]}}
		end
	end
	local ok, sent, why = pcall(api.set_many, h, set, {additive = true, weight = 1, ttl = 250})
	if not (ok and sent) and not told and next(set) then told = true vise.log("superman: his body movement was refused: " .. tostring(why or sent)) end
	if posed and t - shut_t > 0.1 and (math.abs(hands[1]) > 0.02 or math.abs(hands[2]) > 0.02) then
		shut_t, set = t, {}
		for bone, r in pairs(Air.shut) do
			local k = hands[string.find(bone, "_l_") and 1 or 2]
			local q = by(r[1] * k, r[2] * k, r[3] * k)
			set[bone] = {rot = {x = q[1], y = q[2], z = q[3], w = q[4]}}
		end
		pcall(api.set_many, h, set, {additive = true, weight = 1, ttl = 250})
	end
end
return Flow

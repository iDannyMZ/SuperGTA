--!nocheck
local Grip = {}
local WAIT, LOOK, IN, OUT = 0.3, 0.1, 0.25, 0.22
local LIMB = {
	la = {30226, 37873, 53675, 34606, "skel_l_upperarm", "skel_l_forearm", "skel_l_hand", 1}, ra = {54802, 46065, 54187, 22798, "skel_r_upperarm", "skel_r_forearm", "skel_r_hand", -1},
	ll = {56200, 65478, 55120, 45454, "skel_l_thigh", "skel_l_calf", "skel_l_foot"}, rl = {56200, 6884, 43312, 33646, "skel_r_thigh", "skel_r_calf", "skel_r_foot"},
}
local nat
local posed = {}
local age, on, clip, sent, before = 0, {}, nil, {}, nil
function Grip.setup(f) nat = f end
local function add(a, b) return {a[1] + b[1], a[2] + b[2], a[3] + b[3]} end
local function sub(a, b) return {a[1] - b[1], a[2] - b[2], a[3] - b[3]} end
local function mul(a, k) return {a[1] * k, a[2] * k, a[3] * k} end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function cross(a, b) return {a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1]} end
local function len(a) return math.sqrt(dot(a, a)) end
local function unit(a) return mul(a, 1 / math.max(len(a), 1e-6)) end
local function at(h, tag, x, y, z)
	local a, b, c = nat("PED::GET_PED_BONE_COORDS", "h,i32,v3->v3", h, tag, x or 0, y or 0, z or 0)
	return {a or 0, b or 0, c or 0}
end
local function frame(h, tag)
	local o = at(h, tag)
	return {sub(at(h, tag, 1), o), sub(at(h, tag, 0, 1), o), sub(at(h, tag, 0, 0, 1), o)}, o
end
local function body(h)
	local function p(x, y, z) return {nat("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", h, x, y, z)} end
	local o = p(0, 0, 0)
	return {sub(p(1, 0, 0), o), sub(p(0, 1, 0), o), sub(p(0, 0, 1), o)}
end
local function swing(a, b, m)
	a, b = unit(a), unit(b)
	local k, c, r = cross(a, b), dot(a, b), {}
	for i, v in ipairs(m) do r[i] = add(add(mul(v, c), cross(k, v)), mul(k, dot(k, v) / math.max(1 + c, 1e-4))) end
	return r
end
local function seen(p, b)
	local function m(r, c) return dot(p[r], b[c]) end
	local a, d, g = m(1, 1), m(2, 2), m(3, 3)
	if a + d + g > 0 then
		local s = math.sqrt(1 + a + d + g) * 2
		return {(m(3, 2) - m(2, 3)) / s, (m(1, 3) - m(3, 1)) / s, (m(2, 1) - m(1, 2)) / s, s / 4}
	elseif a > d and a > g then
		local s = math.sqrt(1 + a - d - g) * 2
		return {s / 4, (m(1, 2) + m(2, 1)) / s, (m(1, 3) + m(3, 1)) / s, (m(3, 2) - m(2, 3)) / s}
	elseif d > g then
		local s = math.sqrt(1 + d - a - g) * 2
		return {(m(1, 2) + m(2, 1)) / s, s / 4, (m(2, 3) + m(3, 2)) / s, (m(1, 3) - m(3, 1)) / s}
	end
	local s = math.sqrt(1 + g - a - d) * 2
	return {(m(1, 3) + m(3, 1)) / s, (m(2, 3) + m(3, 2)) / s, s / 4, (m(2, 1) - m(1, 2)) / s}
end
local function turned(p, q)
	local x, y, z, w = q[1], q[2], q[3], q[4]
	local function col(a, b, c) return add(add(mul(p[1], a), mul(p[2], b)), mul(p[3], c)) end
	return {col(1 - 2 * (y * y + z * z), 2 * (x * y + w * z), 2 * (x * z - w * y)), col(2 * (x * y - w * z), 1 - 2 * (x * x + z * z), 2 * (y * z + w * x)),
		col(2 * (x * z + w * y), 2 * (y * z - w * x), 1 - 2 * (x * x + y * y))}
end
local function out(m, o) return add(add(mul(m[1], o[1]), mul(m[2], o[2])), mul(m[3], o[3])) end
local function into(m, v) return {dot(m[1], v), dot(m[2], v), dot(m[3], v)} end
local function from(a, b, k)
	local ax, ay, az, aw = -a[1], -a[2], -a[3], a[4]
	local x, y, z = aw * b[1] + ax * b[4] + ay * b[3] - az * b[2], aw * b[2] - ax * b[3] + ay * b[4] + az * b[1], aw * b[3] + ax * b[2] - ay * b[1] + az * b[4]
	local w = b[4] * aw - b[1] * ax - b[2] * ay - b[3] * az
	if w < 0 then x, y, z, w = -x, -y, -z, -w end
	x, y, z, w = x * k, y * k, z * k, 1 - k + w * k
	local l = math.sqrt(x * x + y * y + z * z + w * w)
	return {x = x / l, y = y / l, z = z / l, w = w / l}
end
local function times(a, b)
	return {a[4] * b[1] + a[1] * b[4] + a[2] * b[3] - a[3] * b[2], a[4] * b[2] - a[1] * b[3] + a[2] * b[4] + a[3] * b[1], a[4] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[4], a[4] * b[4] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3]}
end
local function base(b) return posed[b] and times(clip[b], posed[b]) or clip[b] end
local function lay(b, q, k)
	if not posed[b] then return from(clip[b], q, k) end
	local r = from(base(b), q, k)
	r = times(posed[b], {r.x, r.y, r.z, r.w})
	return {x = r[1], y = r[2], z = r[3], w = r[4]}
end
function Grip.at(h, k) return at(h, LIMB[k][4]) end
function Grip.put(h, rows, o) return vise.anim.pose.set_many(h, rows, o) end
local function send(h, turns)
	if not next(turns) then return end
	local rows = {}
	for b, q in pairs(turns) do rows[b] = {rot = q} end
	pcall(Grip.put, h, rows, {additive = true, weight = 1, ttl = 250})
end
local function reach(h, l, t, full, me)
	local p, s = frame(h, l[1]), at(h, l[2])
	local u = turned(p, base(l[5]))
	local f, e = turned(u, base(l[6])), out(u, clip[l].e)
	local w = out(f, clip[l].w)
	local a, b = len(e), len(w)
	if a < 0.05 or b < 0.05 then return end
	l.fix = full and l.fix or {0, 0, 0}
	if full then
		l.fix = add(l.fix, mul(sub(t, at(h, l[4])), 0.06))
		l.fix = mul(l.fix, math.min(1, 0.2 / math.max(len(l.fix), 0.01)))
	end
	local d = sub(add(t, l.fix), s)
	local far = math.clamp(len(d), math.abs(a - b) + 0.02, a + b - 0.01)
	d = unit(d)
	local side = unit(sub(e, mul(d, dot(e, d))))
	local c = (a * a + far * far - b * b) / (2 * a * far)
	local knee = add(mul(d, c * a), mul(side, math.sqrt(math.max(0, 1 - c * c)) * a))
	local u2 = swing(e, knee, u)
	local f2 = swing(swing(e, knee, {w})[1], sub(mul(d, far), knee), swing(e, knee, f))
	local m = t.fist and turned(f2, base(l[7])) or turned(me, clip[l].o)
	if t.f and l[8] then
		local z = mul(unit(sub(t.p, mul(t.f, dot(t.p, t.f)))), l[8])
		m = {t.f, cross(z, t.f), z}
	end
	return seen(p, u2), seen(u2, f2), seen(f2, m)
end
function Grip.tick(h, dt, places, wait, pose)
	age += dt
	posed = pose or {}
	if age < (wait or WAIT) then return end
	if not clip then
		if before and age < before.t + LOOK then return end
		local now, calm, me = {t = age}, before ~= nil, body(h)
		for k, l in pairs(LIMB) do
			local u, s = frame(h, l[2])
			local f, e = frame(h, l[3])
			local g, w = frame(h, l[4])
			now[l] = {e = into(u, sub(e, s)), w = into(f, sub(w, e)), o = seen(me, g)}
			now[l[5]], now[l[6]], now[l[7]] = seen(frame(h, l[1]), u), seen(u, f), seen(f, g)
			for i = 5, (places[k] or not next(places)) and 6 or 0 do
				local a, b = now[l[i]], before and before[l[i]]
				calm = calm and math.abs(a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4]) > 0.99999
			end
		end
		before = now
		if not calm and age < 2 then return end
		clip = now
	end
	sent = {}
	local me = body(h)
	for k, l in pairs(LIMB) do
		on[k] = math.clamp((on[k] or 0) + (places[k] and dt / IN or -dt / OUT), 0, 1)
		if places[k] then l.last, on[k] = places[k], places[k].w or on[k] end
		for i = 5, 7 do local q = posed[l[i]] if q then sent[l[i]] = {x = q[1], y = q[2], z = q[3], w = q[4]} end end
		if on[k] > 0 and l.last then
			local a, b, c = reach(h, l, l.last, on[k] == 1, me)
			local w = on[k] * on[k] * (3 - 2 * on[k])
			if a then sent[l[5]], sent[l[6]], sent[l[7]] = lay(l[5], a, w), lay(l[6], b, w), lay(l[7], c, w) end
		end
	end
	send(h, sent)
end
function Grip.has() return clip ~= nil end
function Grip.off(h)
	local was, n = sent, 5
	age, on, clip, sent, before = 0, {}, nil, {}, nil
	if not next(was) then return end
	for i = 1, n do
		vise.timer.after(i * OUT / n * 1000, function()
			if clip then return end
			local r = {}
			for b, q in pairs(was) do r[b] = from({0, 0, 0, 1}, {q.x, q.y, q.z, q.w}, 1 - i / n) end
			send(h, r)
		end)
	end
end
return Grip

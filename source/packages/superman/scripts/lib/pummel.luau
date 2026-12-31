--!nocheck
local Pummel = {}
local Blows = require("@/blows")
local AWAY = {
	cross = {{0, 0, 0}, {0.08, -0.03, -0.03}, {-0.05, 0.02, 0.01}, {-0.04, 0.02, 0}, {0, 0, 0}},
	hammer = {{0, 0, 0}, {0.07, 0, 0.07}, {-0.04, 0, -0.05}, {-0.03, 0, -0.05}, {0, 0, 0}},
	swing = {{0, 0, 0}, {0.21, -0.12, 0.02}, {-0.05, 0.04, 0}, {-0.04, 0.03, -0.01}, {0, 0, 0}},
	both = {{0, 0, 0}, {0.13, 0, 0.12}, {-0.05, 0, -0.07}, {-0.04, 0, -0.06}, {0, 0, 0}},
}
local ONE = {0, 0, 0, 1}
local STOP, SLOW = 0.07, 0.12
local LET, LEAD, STAY, BACK = 0.1, 0.1, 0.1, 0.24
local FREE = 0.3
local EARLY = {{"spine", 0.035}, {"clav", 0.02}, {"neck", 0.02}, {"head", 0.02}, {"upperarm", 0}, {"forearm", -0.018}, {"hand", -0.024}, {"thigh", -0.02}, {"calf", -0.035}, {"foot", -0.05}}
local function turn(x, y, z)
	local a = math.sqrt(x * x + y * y + z * z)
	if a < 1e-4 then return ONE end
	local s = math.sin(math.rad(a) / 2) / a
	return {x * s, y * s, z * s, math.cos(math.rad(a) / 2)}
end
local function mix(a, b, k)
	local s, r, l = 0, {}, 0
	for i = 1, 4 do s += a[i] * b[i] end
	s = s < 0 and -1 or 1
	for i = 1, 4 do r[i] = a[i] + (b[i] * s - a[i]) * k l += r[i] * r[i] end
	l = math.sqrt(l)
	return {r[1] / l, r[2] / l, r[3] / l, r[4] / l}
end
Pummel.mix = mix
local function smooth(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local ready = {}
local function turns(kind, name)
	local D = Blows[kind] and Blows[kind][name]
	if not D then return end
	if ready[D] then return ready[D] end
	local function keys(v) local r = {} for i = 1, #v, 3 do table.insert(r, turn(v[i], v[i + 1], v[i + 2])) end return r end
	local R = {at = D.at, tilt = keys(D.tilt), bones = {}, early = {}}
	for b, v in pairs(D.bones) do
		R.bones[b] = keys(v)
		for _, e in ipairs(EARLY) do if string.find(b, e[1], 1, true) then R.early[b] = e[2] end end
	end
	ready[D] = R
	return R
end
function Pummel.has(kind, name) return Blows[kind] ~= nil and Blows[kind][name] ~= nil end
function Pummel.shut(kind) return Blows[kind].shut end
function Pummel.start(kind, name, was)
	local R = turns(kind, name)
	local B = {kind = kind, name = name, t = 0, R = R, away = AWAY[name], hit = R.at[3], len = R.at[5], held = 1, from = {}, tilt0 = ONE, away0 = {0, 0, 0}}
	if was and was.bones then B.from, B.tilt0, B.away0, B.held = was.bones, was.tilt, was.now, was.hold end
	return B
end
function Pummel.free(B) return B.t >= B.len - FREE end
function Pummel.tick(B, dt)
	local was, R, at = B.t, B.R, B.R.at
	if B.stop and B.stop > 0 then B.stop -= dt dt *= SLOW end
	B.t = math.min(B.t + dt, B.len)
	local struck = was < B.hit and B.t >= B.hit
	if struck then B.t, B.stop = B.hit, STOP end
	local t = B.t
	local edge = math.clamp(math.min(t, B.len - t) / 0.1, 0, 1)
	local function moment(early)
		local x, i = t + early * edge, 1
		while i < #at - 1 and x >= at[i + 1] do i += 1 end
		local u = math.clamp((x - at[i]) / (at[i + 1] - at[i]), 0, 1)
		return i, i == 2 and u * u * (1.6 - 0.6 * u) or i == 3 and 1 - (1 - u) ^ 2 or smooth(u)
	end
	local bones = {}
	for b, k in pairs(R.bones) do
		local i, u = moment(R.early[b] or 0)
		bones[b] = mix(i == 1 and B.from[b] or k[i], k[i + 1], u)
	end
	if t < at[2] then for b, q in pairs(B.from) do bones[b] = bones[b] or mix(q, ONE, smooth(t / at[2])) end end
	local i, u = moment(0.035)
	local a, b = i == 1 and B.away0 or B.away[i], B.away[i + 1]
	local now = {}
	for n = 1, 3 do now[n] = a[n] + (b[n] - a[n]) * u end
	B.bones, B.tilt, B.now = bones, mix(i == 1 and B.tilt0 or R.tilt[i], R.tilt[i + 1], u), now
	B.hold = t < at[2] and B.held * (1 - smooth(t / LET)) or smooth((t - B.len + BACK) / BACK)
	B.there = smooth((t - B.hit + LEAD) / LEAD) * (1 - smooth((t - B.hit - STAY) / 0.14))
	return bones, B.tilt, now, B.hold, B.there, struck
end
return Pummel

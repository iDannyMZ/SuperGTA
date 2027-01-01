--!nocheck
local Bump = {}
Bump.SLOW, Bump.KEEPS, Bump.WIDE, Bump.NEAR = 4, 0.6, 0.45, 60
local o, done = nil, {}
function Bump.setup(hooks) o = hooks end
local function inside(q, lo, hi)
	local w = Bump.WIDE
	return q[1] > lo[1] - w and q[1] < hi[1] + w and q[2] > lo[2] - w and q[2] < hi[2] + w and q[3] > lo[3] - 1 and q[3] < hi[3] + 1
end
function Bump.tick(h, at, v, dt, list, now)
	for e, c in pairs(list) do
		local p = c.car and not c.dead and e ~= o.held() and (done[e] or 0) < now and math.abs(c.at[1] - at[1]) + math.abs(c.at[2] - at[2]) < Bump.NEAR and o.coords(e)
		if not p then continue end
		local cv = o.velocity(e)
		local rel, to = {cv[1] - v[1], cv[2] - v[2], cv[3] - v[3]}, {at[1] - p[1], at[2] - p[2], at[3] - p[3]}
		local fast, far = math.sqrt(rel[1] ^ 2 + rel[2] ^ 2), math.sqrt(to[1] ^ 2 + to[2] ^ 2)
		if fast < Bump.SLOW or math.sqrt(cv[1] ^ 2 + cv[2] ^ 2) < Bump.SLOW or far > 12 + fast * 0.1 or rel[1] * to[1] + rel[2] * to[2] <= 0 or o.skip(e) then continue end
		local box = o.size(e)
		local hit
		for k = 0, 4 do
			local s = k * 0.5 * math.min(dt, 0.05)
			local q = o.offset(e, {at[1] - rel[1] * s, at[2] - rel[2] * s, at[3] - rel[3] * s})
			if q and inside(q, box[1], box[2]) then hit = true break end
		end
		if not hit then continue end
		done[e] = now + 1
		local x, y = -rel[1] / fast - 0.5 * to[1] / math.max(far, 0.1), -rel[2] / fast - 0.5 * to[2] / math.max(far, 0.1)
		local n = math.max(math.sqrt(x * x + y * y), 0.01)
		local dir = {x / n, y / n, 0}
		o.nat("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", e, h, true)
		o.strike(e, {at[1], at[2], at[3] - 0.3}, fast > 12 and 2 or 1, at, dir, false, function() end)
		o.launch(e, h, dir, math.clamp(fast * Bump.KEEPS, 4, 30), function() end, true, 1 + math.min(fast * 0.12, 4), {0, 0, 0})
		o.fx.once("core", "col_bang_metal", {at[1] - dir[1] * -0.5, at[2] - dir[2] * -0.5, at[3]}, 1.2, dir)
		o.snd("bPunch_2", math.clamp(fast / 30, 0.3, 0.9), at)
		vise.log(string.format("superman: a car at %.0f m/s bounces off him", fast))
		return e
	end
	return nil
end
return Bump

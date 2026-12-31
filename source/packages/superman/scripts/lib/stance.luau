--!nocheck
local abs, floor, clamp = math.abs, math.floor, math.clamp
return function(S, o)
local key, pad_axis, K, cam, Poses, tag_at, Carry, nat, Def, Moves, Driver, set_pose = o.key, o.pad_axis, o.K, o.cam, o.Poses, o.tag_at, o.Carry, o.nat, o.Def, o.Moves, o.Driver, o.set_pose
function S.olden(C, state, yaw, v, spd)
	local now = S.pose_state or ""
	if state == "brake2" and not (S.time - S.brake_t < 1.6 and (spd > 10 or S.time - S.brake_t < 0.6)) then state = "hover" end
	local want
	if (state == "fast" or state == "hyper") and C.fly_pose == 3 then
		local r, u = S.roll or 0, S.tilting and S.tilting[1] or 0
		local function over(x, name, on, off) return x > (now == name and off or on) and name end
		want = over(-r, "fast_left", 0.5, 0.18) or over(r, "fast_right", 0.5, 0.18) or over(u, "fast_up", 0.6, 0.15) or over(-u, "fast_down", 0.6, 0.15)
	elseif (state == "hover" or state == "move") and C.idle_pose == 1 and S.time - (S.takeoff_t or -9) > 1.25 then
		local was = string.sub(now, 1, 6) == "fight_"
		if was and S.time - (S.drift_t or -9) < 0.25 then return now end
		local a, b = v[2] * math.cos(yaw) - v[1] * math.sin(yaw), v[1] * math.cos(yaw) + v[2] * math.sin(yaw)
		if math.sqrt(a * a + b * b) >= C.speed * 0.15 then
			want = abs(b) > abs(a) * ((now == "fight_left" or now == "fight_right") and 0.8 or 1.25) and (b < 0 and "fight_left" or "fight_right") or a < 0 and "fight_back" or "fight_ahead"
			if want ~= now then S.drift_t = S.time end
		end
	end
	return want and Poses.there(want) and want or state
end
S.OTHER = {0x20, 0x46, 0x43, 0x09, 0x11, 0x45, 0x51, 0x52, 0x02}
function S.steps(pose) return pose ~= nil and string.sub(pose, 1, 5) == "walk_" end
function S.stride()
	if key(0x20) or key(0x46) then return nil end
	local x = pad_axis("LX") + (key(K.d) and 1 or 0) - (key(K.a) and 1 or 0)
	local y = pad_axis("LY") + (key(K.w) and 1 or 0) - (key(K.s) and 1 or 0)
	if abs(x) + abs(y) <= 0.2 then return S.steps(S.pose_state) and S.pose_state or nil end
	local _, _, yaw = cam()
	local to = (math.atan2(-x, y) + yaw - (S.lock_yaw() or yaw)) / (math.pi / 4)
	local now = S.steps(S.pose_state) and tonumber(string.sub(S.pose_state, 6, 6))
	if not now or abs((to - now + 4) % 8 - 4) > 0.65 then now = floor(to + 0.5) % 8 end
	local to_ = "walk_" .. now .. (key(0x10) and "+" or "")
	if to_ == S.pose_state or not S.steps(S.pose_state) then S.turns_to = nil return to_ end
	if S.turns_to ~= to_ then S.turns_to, S.turns_t = to_, S.time end
	return S.time - S.turns_t < 0.12 and S.pose_state or to_
end
function S.stand(h, dt)
	local was, steps = S.pose_state, nil
	if was and was ~= "laser" and was ~= "stance" and not S.steps(was) then return end
	local want
	if S.heat then
		if S.steered then steps, S.strode = S.stride(), S.time
		elseif S.steps(was) and S.time - (S.strode or -9) < 0.15 then steps = was end
		if S.steps(steps) and not string.find(steps, "^walk_[345]") then steps = nil end
		want = steps or not S.steered and Poses.lasers and "laser" or nil
	elseif S.time - (S.struck_t or -99) < S.MOOD_S and S.time > (S.stance_off or 0) then want = "stance" end
	if want and (S.flying or S.steered and not steps or S.gun or S.charge or S.sprint or S.dash or S.hop_t or S.down() or S.dazed or S.arc or Carry.held or Carry.foot
		or Moves.now or Driver.busy()) then want = nil end
	if want == "stance" then
		local other = false
		for _, k in ipairs(S.OTHER) do other = other or key(k) end
		for i in ipairs(Def.PAD) do other = other or S.pad_button(i) > 0.5 end
		if other then S.stance_off, want = S.time + 1.5, nil end
	end
	if want and (nat("PED::IS_PED_RAGDOLL", "h->b", h) == true or S.swims(h) == true or not Poses.there(want)) then want = nil end
	local slips = want and (nat("ENTITY::IS_ENTITY_IN_AIR", "h->b", h) == true
		or not steps and (nat("ENTITY::GET_ENTITY_SPEED", "h->f32", h) or 0) > (was == "laser" and 2 or 0.6))
	S.slip_t = slips and (S.slip_t or S.time) or nil
	if slips and not (S.heat and was and was ~= "stance" and S.time - S.slip_t < 0.4) then want = nil elseif slips then want = was end
	if want ~= was then
		set_pose(want, (steps or S.steps(was)) and 0.25 or was == "laser" and (want and 0.4 or 0.45) or was and 0.3 or nil)
		if not want and S.steps(was) and S.steered then S.move_as(h, key(0x10) and 0xFFF7E7A4 or 0xD827C3DB, false, 0, false) end
	end
end
function S.steer(want, yaw, dt)
	local c = S.carves or {yaw = S.yaw or yaw, rate = 0}
	S.carves = c
	local flat = math.sqrt(want[1] ^ 2 + want[2] ^ 2)
	local off = ((flat > 1 and math.atan2(-want[1], want[2]) or yaw) - c.yaw + math.pi) % (2 * math.pi) - math.pi
	if abs(off) > 2.4 and off * c.rate < 0 then off += 2 * math.pi * math.sign(c.rate) end
	local steep = 1 / math.max(0.2, flat / math.max(math.sqrt(flat ^ 2 + want[3] ^ 2), 1))
	local gain, most = (S.heat and 7 or 2.7) * math.min(steep, 2.5), (S.heat and 8 or 2.7) * steep
	c.rate += (clamp(off * gain, -most, most) - c.rate) * (1 - math.exp(-2.8 * gain * dt))
	c.yaw += c.rate * dt
	return {-math.sin(c.yaw) * flat, math.cos(c.yaw) * flat, want[3]}
end
function S.layers(m, g)
	m.brace = not m.fast and not S.under and S.time - (S.wall_t or -9) < 0.2 and 1 or 0
	if not m.fast then return m end
	local t = S.turning or 0
	m.v, m.carve = math.sqrt(S.vel[1] ^ 2 + S.vel[2] ^ 2 + S.vel[3] ^ 2), math.sign(t) * clamp((abs(t) - 0.7) / 2, 0, 0.6)
	if S.under then m.swim = 1 return m end
	local floor = S.over_water and S.sea or g
	local high = floor and S.pos[3] - 1 - floor or 99
	m.skim = clamp((10 - high) / 7, 0, 1) * clamp(1.4 - 3 * abs(S.pitch), 0, 1)
	return m
end
end

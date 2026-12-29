--!nocheck
local abs, floor, clamp = math.abs, math.floor, math.clamp
return function(S, o)
local key, pad_axis, K, cam, Poses, tag_at, Carry, nat, Def, Moves, Driver, set_pose = o.key, o.pad_axis, o.K, o.cam, o.Poses, o.tag_at, o.Carry, o.nat, o.Def, o.Moves, o.Driver, o.set_pose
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
end

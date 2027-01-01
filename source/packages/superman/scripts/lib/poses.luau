--!nocheck
local Poses = {}
local BONES = {
	"skel_spine0", "skel_spine2", "skel_spine3", "skel_neck_1", "skel_head",
	"skel_r_clavicle", "skel_r_upperarm", "skel_r_forearm", "skel_r_hand",
	"skel_l_clavicle", "skel_l_upperarm", "skel_l_forearm", "skel_l_hand",
	"skel_r_thigh", "skel_r_calf", "skel_r_foot", "skel_l_thigh", "skel_l_calf", "skel_l_foot",
}
local function own(name) return {"superman_" .. name, "superman_" .. name} end
local LOOP = 0.96
local STATES = {
	hover = {clip = own("n_hover"), blend_in = 0.35, blend_out = 0.35, bones = {}},
	rise = {clip = own("n_lift"), once = true, blend_in = 0.3, blend_out = 0.35, bones = {}},
	catch = {clip = own("n_catch"), once = true, blend_in = 0.35, blend_out = 0.35, bones = {}},
	move = {clip = own("n_hover"), blend_in = 0.35, blend_out = 0.35, bones = {}},
	launch = {clip = own("n_launch3"), once = true, blend_in = 0.14, blend_out = 0.3, bones = {}},
	push = {clip = own("n_push"), flat = true, once = true, blend_in = 0.1, blend_out = 0.3, bones = {}},
	fast = {clip = own("n_fly3"), flat = true, blend_in = 0.14, blend_out = 0.15, bones = {}},
	hyper = {clip = own("n_fly3"), flat = true, blend_in = 0.14, blend_out = 0.15, bones = {}},
	brake = {clip = own("n_stop3"), once = true, blend_in = 0.15, blend_out = 0.4, bones = {}},
	brake2 = {clip = own("n_halt"), once = true, blend_in = 0.15, blend_out = 0.4, bones = {}},
	cling = {clip = own("n_cling"), blend_in = 0.25, blend_out = 0.3, bones = {}},
	pull = {clip = own("n_pull"), once = true, blend_in = 0.1, blend_out = 0.25, bones = {}},
	have = {clip = own("n_have"), blend_in = 0.25, blend_out = 0.3, bones = {}},
	door = {clip = own("n_door"), blend_in = 0.25, blend_out = 0.3, bones = {}},
	door_pull = {clip = own("n_dpull"), once = true, blend_in = 0.1, blend_out = 0.25, bones = {}},
	door_have = {clip = own("n_dhave"), blend_in = 0.25, blend_out = 0.3, bones = {}},
	wall = {clip = own("n_wall"), blend_in = 0.35, blend_out = 0.35, bones = {}},
	wall_pull = {clip = own("n_wpull"), once = true, blend_in = 0.1, blend_out = 0.25, bones = {}},
	wall_have = {clip = own("n_whave"), blend_in = 0.25, blend_out = 0.3, bones = {}},
	step = {clip = own("n_step"), blend_in = 0.35, blend_out = 0.35, bones = {}},
	step_pull = {clip = own("n_spull"), once = true, blend_in = 0.1, blend_out = 0.25, bones = {}},
	step_have = {clip = own("n_shave"), blend_in = 0.25, blend_out = 0.3, bones = {}},
	crouch = {clip = own("n_crouch"), blend_in = 0.35, blend_out = 0.35, bones = {}},
	crouch_pull = {clip = own("n_cpull"), once = true, blend_in = 0.1, blend_out = 0.25, bones = {}},
	crouch_have = {clip = own("n_chave"), blend_in = 0.25, blend_out = 0.3, bones = {}},
	reach = {clip = own("n_hover"), air = "reach", flat = true, blend_in = 0.35, blend_out = 0.35, bones = {}},
	near = {clip = own("n_hover"), air = "near", blend_in = 0.35, blend_out = 0.35, bones = {}},
	hang = {clip = own("n_hang"), blend_in = 0.25, blend_out = 0.35, bones = {}},
	strike = {clip = own("strike"), rate = LOOP, blend_in = 0.2, blend_out = 0.3, bones = {}},
	stance = {clip = own("stance"), rate = LOOP, blend_in = 0.35, blend_out = 0.15, bones = {}},
	laser = {clip = own("laser"), rate = LOOP, blend_in = 0.35, blend_out = 0.2, bones = {}},
	laser_fly = {clip = own("laser_fly"), rate = LOOP, blend_in = 0.25, blend_out = 0.35, bones = {}},
	laser_blast = {clip = own("laser_blast"), rate = LOOP, blend_in = 0.25, blend_out = 0.35, bones = {}},
	grablaser = {clip = own("grablaser"), flat = true, rate = LOOP, blend_in = 0.2, blend_out = 0.2, bones = {}},
	fall = {clip = {"gameplay@behaviors@falling@loops", "vertical_up"}, blend_in = 0.3, blend_out = 0.15, bones = {}},
	land = {clip = own("land"), once = true, blend_in = 0.08, blend_out = 0.30, bones = {}},
	touch = {clip = own("n_touch"), once = true, blend_in = 0.15, blend_out = 0.35, bones = {}},
	carry = {clip = own("hold2"), rate = LOOP, blend_in = 0.2, bones = {}},
	throw = {clip = own("throw2"), once = true, blend_in = 0.1, blend_out = 0.3, bones = {}},
	throw_car = {clip = own("heave"), once = true, blend_in = 0.1, blend_out = 0.3, bones = {}},
	throw_car_foot = {clip = own("heave_foot"), once = true, bones = {}},
	throw_foot = {clip = own("throw_foot2"), once = true, bones = {}},
	tackle = {clip = own("tackle"), flat = true, rate = LOOP, blend_in = 0.18, bones = {}},
	drag = {clip = own("drag"), flat = true, once = true, held = true, blend_in = 0.15, bones = {}},
	jab1 = {clip = own("jab1"), flat = true, once = true, blend_in = 0.08, blend_out = 0.15, bones = {}},
	jab2 = {clip = own("jab2"), flat = true, once = true, blend_in = 0.08, blend_out = 0.15, bones = {}},
	snap = {clip = own("snap"), once = true, blend_in = 0.15, blend_out = 0.3, bones = {}},
	tailoff = {clip = own("tailoff"), once = true, blend_in = 0.12, blend_out = 0.4, bones = {}},
	tail = {clip = own("tail"), blend_in = 0.3, blend_out = 0.5, bones = {}},
	lift = {clip = own("holdup_air"), rate = LOOP, blend_in = 0.25, bones = {}},
	run = {clip = own("run"), blend_in = 0.15, blend_out = 0.2, bones = {}},
}
for i, way in ipairs({"fwd_0", "fwd_-45", "fwd_-90", "bwd_-135", "bwd_180", "bwd_135", "fwd_90", "fwd_45"}) do
	for more, d in pairs({[""] = {"move", 0.85}, ["+"] = {"move_fast", 1.3}}) do
		STATES["walk_" .. i - 1 .. more] = {clip = {"gameplay@melee@loco@male_character@jason@strafe@normal@unarmed@" .. d[1] .. "@stance_left_wide", "move_" .. way},
			rate = d[2], legs = true, blend_in = 0.25, blend_out = 0.25, bones = {}}
	end
end
local JASON = "gameplay@melee@unarmed@chr_jason@"
local ONCE = {
	punch = {clip = {JASON .. "combat", "att_d3_punch_high_overhand_v1"}, ms = 380, bones = {}},
}
function Poses.flat(state)
	local d = state and STATES[state]
	return d ~= nil and d.flat == true
end
Poses.enabled = true
function Poses.run(v)
	local ok, there = pcall(vise.anim.has_dict_loaded, "superman_run")
	local d = STATES.run
	d.clip = ok and there == true and own("run") or {"gameplay@locomotion@male_character@jason@jog@standing@sprint@stance_neutral", "move"}
	d.rate = 1.066 * math.clamp(v / 7.5, 1, 1.5)
end
function Poses.right()
	local ok, there = pcall(vise.anim.has_dict_loaded, "superman_s_heavyright")
	STATES.p_right.clip = own(ok and there == false and "s_heavy" or "s_heavyright")
end
local CLIP_S = 6.4667
function Poses.at(h, state)
	local d = STATES[state]
	if not (d and d.clip) then return end
	local ok, at = pcall(vise.native.call, "ENTITY::GET_ENTITY_ANIM_CURRENT_TIME", "h,u32,u32->f32", h, vise.joaat(d.clip[1]), vise.joaat(d.clip[2]))
	return ok and type(at) == "number" and (at - (d.phase or 0)) * CLIP_S or nil
end
function Poses.add(name, looped, file, from)
	STATES[name] = {clip = own(file or name), once = not looped, blend_in = 0.1, blend_out = 0.2, rate = looped and LOOP or nil, phase = from and from / CLIP_S, bones = {}}
end
local SPRUNG = vise.anim ~= nil and vise.anim.pose ~= nil
function Poses.air(state) local d = state and Poses.enabled and STATES[state] return d and d.air or nil end
if not SPRUNG then STATES.reach.clip, STATES.reach.air, STATES.near.air = own("n_fly1"), nil, nil end
local function sprung(state, name, clip)
	local d = STATES[state]
	d.air = SPRUNG and name or nil
	d.clip, d.once, d.blend_in, d.blend_out = SPRUNG and own("n_hover") or clip, not SPRUNG and state ~= "fast" and state ~= "hyper" or nil, SPRUNG and 0.35 or d.blend_in, SPRUNG and 0.35 or d.blend_out
end
local FLY = {own("n_fly1"), own("n_fly2"), own("n_fly3"), own("n_fly7")}
local PLACE = {1, 2, 3, 7}
local GO = {own("n_launch1"), own("n_launch2"), own("n_launch3"), own("n_launch7")}
local HALT = {own("n_stop1"), own("n_stop2"), own("n_stop3"), own("n_stop7")}
local LOOSE = {skel_l_clavicle = {1.4, 0, 6.9}, skel_r_clavicle = {-1.4, 0, -6.9}}
local PICKED = {
	{air = own("hover_b"), rate = 0.951, foot = own("foot_cross"), still = true},
	{air = own("idle3"), rate = LOOP, foot = own("foot_back"), still = true},
	{air = own("hover"), rate = LOOP, foot = own("foot_side"), bones = LOOSE, open = true},
	{air = own("hover_c"), rate = 0.951, foot = own("foot_hips"), still = true},
}
local BEAMS = {
	{air = own("laser_brace"), foot = own("foot_brace")},
	{air = own("laser_rage"), foot = own("foot_rage")},
	{air = own("laser_calm"), foot = own("foot_calm")},
}
local OLD = {
	launch = {clip = own("launch"), once = true, blend_in = 0.1, blend_out = 0.12}, push = {clip = own("launch"), once = true, blend_in = 0.1, blend_out = 0.12},
	fast = {clip = own("fly3"), rate = LOOP, blend_in = 0.14, blend_out = 0.12}, hyper = {clip = own("fly3"), rate = LOOP, blend_in = 0.14, blend_out = 0.12},
	brake = {clip = own("stop"), once = true, blend_in = 0.12, blend_out = 0.35}, brake2 = {clip = own("brake2"), rate = LOOP, blend_in = 0.25, blend_out = 0.5},
	rise = {}, catch = {}, touch = {},
}
local OLD_FLY = {own("fly"), own("fly2"), own("fly3"), own("fly7")}
local OLD_IDLE = {own("hover"), [4] = own("idle4"), [7] = own("idle7"), [9] = own("idle9")}
for _, w in ipairs({"left", "right", "up", "down"}) do STATES["fast_" .. w] = {flat = true, blend_in = 0.35, blend_out = 0.35, bones = {}} end
for _, w in ipairs({"ahead", "back", "left", "right"}) do STATES["fight_" .. w] = {rate = LOOP, blend_in = 0.5, blend_out = 0.5, bones = {}} end
STATES.fast_left.clip, STATES.fast_right.clip, STATES.fast_up.clip, STATES.fast_down.clip = own("lean_left"), own("lean_right"), own("lean_up"), own("lean_down")
STATES.fight_ahead.clip, STATES.fight_back.clip, STATES.fight_left.clip, STATES.fight_right.clip = own("fight_ahead"), own("fight_back"), own("fight_left"), own("fight_right")
local NEW = {}
for s in pairs(OLD) do NEW[s] = table.clone(STATES[s]) end
Poses.old = false
local OWN = {}
local function pick(s, p, foot)
	local d = STATES[s]
	OWN[s] = OWN[s] or {d.clip, d.rate, d.bones}
	local o = OWN[s]
	if p then d.clip, d.rate, d.bones, d.still = foot and p.foot or p.air, p.rate, not foot and p.bones or {}, p.still else d.clip, d.rate, d.bones, d.still = o[1], o[2], o[3], nil end
	d.open = p and not foot and p.open
end
local IDLE = {own("n_hover"), [4] = own("n_hover"), [7] = own("n_hunted"), [9] = own("n_hurt")}
function Poses.choose(fly, mood, hover, laser)
	for s, d in pairs(Poses.old and OLD or NEW) do
		for _, k in ipairs({"clip", "once", "rate", "blend_in", "blend_out", "air"}) do STATES[s][k] = d[k] end
	end
	if Poses.old then STATES.fast.clip, STATES.hyper.clip = OLD_FLY[fly] or OLD_FLY[3], OLD_FLY[fly] or OLD_FLY[3] end
	if not Poses.old then
	for _, s in ipairs({"fast", "hyper"}) do
		sprung(s, "fly" .. (PLACE[fly] or 3), FLY[fly] or FLY[3]) STATES[s].rate = nil
	end
	sprung("launch", "launch" .. (PLACE[fly] or 3), GO[fly] or GO[3]) sprung("brake", "stop" .. (PLACE[fly] or 3), HALT[fly] or HALT[3])
	sprung("push", "push", own("n_push")) sprung("brake2", "halt", own("n_halt"))
	end
	local clip, rate = (Poses.old and OLD_IDLE or IDLE)[mood], Poses.old and (mood == 9 and 1.072 or LOOP) or nil
	for _, s in ipairs({"hover", "move"}) do
		pick(s, PICKED[hover])
		if not PICKED[hover] then STATES[s].clip, STATES[s].rate = clip, rate if Poses.old then STATES[s].bones = LOOSE end end
	end
	local beam = PICKED[laser] or BEAMS[laser - #PICKED]
	pick("laser", beam, true) pick("laser_fly", beam) pick("laser_blast", beam)
	Poses.lasers = beam
end
function Poses.open(state) return state ~= nil and STATES[state] ~= nil and STATES[state].open == true end
function Poses.still(state) return state ~= nil and STATES[state] ~= nil and STATES[state].still == true end
Poses.STATES, Poses.ONCE, Poses.BONES = STATES, ONCE, BONES
local function quat(r)
	local hx, hy, hz = math.rad(r[1]) / 2, math.rad(r[2]) / 2, math.rad(r[3]) / 2
	local cx, sx, cy, sy, cz, sz = math.cos(hx), math.sin(hx), math.cos(hy), math.sin(hy), math.cos(hz), math.sin(hz)
	return {
		x = sx * cy * cz - cx * sy * sz,
		y = cx * sy * cz + sx * cy * sz,
		z = cx * cy * sz - sx * sy * cz,
		w = cx * cy * cz + sx * sy * sz,
	}
end
local pose_api = vise.anim and vise.anim.pose
local playing = nil
local playing_out = 0.25
local current = nil
local look = {}
local function turns(pid, bones, ttl)
	if not (pose_api and pid) then return end
	for b, r in pairs(bones) do
		if r[1] ~= 0 or r[2] ~= 0 or r[3] ~= 0 then
			pcall(pose_api.set, pid, b, {rot = quat(r), additive = true, weight = 1, ttl = ttl or 0})
		end
	end
end
Poses.turns = turns
function Poses.warm(h)
	if pose_api and h then pcall(pose_api.set, h, "skel_head", {rot = quat({0, 0, 0}), additive = true, weight = 1, ttl = 1}) end
end
local function gone(h, c, out, left)
	vise.timer.after(out * 1000 + 150, function()
		if playing and playing[1] == c[1] and playing[2] == c[2] then return end
		local ok, on = pcall(vise.anim.is_playing, h, c[1], c[2])
		if not (ok and on == true) then return end
		vise.log("superman: " .. c[2] .. " still held him: stopped again")
		pcall(vise.anim.stop, h, c[1], c[2], out)
		if left > 0 then gone(h, c, out, left - 1) end
	end)
end
local shown = {{"superman_throw_foot2", "superman_throw_foot2"}}
Poses.stops = 0
local function stop_clip(h)
	if playing and h then
		Poses.stops += 1
		pcall(vise.anim.stop, h, playing[1], playing[2], playing_out)
		gone(h, playing, playing_out, 5)
	end
	playing = nil
end
local idle_t, look_t = nil, 0
function Poses.free(h, t, idle)
	if not idle then idle_t = nil return end
	idle_t = idle_t or t
	if t - idle_t < 0.6 or math.abs(t - look_t) < 0.3 then return end
	look_t = t
	if playing then stop_clip(h) current = nil end
	for _, c in ipairs(shown) do
		local ok, on = pcall(vise.anim.is_playing, h, c[1], c[2])
		if ok and on == true then
			vise.log("superman: " .. c[2] .. " was left on him: taken off")
			pcall(vise.anim.stop, h, c[1], c[2], 0.2)
		end
	end
end
function Poses.there(state)
	if not STATES[state].clip then return false end
	local ok, got = pcall(vise.anim.has_dict_loaded, STATES[state].clip[1])
	if ok and got == false then pcall(vise.anim.request_dict, STATES[state].clip[1]) end
	return not (ok and got == false)
end
function Poses.known(state)
	local ok, got = pcall(vise.anim.dict_exists, STATES[state].clip[1])
	return not (ok and got == false)
end
function Poses.apply(h, pid, state, blend, phase)
	local was, on = current and STATES[current], false
	current, look = state, {at = look.at}
	if pose_api and pid then pcall(pose_api.clear, pid) end
	local d = state and STATES[state]
	local want = d and d.clip
	if h and playing and was and was.legs and d and d.legs then
		on = true
		local ok, at = pcall(vise.native.call, "ENTITY::GET_ENTITY_ANIM_CURRENT_TIME", "h,u32,u32->f32", h, vise.joaat(playing[1]), vise.joaat(playing[2]))
		phase = phase or ok and type(at) == "number" and at > 0 and at < 1 and at or nil
	end
	if not (want and playing and want[1] == playing[1] and want[2] == playing[2]) then
		playing_out = blend and math.max(blend, playing_out) or playing_out
		local over = want and h and playing and (on or string.find(want[1], "^superman_n_")) and (on or string.find(playing[1], "^superman_n_")) and playing
		if over then gone(h, over, playing_out, 5) playing = nil else stop_clip(h) end
		if want and h then
			local ok, r = pcall(vise.anim.play, h, want[1], want[2], {loop = not d.once, hold_last_frame = d.once,
				blend_in = blend or d.blend_in or 0.25, blend_out = d.once and (d.blend_out or 0.25) or 1.5, rate = d.rate, start_phase = phase or d.phase, auto_request = true,
				ik_flags = not d.legs and vise.anim.ik_flags and vise.anim.ik_flags.DISABLE_LEG_IK or nil})
			vise.log(string.format("superman: clip %s/%s -> %s %s", want[1], want[2], tostring(ok),
				type(r) == "table" and tostring(r.status) or tostring(r)))
			if ok and type(r) == "table" and r.status ~= "unavailable" then
				playing, playing_out = want, d.blend_out or 0.25
				over = nil
				if string.sub(want[1], 1, 9) == "superman_" then
					for i = #shown, 1, -1 do if shown[i][1] == want[1] then table.remove(shown, i) end end
					table.insert(shown, want)
					if #shown > 8 then table.remove(shown, 1) end
				end
			end
			if over then pcall(vise.anim.stop, h, over[1], over[2], 0.25) end
		end
	end
	if d and d.air then vise.log("superman: his body goes into " .. d.air) end
	if d then turns(pid, d.bones, 0) end
end
function Poses.keep(h, t)
	local d = current and STATES[current]
	local clip = playing or d and d.clip
	if not (clip and d and (not d.once or d.held)) or t - (look.at or -1) < 0.1 then return end
	look.at, look.from = t, look.from or t
	local ok, on = pcall(vise.anim.is_playing, h, clip[1], clip[2])
	if not ok then return end
	if on and d.held then look.seen = true return end
	if on then
		local got, now = pcall(vise.native.call, "ENTITY::GET_ENTITY_ANIM_CURRENT_TIME", "h,u32,u32->f32", h,
			vise.joaat(clip[1]), vise.joaat(clip[2]))
		if not got or now ~= look.phase then look.moved, look.phase, look.still = look.seen and got, got and now or nil, t end
		look.seen = true
		if not look.moved or t - look.still < 1 then return end
	elseif not look.seen and t - look.from < ((look.tries or 0) < 3 and 1 or 3) then return end
	vise.log(string.format("superman: the game %s %s: started again", on and "froze" or "dropped", clip[2]))
	local tries, phase = look.seen and 0 or (look.tries or 0) + 1, d.held and look.seen and 0.95 or look.phase
	playing = nil
	Poses.apply(h, nil, current, nil, phase and phase > 0 and phase < 1 and phase or nil)
	look.tries = tries
end
function Poses.preload()
	local seen = {}
	for _, c in ipairs(FLY) do pcall(vise.anim.request_dict, c[1]) end
	for _, c in pairs(IDLE) do pcall(vise.anim.request_dict, c[1]) end
	if Poses.old then
		for _, c in ipairs(OLD_FLY) do pcall(vise.anim.request_dict, c[1]) end
		for _, c in pairs(OLD_IDLE) do pcall(vise.anim.request_dict, c[1]) end
	end
	for _, l in ipairs({PICKED, BEAMS}) do
		for _, c in ipairs(l) do pcall(vise.anim.request_dict, c.air[1]) pcall(vise.anim.request_dict, c.foot[1]) end
	end
	for _, l in ipairs({GO, HALT}) do for _, c in ipairs(l) do pcall(vise.anim.request_dict, c[1]) end end
	for _, t in ipairs({STATES, ONCE}) do
		for _, d in pairs(t) do
			if d.clip and not seen[d.clip[1]] then
				seen[d.clip[1]] = true
				pcall(vise.anim.request_dict, d.clip[1])
			end
		end
	end
	if Poses.more then Poses.more() end
end
function Poses.refresh(h)
	local d = current and STATES[current]
	if not (d and d.clip and h and Poses.enabled) or d.once then return end
	local ok, loaded = pcall(vise.anim.has_dict_loaded, d.clip[1])
	if ok and loaded == false then pcall(vise.anim.request_dict, d.clip[1]) return end
	pcall(vise.anim.play, h, d.clip[1], d.clip[2], {loop = true, blend_in = 0, blend_out = 0.25, start_phase = d.phase or 0.3,
		auto_request = true})
end
function Poses.play_once(h, name)
	local d = ONCE[name]
	if not d then return end
	if d.clip and h then
		pcall(vise.anim.play, h, d.clip[1], d.clip[2], {blend_in = 0.1, blend_out = 0.2, upper_body = true,
			secondary = true, auto_request = true})
	end
	local b = buffer.fromstring(h)
	turns(string.format("0x%08x%08x", buffer.readu32(b, 4), buffer.readu32(b, 0)), d.bones, d.ms)
end
return Poses

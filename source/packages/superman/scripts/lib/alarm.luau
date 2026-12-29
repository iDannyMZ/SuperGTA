--!nocheck
local Alarm = {}
local HEARD, AGAIN, LASTS, PER_TICK = 45, 5, 6, 3
local flee, fleeing, o, loud
function Alarm.setup(with)
	o = with
	flee = o.careful("TASK::TASK_FLEE_PED", "h,h,i32,i32->")
	fleeing = o.careful("PED::IS_PED_FLEEING", "h->b")
end
local function near(a, b) return b and (a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2 < HEARD ^ 2 end
function Alarm.tick(now, me, at, on, hits, beam, list)
	if on or hits and now - hits < 1 then loud = {t = now, beam = on and beam or nil} end
	if not loud or now - loud.t > LASTS then loud = nil return end
	local n = 0
	for e, v in pairs(list) do
		if v.at and not v.dead and now >= (v.calm or 0) and (near(v.at, at) or loud.beam and near(v.at, loud.beam)) then
			local who = not v.car and e or v.car and o.driver(e) or nil
			local free = who and who ~= me and o.free(who, e)
			v.calm = now + (free == nil and who and 0.5 or AGAIN)
			if free and fleeing(who) ~= true then
				flee(who, me, 4, 0)
				n += 1
				if n >= PER_TICK then return end
			end
		end
	end
end
return Alarm

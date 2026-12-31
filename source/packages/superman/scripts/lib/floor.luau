--!nocheck
local DEEP = 200
local good, stood, due = nil, 0, 0
return function(p, air, now, cast)
	if now < due then return nil end
	due = now + 0.2
	if not air then
		local g, _, _, back = cast({p[1], p[2], p[3]}, {p[1], p[2], p[3] - 2})
		if g and not back then good, stood = p, now end
		return nil
	end
	if not good or now - stood > 4 or p[3] > good[3] - 2 or (p[1] - good[1]) ^ 2 + (p[2] - good[2]) ^ 2 > 400 then return nil end
	if not cast({p[1], p[2], good[3] + 0.5}, {p[1], p[2], p[3] + 1}) or cast(p, {p[1], p[2], p[3] - DEEP}) then return nil end
	stood = now
	return good
end

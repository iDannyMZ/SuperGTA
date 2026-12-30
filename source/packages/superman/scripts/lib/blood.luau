local h32 = require("@/bridge").h32
local B = {stains = {}, laid = {}, next = 1}
function B.setup(careful)
	B.stain = careful("GRAPHICS::ADD_DECAL", "i32,v3,v3,v3,f32,f32,f32,f32,f32,f32,f32,f32,b,b,b,b,b->i32")
	B.wipe = careful("GRAPHICS::REMOVE_DECAL", "i32->")
end
B.KEEP = 720
local CLEAR = 3.6
function B.trail(p, now)
	local l = B.stains
	local function off(q) return now > q.t or math.sqrt((p[1] - q.x) ^ 2 + (p[2] - q.y) ^ 2) > CLEAR end
	local function lay()
		while l[1] and (not p or off(l[1])) do
			local q = table.remove(l, 1)
			for _ = 1, 6 do
				local u, v = math.random() - 0.5, 0.3 * (math.random() - 0.5)
				if B.laid[B.next] then B.wipe(B.laid[B.next]) end
				B.laid[B.next] = B.stain(h32("blood_smear"), q.x + u * q.dx - v * q.dy, q.y + u * q.dy + v * q.dx, q.z + 0.1, 0, 0, -1, q.dy, -q.dx, 0,
					0.8 + math.random() * 0.5, 2.6, 2, 0.3, 0, 0, 1, 600, false, false, false, false, false)
				B.next = B.next % B.KEEP + 1
			end
		end
	end
	lay()
	local a = B.at
	if not p or not a then B.at = p return end
	local dx, dy = p[1] - a[1], p[2] - a[2]
	local d = math.sqrt(dx * dx + dy * dy)
	if d < 0.6 then return end
	B.at = p
	local n = math.clamp(math.ceil(d / 1.8), 1, 8)
	for i = 1, n do
		local k = i / n
		l[#l + 1] = {x = a[1] + dx * k, y = a[2] + dy * k, z = a[3] + (p[3] - a[3]) * k, dx = dx / d, dy = dy / d, t = now + 0.35}
	end
	lay()
end
return B

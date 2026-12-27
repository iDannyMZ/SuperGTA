local Def = require("menudef")
local Lang = require("lang")
local T = Lang.text
Def.T = T
local M = {}
local floor, min, max = math.floor, math.min, math.max
local OX, OY, W = 37, 26, 390
local HEAD, LIST, FOOT = 140, 183, 90
local ROW, ROOM = 38, 470
local LEFT, RIGHT = 24, 366
local CUT = 13
local U, Z = 1 / 860, 1 / 860 * 0.5625
local WHITE, GREY, DIM, RED = 0xE4E5E9FF, 0xB4B7BEFF, 0x8A8E97FF, 0xDC4850FF
local BACK, LOW, EDGE, CAP, STEEL = 0x202329FF, 0x1C1D20FF, 0x989EA8FF, 0x2C3038FF, 0x50545CFF
local PIC = {head = vh.texture("menu_head.png"), body = vh.texture("menu_body.png"), bar = vh.texture("menu_bar.png")}
local closed_at, opened_at, last_key, bar_y = -1000, nil, nil, nil
local unit = 1
local pad_waits = false
local function name(vk) return string.format("0x%02X", vk) end
local KEYS = {[0x57] = true, [0x26] = true, [0x53] = true, [0x28] = true, [0x41] = true, [0x25] = true, [0x44] = true,
	[0x27] = true, [0x0D] = false, [0x20] = false, [0x08] = false, [0x1B] = false}
local PAD = {up = 0x26, down = 0x28, left = 0x25, right = 0x27, a = 0x0D, b = 0x08}
local again, pad_was, mouse_was = {}, {}, {}
local by_pad = false
local MOUSE = {left = 1, right = 2, middle = 4}
local ps, quiet = false, {}
local function read(seen, now, sony)
	ps = seen // Def.PAD_PS % 2 == 1 or seen >= Def.PAD_OTHER and sony == 1
	if seen < Def.PAD_ON or not ps and seen < Def.PAD_OTHER and vh.pad() then return vh.pad() or {} end
	local pad = {}
	for i, b in ipairs(Def.PAD) do
		for _, vk in ipairs(b.keys) do if vk > 4 and vh.key_down(name(vk)) then quiet[i] = now + 200 end end
		local down = seen // 2 ^ (i - 1) % 2 == 1 and now >= (quiet[i] or 0)
		if b.axis then pad[b[2]] = down and 1 or 0 else pad[b[2]] = down end
	end
	return pad
end
local function read_key(waiting, mkey, now, pad)
	local hit
	if waiting then
		for vk = 5, 254 do if (vk < 0xC3 or vk > 0xDA) and vh.key_pressed(name(vk)) then hit = vk break end end
	else
		for vk, repeats in pairs(KEYS) do
			if vh.key_pressed(name(vk)) then hit, again[vk] = vk, now + 400
			elseif repeats and again[vk] and vh.key_down(name(vk)) then
				if now >= again[vk] then hit, again[vk] = vk, now + 70 end
			else again[vk] = nil end
		end
		if mkey > 4 and mkey < 255 and vh.key_pressed(name(mkey)) then hit = mkey end
	end
	local mouse = vh.mouse() or {}
	for b, vk in pairs(MOUSE) do
		if mouse[b] and mouse_was[b] == false and (waiting or vk == mkey) then hit = vk end
		mouse_was[b] = mouse[b] or false
	end
	if hit then by_pad = false end
	for b, vk in pairs(PAD) do
		local still = pad[b] and pad_was[b] and KEYS[vk] and again[b] and now >= again[b] and not vh.key_down(name(vk))
		if pad[b] and (still or not pad_was[b]) and (not waiting or b == "b") then
			again[b] = now + (still and 70 or 400)
			if not hit and not vh.key_down(name(vk)) then by_pad = true end
			hit = waiting and 255 or vk
		end
		pad_was[b] = pad[b]
	end
	return hit
end
local first, old, sent, since = nil, {}, false, 0
local function read_pad(fresh, now, pad)
	if fresh then first, sent, since = nil, false, now end
	local mouse = vh.mouse() or {}
	for b in pairs(PAD) do pad_was[b], again[b] = pad[b], nil end
	if sent and now - sent < 1000 then return end
	if sent then sent, since = false, now end
	if first then since = now end
	if vh.key_pressed(name(0x1B)) then sent = now return Def.ESC_PAD end
	if now - since > 6000 then sent = now return 0 end
	local typing = fresh or mouse.left or mouse.right or mouse.middle
	for vk = 5, 254 do if (vk < 0xC3 or vk > 0xDA) and vh.key_down(name(vk)) then typing = true break end end
	local hit
	for i, b in ipairs(Def.PAD) do
		local d = pad[b[2]]
		if b.axis then d = (d or 0) > 0.5 end
		if not d then
			old[i] = nil
			if first == i then hit, first = Def.pad_code(i, 0), nil end
		elseif typing then old[i] = true if first == i then first = nil end
		elseif not old[i] and first ~= i then
			if first then hit = Def.pad_code(i, first) break end
			first = i
		end
	end
	if hit then sent = now end
	return hit
end
local ARC = {}
for i = 0, 4 do ARC[i + 1] = {1 - math.cos(i * math.pi / 8), 1 - math.sin(i * math.pi / 8)} end
local function ring(x, y, w, h, rx, ry)
	rx, ry = min(rx, w / 2), min(ry, h / 2)
	local xy = {}
	for c = 1, 4 do
		for i = 1, 5 do
			local a = ARC[c % 2 == 1 and i or 6 - i]
			local px, py = a[1] * rx, a[2] * ry
			xy[#xy + 1] = (c == 1 or c == 4) and x + px or x + w - px
			xy[#xy + 1] = c < 3 and y + py or y + h - py
		end
	end
	return xy
end
function M.round(x, y, w, h, from, to, rx, ry, lx, ly)
	if w <= 0 or h <= 0 then return end
	local xy = ring(x, y, w, h, rx, ry)
	if lx then
		local q = ring(x + lx, y + ly, w - 2 * lx, h - 2 * ly, max(0, rx - lx), max(0, ry - ly))
		for i = 1, #xy, 2 do
			local j = (i + 1) % #xy + 1
			vh.draw.poly({xy[i], xy[i + 1], xy[j], xy[j + 1], q[j], q[j + 1], q[i], q[i + 1]}, from)
		end
		return
	end
	vh.draw.poly(xy, from)
	if not to or to == from then return end
	for n = 1, 12 do
		local part = {}
		for i = 1, #xy, 2 do part[i], part[i + 1] = max(xy[i], x + w * n / 13), xy[i + 1] end
		vh.draw.poly(part, to & 0xFFFFFF00 | floor((to & 255) / (13 - n)))
	end
end
local function box(x, y, w, h, from, to, r, line)
	r = r or 0
	M.round((OX + x) * Z, (OY + y) * U, w * Z, h * U, from, to, r * Z, r * U, line and line * Z, line and line * U)
end
local function rect(x, y, w, h, col) vh.draw.rect((OX + x) * Z, (OY + y) * U, w * Z, h * U, col) end
local widths, widths_z = {}, nil
local function wide(s, size)
	if widths_z ~= Z then widths, widths_z = {}, Z end
	local of = widths[size]
	if not of then of = {} widths[size] = of end
	local w = of[s]
	if not w then
		w = vh.text_width(s, size * U) / Z
		if w > 0 then of[s] = w end
	end
	return w
end
local function text(s, x, y, size, col, align, most, font)
	local w = most and wide(s, size) or 0
	if most and w > most then size = size * most / w end
	vh.draw.text(s, (OX + x) * Z, (OY + y - size / 2) * U, size * U, col, align or 0, font or 0)
end
local function lines(s, x, y, size, col, most, one)
	local a, b
	if not one and wide(s, size) > most then
		for at in s:gmatch(s:find("[\xE3-\xE9]") and Lang.LETTER or "() ") do
			local head = type(at) == "number" and s:sub(1, at - 1) or (a or "") .. at
			if a and wide(head, size) > most then break end
			a, b = head, s:sub(type(at) == "number" and at + 1 or #head + 1)
		end
	end
	if not b or b == "" then return text(s, x, y, size, col, 0, most) end
	text(a, x, y, size, col, 0, most) text(b, x, y + 19, size, col, 0, most)
end
local function spaced(s, x, y, size, col, gap)
	for c in s:gmatch(Lang.LETTER) do text(c, x, y, size, col) x = x + wide(c, size) + gap end
end
local function cap(s, x, y)
	local w = wide(s, 11.5) + 10
	box(x, y - 8.5, w, 17, CAP) box(x, y - 8.5, w, 17, STEEL, nil, 0, 1)
	text(s, x + w / 2, y, 11.5, WHITE, 1)
	return x + w
end
local function frame(tall)
	local function at(d)
		local c = CUT - d * 0.4
		return {c + d, d, W - c - d, d, W - d, c + d, W - d, tall - c - d, W - c - d, tall - d, c + d, tall - d, d, tall - c - d, d, c + d}
	end
	local a, b = at(0), at(1.4)
	for _, q in ipairs({a, b}) do for i = 1, 16, 2 do q[i], q[i + 1] = (OX + q[i]) * Z, (OY + q[i + 1]) * U end end
	for i = 1, 16, 2 do
		local j = (i + 1) % 16 + 1
		vh.draw.poly({a[i], a[i + 1], a[j], a[j + 1], b[j], b[j + 1], b[i], b[i + 1]}, EDGE)
	end
end
local function value(row, v, y, on, waiting)
	local kind, col = row[3], on and WHITE or GREY
	if kind == "toggle" then
		local yes = v ~= 0
		text(yes and T("On") or T("Off"), RIGHT - 49, y, 16.5, yes and (on and 0xF0666CFF or RED) or DIM, 2, 60)
		box(RIGHT - 42, y - 10, 42, 20, yes and 0xA01823FF or 0x17191DFF)
		box(RIGHT - 42, y - 10, 42, 20, yes and 0xD9DADEFF or STEEL, nil, 0, 1)
		box(yes and RIGHT - 18 or RIGHT - 39, y - 7.5, 15, 15, yes and 0xD9DADEFF or 0x7C8089FF)
	elseif kind == "num" then
		local k = max(0, min(1, (v - row.min) / (row.max - row.min)))
		box(RIGHT - 124, y - 2, 82, 4, on and 0x3A1115FF or 0x14161AFF)
		if k > 0.02 then box(RIGHT - 124, y - 2, 82 * k, 4, on and 0xE4E5E9FF or RED) end
		box(RIGHT - 124 + 82 * k - 3, y - 7, 6, 14, on and 0xFFFFFFFF or GREY)
		text(tostring(floor(row.speed and v * Def.SPEED[unit] + 0.5 or v)), RIGHT, y, 16.5, col, 2, 34)
	elseif kind == "choice" then
		local s = T(row.options[v] or "?")
		if on then text("\u{203A}", RIGHT, y - 1, 22, WHITE, 2) end
		local at = on and RIGHT - 12 or RIGHT
		text(s, at, y, 16.5, col, 2, 134)
		if on then text("\u{2039}", at - 6 - min(134, wide(s, 16.5)), y - 1, 22, WHITE, 2) end
	elseif kind == "key" or kind == "pad" then
		local s = on and waiting and (kind == "key" and T("press a key...") or T("press...")) or kind == "key" and Def.key_name(v) or Def.pad_name(v, ps)
		local w = max(24, min(130, wide(s, 14.5)) + 14)
		box(RIGHT - w, y - 11, w, 22, on and 0x3A1115FF or CAP) box(RIGHT - w, y - 11, w, 22, on and 0xD9DADEFF or STEEL, nil, 0, 1)
		text(s, RIGHT - w / 2, y, 14.5, kind == "pad" and v == 0 and not (on and waiting) and DIM or col, 1, 130)
	elseif kind == "page" then text("\u{203A}", RIGHT, y - 1, 24, on and WHITE or GREY, 2) end
end
local ROOM_FOR = {num = 184, choice = 172, key = 200, pad = 180, toggle = 230}
function M.draw(get, now, put)
	local head = get("sm_menu")
	if head % 2 == 0 then
		opened_at, bar_y = nil, nil
		if get("sm_pad") < 0 or last_key == 0x1B or vh.key_down("0x1B") then closed_at, last_key = -1e9, nil end
		local held = last_key and vh.key_down(name(last_key))
		if last_key and not held then
			local pad = read(get("sm_pad"), now, get("sm_ps"))
			for b, vk in pairs(PAD) do if pad[b] and vk == last_key then held = true end end
		end
		if now - closed_at < 250 or held then vh.block_input("keyboard") vh.block_input("pad") else last_key = nil end
		return false
	end
	closed_at = now
	vh.block_input("keyboard") vh.block_input("pad")
	unit = head // 262144 % 2 + 1
	local page, cur, waiting = head // 2 % 32, head // 64 % 1024, head // 65536 % 2 == 1
	if waiting then vh.block_input("mouse") end
	opened_at = opened_at or now
	local top, def = get("sm_mtop"), Def.PAGES[page]
	if not def then return true end
	local rows = def.rows
	local for_pad = waiting and rows[cur] and rows[cur][3] == "pad"
	local k
	local pad = read(get("sm_pad"), now, get("sm_ps"))
	if for_pad then k = read_pad(not pad_waits, now, pad) else k = read_key(waiting, get("sm_mkey"), now, pad) end
	pad_waits = for_pad
	if k and now - opened_at > 100 then
		last_key = not for_pad and k or nil
		put("sm_key", (get("sm_key") // Def.KEY_RANGE + 1) % 1048576 * Def.KEY_RANGE + k)
	elseif k then again = {} end
	local sw, sh = vh.screen()
	Z = U * (sw and sh and sw > 0 and sh > 0 and sh / sw or 0.5625)
	local shown = min(Def.ROWS, #rows - top)
	local high = min(ROW, ROOM / shown)
	local foot = LIST + shown * high
	local tall = foot + FOOT
	box(0, HEAD, W, foot - HEAD, BACK)
	if PIC.head then vh.draw.image(PIC.head, OX * Z, OY * U, W * Z, HEAD * U, 1) end
	if PIC.body then vh.draw.image_part(PIC.body, 0, 0, W * 3, min(500, foot - HEAD) * 3, OX * Z, (OY + HEAD) * U, W * Z, min(500, foot - HEAD) * U, 1) end
	local function px(x, y) return (OX + x) * Z, (OY + y) * U end
	local p = {}
	for _, q in ipairs({{0, foot}, {W, foot}, {W, tall - CUT}, {W - CUT, tall}, {CUT, tall}, {0, tall - CUT}}) do p[#p + 1], p[#p + 2] = px(q[1], q[2]) end
	vh.draw.poly(p, LOW)
	local sup = T("POWER CONTROL")
	spaced(sup, 157, 55, 14, RED, min(2.6, (RIGHT - 157 - wide(sup, 14)) / utf8.len(sup)))
	box(RIGHT - 56, 12, 56, 22, 0x23252AFF) box(RIGHT - 56, 12, 56, 22, 0xB4B8C0A0, nil, 0, 1)
	text("v" .. vh.mod.version, RIGHT - 28, 23, 14, WHITE, 1, 48)
	rect(0, HEAD - 2, W, 1.3, 0x989EA8FF) rect(0, HEAD + 0.8, W, 1.8, 0x8E2029FF)
	rect(1, HEAD + 2.6, W - 2, 34, 0x1F2126FF)
	local title = T(def.title)
	spaced(title, LEFT, 161, 14.5, 0xC4C7CEFF, utf8.len(title) > 20 and 0.8 or 1.9)
	text(cur .. " / " .. #rows, RIGHT, 161, 14.5, RED, 2)
	rect(LEFT, HEAD + 39, RIGHT - LEFT, 1, 0x7A252CC0)
	local want = LIST + max(0, min(shown - 1, cur - top - 1)) * high
	bar_y = bar_y and bar_y + (want - bar_y) * 0.4 or want
	if PIC.bar then vh.draw.image(PIC.bar, (OX + 12) * Z, (OY + bar_y + 1) * U, 366 * Z, (high - 2) * U, 1) else rect(12, bar_y + 1, 366, high - 2, 0x7E1B24FF) end
	for i = 1, shown do
		local row, y = rows[top + i], LIST + (i - 0.5) * high
		local on = top + i == cur
		if i < shown and not on and top + i + 1 ~= cur then rect(LEFT, y + high / 2, RIGHT - LEFT, 1, 0xFFFFFF0C) end
		text(T(row[2]), LEFT, y, 17, on and 0xFFFFFFFF or GREY, 0, ROOM_FOR[row[3]] or 300)
		value(row, get("sm_m" .. i), y, on, waiting)
	end
	if #rows > Def.ROWS then
		local h = shown * high
		rect(382, LIST, 2.5, h, 0xFFFFFF14)
		rect(382, LIST + h * top / #rows, 2.5, h * shown / #rows, RED)
	end
	local row = rows[cur]
	rect(12, foot + 1, 366, 1.7, 0x7A1F27FF) rect(12, foot + 1, 366 / #rows * cur, 1.7, 0xC8B4BAFF)
	if for_pad then text(T("The same one again: none. Wait: it stays as it was."), LEFT, foot + 43, 13, DIM, 0, 342) end
	lines(for_pad and T("Press a button, or hold one and press another.") or waiting and T("Press the new key or mouse button.") or row and (row.speed and T("%s, in %s"):format(T(row.about), Def.UNITS[unit]) or row.about and T(row.about) or row[3] == "key" and T("Enter, then the new key. A key in use is swapped.") or row[3] == "pad" and T("Enter or A, then the button. One in use is swapped.")) or "",
		LEFT, foot + 22, 15.5, GREY, 342, for_pad)
	local x, y = LEFT, foot + 71
	local out = page == 1 and T("Close") or T("Back", "Back (to the page before)")
	local hints = waiting and {{"Esc", T("Cancel")}} or by_pad and {{T("D-pad"), T("Move, change")}, {ps and "Cross" or "A", T("Select")}, {ps and "Circle" or "B", out}} or {{"W S", T("Move")}, {"A D", T("Change")}, {"Enter", T("Select")}, {"\u{2190}", out}}
	local size, room = 12.5, 342 + 12
	for _, k in ipairs(hints) do room = room - wide(k[1], 11.5) - 10 - 17 end
	local all = 0
	for _, k in ipairs(hints) do all = all + wide(k[2], 12.5) end
	if all > room then size = 12.5 * room / all end
	for _, k in ipairs(hints) do
		x = cap(k[1], x, y) + 5
		text(k[2], x, y, size, DIM)
		x = x + wide(k[2], 12.5) * size / 12.5 + 12 + max(0, min(26, #hints > 1 and (room - all) / (#hints - 1) or 0))
	end
	frame(tall)
	rect(217, 0, 36, 1.6, 0xE4E5E9FF)
	return true
end
return M

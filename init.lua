-- Offhand Pairs: a second offhand slot for Mineclonia and VoxeLibre.
--
-- Odd hotbar slots (1, 3, 5, 7, 9) go with the first offhand item, even slots
-- (2, 4, 6, 8) with the second one. Everything in the game (shields, light,
-- HUD, using the offhand item) reads the inventory list "offhand", so the item
-- for the selected hotbar slot is always kept there and the other one in the
-- list "offhand2"; switching swaps the two stacks. The inventory page shows
-- the two items in fixed places: the formspec is patched to show the lists
-- the other way round while the second item is active.

offhand_pairs = {}

local LIST = "offhand2"
local META_ACTIVE = "offhand_pairs:active"
local EMPTY_IMG = "mcl_inventory_empty_armor_slot_shield.png"
local BUTTON = "offhand_pairs_swap"
local S = core.get_translator("offhand_pairs")

-- Inventory layout, in formspec units (a slot is 1 x 1): the gap between the
-- two slots holds the swap button; the frame surrounds both slots.
local GAP = 0.875
local FRAME_MARGIN = 0.1
local BUTTON_LONG, BUTTON_SHORT = 0.72, 0.48

-- Double arrow made from the game's crafting arrow (64 x 64, its shaft
-- reaches the left edge): a flipped copy and the arrow side by side, the
-- shafts overlapping; for the vertical layout rotated.
local ARROW = "crafting_formspec_arrow.png"
local ARROW_H = "[combine:96x64:0,0=" .. ARROW .. "\\^[transformFX:32,0=" .. ARROW
local ARROW_V = "[combine:64x96:0,0=" .. ARROW .. "\\^[transformR90:0,32=" .. ARROW .. "\\^[transformR270"
local HOVERED, PRESSED = "^[multiply:#b0b0b0", "^[multiply:#808080"

local has_sharp_inventory = core.get_modpath("sharp_inventory") ~= nil
local dark_theme = has_sharp_inventory and core.settings:get_bool("sharp_inventory.theme", true)

-- 9-slice frame with a transparent middle: a dark outer and a light inner
-- line, like the bevels of the game's slots. Both are translucent to blend in
-- with the background, the light one more so in Sharp Inventory's dark theme,
-- where it would stand out. The pieces must not overlap, or the corners would
-- come out stronger.
local DARK, LIGHT = "#00000080", dark_theme and "#FFFFFF50" or "#FFFFFF90"
local FRAME = "[fill:8x8:#00000000"
	.. "^[fill:8x1:0,0:" .. DARK .. "^[fill:8x1:0,7:" .. DARK
	.. "^[fill:1x6:0,1:" .. DARK .. "^[fill:1x6:7,1:" .. DARK
	.. "^[fill:6x1:1,1:" .. LIGHT .. "^[fill:6x1:1,6:" .. LIGHT
	.. "^[fill:1x4:1,2:" .. LIGHT .. "^[fill:1x4:6,2:" .. LIGHT

local active = {} -- player name -> 1 or 2: the pair whose item is in "offhand"

local function pair_for_slot(index)
	return index % 2 == 1 and 1 or 2
end

local function get_active(player)
	local name = player:get_player_name()
	if not active[name] then
		active[name] = player:get_meta():get_int(META_ACTIVE) == 2 and 2 or 1
	end
	return active[name]
end

-- Returns the offhand item of pair 1 (odd hotbar slots) or 2 (even slots).
function offhand_pairs.get_stack(player, pair)
	local list = pair == get_active(player) and "offhand" or LIST
	return player:get_inventory():get_stack(list, 1)
end

-- Returns the pair (1 or 2) whose item is in the game's offhand slot.
function offhand_pairs.get_active(player)
	return get_active(player)
end

local function switch_to(player, pair)
	local inv = player:get_inventory()
	local current, other = inv:get_stack("offhand", 1), inv:get_stack(LIST, 1)
	inv:set_stack("offhand", 1, other)
	inv:set_stack(LIST, 1, current)
	active[player:get_player_name()] = pair
	player:get_meta():set_int(META_ACTIVE, pair)
	mcl_inventory.update_inventory_formspec(player)
end

-- The pair whose item belongs in the game's offhand slot: the one for the
-- selected hotbar slot, unless only the other pair has an item; then that
-- item stays in use (e.g. torches while there is no shield yet).
local function wanted_pair(player)
	local pair = pair_for_slot(player:get_wield_index())
	local current = get_active(player)
	local inv = player:get_inventory()
	local in_use, other = inv:get_stack("offhand", 1), inv:get_stack(LIST, 1)
	if pair ~= current and other:is_empty() then
		return current
	elseif pair == current and in_use:is_empty() and not other:is_empty() then
		return 3 - current
	end
	return pair
end

core.register_globalstep(function()
	for _, player in ipairs(core.get_connected_players()) do
		local pair = wanted_pair(player)
		if pair ~= get_active(player) then
			switch_to(player, pair)
		end
	end
end)

-- Inventory formspecs ---------------------------------------------------------

local function replace_plain(s, old, new)
	local i, j = s:find(old, 1, true)
	if not i then
		return s
	end
	return s:sub(1, i - 1) .. new .. s:sub(j + 1)
end

-- Sharp Inventory moves three of Mineclonia's buttons into a column above the
-- offhand slot, where the second slot and the swap button go. This moves Help
-- and Player settings on to the row below the craft grid. Their first place
-- there holds a Gear button, which is left out: the Gear tab at the top does
-- the same. The second place holds the Map button if Sharp Map is installed;
-- Help then shares the top of the column with Advancements, both smaller.
local function make_room_sharp_inventory(fs)
	local function button_at(x, y, field)
		return ("image_button%%[%s,%s;1%%.1,1%%.1(;[^;%%]]*;%s;[^%%]]*%%])"):format(x, y, field)
	end
	local settings = button_at("5%.325", "2%.825", "__mcl_player_settings")
	local help = button_at("5%.325", "1%.575", "__mcl_doc")
	local advancements = button_at("5%.325", "0%.325", "__mcl_achievements")
	if not (fs:find(settings) and fs:find(help) and fs:find(advancements)) then
		return fs -- another tab, the column is switched off or has changed
	end
	fs = fs:gsub(button_at("6%.575", "4%.075", "tab_sharp_gear"), "")
	if fs:find("image_button[7.825,4.075;", 1, true) then
		fs = fs:gsub(advancements, "image_button[5.45,0.325;0.85,0.85%1")
		fs = fs:gsub(help, "image_button[5.45,1.225;0.85,0.85%1")
		fs = fs:gsub(settings, "image_button[6.575,4.075;1.1,1.1%1")
	else
		fs = fs:gsub(help, "image_button[6.575,4.075;1.1,1.1%1")
		fs = fs:gsub(settings, "image_button[7.825,4.075;1.1,1.1%1")
	end
	return fs
end

-- Adds the second slot to every formspec that shows the game's offhand slot
-- (survival inventory, creative inventory page): above it if there is room,
-- else to its left. While pair 2 is active, the game's slot shows "offhand2"
-- and the new one "offhand", so that each item stays in its place.
local function patch_formspec(player, fs)
	if has_sharp_inventory then
		fs = make_room_sharp_inventory(fs)
	end
	local _, e, x, y = fs:find("list%[current_player;offhand;([%d%.]+),([%d%.]+);1,1;?0?%]")
	if not e then
		return fs
	end
	-- new elements go right after the game's slot, so that they are in the
	-- same container (the creative inventory page is in one)
	local head, tail = fs:sub(1, e), fs:sub(e + 1)
	-- the game shows its empty slot image for the list "offhand"; both images
	-- are added below for the lists actually shown
	local game_img = "image[" .. x .. "," .. y .. ";1,1;" .. EMPTY_IMG .. "]"
	head, tail = replace_plain(head, game_img, ""), replace_plain(tail, game_img, "")
	local first, second = "offhand", LIST
	if get_active(player) == 2 then
		first, second = LIST, "offhand"
		local pattern, repl = "current_player;offhand([;%]])", "current_player;" .. LIST .. "%1"
		head, tail = head:gsub(pattern, repl), tail:gsub(pattern, repl)
	end

	-- the second slot goes above the game's slot if there is room, else to
	-- its left; with the button in the gap and a frame around both
	local px, py = tonumber(x), tonumber(y)
	local x2, y2, bx, by, bw, bh, arrow, fx, fy, fw, fh
	if py - 1 - GAP >= 0.3 then
		x2, y2 = px, py - 1 - GAP
		bw, bh, arrow = BUTTON_SHORT, BUTTON_LONG, ARROW_V
		bx, by = px + (1 - bw) / 2, py - GAP + (GAP - bh) / 2
		fx, fy, fw, fh = x2, y2, 1, 2 + GAP
	else
		x2, y2 = px - 1 - GAP, py
		bw, bh, arrow = BUTTON_LONG, BUTTON_SHORT, ARROW_H
		bx, by = px - GAP + (GAP - bw) / 2, py + (1 - bh) / 2
		fx, fy, fw, fh = x2, y2, 2 + GAP, 1
	end
	local function rect(rx, ry, rw, rh)
		return ("%g,%g;%g,%g"):format(rx, ry, rw, rh)
	end
	local pos1, pos2 = x .. "," .. y, ("%g,%g"):format(x2, y2)
	local inv = player:get_inventory()
	local esc = core.formspec_escape
	local parts = {
		head,
		"image[" .. rect(fx - FRAME_MARGIN, fy - FRAME_MARGIN, fw + 2 * FRAME_MARGIN, fh + 2 * FRAME_MARGIN)
			.. ";" .. esc(FRAME) .. ";2]",
		mcl_formspec.get_itemslot_bg_v4(x2, y2, 1, 1),
		"list[current_player;" .. second .. ";" .. pos2 .. ";1,1]",
		-- just the arrow, darker when hovered or pressed: the games give all
		-- image buttons a background (style_type in the formspec prepend)
		-- whose grey hides the arrow, and whose 9-slice middle pads the image
		"style[" .. BUTTON .. ";bgimg=blank.png;bgimg_middle=0;fgimg=" .. esc(arrow) .. "]",
		"style[" .. BUTTON .. ":hovered;fgimg=" .. esc(arrow .. HOVERED) .. "]",
		"style[" .. BUTTON .. ":pressed;fgimg=" .. esc(arrow .. PRESSED) .. "]",
		"image_button[" .. rect(bx, by, bw, bh) .. ";;" .. BUTTON .. ";]",
		"tooltip[" .. BUTTON .. ";" .. esc(S("Swap the two offhand items")) .. "]",
	}
	if inv:get_stack(first, 1):is_empty() then
		parts[#parts + 1] = "image[" .. pos1 .. ";1,1;" .. EMPTY_IMG .. "]"
	end
	if inv:get_stack(second, 1):is_empty() then
		parts[#parts + 1] = "image[" .. pos2 .. ";1,1;" .. EMPTY_IMG .. "]"
	end
	-- shift-click moves the item from the new slot to the main inventory. A
	-- list's shift-click target is the entry after its first one in the
	-- listring chain, so the pair goes right before the game's entry for the
	-- offhand slot, which comes after the first "main" entry and is followed
	-- by "main" (not at the end: Mineclonia ends its creative formspec with a
	-- bare page marker such as "p1"). Without such an entry, the new slot gets
	-- none, so that the game's chain stays as it is.
	local ring = "listring[current_player;" .. second .. "]listring[current_player;main]"
	local i = tail:find("listring[current_player;" .. first .. "]", 1, true)
	if i then
		tail = tail:sub(1, i - 1) .. ring .. tail:sub(i)
	end
	parts[#parts + 1] = tail
	return table.concat(parts)
end

-- Both games build the inventory formspec in several places (survival tabs,
-- creative pages); all of them end in player:set_inventory_formspec, so the
-- patch is applied there. The method table is shared by all ObjectRefs; it is
-- wrapped at the first join.
local wrapped = false
local function wrap_set_inventory_formspec(player)
	if wrapped then
		return
	end
	wrapped = true
	local methods = getmetatable(player)
	local orig = methods.set_inventory_formspec
	methods.set_inventory_formspec = function(self, fs, ...)
		if type(fs) == "string" and self:is_player() then
			fs = patch_formspec(self, fs)
		end
		return orig(self, fs, ...)
	end
end

-- Inventory rules ---------------------------------------------------------------

-- The second slot accepts what the game's offhand slot accepts: for items
-- put into it, the other callbacks are asked as if the target were "offhand".
-- Only the target is renamed: the callbacks read the item from the source
-- list (Mineclonia's checks the group "offhand_item" of that item).
local function allow_action(player, action, inv, info)
	local mirrored
	if action == "move" and info.to_list == LIST then
		mirrored = table.copy(info)
		mirrored.to_list = "offhand"
	elseif action == "put" and info.listname == LIST then
		mirrored = table.copy(info)
		mirrored.listname = "offhand"
	else
		return nil
	end
	for _, callback in ipairs(core.registered_allow_player_inventory_actions) do
		if callback ~= allow_action then
			local result = callback(player, action, inv, mirrored)
			if result then
				return result
			end
		end
	end
	return nil
end
core.register_allow_player_inventory_action(allow_action)

-- The swap button exchanges the items of the two pairs: the item for odd
-- hotbar slots becomes the one for even slots and the other way round.
core.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= "" or not fields[BUTTON] then
		return
	end
	local inv = player:get_inventory()
	local current, other = inv:get_stack("offhand", 1), inv:get_stack(LIST, 1)
	inv:set_stack("offhand", 1, other)
	inv:set_stack(LIST, 1, current)
	mcl_inventory.update_inventory_formspec(player)
end)

-- update the empty slot images
core.register_on_player_inventory_action(function(player, _, _, info)
	if info.from_list == LIST or info.to_list == LIST or info.listname == LIST then
		mcl_inventory.update_inventory_formspec(player)
	end
end)

if core.get_modpath("mcl_death_drop") then
	mcl_death_drop.register_dropped_list("PLAYER", LIST, true)
end

core.register_on_joinplayer(function(player)
	player:get_inventory():set_size(LIST, 1)
	wrap_set_inventory_formspec(player)
	-- the game has set the formspec before the wrapper existed
	mcl_inventory.update_inventory_formspec(player)
end)

core.register_on_leaveplayer(function(player)
	active[player:get_player_name()] = nil
end)

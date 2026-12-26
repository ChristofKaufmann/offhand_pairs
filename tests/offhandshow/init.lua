-- Scene for the screenshots, driven by tests/screenshots.sh: puts the player in
-- front of a cave wall, seen from the front, with filled hotbar and offhand
-- slots, and logs "ready" when the screenshots can be taken.
local Y = 100
local HOME = vector.new(0, Y + 0.5, 0)
local VIEW = math.pi - 0.05 -- at exactly pi, Mineclonia turned the player's back to the camera
local BODY_ANGLE = 23 -- degrees, at most 40
local ORES = {"mcl_core:stone_with_coal", "mcl_core:stone_with_iron", "mcl_core:stone_with_coal", "mcl_core:stone_with_gold"}
local ITEMS = {
	[1] = "mcl_tools:pick_iron", [2] = "mcl_tools:sword_iron", [3] = "mcl_farming:carrot_item 12",
	[4] = "mcl_bows:bow", [18] = "mcl_bows:arrow 32",
}
local function log(m) core.log("action", "[offhandshow] " .. m) end

local function build()
	local rnd = PcgRandom(7)
	for x = -12, 12 do
		for z = -8, 8 do
			for y = -2, 0 do core.set_node(vector.new(x, Y + y, z), {name = "mcl_core:stone"}) end
		end
		for y = 1, 9 do
			-- a few holes, the sides and the top closer to the player
			local front = 3 + (rnd:next(1, 100) <= 14 and 1 or 0) - (math.abs(x) > 4 and 1 or 0) - (y > 5 and 1 or 0)
			for z = 1, 7 do
				local name = z < front and "air" or "mcl_core:stone"
				if name ~= "air" and rnd:next(1, 9) == 1 then name = ORES[rnd:next(1, #ORES)] end
				core.set_node(vector.new(x, Y + y, z), {name = name})
			end
		end
	end
end

local function setup(player)
	build()
	core.set_timeofday(0.5)
	player:set_physics_override({gravity = 0, speed = 0, jump = 0})
	-- the game picks one of its two default skins at random
	mcl_skins.player_skins[player] = table.copy(mcl_skins.alex)
	mcl_skins.update_player_skin(player)
	local inv = player:get_inventory()
	inv:set_list("main", {})
	for i, item in pairs(ITEMS) do inv:set_stack("main", i, item) end
	inv:set_stack("offhand", 1, "mcl_torches:torch 16")
	inv:set_stack("offhand2", 1, "mcl_shields:shield")
	mcl_inventory.update_inventory_formspec(player)
	-- free space above the hotbar for the lines
	player:hud_set_flags({crosshair = false, chat = false, minimap = false, basic_debug = false})
	for id, def in pairs(player:hud_get_all()) do
		if (def.text or ""):find("experience") then player:hud_change(id, "text", "") end
	end
	player:set_fov(60)
	player:set_camera({mode = "third_front"})
end

-- Position, view and body angle are set again until they stay: while the client
-- is busy with the new terrain, it still sends its old position and view.
local function pose(player)
	local ok = true
	if player:get_pos():distance(HOME) > 0.05 then
		player:set_pos(HOME)
		ok = false
	end
	if math.abs(player:get_look_horizontal() - VIEW) > 0.01 or math.abs(player:get_look_vertical()) > 0.01 then
		player:set_look_horizontal(VIEW)
		player:set_look_vertical(0)
		ok = false
	end
	-- the game keeps the direction of the last movement as the direction of the
	-- body: turned a little, so that both hands are visible
	local body, data = math.deg(VIEW) - BODY_ANGLE, mcl_player.players[player]
	if math.abs((data.vel_yaw or 0) - body) > 0.5 then
		data.vel_yaw = body
		ok = false
	end
	return ok
end

-- After joining, the game holds the player in a limbo ("Loading terrain...")
-- until the spawn area is generated and then moves the player there.
local state, timer, stable = "wait", 0, 0
core.register_globalstep(function(dtime)
	local player = core.get_connected_players()[1]
	if not player then return end
	timer = timer + dtime
	if state == "wait" then
		if mcl_biome_dispatch.in_limbo(player) then timer = 0 end
		if timer < 3 then return end
		state = "build"
		player:set_pos(HOME)
		core.emerge_area(vector.new(-16, Y - 8, -16), vector.new(16, Y + 16, 16), function(_, _, left)
			if left > 0 then return end
			core.after(1, function()
				setup(player)
				state = "pose"
			end)
		end)
	elseif state ~= "build" and timer >= 0.5 then
		timer = 0
		stable = pose(player) and stable + 1 or 0
		if state == "pose" and stable == 6 then
			state = "ready"
			log("ready")
		end
	end
end)

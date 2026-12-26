-- Test scenarios for offhand_pairs, driven by tests/run.sh: puts the player on
-- a platform in the air with a pickaxe in hotbar slot 1, a sword in slot 2,
-- torches as first and a shield as second offhand item, logs
-- "ready <name> keys=<key events> hold=<seconds>" (run.sh then presses and
-- releases these keys) and checks the inventory lists afterwards.
local function pick(...) for _, n in ipairs({...}) do if core.registered_items[n] then return n end end error("none of " .. table.concat({...}, ",")) end
local STONE = pick("mcl_core:stone")
local PICK = pick("mcl_tools:pick_iron")
local SWORD = pick("mcl_tools:sword_iron")
local TORCH = pick("mcl_torches:torch")
local SHIELD = pick("mcl_shields:shield")
local DIRT = pick("mcl_core:dirt")
local Y = 100
local CREATIVE = core.settings:get_bool("creative_mode", false)
local function log(m) core.log("action", "[offhandtest] " .. m) end

local function lists(player)
  local inv = player:get_inventory()
  return inv:get_stack("offhand", 1):get_name(), inv:get_stack("offhand2", 1):get_name()
end

-- formspec check: the list shown in the game's offhand place and the new one
-- above it (survival) or to its left (creative page)
local function slots_shown(player)
  local fs = player:get_inventory_formspec()
  local x, y = fs:match("list%[current_player;offhand2?;([%d%.]+),([%d%.]+);1,1;?0?%]")
  local found = {}
  for list, px, py in fs:gmatch("list%[current_player;(offhand2?);([%d%.]+),([%d%.]+);1,1;?0?%]") do
    found[#found + 1] = list .. "@" .. px .. "," .. py
  end
  return table.concat(found, " "), x, y
end

-- shift-click targets: the listring entry after the first entry of a list;
-- both offhand slots must lead to the main inventory, and the main inventory
-- must not lead to an offhand slot or to itself
local function ring_problems(player)
  local ring = {}
  for loc in player:get_inventory_formspec():gmatch("listring%[([^%]]*)%]") do ring[#ring + 1] = loc end
  local function after(loc)
    for i, l in ipairs(ring) do if l == loc then return ring[i % #ring + 1] end end
  end
  local m, o, o2 = after("current_player;main"), after("current_player;offhand"), after("current_player;offhand2")
  -- (if the game gives its offhand slot no entry, the new slot gets none either)
  local ok = (o == "current_player;main" and o2 == "current_player;main" or o == nil and o2 == nil)
    and m and not m:find("offhand") and m ~= "current_player;main"
  return ok and "" or ("shift-click main>" .. tostring(m) .. " offhand>" .. tostring(o) .. " offhand2>" .. tostring(o2) .. " ")
end

-- the engine's rule for allow callbacks: the first non-nil result counts
local function allowed(player, action, info)
  local inv = player:get_inventory()
  for _, cb in ipairs(core.registered_allow_player_inventory_actions) do
    local r = cb(player, action, inv, info)
    if r then return r end
  end
  return "default"
end

local blocked_seen = false
core.register_globalstep(function()
  for _, p in ipairs(core.get_connected_players()) do
    if mcl_shields.is_blocking(p) then blocked_seen = true end
  end
end)

local function expect(cond, what, details)
  return cond and "" or (what .. " (" .. tostring(details) .. ") ")
end

-- opening the inventory and clicking the swap button: in creative mode, the
-- inventory page is opened first with the chest tab at the bottom right;
-- screen positions on a 1280x720 screen, the same in both games
local BUTTON_XY = CREATIVE and "389:219" or "637:265"
local function SWAP_KEYS(shot)
  local open = CREATIVE and "i@0 -i@0.1 click:930:630@0.6" or "i@0 -i@0.1"
  local t = CREATIVE and 1.2 or 0.6
  return table.concat({open, "move:" .. BUTTON_XY .. "@" .. t, shot and "shot@" .. t + 0.4 or "",
    "click:" .. BUTTON_XY .. "@" .. t + 0.6, "Escape@" .. t + 1.2}, " ")
end
local SWAP_HOLD = CREATIVE and 2.6 or 2

-- slot centers: first offhand item (the game's slot), second one
local SLOT1_XY = CREATIVE and "438:219" or "637:316"
local SLOT2_XY = CREATIVE and "340:219" or "637:217"
local function DRAG_KEYS(from, to)
  local open = CREATIVE and "i@0 -i@0.1 click:930:630@0.6" or "i@0 -i@0.1"
  local t = CREATIVE and 1.2 or 0.6
  return table.concat({open, "click:" .. from .. "@" .. t, "click:" .. to .. "@" .. t + 0.5,
    "shot@" .. t + 0.9, "Escape@" .. t + 1.3}, " ")
end
local DRAG_HOLD = CREATIVE and 2.7 or 2.1

-- the items of pair 1 and 2 ("" for none)
local function pairs_are(p, item1, item2)
  local a, b = offhand_pairs.get_stack(p, 1):get_name(), offhand_pairs.get_stack(p, 2):get_name()
  local o, o2 = lists(p)
  return expect(a == item1 and b == item2, "pairs", a .. "/" .. b .. " (lists " .. o .. "/" .. o2
    .. ", active " .. offhand_pairs.get_active(p) .. ")")
end
local function in_hand(p, item)
  local o = lists(p)
  return expect(o == item, "offhand in use", o)
end
local function set_pair(p, pair, item)
  local list = pair == offhand_pairs.get_active(p) and "offhand" or "offhand2"
  p:get_inventory():set_stack(list, 1, item)
end

-- keys: run.sh key events ("key@seconds" presses, "-key@seconds" releases,
-- "button3" is the right mouse button, "shot@seconds" takes a screenshot);
-- hold: when run.sh releases all keys; check: returns "" or a failure text
local scenarios = {
  {name = "select2", keys = "2@0", hold = 0.3, check = function(p)
    local o, o2 = lists(p)
    local shown = slots_shown(p)
    return expect(o == SHIELD and o2 == TORCH, "lists", o .. "/" .. o2)
      .. expect(offhand_pairs.get_active(p) == 2, "active", offhand_pairs.get_active(p))
      .. expect(offhand_pairs.get_stack(p, 1):get_name() == TORCH, "pair 1", offhand_pairs.get_stack(p, 1):get_name())
      .. expect(CREATIVE or shown == "offhand2@5.375,4.125 offhand@5.375,2.25", "formspec", shown)
      .. (CREATIVE and "" or ring_problems(p))
  end},
  {name = "inventory2", keys = "i@0 -i@0.1 shot@0.8 Escape@1.2", hold = 1.4, check = function() return "" end},
  {name = "select1", keys = "1@0", hold = 0.3, check = function(p)
    local o, o2 = lists(p)
    local shown = slots_shown(p)
    return expect(o == TORCH and o2 == SHIELD, "lists", o .. "/" .. o2)
      .. expect(CREATIVE or shown == "offhand@5.375,4.125 offhand2@5.375,2.25", "formspec", shown)
      .. (CREATIVE and "" or ring_problems(p))
  end},
  {name = "inventory1", keys = "i@0 -i@0.1 shot@0.8 Escape@1.2", hold = 1.4, check = function() return "" end},
  -- the swap button between the slots exchanges the items of the two pairs;
  -- clicked twice, with a screenshot while the mouse is over it
  {name = "swap_button", keys = SWAP_KEYS(true), hold = SWAP_HOLD, check = function(p)
    local o, o2 = lists(p)
    return expect(o == SHIELD and o2 == TORCH, "lists", o .. "/" .. o2)
      .. expect(offhand_pairs.get_active(p) == 1 and offhand_pairs.get_stack(p, 1):get_name() == SHIELD,
        "pair 1", offhand_pairs.get_stack(p, 1):get_name())
      .. expect(p:get_wield_index() == 1, "hotbar slot", p:get_wield_index())
  end},
  {name = "swap_back", keys = SWAP_KEYS(false), hold = SWAP_HOLD, check = function(p)
    local o, o2 = lists(p)
    return expect(o == TORCH and o2 == SHIELD, "lists", o .. "/" .. o2)
  end},
  -- moving items between the two slots by clicking (pick up, put down):
  -- both filled (the items change places), then only one filled
  {name = "drag_swap", keys = DRAG_KEYS(SLOT1_XY, SLOT2_XY), hold = DRAG_HOLD, check = function(p)
    return pairs_are(p, SHIELD, TORCH)
  end},
  {name = "drag_swap_back", keys = DRAG_KEYS(SLOT2_XY, SLOT1_XY), hold = DRAG_HOLD, check = function(p)
    return pairs_are(p, TORCH, SHIELD)
  end},
  -- with a single offhand item, that item is in use whichever hotbar slot is
  -- selected: here with slot 1 selected, after moving it to the second slot
  {name = "drag_single", keys = DRAG_KEYS(SLOT1_XY, SLOT2_XY), hold = DRAG_HOLD,
    setup = function(p) set_pair(p, 2, "") end,
    check = function(p) return pairs_are(p, "", TORCH) .. in_hand(p, TORCH) end},
  {name = "drag_single_back", keys = DRAG_KEYS(SLOT2_XY, SLOT1_XY), hold = DRAG_HOLD, check = function(p)
    return pairs_are(p, TORCH, "") .. in_hand(p, TORCH)
  end},
  {name = "single_select2", keys = "2@0 -2@0.1", hold = 0.3, check = function(p)
    return pairs_are(p, TORCH, "") .. in_hand(p, TORCH)
  end},
  -- once the second slot gets an item, it is used for the even slot selected
  {name = "single_filled", keys = "", hold = 0, setup = function(p) set_pair(p, 2, SHIELD) end,
    check = function(p) return pairs_are(p, TORCH, SHIELD) .. in_hand(p, SHIELD) end},
  {name = "single_select1", keys = "1@0 -1@0.1", hold = 0.3, check = function(p)
    return pairs_are(p, TORCH, SHIELD) .. in_hand(p, TORCH)
  end},
  {name = "select4", keys = "4@0", hold = 0.3, check = function(p)
    local o = lists(p)
    return expect(o == SHIELD, "offhand", o)
  end},
  {name = "select9", keys = "9@0", hold = 0.3, check = function(p)
    local o = lists(p)
    return expect(o == TORCH, "offhand", o)
  end},
  -- block with the shield (sword selected), then switch to the pickaxe while
  -- still holding the right mouse button: blocking must end
  {name = "block_switch", keys = "2@0 -2@0.1 button3@0.4 1@1.3 -1@1.4 shot@1.6", hold = 1.8, reset_block = true, check = function(p)
    local o = lists(p)
    return expect(blocked_seen, "blocked before the switch", blocked_seen)
      .. expect(not mcl_shields.is_blocking(p), "still blocking", true)
      .. expect(o == TORCH, "offhand", o .. " at slot " .. p:get_wield_index())
  end},
  -- the second slot accepts what the game's offhand slot accepts
  {name = "allow", keys = "", hold = 0, check = function(p)
    local inv = p:get_inventory()
    local r = ""
    inv:set_stack("main", 5, DIRT)
    inv:set_stack("main", 6, SHIELD)
    for _, slot in ipairs({5, 6}) do
      local a = allowed(p, "move", {from_list = "main", from_index = slot, to_list = "offhand", to_index = 1, count = 1})
      local b = allowed(p, "move", {from_list = "main", from_index = slot, to_list = "offhand2", to_index = 1, count = 1})
      r = r .. expect(a == b, "move " .. inv:get_stack("main", slot):get_name(), tostring(a) .. " vs " .. tostring(b))
      log("allow " .. inv:get_stack("main", slot):get_name() .. ": offhand " .. tostring(a) .. ", offhand2 " .. tostring(b))
    end
    inv:set_stack("main", 5, "")
    inv:set_stack("main", 6, "")
    return r
  end},
}

if CREATIVE then
  -- creative inventory page: open the inventory and click the tab with the
  -- chest at the bottom right (the same place in both games)
  table.insert(scenarios, {name = "creative_page", keys = "i@0 -i@0.1 click:930:630@0.6 shot@1.4 Escape@1.8", hold = 2,
    check = function(p)
      local shown = slots_shown(p)
      return expect(shown == "offhand@2.25,1.25 offhand2@0.375,1.25", "formspec", shown) .. ring_problems(p)
    end})
else
  -- both offhand items drop on death
  table.insert(scenarios, {name = "death", keys = "", hold = 0, setup = function(p) p:set_hp(0) end,
    check = function(p)
      local names = {}
      for _, obj in ipairs(core.get_objects_inside_radius(p:get_pos(), 6)) do
        local e = obj:get_luaentity()
        if e and e.name == "__builtin:item" then names[ItemStack(e.itemstring):get_name()] = true end
      end
      p:respawn()
      return expect(names[TORCH] and names[SHIELD], "dropped", dump(names):gsub("\n", ""))
    end})
end

local results, failed = {}, 0
local function run(player, i)
  local s = scenarios[i]
  if not s then
    log("SUMMARY " .. #scenarios - failed .. "/" .. #scenarios .. " ok")
    core.after(0.5, core.request_shutdown)
    return
  end
  if s.reset_block then blocked_seen = false end
  if s.setup then s.setup(player) end
  log("ready " .. s.name .. " keys=" .. s.keys:gsub(" ", ",") .. " hold=" .. s.hold)
  core.after(s.hold + 0.7, function()
    local r = s.check(player)
    if r ~= "" then failed = failed + 1 end
    log("result " .. s.name .. " " .. (r == "" and "OK" or "FAIL " .. r))
    results[#results + 1] = r
    core.after(0.5, run, player, i + 1)
  end)
end

local ready = false
core.register_on_mods_loaded(function()
  core.after(0, function()
    local p1, p2 = vector.new(-4, Y - 4, -4), vector.new(4, Y + 4, 4)
    core.emerge_area(p1, p2, function(_, _, remaining)
      if remaining > 0 then return end
      for x = -2, 2 do for z = -2, 2 do core.set_node(vector.new(x, Y - 1, z), {name = STONE}) end end
      ready = true
    end)
  end)
end)

core.register_on_joinplayer(function(player)
  local function start()
    if not ready then core.after(0.5, start) return end
    player:set_pos(vector.new(0, Y - 0.5, 0))
    player:set_look_vertical(-1.3) -- at the sky, so that right-click points at nothing
    local inv = player:get_inventory()
    inv:set_list("main", {})
    inv:set_stack("main", 1, PICK)
    inv:set_stack("main", 2, SWORD)
    inv:set_stack("offhand", 1, TORCH .. " 16")
    inv:set_stack("offhand2", 1, SHIELD)
    core.after(2, run, player, 1)
  end
  core.after(1, start)
end)


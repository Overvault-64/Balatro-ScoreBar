local TEXT_SCALE = 0.50
local NODE_H     = 0.42
local BAR_LENGTH = 20

local BAR_COLOURS = {
   certain   = HEX("F7E27A"),
   uncertain = HEX("D4AF37"),
   complete  = HEX("55D16A"),
}

local function bar_parts(certain_r, possible_r)
   if certain_r == nil then
      return "??????", "", "", {certain = 0, uncertain = 0, empty = 0}
   end

   local c = math.min(1, math.max(0, certain_r or 0))
   local p = math.min(1, math.max(c, possible_r or c))

   local c_fill = math.floor(c * BAR_LENGTH)
   local p_fill = (p <= c) and c_fill or math.ceil(p * BAR_LENGTH)
   local u_fill = math.max(0, p_fill - c_fill)
   local e_fill = math.max(0, BAR_LENGTH - p_fill)

   return
      string.rep("|", c_fill),
      string.rep("|", u_fill),
      string.rep("|", e_fill),
      {certain = c_fill, uncertain = u_fill, empty = e_fill}
end

local function blind_progress(chips)
   if not (G.GAME and G.GAME.blind and G.GAME.blind.chips) then return nil end

   local played  = SB.PRE.to_big(G.GAME.chips or 0)
   local preview = SB.PRE.to_big(chips or 0)
   local target  = SB.PRE.to_big(G.GAME.blind.chips)

   local num = tonumber(played + preview)
   local den = tonumber(target)
   if num and den and den > 0 then
      return math.min(1, math.max(0, num / den))
   end

   return (played + preview >= target) and 1 or 0
end

local function in_blind_context()
   return (G.STATE == G.STATES.SELECTING_HAND or
           G.STATE == G.STATES.DRAW_TO_HAND or
           G.STATE == G.STATES.PLAY_TAROT)
      and G.GAME and G.GAME.blind
end

function G.FUNCS.sb_score_UI_set(e)
   if not in_blind_context() then
      local key = e.config.id:sub(-1)
      if SB.PRE.text.score[key] ~= "" then
         SB.PRE.text.score[key] = ""
         e.config.object:update_text()
      end
      e.config.object.colours = {lighten(G.C.GREY, 0.6)}
      return
   end

   if SB.PRE.data == nil then
      local key = e.config.id:sub(-1)
      local new_text = (e.config.id == "sb_l") and "??????" or ""
      if SB.PRE.text.score[key] ~= new_text then
         SB.PRE.text.score[key] = new_text
         e.config.object:update_text()
      end
      e.config.object.colours = {lighten(G.C.GREY, 0.6)}
      return
   end

   local score   = SB.PRE.data.score
   local c_ratio = blind_progress(score.min)
   local p_ratio = blind_progress(score.max)

   local certain_text, uncertain_text, empty_text, fill = bar_parts(c_ratio, p_ratio)

   local c_done = c_ratio and c_ratio >= 1
   local p_done = p_ratio and p_ratio >= 1

   local new_text, should_pulse, colour

   local id  = e.config.id
   local key = id:sub(-1)

   if id == "sb_l" then
      new_text     = certain_text
      should_pulse = c_done
      colour       = c_done and BAR_COLOURS.complete or BAR_COLOURS.certain

   elseif id == "sb_m" then
      new_text     = uncertain_text
      should_pulse = false
      colour       = BAR_COLOURS.uncertain

   elseif id == "sb_r" then
      new_text     = empty_text
      should_pulse = false
      colour       = p_done and BAR_COLOURS.complete or lighten(G.C.GREY, 0.6)

   else
      return
   end

   if (not SB.PRE.text.score[key]) or new_text ~= SB.PRE.text.score[key] then
      SB.PRE.text.score[key] = new_text
      e.config.object:update_text()
      if not G.TAROT_INTERRUPT_PULSE then
         G.FUNCS.text_super_juice(e, should_pulse and 5 or 0)
      end
   end

   e.config.object.colours = {colour}
end

local function segment_node(id, key)
   return {
      n = G.UIT.O,
      config = {
         id     = id,
         func   = "sb_score_UI_set",
         object = DynaText({
            string  = {{ref_table = SB.PRE.text.score, ref_value = key}},
            colours = {G.C.UI.TEXT_LIGHT},
            shadow  = true,
            float   = true,
            scale   = TEXT_SCALE,
         }),
      },
   }
end

function SB.PRE.get_score_node()
   return {
      n      = G.UIT.C,
      config = {id = "sb_score", align = "cm", minh = NODE_H},
      nodes  = {
         segment_node("sb_l", "l"),
         segment_node("sb_m", "m"),
         segment_node("sb_r", "r"),
      },
   }
end

local function find_parent(node, target_id)
   if not node or not node.nodes then return nil end
   for _, child in ipairs(node.nodes) do
      if child.config and child.config.id == target_id then
         return node
      end
      local found = find_parent(child, target_id)
      if found then return found end
   end
   return nil
end

local orig_hud = create_UIBox_HUD
function create_UIBox_HUD()
   local hud = orig_hud()

   local parent = find_parent(hud, "hand_chip_total_text")
   if not parent then
      local ok, node = pcall(function()
         return hud.nodes[1].nodes[1].nodes[4].nodes[1]
      end)
      parent = ok and node or nil
   end

   if not parent then
      print("[ScoreBar] Warning: could not find HUD anchor node, bar not inserted.")
      return hud
   end

   local wrap = {
      n      = G.UIT.R,
      config = {id = "sb_score_wrap", align = "cm", padding = 0.1},
      nodes  = {SB.PRE.get_score_node()},
   }
   table.insert(parent.nodes, wrap)

   return hud
end

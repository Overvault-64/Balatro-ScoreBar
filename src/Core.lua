function SB.PRE.simulate()
   if not (G.STATE == G.STATES.SELECTING_HAND or
           G.STATE == G.STATES.DRAW_TO_HAND or
           G.STATE == G.STATES.PLAY_TAROT)
   then return {score = {min = 0, exact = 0, max = 0}} end

   for _, card in ipairs(G.hand.highlighted) do
      if card.facing == "back" then return nil end
   end
   if #(G.hand.highlighted) ~= 0 then
      for _, joker in ipairs(G.jokers.cards) do
         if joker.facing == "back" then return nil end
      end
   end

   return SB.SIM.run()
end

local function debug_print()
   local d = SB.PRE.data
   if not d then
      print("[ScoreBar] simulation: face-down cards, score hidden")
      return
   end
   local s = d.score
   print(string.format("[ScoreBar] simulation: min=%s  max=%s", tostring(s.min), tostring(s.max)))

   if G.GAME and G.GAME.blind and G.GAME.blind.chips then
      local played  = tostring(G.GAME.chips or 0)
      local target  = tostring(G.GAME.blind.chips)
      local c_total = SB.PRE.to_big(G.GAME.chips or 0) + SB.PRE.to_big(s.min or 0)
      local p_total = SB.PRE.to_big(G.GAME.chips or 0) + SB.PRE.to_big(s.max or 0)
      local t       = SB.PRE.to_big(G.GAME.blind.chips)
      local t_n     = tonumber(t)
      local c_pct   = (t_n and t_n > 0) and math.floor(math.min(1, tonumber(c_total) / t_n) * 100) or "?"
      local p_pct   = (t_n and t_n > 0) and math.floor(math.min(1, tonumber(p_total) / t_n) * 100) or "?"
      print(string.format("[ScoreBar] progress:   chips_so_far=%s  blind_target=%s  certain=%s%%  possible=%s%%",
         played, target, tostring(c_pct), tostring(p_pct)))
   else
      print("[ScoreBar] progress:   not in blind context")
   end
end

function SB.PRE.add_update_event(trigger)
   G.E_MANAGER:add_event(Event({trigger = trigger, func = function()
      SB.PRE.data = SB.PRE.simulate()
      debug_print()
      return true
   end}))
end

local orig_use = Card.use_consumeable
function Card:use_consumeable(area, copier)
   orig_use(self, area, copier)
   SB.PRE.add_update_event("immediate")
end

local orig_hl = CardArea.parse_highlighted
function CardArea:parse_highlighted()
   orig_hl(self)
   SB.PRE.add_update_event("immediate")
end

local orig_card_remove = Card.remove_from_area
function Card:remove_from_area()
   orig_card_remove(self)
   if self.config.type == 'joker' then
      SB.PRE.add_update_event("immediate")
   end
end

local orig_cardarea_update = CardArea.update
function CardArea:update(dt)
   orig_cardarea_update(self, dt)
   SB.PRE.update_on_card_order_change(self)
end

function SB.PRE.update_on_card_order_change(cardarea)
   if #cardarea.cards == 0 or
      not (G.STATE == G.STATES.SELECTING_HAND or
           G.STATE == G.STATES.DRAW_TO_HAND or
           G.STATE == G.STATES.PLAY_TAROT)
   then return end

   local prev_order = nil
   if cardarea.config.type == 'joker'
      and cardarea.cards[1].ability.set == 'Joker'
      and not (cardarea.cards[1].edition and cardarea.cards[1].edition.mp_phantom)
   then
      prev_order = SB.PRE.joker_order
   elseif cardarea.config.type == 'hand' then
      prev_order = SB.PRE.hand_order
   else
      return
   end

   local should_update = false
   if #cardarea.cards ~= #prev_order then
      prev_order = {}
   end
   for i, c in ipairs(cardarea.cards) do
      if c.sort_id ~= prev_order[i] then
         prev_order[i] = c.sort_id
         should_update = true
      end
   end

   if should_update then
      if cardarea.config.type == 'joker' or cardarea.cards[1].ability.set == 'Joker' then
         SB.PRE.joker_order = prev_order
      elseif cardarea.config.type == 'hand' then
         SB.PRE.hand_order = prev_order
      end

      SB.PRE.add_update_event("immediate")
   end
end

function SB.PRE.add_reset_event(trigger)
   G.E_MANAGER:add_event(Event({trigger = trigger, func = function()
      SB.PRE.data = {score = {min = 0, exact = 0, max = 0}}
      return true
   end}))
end

local orig_eval = G.FUNCS.evaluate_play
function G.FUNCS.evaluate_play(e)
   orig_eval(e)
   SB.PRE.add_reset_event("after")
end

local orig_discard = G.FUNCS.discard_cards_from_highlighted
function G.FUNCS.discard_cards_from_highlighted(e, is_hook_blind)
   orig_discard(e, is_hook_blind)
   if not is_hook_blind then
      SB.PRE.add_reset_event("immediate")
   end
end

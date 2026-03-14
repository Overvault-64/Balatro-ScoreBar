if not SB.SIM.run then

  function SB.SIM.run()
     local null_ret = {score = {min=0, exact=0, max=0}, dollars = {min=0, exact=0, max=0}}
     if #G.hand.highlighted < 1 then return null_ret end

     SB.SIM.init()

     SB.SIM.manage_state("SAVE")
     SB.SIM.update_state_variables()

     if not SB.SIM.simulate_blind_debuffs() then
        SB.SIM.simulate_joker_before_effects()
        SB.SIM.add_base_chips_and_mult()
        SB.SIM.simulate_blind_effects()
        SB.SIM.simulate_scoring_cards()
        SB.SIM.simulate_held_cards()
        SB.SIM.simulate_joker_global_effects()
        SB.SIM.simulate_consumable_effects()
        SB.SIM.simulate_deck_effects()
     else
        SB.SIM.simulate_all_jokers(G.jokers, {debuffed_hand = true})
     end

     SB.SIM.manage_state("RESTORE")

     return SB.SIM.get_results()
  end

  function SB.SIM.init()
     SB.SIM.running = {
        min   = {chips = 0, mult = 0, dollars = 0},
        exact = {chips = 0, mult = 0, dollars = 0},
        max   = {chips = 0, mult = 0, dollars = 0},
        reps = 0
     }

     local hand_name, _, poker_hands, scoring_hand, _ = G.FUNCS.get_poker_hand_info(G.hand.highlighted)
     SB.SIM.env.scoring_name = hand_name

     SB.SIM.env.played_cards = {}
     SB.SIM.env.scoring_cards = {}
     local is_splash_joker = next(find_joker("Splash"))
     table.sort(G.hand.highlighted, function(a, b) return a.T.x < b.T.x end)
     for _, card in ipairs(G.hand.highlighted) do
        local is_scoring = false
        for _, scoring_card in ipairs(scoring_hand) do
           if card.sort_id == scoring_card.sort_id
              or is_splash_joker
              or card.ability.effect == "Stone Card"
           then
              is_scoring = true
              break
           end
        end

        local card_data = SB.SIM.get_card_data(card)
        table.insert(SB.SIM.env.played_cards, card_data)
        if is_scoring then table.insert(SB.SIM.env.scoring_cards, card_data) end
     end

     SB.SIM.env.held_cards = {}
     for _, card in ipairs(G.hand.cards) do
        if not card.highlighted then
           local card_data = SB.SIM.get_card_data(card)
           table.insert(SB.SIM.env.held_cards, card_data)
        end
     end

     SB.SIM.env.jokers = {}
     for _, joker in ipairs(G.jokers.cards) do
        local joker_data = {
           id = joker.config.center.key:sub(3, #joker.config.center.key),
           ability = SB.SIM.deep_copy(joker.ability),
           edition = SB.SIM.deep_copy(joker.edition),
           rarity = joker.config.center.rarity,
           debuff = joker.debuff
        }
        table.insert(SB.SIM.env.jokers, joker_data)
     end

     SB.SIM.env.consumables = {}
     for _, consumable in ipairs(G.consumeables.cards) do
        local consumable_data = {
           id = consumable.config.center.key:sub(3, #consumable.config.center.key),
           ability = SB.SIM.deep_copy(consumable.ability)
        }
        table.insert(SB.SIM.env.consumables, consumable_data)
     end

     SB.SIM.get_context = function(cardarea, args)
        local context = {
           cardarea = cardarea,
           full_hand = SB.SIM.env.played_cards,
           scoring_name = hand_name,
           scoring_hand = SB.SIM.env.scoring_cards,
           poker_hands = poker_hands
        }

        for k, v in pairs(args) do
           context[k] = v
        end

        return context
     end
  end

  function SB.SIM.get_card_data(card_obj)
     return {
        rank = card_obj.base.id,
        suit = card_obj.base.suit,
        base_chips = card_obj.base.nominal,
        ability = SB.SIM.deep_copy(card_obj.ability),
        edition = SB.SIM.deep_copy(card_obj.edition),
        seal = card_obj.seal,
        debuff = card_obj.debuff,
        lucky_trigger = {}
     }
  end

  function SB.SIM.get_results()
     local SBR = SB.SIM.running

     local min_score   = math.floor(SBR.min.chips   * SBR.min.mult)
     local exact_score = math.floor(SBR.exact.chips * SBR.exact.mult)
     local max_score   = math.floor(SBR.max.chips   * SBR.max.mult)

     if
        type(min_score) == "table" or type(exact_score) == "table" or type(max_score) == "table" or
        type(SBR.min.dollars) == "table" or type(SBR.exact.dollars) == "table" or type(SBR.max.dollars) == "table"
     then
        error("BOOM!")
     end

     return {
        score   = {min = min_score,        exact = exact_score,        max = max_score},
        dollars = {min = SBR.min.dollars, exact = SBR.exact.dollars, max = SBR.max.dollars}
     }
  end

  function SB.SIM.manage_state(save_or_restore)
     local SBO = SB.SIM.orig

     if save_or_restore == "SAVE" then
        SBO.random_data = SB.SIM.deep_copy(G.GAME.pseudorandom)
        SBO.hand_data   = SB.SIM.deep_copy(G.GAME.hands)
        return
     end

     if save_or_restore == "RESTORE" then
        SB.SIM.deep_update(G.GAME.pseudorandom, SBO.random_data)
        SB.SIM.deep_update(G.GAME.hands,        SBO.hand_data)
        return
     end
  end

  function SB.SIM.update_state_variables()
     local hand_info = G.GAME.hands[SB.SIM.env.scoring_name]
     hand_info.played = hand_info.played + 1
     hand_info.played_this_round = hand_info.played_this_round + 1
  end

  function SB.SIM.simulate_scoring_cards()
     for _, scoring_card in ipairs(SB.SIM.env.scoring_cards) do
        SB.SIM.simulate_card_in_context(scoring_card, G.play)
     end
  end

  function SB.SIM.simulate_held_cards()
     for _, held_card in ipairs(SB.SIM.env.held_cards) do
        SB.SIM.simulate_card_in_context(held_card, G.hand)
     end
  end

  function SB.SIM.simulate_joker_global_effects()
     for _, joker in ipairs(SB.SIM.env.jokers) do
        if joker.edition then
           if joker.edition.chips then SB.SIM.add_chips(joker.edition.chips) end
           if joker.edition.mult  then SB.SIM.add_mult(joker.edition.mult) end
        end

        SB.SIM.simulate_joker(joker, SB.SIM.get_context(G.jokers, {global = true}))

        SB.SIM.simulate_all_jokers(G.jokers, {other_joker = joker})

        if joker.edition then
           if joker.edition.x_mult then SB.SIM.x_mult(joker.edition.x_mult) end
        end
     end
  end

  function SB.SIM.simulate_consumable_effects()
     for _, consumable in ipairs(SB.SIM.env.consumables) do
        if consumable.ability.set == "Planet" and not consumable.debuff then
           if G.GAME.used_vouchers.v_observatory and consumable.ability.consumeable.hand_type == SB.SIM.env.scoring_name then
              SB.SIM.x_mult(G.P_CENTERS.v_observatory.config.extra)
           end
        end
     end
  end

  function SB.SIM.add_base_chips_and_mult()
     local played_hand_data = G.GAME.hands[SB.SIM.env.scoring_name]
     SB.SIM.add_chips(played_hand_data.chips)
     SB.SIM.add_mult(played_hand_data.mult)
  end

  function SB.SIM.simulate_joker_before_effects()
     for _, joker in ipairs(SB.SIM.env.jokers) do
        SB.SIM.simulate_joker(joker, SB.SIM.get_context(G.jokers, {before = true}))
     end
  end

  function SB.SIM.simulate_blind_effects()
     if G.GAME.blind.disabled then return end

     if G.GAME.blind.name == "The Flint" then
        local function flint(data)
           local half_chips = math.floor(data.chips/2 + 0.5)
           local half_mult = math.floor(data.mult/2 + 0.5)
           data.chips = SB.SIM.mod_chips(math.max(half_chips, 0))
           data.mult  = SB.SIM.mod_mult(math.max(half_mult, 1))
        end

        flint(SB.SIM.running.min)
        flint(SB.SIM.running.exact)
        flint(SB.SIM.running.max)
     end
  end

  function SB.SIM.simulate_deck_effects()
     if G.GAME.selected_back.name == 'Plasma Deck' then
        local function plasma(data)
           local sum = data.chips + data.mult
           local half_sum = math.floor(sum/2)
           data.chips = SB.SIM.mod_chips(half_sum)
           data.mult  = SB.SIM.mod_mult(half_sum)
        end

        plasma(SB.SIM.running.min)
        plasma(SB.SIM.running.exact)
        plasma(SB.SIM.running.max)
     end
  end

  function SB.SIM.simulate_blind_debuffs()
     local blind_obj = G.GAME.blind
     if blind_obj.disabled then return false end

     if blind_obj.name == "The Hook" then
        blind_obj.triggered = true
        for _ = 1, math.min(2, #SB.SIM.env.held_cards) do
           local selected_card, card_key = pseudorandom_element(SB.SIM.env.held_cards, pseudoseed('hook'))
           table.remove(SB.SIM.env.held_cards, card_key)
           for _, joker in ipairs(SB.SIM.env.jokers) do
              SB.SIM.simulate_joker(joker, SB.SIM.get_context(G.hand, {discard = true, other_card = selected_card}))
           end
        end
     end

     if blind_obj.name == "The Tooth" then
        blind_obj.triggered = true
        SB.SIM.add_dollars((-1) * #SB.SIM.env.played_cards)
     end

     if blind_obj.name == "The Arm" then
        blind_obj.triggered = false

        local played_hand_name = SB.SIM.env.scoring_name
        if G.GAME.hands[played_hand_name].level > 1 then
           blind_obj.triggered = true
           local played_hand_data = G.GAME.hands[played_hand_name]
           played_hand_data.level = math.max(1, played_hand_data.level - 1)
           played_hand_data.mult  = math.max(1, played_hand_data.s_mult  + (played_hand_data.level-1) * played_hand_data.l_mult)
           played_hand_data.chips = math.max(0, played_hand_data.s_chips + (played_hand_data.level-1) * played_hand_data.l_chips)
        end
        return false
     end

     if blind_obj.name == "The Ox" then
        blind_obj.triggered = false

        if SB.SIM.env.scoring_name == G.GAME.current_round.most_played_poker_hand then
           blind_obj.triggered = true
           SB.SIM.add_dollars(-G.GAME.dollars)
        end
        return false
     end

     return blind_obj:debuff_hand(G.hand.highlighted, SB.SIM.env.poker_hands, SB.SIM.env.scoring_name, true)
  end

  function SB.SIM.simulate_card_in_context(card, cardarea)
     SB.SIM.running.reps = 1
     if card.seal == "Red" then SB.SIM.add_reps(1) end
     SB.SIM.simulate_all_jokers(cardarea, {other_card = card, repetition = true})

     for _ = 1, SB.SIM.running.reps do
        SB.SIM.simulate_card(card, SB.SIM.get_context(cardarea, {}))
        SB.SIM.simulate_all_jokers(cardarea, {other_card = card, individual = true})
     end
  end

  function SB.SIM.simulate_card(card_data, context)
     if card_data.debuff then return end

     if context.cardarea == G.play then
        if card_data.ability.effect == "Stone Card" then
           SB.SIM.add_chips(card_data.ability.bonus + (card_data.ability.perma_bonus or 0))
        else
           SB.SIM.add_chips(card_data.base_chips + card_data.ability.bonus + (card_data.ability.perma_bonus or 0))
        end

        if card_data.ability.effect == "Lucky Card" then
           local exact_mult, min_mult, max_mult = SB.SIM.get_probabilistic_extremes(pseudorandom("lucky_mult"), 5, card_data.ability.mult, 0)
           SB.SIM.add_mult(exact_mult, min_mult, max_mult)
           if exact_mult > 0 then card_data.lucky_trigger.exact = true end
           if min_mult > 0 then card_data.lucky_trigger.min = true end
           if max_mult > 0 then card_data.lucky_trigger.max = true end
        else
           SB.SIM.add_mult(card_data.ability.mult)
        end

        if card_data.ability.x_mult > 1 then
           SB.SIM.x_mult(card_data.ability.x_mult)
        end

        if card_data.seal == "Gold" then
           SB.SIM.add_dollars(3)
        end
        if card_data.ability.p_dollars > 0 then
           if card_data.ability.effect == "Lucky Card" then
              local exact_dollars, min_dollars, max_dollars = SB.SIM.get_probabilistic_extremes(pseudorandom("lucky_money"), 15, card_data.ability.p_dollars, 0)
              SB.SIM.add_dollars(exact_dollars, min_dollars, max_dollars)
              if exact_dollars > 0 then card_data.lucky_trigger.exact = true end
              if min_dollars > 0 then card_data.lucky_trigger.min = true end
              if max_dollars > 0 then card_data.lucky_trigger.max = true end
           else
              SB.SIM.add_dollars(card_data.ability.p_dollars)
           end
        end

        if card_data.edition then
           if card_data.edition.chips then SB.SIM.add_chips(card_data.edition.chips) end
           if card_data.edition.mult then SB.SIM.add_mult(card_data.edition.mult) end
           if card_data.edition.x_mult then SB.SIM.x_mult(card_data.edition.x_mult) end
        end

     elseif context.cardarea == G.hand then
        if card_data.ability.h_mult > 0 then
           SB.SIM.add_mult(card_data.ability.h_mult)
        end

        if card_data.ability.h_x_mult > 0 then
           SB.SIM.x_mult(card_data.ability.h_x_mult)
        end
     end
  end

  function SB.SIM.simulate_all_jokers(cardarea, context_args)
     for _, joker in ipairs(SB.SIM.env.jokers) do
        SB.SIM.simulate_joker(joker, SB.SIM.get_context(cardarea, context_args))
     end
  end

  function SB.SIM.simulate_joker(joker_obj, context)
     if joker_obj.debuff then return end

     local joker_simulation_function = SB.SIM.JOKERS["simulate_" .. joker_obj.id]
     if joker_simulation_function then joker_simulation_function(joker_obj, context) end
  end

end

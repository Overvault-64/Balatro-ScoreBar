if not SB then SB = {} end

if SB.SIM then
   print("ScoreBar Simulation already loaded!")
else

  SB.SIM = {
     JOKERS = {},

     running = {
        min   = {chips = 0, mult = 0, dollars = 0},
        exact = {chips = 0, mult = 0, dollars = 0},
        max   = {chips = 0, mult = 0, dollars = 0},
        reps = 0,
     },

     env = {
        jokers = {},
        played_cards = {},
        scoring_cards = {},
        held_cards = {},
        consumables = {},
        scoring_name = ""
     },

     orig = {
        random_data = {},
        hand_data = {}
     },

     misc = {
        next_stone_id = -1
     }
  }

end

if not SB then SB = {} end

if SB.PRE then error("Cannot load ScoreBar multiple times!") end

SB.PRE = {
   data = {
      score = {min = 0, exact = 0, max = 0}
   },
   text = {
      score = {l = "", m = "", r = ""}
   },
   joker_order = {},
   hand_order  = {},
}

function SB.PRE.to_big(x)
   if type(x) == 'number' and to_big then
      return to_big(x)
   end
   return x
end

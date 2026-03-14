function SB.PRE.is_enough_to_win(chips)
   if G.GAME.blind and
      (G.STATE == G.STATES.SELECTING_HAND or
       G.STATE == G.STATES.DRAW_TO_HAND or
       G.STATE == G.STATES.PLAY_TAROT)
   then
      return (SB.PRE.to_big(G.GAME.chips) + SB.PRE.to_big(chips) >= SB.PRE.to_big(G.GAME.blind.chips))
   else
      return false
   end
end

function SB.PRE.format_number(num)
   if not num or type(num) ~= 'number' then return num or '' end
   if num >= 1e7 then
      local x = string.format("%.4g", num)
      local fac = math.floor(math.log(tonumber(x), 10))
      return string.format("%.2f", x / (10 ^ fac)) .. 'e' .. fac
   end
   return number_format(num)
end

return function(M)
 local Workshop = {}

 function Workshop.make(kind)
  local parts = {}
  local function block(x, y, z, material)
   parts[#parts + 1] = {kind = material or 'WoodBlock', x = x, y = y, z = z}
  end
  if kind == 'DOCK' then
   for x = -8, 8, 2 do
    for z = -20, 20, 2 do block(x, 2, z) end
   end
   for _, x in ipairs({-8, 8}) do
    for _, z in ipairs({-20, -10, 0, 10, 20}) do
     for y = -4, 0, 2 do block(x, y, z, 'ConcreteBlock') end
     block(x, 4, z); block(x, 6, z)
    end
   end
  elseif kind == 'BRIDGE' then
   for z = -24, 24, 2 do
    local y = math.floor((1 - (z / 26)^2) * 3) * 2
    for x = -6, 6, 2 do block(x, y, z) end
    for _, x in ipairs({-6, 6}) do block(x, y + 2, z); block(x, y + 4, z) end
   end
  elseif kind == 'CATAMARAN' then
   for _, side in ipairs({-8, 8}) do
    for x = side - 2, side + 2, 2 do
     for z = -20, 20, 2 do block(x, 0, z, 'PlasticBlock'); block(x, 2, z, 'PlasticBlock') end
    end
   end
   for x = -10, 10, 2 do
    for z = -12, 12, 2 do block(x, 4, z) end
   end
   parts[#parts + 1] = {kind = 'Seat', x = 0, y = 6, z = 0}
  else
   return nil, {'Nieznany projekt warsztatu.'}
  end
  local names = {DOCK = 'Nabrzeże z palami', BRIDGE = 'Most łukowy', CATAMARAN = 'Katamaran wyprawowy'}
  return M.Schema.fromLegacy('workshop_' .. kind, names[kind], parts, 'Warsztat 7.2')
 end

 return Workshop
end

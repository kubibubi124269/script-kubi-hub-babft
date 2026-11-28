return function(M)
 local Tools = {}
 Tools.__index = Tools
 local gold = Color3.fromRGB(224, 181, 75)
 local pointNames = {base = 'Moja baza', delivery = 'Dostawa', shelter = 'Schronienie', service = 'Serwis'}

 local function character(player)
  local model = player.Character
  local humanoid = model and model:FindFirstChildOfClass('Humanoid')
  local root = model and model:FindFirstChild('HumanoidRootPart')
  if humanoid and humanoid.Health > 0 and root then return model, humanoid, root end
 end

 local function position(object)
  if not object then return nil end
  if object:IsA('BasePart') then return object.Position end
  if object:IsA('Attachment') then return object.WorldPosition end
  if object:IsA('Model') then
   local part = object.PrimaryPart or object:FindFirstChildWhichIsA('BasePart', true)
   return part and part.Position
  end
 end

 local function flat(vector) return Vector3.new(vector.X, 0, vector.Z) end
 local function meters(value) return value and string.format('%.1f studów', value) or '—' end

 function Tools:nearby(range)
  local _, _, root = character(self.app.player)
  local rows = {}
  if not root then return rows end
  for _, player in ipairs(game:GetService('Players'):GetPlayers()) do
   local model, humanoid, other = character(player)
   if player ~= self.app.player and other then
    local distance = (other.Position - root.Position).Magnitude
    if distance <= range then
     rows[#rows + 1] = {player = player, model = model, humanoid = humanoid, root = other, distance = distance}
    end
   end
  end
  table.sort(rows, function(a, b) return a.distance < b.distance end)
  return rows
 end

 function Tools:direction(target)
  local camera = workspace.CurrentCamera
  local _, _, root = character(self.app.player)
  if not target or not camera or not root then return '—' end
  local delta = flat(target - root.Position)
  if delta.Magnitude < 3 then return '• tutaj' end
  local forward = flat(camera.CFrame.LookVector)
  if forward.Magnitude < .1 then return '—' end
  forward = forward.Unit
  local right = Vector3.new(-forward.Z, 0, forward.X)
  local angle = math.atan2(delta:Dot(right), delta:Dot(forward))
  local arrows = {'↑', '↗', '→', '↘', '↓', '↙', '←', '↖'}
  local index = math.floor(angle / (math.pi / 4) + .5) % 8 + 1
  return arrows[index] .. ' ' .. meters(delta.Magnitude)
 end

 function Tools:message(text)
  self.status.Text = text
  self.ui:toast('Dodatki', text)
  return true
 end

 function Tools:action(id, title, fn)
  local entry = {id = id, title = title, run = fn}
  self.entries[#self.entries + 1] = entry
  return entry
 end

 function Tools:toggle(id, title, apply)
  local entry = self:action(id, title, function()
   local enabled = not self.flags[id]
   if apply then
    local ok, err = apply(enabled)
    if ok == false then return false, err end
   end
   self.flags[id] = enabled or nil
   if id == 'outline' then self:refreshOutline() end
   self:update(self.app.clock())
   self.ui:refreshFeatures()
   return true
  end)
  entry.get = function() return self.flags[id] == true end
  return entry
 end

 function Tools:featureOptions(entry)
  local controls = {
   radar = {{'radarRange', 'Zasięg radaru', 20, 200}},
   visitor = {{'warningRange', 'Odległość ostrzeżenia', 5, 60}},
   danger = {{'dangerRange', 'Odległość pauzy', 10, 60}},
   top = {{'cameraHeight', 'Wysokość kamery', 20, 100}},
   chase = {{'chaseDistance', 'Odległość kamery', 10, 40}, {'chaseHeight', 'Wysokość kamery pościgowej', 3, 15}},
  }
  local fields = controls[entry.id]
  local pointId = ({baseDistance = 'base', baseArrow = 'base', deliveryDistance = 'delivery', deliveryArrow = 'delivery',
   shelterArrow = 'shelter', serviceArrow = 'service'})[entry.id]
  if not fields and not pointId then return nil end
  return function(panel)
   for _, field in ipairs(fields or {}) do
    self.ui:slider(panel, field[2], function() return self.app.config.data.extras[field[1]] end,
     function(value) self.app.config.data.extras[field[1]] = value end, field[3], field[4], 1)
   end
   if pointId then
    self.ui:label(panel, 'Punkt zapisujesz w aktualnym miejscu postaci. Zapisz profil, aby go zachować.')
    self.ui:button(panel, 'Ustaw punkt tutaj', function() return self:mark(pointId, pointNames[pointId]) end)
   end
  end
 end

 function Tools:clearObject(id)
  if self.objects[id] then self.objects[id]:Destroy(); self.objects[id] = nil end
 end

 function Tools:part(parent, name, size, cf, transparency)
  local part = Instance.new('Part')
  part.Name = name
  part.Size = size
  part.CFrame = cf
  part.Color = gold
  part.Material = Enum.Material.Neon
  part.Anchored = true
  part.CanCollide = false
  part.CanTouch = false
  part.CanQuery = false
  part.Transparency = transparency or .25
  part.Parent = parent
  return part
 end

 function Tools:mark(id, title)
  local _, _, root = character(self.app.player)
  if not root then return false, 'Poczekaj na aktywną postać.' end
  if not M.Util.vector({root.Position.X, root.Position.Y, root.Position.Z}) then return false, 'Pozycja poza zakresem zapisywanych punktów.' end
  self.points[id] = root.Position
  local saved = self.app.config.data.extras.savedPoints
  if saved.placeId ~= game.PlaceId then saved = {placeId = game.PlaceId, values = {}}; self.app.config.data.extras.savedPoints = saved end
  saved.values[id] = {root.Position.X, root.Position.Y, root.Position.Z}
  self:drawPoint(id, title)
  return self:message('Zapisano: ' .. title .. '. Użyj Zapisz profil, aby zachować punkt.')
 end

 function Tools:drawPoint(id, title)
  self:clearObject(id)
  local part = self:part(workspace, 'KubiHub_' .. id, Vector3.new(.7, .7, .7), CFrame.new(self.points[id]))
  self.objects[id] = part
  local gui = self.ui:create('BillboardGui', {Adornee = part, AlwaysOnTop = true, MaxDistance = 1000,
   Size = UDim2.fromOffset(160, 28), StudsOffset = Vector3.new(0, 2, 0)}, part)
  self.ui:create('TextLabel', {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
   Text = title, TextColor3 = gold, TextStrokeTransparency = .25, TextSize = 13, Font = Enum.Font.GothamBold}, gui)
 end

 function Tools:restoreProfile()
  for id in pairs(pointNames) do self:clearObject(id) end
  table.clear(self.points)
  local saved = self.app.config.data.extras.savedPoints
  if saved.placeId ~= game.PlaceId then return end
  for id, point in pairs(saved.values) do
   self.points[id] = Vector3.new(table.unpack(point))
   self:drawPoint(id, pointNames[id])
  end
 end

 function Tools:clearPoints()
  for id in pairs(pointNames) do self:clearObject(id) end
  table.clear(self.points)
  self.app.config.data.extras.savedPoints = {placeId = game.PlaceId, values = {}}
  return self:message('Usunięto punkty z bieżących ustawień. Zapisz profil, aby zachować zmianę.')
 end

 function Tools:measure()
  local _, _, root = character(self.app.player)
  if not root then return false, 'Poczekaj na aktywną postać.' end
  if not self.measureStart then
   self.measureStart = root.Position
   return self:message('Punkt A zapisany. Przejdź do B i kliknij pomiar ponownie.')
  end
  local delta = root.Position - self.measureStart
  self.measureStart = nil
  return self:message(string.format('A–B: %.2f studów · poziomo %.2f · różnica wysokości %.2f', delta.Magnitude, flat(delta).Magnitude, delta.Y))
 end

 function Tools:lookAt(target)
  local camera = workspace.CurrentCamera
  if not camera or not target then return false, 'Najpierw zapisz albo odszukaj punkt.' end
  if (target - camera.CFrame.Position).Magnitude < .1 then return false, 'Punkt znajduje się na kamerze.' end
  camera.CFrame = CFrame.lookAt(camera.CFrame.Position, target)
  return true
 end

 function Tools:restoreCamera()
  local saved = self.camera
  self.camera = nil
  self.cameraMode = nil
  for _, key in ipairs({'freeze', 'top', 'chase'}) do self.flags[key] = nil end
  if saved and (saved.object.Parent ~= nil or workspace.CurrentCamera == saved.object) then
   saved.object.CameraType = saved.kind
   local _, humanoid = character(self.app.player)
   saved.object.CameraSubject = saved.subject and saved.subject.Parent and saved.subject or humanoid
   saved.object.CFrame = saved.cf
  end
  self.ui:refreshFeatures()
 end

 function Tools:setCamera(mode, enabled)
  if not enabled then self:restoreCamera(); return true end
  local camera = workspace.CurrentCamera
  local _, _, root = character(self.app.player)
  if not camera or not root then return false, 'Poczekaj na postać i kamerę.' end
  if self.app.controller and self.app.controller.aimbot then return false, 'Najpierw wyłącz Aimbot.' end
  if self.app.platform and self.app.platform.stopWatch then self.app.platform:stopWatch() end
  self:restoreCamera()
  self.camera = {object = camera, kind = camera.CameraType, subject = camera.CameraSubject, cf = camera.CFrame}
  self.cameraMode = mode
  camera.CameraType = Enum.CameraType.Scriptable
  return true
 end

 function Tools:render()
  local saved = self.camera
  if saved then
   local camera = workspace.CurrentCamera
   local _, _, root = character(self.app.player)
   if camera ~= saved.object or not root then self:restoreCamera(); return end
   local target = root
   if self.mode == 'BIKE' then
    local _, _, seat = self.app:seat()
    if not seat then self:restoreCamera(); return end
    target = seat
   end
   if self.cameraMode == 'freeze' then camera.CFrame = saved.cf
   elseif self.cameraMode == 'top' then
    camera.CFrame = CFrame.lookAt(target.Position + Vector3.new(0, self.app.config.data.extras.cameraHeight, .1), target.Position)
   else
    local forward = flat(target.CFrame.LookVector)
    if forward.Magnitude < .1 then forward = Vector3.new(0, 0, -1) end
    forward = forward.Unit
    local options = self.app.config.data.extras
    camera.CFrame = CFrame.lookAt(target.Position - forward * options.chaseDistance + Vector3.new(0, options.chaseHeight, 0), target.Position + forward * 7)
   end
  end
  if self.ring and self.ring.Visible and self.app.controller then
   local diameter = self.app.controller.settings.fov * 2
   self.ring.Size = UDim2.fromOffset(diameter, diameter)
  end
 end

 function Tools:edit(change)
  local app = self.app
  local options = M.Util.copy(app.builder.options)
  for key, value in pairs(change) do options[key] = value end
  local ok, err = app.builder:edit(options)
  if not ok then return false, err end
  app.config.data.builder = M.Util.copy(app.builder.options)
  app:refreshPreview()
  self:refreshOutline()
  return true
 end

 function Tools:plotFrame()
  local app = self.app
  local plot = app.babft and app.babft.platform:plot()
  if plot then return plot.CFrame * CFrame.new(0, plot.Size.Y / 2 + 1, 0) end
  local _, _, root = character(app.player)
  return root and CFrame.new(root.Position - Vector3.new(0, 3, 0))
 end

 function Tools:refreshOutline()
  self:clearObject('outline')
  if not self.flags.outline then return end
  local bounds, origin = self.app.builder.bounds, self:plotFrame()
  if not bounds or not origin then return end
  local part = self:part(workspace, 'KubiHubProjectBounds', Vector3.new(table.unpack(bounds.size)),
   origin * CFrame.new(table.unpack(bounds.center)), 1)
  self.objects.outline = part
  local box = Instance.new('SelectionBox')
  box.Adornee = part; box.Color3 = gold; box.LineThickness = .04; box.SurfaceTransparency = 1; box.Parent = part
 end

 function Tools:workshop()
  local app = self.app
  self:action('left', 'Obróć projekt −45°', function() return self:edit({yaw = (app.builder.options.yaw - 45 + 180) % 360 - 180}) end)
  self:action('right', 'Obróć projekt +45°', function() return self:edit({yaw = (app.builder.options.yaw + 45 + 180) % 360 - 180}) end)
  self:action('up', 'Podnieś projekt o blok', function() return self:edit({offsetY = math.min(1000, app.builder.options.offsetY + 2)}) end)
  self:action('down', 'Opuść projekt o blok', function() return self:edit({offsetY = math.max(-1000, app.builder.options.offsetY - 2)}) end)
  self:toggle('grid', 'Siatka planowania 4 × 4', function(enabled)
   self:clearObject('grid')
   if not enabled then return true end
   local cf = self:plotFrame()
   if not cf then return false, 'Poczekaj na postać lub działkę.' end
   local model = Instance.new('Model'); model.Name = 'KubiHubPlanningGrid'; model.Parent = workspace; self.objects.grid = model
   for step = -40, 40, 4 do
    self:part(model, 'GridX', Vector3.new(.06, .06, 80), cf * CFrame.new(step, 0, 0), .55)
    self:part(model, 'GridZ', Vector3.new(80, .06, .06), cf * CFrame.new(0, 0, step), .55)
   end
   return true
  end)
  self:toggle('outline', 'Obrys projektu w świecie')
  self:action('measure', 'Zmierz odległość A–B', function() return self:measure() end)
  for _, row in ipairs({{'wood', 'Cały projekt z drewna', 'WoodBlock'}, {'concrete', 'Cały projekt z betonu', 'ConcreteBlock'}, {'titanium', 'Cały projekt z tytanu', 'TitaniumBlock'}}) do
   self:action(row[1], row[2], function() return self:edit({material = row[3]}) end)
  end
  for _, row in ipairs({{'DOCK', 'Projekt: nabrzeże z palami'}, {'BRIDGE', 'Projekt: most łukowy'}, {'CATAMARAN', 'Projekt: katamaran'}}) do
   local schema, errors = M.Workshop.make(row[1])
   assert(schema, table.concat(errors, '; '))
   assert(app.library:save(schema))
   self:action(row[1], row[2], function()
    if app.builder:isBusy() then return false, 'Najpierw zakończ budowanie.' end
    local ok, err = app:select(schema.id, true)
    if not ok then return false, err end
    app:renderSchematics(); app.ui:show('BUILDER')
    return self:message(schema.name .. ' · ' .. #schema.elements .. ' części. Użyj podglądu i BUILD.')
   end)
  end
  app:renderSchematics()
  self:action('resetProject', 'Wyzeruj obrót i przesunięcie', function() return self:edit({yaw = 0, offsetX = 0, offsetY = 0, offsetZ = 0}) end)
  self:action('cost', 'Kopiuj koszt wybranego projektu', function()
   if not app.builder.schema then return false, 'Najpierw wybierz projekt.' end
   local report = M.Inventory.describe(M.Inventory.compare(app.builder.schema, app.inventorySnapshot))
   if type(setclipboard) == 'function' then setclipboard(report) end
   return self:message(report)
  end)
 end

 function Tools:mm2()
  for _, row in ipairs({{'role', 'HUD własnej roli'}, {'alive', 'Liczba aktywnych postaci'}, {'radar', 'Radar graczy w pobliżu'},
   {'weapons', 'Dziennik wykrytej broni'}, {'sheriff', 'Kierunek do Sheriffa'}, {'gun', 'Kierunek do upuszczonej broni'},
   {'coin', 'Kierunek do najbliższej monety'}, {'candies', 'Licznik cukierków na mapie'}, {'coins', 'Licznik monet na mapie'},
   {'bag', 'HUD stanu torby'}, {'danger', 'Pauza farmy przy Murdererze'}}) do self:toggle(row[1], row[2]) end
  self:action('shelter', 'Zapisz schronienie', function() return self:mark('shelter', 'Schronienie') end)
  self:toggle('shelterArrow', 'Kierunek do schronienia')
  self:action('roundNote', 'Zapisz notatkę z rundy', function()
   local lines = {'MM2 · obserwacja ' .. os.date('%H:%M:%S')}
   for _, person in ipairs(self.app.platform:people()) do lines[#lines + 1] = person.player.Name .. ' · ' .. person.role end
   self.roundNote = table.concat(lines, '\n')
   if type(setclipboard) == 'function' then setclipboard(self.roundNote) end
   return self:message(self.roundNote)
  end)
  self:toggle('aimRing', 'Okrąg zasięgu celowania', function(enabled)
   if not self.ring then
    self.ring = self.ui:create('Frame', {Name = 'AimRange', AnchorPoint = Vector2.new(.5, .5),
     Position = UDim2.fromScale(.5, .5), BackgroundTransparency = 1, BorderSizePixel = 0}, self.overlay)
    self.ui:corner(self.ring, 10000)
    self.ui:create('UIStroke', {Color = gold, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, self.ring)
   end
   self.ring.Visible = enabled
   return true
  end)
 end

 function Tools:brainrot()
  self:action('base', 'Zapisz własną bazę', function() return self:mark('base', 'Moja baza') end)
  self:toggle('baseDistance', 'Odległość do własnej bazy')
  self:toggle('baseArrow', 'Strzałka do własnej bazy')
  self:action('baseCamera', 'Skieruj kamerę na bazę', function() return self:lookAt(self.points.base) end)
  self:toggle('radar', 'Radar graczy przy bazie')
  self:toggle('visitor', 'Powiadomienie o bliskim graczu')
  self:toggle('prompts', 'Lista widocznych akcji Steal')
  self:toggle('nearest', 'Odległość do najbliższej akcji')
  self:toggle('hold', 'Wymagany czas przytrzymania')
  self:toggle('progress', 'Postęp bieżącej próby Steal')
  self:toggle('interactions', 'Licznik potwierdzonych interakcji')
  self:action('choosePrompt', 'Wybierz następną akcję Steal', function()
   if self.app.active then return false, 'Poczekaj na zakończenie bieżącego przytrzymania.' end
   local rows = self:promptRows()
   if #rows == 0 then return false, 'Podejdź do widocznej akcji Steal.' end
   local index = 0
   for i, row in ipairs(rows) do if row.prompt == self.app.preferredPrompt then index = i end end
   local nextRow = rows[index % #rows + 1]
   self.app.preferredPrompt = nextRow.prompt
   self.app.shown[nextRow.prompt].attempted = nil
   return self:message('Wybrana akcja: ' .. nextRow.prompt.ObjectText)
  end)
  self:action('delivery', 'Zapisz punkt dostawy', function() return self:mark('delivery', 'Dostawa') end)
  self:toggle('deliveryDistance', 'Odległość do punktu dostawy')
  self:toggle('deliveryArrow', 'Strzałka do punktu dostawy')
 end

 function Tools:bike()
  for _, row in ipairs({{'speed', 'Prędkościomierz roweru'}, {'peak', 'Rekord prędkości jazdy'}, {'distance', 'Dystans jazdy w sesji'},
   {'acceleration', 'Przyspieszenie roweru'}, {'wheelie', 'Czas uniesionego przodu'}, {'tricks', 'Licznik wejść trików 1–4'}}) do self:toggle(row[1], row[2]) end
  for _, row in ipairs({{'sprint', 'Pomiar przyspieszenia 0–50'}, {'brake', 'Pomiar czasu hamowania'}, {'trial', 'Próba dystansu 200 studów'}}) do
   self:action(row[1], row[2], function()
    local _, _, seat = self.app:seat()
    if not seat then return false, 'Najpierw wsiądź na rower.' end
    if row[1] == 'sprint' and seat.AssemblyLinearVelocity.Magnitude > 2 then return false, 'Rozpocznij pomiar po zatrzymaniu roweru.' end
    if row[1] == 'brake' and seat.AssemblyLinearVelocity.Magnitude < 10 then return false, 'Rozpędź rower powyżej 10 studów/s.' end
    local now = self.app.clock()
    self.challenge = {kind = row[1], started = now, distance = 0, seat = seat, lastAt = now, lastPosition = seat.Position}
    return self:message('Pomiar rozpoczęty. Jedź samodzielnie.')
   end)
  end
  self:action('service', 'Zapisz punkt serwisowy', function() return self:mark('service', 'Serwis') end)
  self:toggle('serviceArrow', 'Kierunek do punktu serwisowego')
  self:toggle('lane', 'Pokaż linię zapisanej autostrady', function(enabled)
   self:clearObject('lane')
   if not enabled then return true end
   local points = self.app.config.data.bike.highway
   if not M.Util.vector(points.start) or not M.Util.vector(points.finish) then return false, 'Najpierw zapisz A i B w Autostradzie.' end
   local a, b = Vector3.new(table.unpack(points.start)), Vector3.new(table.unpack(points.finish))
   local length = (b - a).Magnitude
   if length < 1 then return false, 'Punkty A i B muszą się różnić.' end
   self.objects.lane = self:part(workspace, 'KubiHubHighwayGuide', Vector3.new(.15, .08, length), CFrame.lookAt((a + b) / 2, b))
   return true
  end)
  self:action('reverse', 'Odwróć kierunek A–B', function()
   local app = self.app
   if app.riding or app.highway.active or app.flight.active or app.routeIndex then return false, 'Najpierw zatrzymaj jazdę.' end
   local points = app.config.data.bike.highway
   if not points.start or not points.finish then return false, 'Najpierw zapisz A i B.' end
   points.start, points.finish = points.finish, points.start
   app.highway:label('Odwrócono kierunek autostrady.')
   return true
  end)
  self:toggle('chase', 'Kamera pościgowa roweru', function(enabled) return self:setCamera('chase', enabled) end)
  self:toggle('top', 'Kamera roweru z góry', function(enabled) return self:setCamera('top', enabled) end)
 end

 function Tools:changeObjects(id, enabled, objects, property, value)
  self:restoreObjects(id)
  if not enabled then return true end
  local saved = {}
  self.changed[id] = saved
  for _, object in ipairs(objects) do
   saved[#saved + 1] = {object = object, property = property, value = object[property]}
   object[property] = value
  end
  return true
 end

 function Tools:restoreObjects(id)
  for _, row in ipairs(self.changed[id] or {}) do
   if row.object.Parent then pcall(function() row.object[row.property] = row.value end) end
  end
  self.changed[id] = nil
 end

 function Tools:universal()
  for _, row in ipairs({{'compass', 'Kompas kierunków'}, {'height', 'Wysokość nad podłożem'}, {'vertical', 'Prędkość wznoszenia'},
   {'distance', 'Dystans ruchu w sesji'}, {'peak', 'Maksymalna prędkość ruchu'}, {'radar', 'Radar pobliskich graczy'}}) do self:toggle(row[1], row[2]) end
  self:action('measure', 'Pomiar dwóch miejsc A–B', function() return self:measure() end)
  self:action('cameraSave', 'Zapisz kadr kamery', function()
   local camera = workspace.CurrentCamera
   if not camera then return false, 'Kamera jest niedostępna.' end
   self.cameraBookmark = camera.CFrame
   return self:message('Kadr zapisany do końca sesji.')
  end)
  self:action('cameraLoad', 'Przywróć zapisany kadr', function()
   if not self.cameraBookmark or not workspace.CurrentCamera then return false, 'Najpierw zapisz kadr kamery.' end
   self:restoreCamera()
   workspace.CurrentCamera.CFrame = self.cameraBookmark
   return true
  end)
  self:toggle('freeze', 'Zamroź kadr kamery', function(enabled) return self:setCamera('freeze', enabled) end)
  self:toggle('top', 'Kamera postaci z góry', function(enabled) return self:setCamera('top', enabled) end)
  self:toggle('shoulder', 'Kamera znad prawego ramienia', function(enabled)
   local _, humanoid = character(self.app.player)
   if enabled and not humanoid then return false, 'Poczekaj na aktywną postać.' end
   return self:changeObjects('shoulder', enabled, humanoid and {humanoid} or {}, 'CameraOffset', Vector3.new(2, .5, 0))
  end)
  self:toggle('names', 'Ukryj domyślne etykiety postaci', function(enabled)
   local objects = {}
   for _, player in ipairs(game:GetService('Players'):GetPlayers()) do
    local _, humanoid = character(player)
    if humanoid then objects[#objects + 1] = humanoid end
   end
   return self:changeObjects('names', enabled, objects, 'DisplayDistanceType', Enum.HumanoidDisplayDistanceType.None)
  end)
  self:toggle('particles', 'Wycisz lokalne efekty cząsteczek', function(enabled)
   local objects = {}
   if enabled then
    for _, object in ipairs(workspace:GetDescendants()) do
     if object:IsA('ParticleEmitter') or object:IsA('Trail') or object:IsA('Beam') then objects[#objects + 1] = object end
    end
   end
   return self:changeObjects('particles', enabled, objects, 'Enabled', false)
  end)
  self:toggle('others', 'Ukryj inne postacie lokalnie', function(enabled)
   local objects = {}
   if enabled then
    for _, player in ipairs(game:GetService('Players'):GetPlayers()) do
     if player ~= self.app.player and player.Character then
      for _, object in ipairs(player.Character:GetDescendants()) do if object:IsA('BasePart') then objects[#objects + 1] = object end end
     end
    end
   end
   return self:changeObjects('others', enabled, objects, 'LocalTransparencyModifier', 1)
  end)
 end

 function Tools:promptRows()
  local model, _, root = character(self.app.player)
  local rows = {}
  if not root then return rows end
  for prompt in pairs(self.app.shown or {}) do
   local distance = self.app:distance(prompt, model, root)
   if distance then rows[#rows + 1] = {prompt = prompt, distance = distance} end
  end
  table.sort(rows, function(a, b)
   if a.distance == b.distance then return self.app.shown[a.prompt].order < self.app.shown[b.prompt].order end
   return a.distance < b.distance
  end)
  return rows
 end

 function Tools:sample(now)
  local _, _, root = character(self.app.player)
  local seat
  if self.mode == 'BIKE' then
   local _, _, currentSeat = self.app:seat()
   seat = currentSeat; root = seat
  end
  if self.lastAt and now <= self.lastAt then return end
  local dt = self.lastAt and now - self.lastAt or 0
  local speed = root and flat(root.AssemblyLinearVelocity).Magnitude or 0
  self.speed = speed
  self.peak = math.max(self.peak, speed)
  self.acceleration = dt > .01 and dt < 1 and (speed - self.previousSpeed) / dt or 0
  local moved = self.lastRoot == root and root and (root.Position - self.lastPosition).Magnitude or 0
  local continuous = self.lastRoot == root and root ~= nil and dt > 0 and dt < 1 and moved <= math.max(6, speed * dt * 2 + 2)
  if continuous then self.distance += moved end
  local challenge = self.challenge
  if challenge then
   local elapsed = now - challenge.lastAt
   local travelled = seat and (seat.Position - challenge.lastPosition).Magnitude or 0
   local valid = seat == challenge.seat and elapsed > 0 and elapsed < 1 and travelled <= math.max(6, speed * elapsed * 2 + 2)
   if not valid then self.challenge = nil; self:message('Pomiar przerwany po zmianie pojazdu lub pozycji.')
   else
    challenge.distance += travelled
    challenge.lastAt = now; challenge.lastPosition = seat.Position
    local done = challenge.kind == 'sprint' and speed >= 50 or challenge.kind == 'brake' and speed < 2 or challenge.kind == 'trial' and challenge.distance >= 200
    if done then
     self:message(string.format('Wynik pomiaru: %.2f s · %.1f studów', now - challenge.started, challenge.distance))
     self.challenge = nil
    end
   end
  end
  if seat and continuous and seat.CFrame.LookVector.Y > .25 then self.wheelieTime += dt end
  self.lastRoot = root; self.lastPosition = root and root.Position; self.lastAt = now; self.previousSpeed = speed
 end

 function Tools:updateMM2(values)
  local app, platform = self.app, self.app.platform
  local people = platform:people()
  values.role = platform:role(app.player)
  values.alive = tostring(#people + (character(app.player) and 1 or 0))
  values.bag = platform:bagFull() and 'pełna' or 'brak sygnału pełnej torby'
  local sheriff = platform:personByRole('Sheriff')
  values.sheriff = self:direction(sheriff and sheriff.root.Position)
  local gun = workspace:FindFirstChild('GunDrop')
  values.gun = self:direction(gun and position(gun))
  values.shelterArrow = self:direction(self.points.shelter)
  if self.flags.coin or self.flags.coins or self.flags.candies then
   local nearest, distance, coins, candies = nil, math.huge, 0, 0
   local _, _, root = character(app.player)
   for _, coin in ipairs(platform:coins('BOTH')) do
    if coin.kind == 'CANDY' then candies += 1 elseif coin.kind == 'COIN' then coins += 1 end
    local d = root and (coin.part.Position - root.Position).Magnitude or math.huge
    if d < distance then nearest = coin.part.Position; distance = d end
   end
   values.coin = self:direction(nearest); values.coins = tostring(coins); values.candies = tostring(candies)
  end
  if self.flags.weapons then
   for _, person in ipairs(people) do
    if self.seenWeapons[person.player] ~= person.role then
     self.seenWeapons[person.player] = person.role
     self.weaponEvent = person.player.Name .. ' · ' .. person.role
    end
   end
   values.weapons = self.weaponEvent or 'brak zmian'
  end
  values.danger = app.controller.dangerPaused and 'pauza — bliski nóż' or 'czuwanie'
 end

 function Tools:updateBrainrot(values, now)
  local rows = self:promptRows()
  local nearest = rows[1]
  for _, row in ipairs(rows) do if row.prompt == self.app.preferredPrompt then nearest = row; break end end
  values.baseDistance = self:pointDistance('base')
  values.baseArrow = self:direction(self.points.base)
  values.deliveryDistance = self:pointDistance('delivery')
  values.deliveryArrow = self:direction(self.points.delivery)
  values.nearest = nearest and meters(nearest.distance) or 'brak akcji w zasięgu'
  values.hold = nearest and string.format('%.1f s', nearest.prompt.HoldDuration) or '—'
  local names = {}
  for i = 1, math.min(3, #rows) do names[#names + 1] = rows[i].prompt.ObjectText end
  values.prompts = #names > 0 and table.concat(names, ', ') or 'brak widocznych akcji'
  local active = self.app.active
  values.progress = active and string.format('pozostało %.1f s', math.max(0, active.untilAt - now)) or 'brak aktywnej próby'
  values.interactions = tostring(self.interactions)
  local near = self:nearby(self.app.config.data.extras.warningRange)[1]
  if self.flags.visitor and near and (not self.lastVisitor or now - self.lastVisitor >= 10) then
   self.lastVisitor = now
   self.ui:toast('Baza', near.player.Name .. ' · ' .. meters(near.distance))
  end
  values.visitor = near and near.player.Name or 'brak bliskiego gracza'
 end

 function Tools:pointDistance(id)
  local _, _, root = character(self.app.player)
  return root and self.points[id] and meters((self.points[id] - root.Position).Magnitude) or 'najpierw zapisz punkt'
 end

 function Tools:diagnostics()
  local app = self.app
  local _, _, root = character(app.player)
  local active = 0
  for _ in pairs(self.flags) do active += 1 end
  local lines = {M.Games.items[self.mode].name .. ' · V' .. M.Version.current,
   root and 'Postać gotowa' or 'Poczekaj na odrodzenie postaci',
   'Profil: ' .. (app.accountProfile or 'default') .. ' · aktywne dodatki: ' .. active}
  if self.mode == 'BABFT' then
   lines[#lines + 1] = 'Farma: ' .. app.farm.state .. ' · Builder: ' .. app.builder.state
   lines[#lines + 1] = app.adapter.capabilities.build and 'Budowanie dostępne' or 'Przed BUILD użyj TEST 1 BLOKU w warsztacie'
  elseif self.mode == 'MM2' then
   lines[#lines + 1] = 'Full Auto: ' .. (app.controller.autoState or 'OFF')
   lines[#lines + 1] = 'Zbieranie: ' .. app.controller.state
   lines[#lines + 1] = app.platform:role(app.player)
  elseif self.mode == 'BRAINROT' then
   lines[#lines + 1] = app.enabled and 'AutoSteal włączony' or 'AutoSteal wyłączony'
   lines[#lines + 1] = #self:promptRows() .. ' akcji Steal w zasięgu'
  elseif self.mode == 'BIKE' then
   local _, _, seat = app:seat()
   lines[#lines + 1] = seat and 'Wykryto zajęte siedzenie' or 'Wsiądź na rower, aby uruchomić jazdę'
   lines[#lines + 1] = 'Autostrada: ' .. app.highway.state .. ' · Fly: ' .. (app.flight.active and 'ON' or 'OFF')
  else
   lines[#lines + 1] = 'Fly: ' .. (app.movement.fly and 'ON' or 'OFF') .. ' · Kamera: ' .. (self.cameraMode or 'gra')
  end
  if app.runtime.lock then lines[#lines + 1] = 'Aktywny moduł: ' .. app.runtime.lock end
  return table.concat(lines, '\n')
 end

 function Tools:controlPanel()
  local ui, app = self.ui, self.app
  local card = ui:card(ui:page('SETTINGS'), 'Kontrola działania i dodatki')
  self.activity = ui:label(card, '')
  ui:toggle(card, 'Pokazuj HUD dodatków', function() return app.config.data.extras.hud end,
   function(value) app.config.data.extras.hud = value; self:update(app.clock()) end)
  ui:slider(card, 'Rozmiar tekstu HUD', function() return app.config.data.extras.hudTextSize end,
   function(value) app.config.data.extras.hudTextSize = value; self:update(app.clock()) end, 11, 18, 1)
  ui:button(card, 'Wyzeruj pomiary dodatków', function()
   self.challenge = nil; self.measureStart = nil; self.lastRoot = nil; self.lastAt = nil
   self.distance = 0; self.peak = 0; self.previousSpeed = 0; self.wheelieTime = 0; self.trickInputs = 0; self.interactions = 0
   self:update(app.clock()); return self:message('Wyzerowano pomiary dodatków.')
  end)
  ui:button(card, 'Pokaż zapisane punkty', function()
   self:restoreProfile()
   return self:message('Punkty dla tego miejsca: ' .. #M.Util.keys(self.points))
  end)
  ui:button(card, 'Usuń zapisane punkty', function() return self:clearPoints() end)
  local report = ui:field(card, 'Raport działania', '', nil, true)
  ui:button(card, 'Kopiuj raport działania', function()
   report.Text = self:diagnostics() .. '\n\n' .. app.log:text()
   local copied = type(setclipboard) == 'function' and pcall(setclipboard, report.Text)
   return self:message(copied and 'Raport skopiowany.' or 'Raport jest w polu Raport działania. Możesz skopiować go ręcznie.')
  end)
 end

 function Tools:update(now)
  self:sample(now)
  local options = self.app.config.data.extras
  local values = {speed = string.format('%.1f studów/s', self.speed), peak = string.format('%.1f studów/s', self.peak),
   distance = meters(self.distance), acceleration = string.format('%.1f studów/s²', self.acceleration),
   wheelie = string.format('%.1f s', self.wheelieTime), tricks = tostring(self.trickInputs),
   serviceArrow = self:direction(self.points.service)}
  if self.flags.radar then
   local names = {}
   local people = self:nearby(options.radarRange)
   for i = 1, math.min(3, #people) do names[#names + 1] = people[i].player.Name .. ' ' .. math.floor(people[i].distance) end
   values.radar = #names > 0 and table.concat(names, ' · ') or 'brak graczy w ' .. options.radarRange .. ' studach'
  end
  if self.mode == 'MM2' and next(self.flags) then self:updateMM2(values)
  elseif self.mode == 'BRAINROT' and next(self.flags) then self:updateBrainrot(values, now)
  elseif self.mode == 'BABFT' then
   if self.flags.outline and self.outlineRevision ~= self.app.builder.revision then self:refreshOutline(); self.outlineRevision = self.app.builder.revision end
  elseif self.mode == 'UNIVERSAL' then
   local _, _, root = character(self.app.player)
   local camera = workspace.CurrentCamera
   if camera then
    local forward = camera.CFrame.LookVector
    local angle = math.atan2(forward.X, -forward.Z)
    values.compass = ({'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'})[math.floor(angle / (math.pi / 4) + .5) % 8 + 1]
   end
   values.vertical = root and string.format('%.1f studów/s', root.AssemblyLinearVelocity.Y) or '—'
   if root and self.flags.height then
    local params = RaycastParams.new(); params.FilterType = Enum.RaycastFilterType.Exclude; params.FilterDescendantsInstances = {self.app.player.Character}
    local hit = workspace:Raycast(root.Position, Vector3.new(0, -1000, 0), params)
    values.height = hit and meters((hit.Position - root.Position).Magnitude) or 'brak podłoża w 1000 studach'
   end
  end
  local lines = {}
  for _, entry in ipairs(self.entries) do
   if self.flags[entry.id] and values[entry.id] then lines[#lines + 1] = self.ui:t(entry.title) .. '\n' .. values[entry.id] end
  end
  self.hud.Text = table.concat(lines, '\n')
  self.hud.TextSize = options.hudTextSize
  self.hud.Visible = #lines > 0 and options.hud
  self.hudPanel.Visible = self.hud.Visible
  local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
  local bounds = self.hud.TextBounds
  local height = bounds and bounds.Y > 0 and bounds.Y + 18 or #lines * options.hudTextSize * 3 + 18
  self.hudPanel.Size = UDim2.fromOffset(math.min(280, viewport.X - 24), math.min(height, viewport.Y * .42))
  if self.activity then self.activity.Text = self:diagnostics() end
 end

 function Tools:reset()
  if self.mode == 'MM2' then self.app.controller.dangerPaused = false end
  self:restoreCamera()
  for id in pairs(self.changed) do self:restoreObjects(id) end
  for id in pairs(self.objects) do self:clearObject(id) end
  table.clear(self.flags); table.clear(self.seenWeapons)
  self.hud.Visible = false
  self.hudPanel.Visible = false
  if self.ring then self.ring.Visible = false end
  self.challenge = nil; self.measureStart = nil; self.lastRoot = nil; self.lastAt = nil; self.interactions = 0
  self.distance = 0; self.peak = 0; self.previousSpeed = 0; self.wheelieTime = 0; self.trickInputs = 0
 end
 Tools.Destroy = Tools.reset

 function Tools.attach(app, mode)
  local ui = app.ui
  local self = setmetatable({app = app, ui = ui, mode = mode, entries = {}, flags = {}, objects = {}, points = {}, changed = {},
   seenWeapons = {}, distance = 0, peak = 0, previousSpeed = 0, wheelieTime = 0, trickInputs = 0, interactions = 0}, Tools)
  app.gameTools = self
  if mode == 'MM2' then
   app.controller.dangerCheck = function()
    if not self.flags.danger then return false end
    local person, distance = app.platform:nearestMurderer()
    local range = app.config.data.extras.dangerRange
    return person ~= nil and distance < (app.controller.dangerPaused and range + 10 or range)
   end
  end
  app.runtime:own(self)
  self.overlay = ui:create('ScreenGui', {Name = 'KubiHubGameOverlay', ResetOnSpawn = false, DisplayOrder = 79,
   IgnoreGuiInset = true}, app.player.PlayerGui)
  app.runtime:own(self.overlay)
  self.hudPanel = ui:create('ScrollingFrame', {Name = 'GameHUDPanel', AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -40),
   Size = UDim2.fromOffset(280, 180), BackgroundColor3 = ui.palette.bg, BackgroundTransparency = .12, BorderSizePixel = 0,
   CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
   ScrollBarThickness = 3, ScrollBarImageColor3 = gold, Visible = false}, self.overlay)
  ui:corner(self.hudPanel, 8)
  self.hud = ui:create('TextLabel', {Name = 'GameHUD', Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -24, 0, 0),
   AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = '', TextColor3 = ui.palette.text, TextSize = 12,
   Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Visible = false}, self.hudPanel)
  local page = ui:page('GAME')
  local titles = {BABFT = 'Warsztat projektów', MM2 = 'Panel rundy', BRAINROT = 'Baza i interakcje', BIKE = 'Telemetria i trasa', UNIVERSAL = 'Kamera i orientacja'}
  local first = ui:card(page, titles[mode])
  self.status = ui:label(first, 'F8 zatrzymuje funkcje. Pomiary pokazują stan odczytany przez klienta.')
  local constructors = {BABFT = Tools.workshop, MM2 = Tools.mm2, BRAINROT = Tools.brainrot, BIKE = Tools.bike, UNIVERSAL = Tools.universal}
  constructors[mode](self)
  assert(#self.entries == 15, 'Each mode requires 15 additions')
  local card = first
  for index, entry in ipairs(self.entries) do
   if index == 6 then card = ui:card(page, 'Pomiary i pomoc') elseif index == 11 then card = ui:card(page, 'Punkty i narzędzia') end
   ui:feature(card, entry.title, entry.get, entry.run, self:featureOptions(entry))
  end
  self:controlPanel()
  self:restoreProfile()
  local originalStop = app.stopAll
  app.stopAll = function(current, ...)
   self:reset()
   return originalStop(current, ...)
  end
  if mode ~= 'BIKE' then
   app.runtime:connect(app.input.InputBegan, function(input)
    if input.KeyCode == Enum.KeyCode.F8 then app:stopAll() end
   end, 'STOP')
  end
  app.runtime:connect(app.player.CharacterAdded, function() self:reset(); ui:refreshFeatures() end, 'Dodatki')
  if mode == 'BRAINROT' then
   app.runtime:connect(game:GetService('ProximityPromptService').PromptTriggered, function(prompt, player)
    if player == app.player and app.shown[prompt] then self.interactions += 1 end
   end, 'Interakcje')
  elseif mode == 'BIKE' then
   app.runtime:connect(app.input.InputBegan, function(input, processed)
    local _, _, seat = app:seat()
    if processed or not seat or app.input:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.One or input.KeyCode == Enum.KeyCode.Two or input.KeyCode == Enum.KeyCode.Three or input.KeyCode == Enum.KeyCode.Four then self.trickInputs += 1 end
   end, 'Triki')
  end
  local renderService = game:GetService('RunService')
  local binding = 'KubiHubGameCamera'
  renderService:BindToRenderStep(binding, Enum.RenderPriority.Camera.Value + 2, function()
   if not app.alive then return end
   local ok, err = pcall(self.render, self)
   if not ok then self:reset(); app.runtime.errors('Kamera dodatków', err) end
  end)
  app.runtime:own({Destroy = function() renderService:UnbindFromRenderStep(binding) end})
  app.runtime:schedule('GameTools', .2, function(_, now)
   local ok, err = pcall(self.update, self, now)
   if not ok then self:reset(); app.runtime.errors('Dodatki', err) end
  end)
  ui:fit(); self:update(app.clock())
  return self
 end

 return Tools
end

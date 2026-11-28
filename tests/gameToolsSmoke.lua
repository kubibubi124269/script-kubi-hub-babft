-- Exercise the additions through the same UI entry points used by the client.
do
 local cases = {
  {'BABFT', 537413528, 0}, {'MM2', 142823291, 66654135},
  {'BRAINROT', 109983668079237, 7709344486}, {'BIKE', 98628861455414, 10768284407}, {'UNIVERSAL', 999, 0},
 }
 local function use(app, id)
  for _, entry in ipairs(app.gameTools.entries) do
   if entry.id == id then
    local text = entry.title .. (entry.get and (entry.get() and '  ON' or '  OFF') or '')
    button(app, text).Activated:Fire()
    return entry
   end
  end
  error('Missing addition: ' .. id)
 end
 local function noErrors(app)
  for _, row in ipairs(app.log.rows) do assert(row.level ~= 'ERROR', row.details .. '\n' .. row.message) end
 end
 for _, spec in ipairs(cases) do
  game.PlaceId = spec[2]; game.GameId = spec[3]
  local model, humanoid, root = newCharacter('Extras_' .. spec[1]); model.Parent = workspace; player.Character = model
  humanoid.CameraOffset = Vector3.zero
  local camera = workspace.CurrentCamera; camera.CameraSubject = humanoid; camera.CameraType = Enum.CameraType.Custom
  local seat
  if spec[1] == 'BIKE' then
   seat = child(workspace, 'VehicleSeat', 'ExtrasBike'); seat.Occupant = humanoid; humanoid.SeatPart = seat; seat.AssemblyRootPart = seat
  end
  workspace.mockRaycast = function(origin, direction)
   if direction.Y < 0 then return {Instance = root, Position = origin + Vector3.new(0, -10, 0)} end
  end
  local ok, app = openLauncher():choose(spec[1]); assert(ok, app)
  local tools = app.gameTools
  check(#tools.entries == 15 and app.ui.pages.GAME ~= nil, spec[1] .. ' exposes exactly 15 additions in its own category')
  check(tools.activity.Text:find('Profil:', 1, true) and tools.hudPanel:IsA('ScrollingFrame'), spec[1] .. ' has live diagnostics and a scrollable HUD')
  check(app.ui.palette.accent.R > .8 and app.ui.palette.accent.B < .4 and app.ui.palette.bg.R < .05, spec[1] .. ' uses a readable black and gold palette')
  if spec[1] == 'BIKE' then app.config.data.bike.highway = {start = {0, 0, 0}, finish = {0, 0, -200}} end
  if spec[1] == 'BRAINROT' then
   local pedestal = child(workspace, 'Part', 'ExtraPedestal'); pedestal.CFrame = CFrame.new(3, 0, 0)
   local prompt = child(pedestal, 'ProximityPrompt'); prompt.ActionText = 'Steal'; prompt.ObjectText = 'Visible example'
   prompt.Enabled = true; prompt.HoldDuration = 1; prompt.MaxActivationDistance = 8
   function prompt:InputHoldBegin() self.begins = (self.begins or 0) + 1 end
   function prompt:InputHoldEnd() self.ends = (self.ends or 0) + 1 end
   services.ProximityPromptService.PromptShown:Fire(prompt)
   app.fixturePrompt = prompt
  end
  local emitter = child(workspace, 'ParticleEmitter', 'ExtraParticles'); emitter.Enabled = true
  for _, entry in ipairs(tools.entries) do
   use(app, entry.id)
   if entry.get then
    check(entry.get(), spec[1] .. ' enables ' .. entry.id .. ' through its button')
    tick += .21; app.runtime:tick(.21); tools:render(); noErrors(app)
    use(app, entry.id)
    check(not entry.get(), spec[1] .. ' disables and restores ' .. entry.id)
   else noErrors(app) end
  end
  tools.measureStart = nil
  local pointId = ({MM2 = 'shelter', BRAINROT = 'base', BIKE = 'service'})[spec[1]]
  if pointId then
   root.CFrame = CFrame.new(12, 3, 8); use(app, pointId)
   app.config.data.extras.radarRange = 120; app.profileName.Text = 'ExtrasUsability'
   assert(app:saveProfile()); tools.points[pointId] = nil; app.config.data.extras.radarRange = 25
   assert(app:loadProfile())
   check(tools.points[pointId] and tools.points[pointId].X == 12 and app.config.data.extras.radarRange == 120,
    spec[1] .. ' restores saved waypoints and addition settings through the account profile')
   app:stopAll()
   check(tools.points[pointId].X == 12 and not tools.objects[pointId], spec[1] .. ' STOP removes markers while preserving the saved point')
   button(app, 'Pokaż zapisane punkty').Activated:Fire()
   check(tools.objects[pointId] and tools.objects[pointId].Parent == workspace, spec[1] .. ' can redraw a saved point after STOP')
   local currentPlace = game.PlaceId; game.PlaceId += 1; tools:restoreProfile()
   check(not next(tools.points), spec[1] .. ' excludes saved coordinates belonging to another place')
   game.PlaceId = currentPlace; tools:restoreProfile(); root.CFrame = CFrame.new()
  end
  if spec[1] == 'UNIVERSAL' or spec[1] == 'MM2' then
   local options
   for _, entry in ipairs(app.ui.featureSettings) do if entry.title:find('Radar', 1, true) then options = entry end end
   assert(options); options.button.InputBegan:Fire({UserInputType = Enum.UserInputType.MouseButton2})
   check(app.ui.activeSettings and not tools.flags.radar, spec[1] .. ' right click opens radar settings without enabling it')
   for _, box in ipairs(options.body:GetDescendants()) do
    if box:IsA('TextBox') and box.PlaceholderText == 'Wartość liczbowa' then box.Text = '500'; box.FocusLost:Fire() end
   end
   check(app.config.data.extras.radarRange == 200, spec[1] .. ' radar slider clamps typed values to its supported range')
   app.ui:closeSettings()
  end
  if spec[1] == 'BABFT' then
   root.CFrame = CFrame.new(0, 0, 0); use(app, 'measure')
   root.CFrame = CFrame.new(3, 0, 4); use(app, 'measure')
   check(tools.status.Text:find('5.00', 1, true) ~= nil, 'measurement reports the observed distance between two places')
   for _, kind in ipairs({'DOCK', 'BRIDGE', 'CATAMARAN'}) do
    use(app, kind)
    check(app.builder.source.id == 'workshop_' .. kind and #app.builder.schema.elements > 200,
     kind .. ' is a selectable validated model with real preview geometry')
   end
   use(app, 'outline'); local outline = tools.objects.outline
   use(app, 'right'); check(outline.Destroyed and tools.objects.outline.Parent == workspace, 'project edits redraw the world outline')
   use(app, 'outline'); check(tools.objects.outline == nil, 'outline toggle removes its world part')
   use(app, 'left'); use(app, 'up'); use(app, 'resetProject')
   check(app.builder.options.yaw == 0 and app.builder.options.offsetY == 0, 'workshop changes flow through Builder options and reset')
  elseif spec[1] == 'MM2' then
   for _, person in ipairs(app.platform:people()) do person.root.CFrame = CFrame.new(2000, 0, 0) end
   local enemy = child(services.Players, 'Player', 'DangerFixture'); enemy.UserId = 888
   local enemyModel, _, enemyRoot = newCharacter('DangerPlayer'); enemy.Character = enemyModel; enemyModel.Parent = workspace
   child(enemyModel, 'Tool', 'Knife'); enemyRoot.CFrame = CFrame.new(8, 0, 0)
   use(app, 'danger'); assert(app.controller:startFarm()); app.controller:farmTick(tick)
   check(app.controller.dangerPaused and app.controller.state == 'DANGER_PAUSE' and not app.platform.pickupFlightState, 'nearby knife pauses the farm and releases its movement')
   enemyRoot.CFrame = CFrame.new(400, 0, 0); app.controller:farmTick(tick + 2)
   check(not app.controller.dangerPaused, 'farm leaves danger pause after the knife moves away')
   assert(app.controller:pauseFarm()); app.controller:farmTick(tick + 3)
   check(app.controller.paused, 'danger handling preserves a manual farm pause')
   app.controller:stopFarm(); enemy:Destroy(); enemyModel:Destroy()
  elseif spec[1] == 'BRAINROT' then
   services.UserInputService.mockFocused = true
   check(not app:setEnabled(true) and not app.enabled, 'AutoSteal refuses to hold keys while a text box is focused')
   services.UserInputService.mockFocused = nil; assert(app:setEnabled(true)); app:update(tick)
   check(app.active ~= nil, 'selected visible Steal action starts a normal hold')
   services.UserInputService.mockFocused = true; app:update(tick + .1)
   check(not app.enabled and app.active == nil and app.fixturePrompt.ends == 1, 'opening a text box releases the active Steal hold')
   services.UserInputService.mockFocused = nil
   services.ProximityPromptService.PromptHidden:Fire(app.fixturePrompt)
   check(app.preferredPrompt == nil, 'a hidden selected action releases target selection')
   app.fixturePrompt.Parent:Destroy()
  elseif spec[1] == 'BIKE' then
   seat.AssemblyLinearVelocity = Vector3.zero; tick += .2; tools:update(tick)
   use(app, 'sprint'); use(app, 'speed'); tools:update(tick)
   check(tools.challenge and tools.challenge.kind == 'sprint', 'toggling a display at the same instant preserves a running measurement')
   local viewport = camera.ViewportSize; camera.ViewportSize = Vector2.new(320, 400)
   tools:update(tick)
   check(tools.hudPanel.Size.Y.Offset <= 168 and tools.hudPanel.Size.X.Offset <= 296, 'addition HUD stays within the small viewport')
   button(app, 'Pokazuj HUD dodatków: ON').Activated:Fire()
   check(not tools.hudPanel.Visible and tools.flags.speed and tools.challenge, 'hiding the HUD preserves enabled features and measurement')
   button(app, 'Pokazuj HUD dodatków: OFF').Activated:Fire(); camera.ViewportSize = viewport
   seat.AssemblyLinearVelocity = Vector3.new(0, 0, -55); tick += .2; tools:update(tick)
   check(not tools.challenge and tools.status.Text:find('Wynik', 1, true), 'sprint completes only after reaching the measured speed')
   use(app, 'brake'); seat.AssemblyLinearVelocity = Vector3.zero; tick += .2; tools:update(tick)
   check(not tools.challenge and tools.status.Text:find('Wynik', 1, true), 'braking challenge ends after the observed bike stops')
   use(app, 'trial'); seat.CFrame = CFrame.new(0, 0, -1000); tick += .2; tools:update(tick)
   check(not tools.challenge and tools.status.Text:find('przerwany', 1, true), 'a teleport cancels a distance challenge')
   seat.CFrame = CFrame.new(0, 0, 0); tick += .2; tools:update(tick)
   local before = tools.distance
   seat.CFrame = CFrame.new(0, 0, -2); seat.AssemblyLinearVelocity = Vector3.new(0, 0, -10)
   tick += .2; tools:update(tick)
   check(tools.distance > before and tools.peak >= 10, 'bike telemetry accumulates observed movement')
   local distance = tools.distance; seat.CFrame = CFrame.new(0, 0, -1500); tick += .2; tools:update(tick)
   check(tools.distance == distance, 'highway teleports do not inflate the riding distance')
   local savedType = camera.CameraType
   use(app, 'chase'); tools:render(); check(camera.CameraType == Enum.CameraType.Scriptable, 'bike chase camera takes a reversible camera snapshot')
   humanoid.SeatPart = nil; tools:render()
   check(not tools.camera and camera.CameraType == savedType and not tools.flags.chase, 'dismount restores the chase camera and toggle')
   humanoid.SeatPart = seat
  else
   use(app, 'particles'); use(app, 'shoulder'); use(app, 'freeze')
   check(not emitter.Enabled and humanoid.CameraOffset.X == 2 and tools.camera ~= nil, 'Universal applies local effects and camera controls')
   app:stopAll()
   check(emitter.Enabled and humanoid.CameraOffset.X == 0 and not tools.camera, 'STOP restores particle, shoulder and camera originals')
   assert(app.movement:startFly())
   app.movement.align:Destroy(); app.movement:tick()
   check(not app.movement.fly and not humanoid.PlatformStand and app.runtime.lock == nil, 'a removed Fly orientation constraint restores the character and movement lock')
   local render = tools.render
   use(app, 'freeze'); tools.render = function() error('expected camera fixture failure') end
   services.RunService.RenderBindings.KubiHubGameCamera.fn()
   check(not tools.camera and app.log.rows[#app.log.rows].level == 'ERROR' and not next(tools.flags), 'a camera callback failure restores local state and records its reason')
   tools.render = render; app.log:clear(); tools:update(tick)
   check(app.runtime.schedules.GameTools ~= nil, 'addition updates remain available after a recovered camera failure')
  end
  use(app, tools.entries[1].id)
  services.UserInputService.InputBegan:Fire({KeyCode = Enum.KeyCode.F8})
  check(not next(tools.flags) and not next(tools.objects), spec[1] .. ' F8 clears addition states and local markers')
  noErrors(app)
  app:unload(); check(not services.RunService.RenderBindings.KubiHubGameCamera, spec[1] .. ' unload removes its render callback')
  if seat then seat:Destroy() end
  emitter:Destroy(); model:Destroy(); workspace.mockRaycast = nil
 end
end

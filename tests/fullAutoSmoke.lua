-- Full Auto coordinates existing actions. These fixtures do not award wins or currency.
do
 game.PlaceId=142823291;game.GameId=66654135
 local savedPlayers={}
 for _,person in ipairs(services.Players:GetPlayers())do
  if person~=player then savedPlayers[person]=person:GetAttribute('InGame');person:SetAttribute('InGame',false)end
 end
 local model,humanoid,root=newCharacter('AutoSelf');model.Parent=workspace;player.Character=model
 player:SetAttribute('InGame',true);player:SetAttribute('Alive',true)
 for _,container in ipairs({backpack,model})do
  for _,item in ipairs(container:GetChildren())do if item:IsA('Tool')and(item.Name=='Gun'or item.Name=='Knife')then item.Parent=nil end end
 end
 local oldDrop=workspace:FindFirstChild('GunDrop');if oldDrop then oldDrop.Parent=nil end
 local ok,app=openLauncher():choose('MM2');assert(ok,app)
 local c=app.controller
 local bag=false;c.p.bagFull=function()return bag end
 local function advance(seconds)
  tick+=seconds or .2;c:tick(seconds or .2);app:updateDashboard()
 end
 local function aim()services.RunService.RenderBindings.KubiHubMM2Aim.fn(.05)end
 local function begin()app.ui:refreshFeatures();button(app,'Full Auto  OFF').Activated:Fire();assert(c.fullAuto)end
 check(not c.fullAuto and not c.farming,'Full Auto starts disabled in the normal MM2 entry point')
 local options
 for _,entry in ipairs(app.ui.featureSettings)do if entry.title=='Full Auto'then options=entry end end
 assert(options);options.button.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton2})
 check(app.ui.activeSettings and not c.fullAuto,'Full Auto right click opens its task controls without starting actions')
 app.ui:closeSettings();begin();advance()
 check(c.autoState=='FARM'and c.farming and c.runtime.lock=='MM2Farm','an unarmed player uses the existing coin controller')
 bag=true;advance();check(c.autoState=='BAG_FULL'and not c.farming and not c.runtime.lock,'a full bag releases movement and waits')
 bag=false
 local drop=child(workspace,'Part','GunDrop');drop.CFrame=CFrame.new(20,0,0)
 local pickup=c.p.pickupGun;local attempts=0
 c.p.pickupGun=function(self)attempts+=1;return pickup(self)end
 advance();check(c.autoState=='PICKUP'and attempts==1 and not c.farming and root.Position.X==20,'a gun drop takes priority over coins using the existing pickup action')
 advance(.2);check(attempts==1 and c.autoState=='PICKUP'and not c.p:tool('Gun'),'pickup waits for observed inventory without inventing a granted gun')
 advance(1.6);advance(1.6);local bounded=attempts;advance(.9);advance(.2)
 check(bounded==3 and attempts==3,'three unconfirmed pickup attempts leave a cooldown before another try')
 local murderer=child(services.Players,'Player','AutoMurderer');murderer.UserId=1888
 local murderModel,murderHum,murderRoot=newCharacter('AutoMurdererCharacter');murderModel.Parent=workspace;murderer.Character=murderModel
 murderRoot.CFrame=CFrame.new(30,0,0);child(murderModel,'Tool','Knife')
 local sheriff=child(services.Players,'Player','AutoSheriff');sheriff.UserId=1889
 local sheriffModel,sheriffHum,sheriffRoot=newCharacter('AutoSheriffCharacter');sheriffModel.Parent=workspace;sheriff.Character=sheriffModel
 sheriffRoot.CFrame=CFrame.new(25,0,0);child(sheriffModel,'Tool','Gun')
 local gun=child(backpack,'Tool','Gun');c.settings.target='SELECTED';c.settings.selected='AutoSheriff'
 workspace.raycastHit=nil;advance();local shots=c.shots;aim()
 check(c.autoState=='GUN'and not c.farming and c.autoTarget.player==murderer and c.shots==shots+1,'an observed own gun aims and fires at the detected Murderer')
 check(c.settings.target=='SELECTED'and c.settings.selected=='AutoSheriff','automatic targeting preserves the manual target configuration')
 local blocker=child(workspace,'Part','Wall');workspace.raycastHit={Instance=blocker,Position=Vector3.new(0,0,0)}
 shots=c.shots;tick+=1;aim();check(c.shots==shots and not c.autoTarget,'a newly blocked target cancels automatic gun fire')
 c.settings.target='NEAREST';aim();check(c.shots==shots,'a lost automatic target cannot fall back to a manual nearest-player target')
 workspace.raycastHit=nil;blocker:Destroy();advance()
 services.UserInputService.mockFocused=true;advance();shots=c.shots;aim()
 check(c.autoState=='MANUAL'and not c.farming and not c.combat and c.shots==shots,'typing pauses every automatic action')
 services.UserInputService.mockFocused=nil;advance();check(c.autoState=='GUN','Full Auto resumes after the input field is released')
 assert(c:pauseFarm());advance();check(c.fullAuto and c.autoState=='PAUSED'and not c.autoTarget,'pause retains the enabled mode while releasing its actions')
 assert(c:pauseFarm());advance();check(c.autoState=='GUN','resume selects the current weapon role again')
 gun:Destroy();drop:Destroy();local knife=child(backpack,'Tool','Knife');advance()
 check(c.autoState=='KNIFE'and c.combat and c.combat.targets[1].player==sheriff,'own knife switches to a Sheriff-first combat pass')
 check((knife.Activations or 0)>0 and not c.farming,'knife combat activates the actual own tool and excludes farming')
 local stabs=c.stabs;local replacement=newCharacter('ReplacementSheriff');sheriff.Character=replacement
 c.combat.index=1;c.combat.nextAt=0;c:combatTick(tick+1)
 check(c.stabs==stabs,'a respawned combat target does not reuse the old character')
 knife:Destroy();murderer:SetAttribute('InGame',false);sheriff:SetAttribute('InGame',false)
 player:SetAttribute('InGame',false);advance();check(c.fullAuto and c.autoState=='WAIT_ROUND'and not c.runtime.lock,'round end waits without leaving a movement lock')
 local nextModel,nextHum,nextRoot=newCharacter('AutoNextRound');nextModel.Parent=workspace;player.Character=nextModel;player.CharacterAdded:Fire(nextModel)
 player:SetAttribute('InGame',true);advance()
 check(c.fullAuto and c.autoState=='FARM'and c.farming,'the enabled mode resumes in the next observed active character')
 app.profileName.Text='AutoPolicy';c.autoOptions.knife=false;c.settings.shotInterval=1.2;c.settings.wallCheck=false;assert(app:saveProfile())
 c.settings.shotInterval=.7;c.settings.wallCheck=true;assert(app:loadProfile())
 check(not c.fullAuto and c.autoOptions.knife==false and not c.farming and c.settings.shotInterval==1.2 and c.settings.wallCheck==false,'profile restores chosen tasks and aiming options with Full Auto left disabled')
 begin();advance();button(app,'STOP zbierania').Activated:Fire();advance()
 check(not c.fullAuto and not c.farming,'the existing collection STOP also stops Full Auto')
 local locked=app.runtime:acquire('Fly');assert(locked)
 check(not c:startFullAuto()and app.runtime.lock=='Fly','Full Auto cannot take movement from an active Fly module');app.runtime:release('Fly')
 local failedDrop=child(workspace,'Part','GunDrop');failedDrop.CFrame=CFrame.new(5,0,0)
 c.p.pickupGun=function()error('expected pickup failure')end;begin();advance()
 check(not c.fullAuto and c.autoState=='ERROR'and not app.runtime.lock and c.lastError:find('expected pickup failure',1,true),'pickup exception releases its lock and reports the reason')
 failedDrop:Destroy();c.p.pickupGun=pickup
 begin();advance();services.UserInputService.mockFocused=true
 services.UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.F8},true)
 check(not c.fullAuto and not c.farming and not c.combat,'F8 stops Full Auto even when a text box has consumed input')
 services.UserInputService.mockFocused=nil;begin();services.UserInputService.WindowFocusReleased:Fire()
 check(c.fullAuto,'Full Auto continues in the background until the user stops it')
 app:unload();check(not app.alive and not app.runtime.lock,'unload clears Full Auto and the controller resources')
 for _,object in ipairs({model,nextModel,murderer,murderModel,sheriff,sheriffModel,replacement})do object:Destroy()end
 for person,value in pairs(savedPlayers)do person:SetAttribute('InGame',value)end
 player:SetAttribute('InGame',nil);player:SetAttribute('Alive',nil)
 if oldDrop then oldDrop.Parent=workspace end
end

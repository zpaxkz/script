local Player = game:GetService("Players").LocalPlayer
local Level = game:GetService("Players").LocalPlayer:FindFirstChild("leaderstats"):FindFirstChild("Level")

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/xHeptc/Kavo-UI-Library/main/source.lua"))()
local Window = Library.CreateLib("Luna's GUI | I SUPPORT LGBTQIA+ |", "GrapeTheme")

local ATab = Window:NewTab("Autofarm")
local ASection = ATab:NewSection("Autofarm")

local Enemies = workspace.Enemies:GetDescendants()
local Mobs = {}

for i,v in pairs(Enemies) do
if v:IsA("ObjectValue") and v.Parent.Name == "Enemy" and v.Parent:IsA("Model") and v.Name == "Model" then
    if not table.find(Mobs,tostring(v.Value)) then
        table.insert(Mobs,tostring(v.Value))
    end
end
end

ASection:NewDropdown("Teleport To Mob", "Teleports you to the mob selected once(repeatable)", Mobs, function(CurrentOption)
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
local Enemies = workspace.Enemies:GetDescendants()
   for i,v in next, Enemies do 
      if v.Parent.Name == "Enemy" and v:IsA("BasePart") and v.Name == "EnemyLocation" and tostring(v.Parent.Model.Value) == CurrentOption and v.Parent.InCombat.Value == false and v.Parent:FindFirstChild("EnemyDefeat") ~= true then
         HRP.CFrame = v.CFrame
      end
   end
end)

getgenv().stopautotpmobloop = false

ASection:NewDropdown("Autoteleport To Mob", "Automatically teleports you to the mob selected", Mobs, function(CurrentOption)
spawn(function()
    while not stopautotpmobloop and wait(0.5) do
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
local Enemies = workspace.Enemies:GetDescendants()
        if getgenv().stopautotpmobloop == true then
            break
        end
    local CombatFolder = workspace:FindFirstChild("CombatFolder")
        if CombatFolder == nil then
            for i,v in next, Enemies do 
                if v.Parent.Name == "Enemy" and v:IsA("BasePart") and v.Name == "EnemyLocation" and tostring(v.Parent.Model.Value) == CurrentOption and v.Parent.InCombat.Value == false and v.Parent:FindFirstChild("EnemyDefeat") ~= true then
                    HRP.CFrame = v.CFrame
                    break
                end
            end
        end
    end
end)
end)

ASection:NewButton("Stop AutoMobTP", "Stops automatically teleporting to the mob selected", function()
getgenv().stopautotpmobloop = true
wait(0.4)
getgenv().stopautotpmobloop = false
end)

ASection:NewButton("GodMode", "Activates GodMode", function()
    local Remote = game:GetService("ReplicatedStorage"):FindFirstChild("DamageNew", true)
    local Player = game:GetService("Players").LocalPlayer
    local OldNameCall = nil
OldNameCall = hookmetamethod(game, "__namecall", function(self, ...)
   local Args = {...}
   local Self = Args[1]
       if self == Remote and Args[1] == Player.Character then
           return
       end
   return OldNameCall(self, unpack(Args))
end)
end)

local godModeFb = false
local godModeFbRunning = false

ASection:NewToggle("GodMode (FF/Health)", "Fallback godmode without namecall: ForceField + health loop", function(State)
	godModeFb = State
	if not State or godModeFbRunning then
		return
	end
	godModeFbRunning = true

	task.spawn(function()
		local LocalPlayer = game:GetService("Players").LocalPlayer
		local myForceField = nil

		while godModeFb do
			local Character = LocalPlayer.Character
			local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")

			if Character and Humanoid then
				if not Character:FindFirstChildOfClass("ForceField") then
					myForceField = Instance.new("ForceField")
					myForceField.Parent = Character
				end

				pcall(function()
					Humanoid.MaxHealth = 999999
					Humanoid.Health = 999999
				end)
			end

			task.wait(0.1)
		end

		if myForceField then
			myForceField:Destroy()
		end
		godModeFbRunning = false
	end)
end)

local orb = false

local autoOrbToggleObj = ASection:NewToggle("Auto Orb", "Touch you to orbs automatically", function(State)
	orb = State
	if not State then
		return
	end

	task.spawn(function()
		local LocalPlayer = game:GetService("Players").LocalPlayer

		if not firetouchinterest then
			warn("[Auto Orb] firetouchinterest is not available in this executor - use Auto OrbTP instead")
			return
		end

		-- Fire at most once per orb every 0.05s (previously: a new
		-- RenderStepped connection per frame, firing every frame --
		-- that remote spam is what spiked your ping). 0.25s was too
		-- slow: orbs expired before taking enough hits to die.
		local lastFire = {}
		local firstSeen = {}
		local LOAD_SETTLE_TIME = 0.1 -- delay after an orb's HitBox appears before first touch
		local targetsLogged = false

		-- The part to touch: an orb model's HitBox (Auto OrbTP
		-- teleports to HitBox/Base for the same reason), falling
		-- back to Base/Part/the model itself.
		local function resolveDamageInstance(instance)
			if instance:IsA("BasePart") then
				return instance
			end
			local hitBox = instance:FindFirstChild("HitBox")
			if hitBox then
				return hitBox
			end
			local base = instance:FindFirstChild("Base")
			if base then
				return base
			end
			local part = instance:FindFirstChild("Part")
			if part then
				return part
			end
			return instance
		end

		local function addTarget(targets, seen, instance)
			if not seen[instance] then
				seen[instance] = true
				table.insert(targets, instance)
			end
		end

		while orb do
			local CombatFolder = workspace:FindFirstChild("CombatFolder")
			local MyFolder = CombatFolder and CombatFolder:FindFirstChild(LocalPlayer.Name)
			-- Touch-only: no remote lookup needed
			if CombatFolder then
				local now = os.clock()
				local seen = {}
				local targets = {}

				-- Orbs under your own CombatFolder folder (original behaviour)
				if MyFolder then
					for _, v in ipairs(MyFolder:GetChildren()) do
						addTarget(targets, seen, v)
					end
				end

				-- HealerOrbs under any combatant folder, e.g.
				-- CombatFolder > WhiteSnakeBringer > HealerOrb, in case
				-- that folder isn't named after your username.
				for _, folder in ipairs(CombatFolder:GetChildren()) do
					for _, v in ipairs(folder:GetChildren()) do
						if v.Name == "HealerOrb" then
							addTarget(targets, seen, v)
						end
					end
				end

				if #targets > 0 and not targetsLogged then
					targetsLogged = true
					print("[Auto Orb] Targeting " .. #targets .. " orb(s), first: " .. targets[1]:GetFullName() .. " -> " .. resolveDamageInstance(targets[1]):GetFullName())
				end

				for _, v in ipairs(targets) do
					local hitBox = v:IsA("BasePart") and v or v:FindFirstChild("HitBox")

					-- Wait until the orb has actually loaded: its HitBox
					-- has replicated in, plus LOAD_SETTLE_TIME after that
					-- so its Script/TouchInterest are ready -- firing the
					-- instant the model first appears can miss because
					-- the touch doesn't register yet.
					if hitBox then
						if not firstSeen[v] then
							firstSeen[v] = now
						end

						if now - firstSeen[v] >= LOAD_SETTLE_TIME and now - (lastFire[v] or 0) >= 0.05 then
							lastFire[v] = now

							-- Simulate the touch the HealerOrb Script
							-- listens for on its HitBox. (This executor's
							-- firetouchinterest briefly moves HRP to the
							-- part and back -- accepted trade-off, it works.)
							local Character = LocalPlayer.Character
							local HRP = Character and Character:FindFirstChild("HumanoidRootPart")
							if HRP and firetouchinterest then
								pcall(function()
									firetouchinterest(HRP, hitBox, 0)
								end)
								task.wait(0.02)
								pcall(function()
									firetouchinterest(HRP, hitBox, 1)
								end)
							end
						end
					end
					if not orb then
						break
					end
				end

				local stale = {}
				for v in pairs(lastFire) do
					if not seen[v] then
						table.insert(stale, v)
					end
				end
				for _, v in ipairs(stale) do
					lastFire[v] = nil
				end

				local staleSeen = {}
				for v in pairs(firstSeen) do
					if not seen[v] then
						table.insert(staleSeen, v)
					end
				end
				for _, v in ipairs(staleSeen) do
					firstSeen[v] = nil
				end
			end

			task.wait(0.05)
		end
	end)
end)

local Tp = false

local autoOrbTPToggleObj = ASection:NewToggle("Auto OrbTP", "Teleports you to orbs automatically (portal relic)", function(State)
    Tp = State
task.spawn(function()
    while Tp and wait(0.1) do
	local MyFol
        local CombatFolder = workspace:FindFirstChild("CombatFolder")
        if CombatFolder ~= nil and CombatFolder:FindFirstChild(Player.Name) then
	    local Player = game:GetService("Players").LocalPlayer	
            local Character = Player.Character or Player.CharacterAdded:Wait()
            local HRP = Character:FindFirstChild("HumanoidRootPart")
            MyFol = CombatFolder:FindFirstChild(Player.Name):GetDescendants()
	    if MyFol then
            for i,v in pairs(MyFol) do
                if v:IsA("BasePart") and v.Name == "HitBox" or v.Name == "Base" then
                    HRP.CFrame = v.CFrame
                end
            end
	end
        end
    end
end)
end)

local Acts = false

local spamActsToggleObj = ASection:NewToggle("Spam All Actives", "Spams all Actives", function(State)
Acts = State

while Acts and wait() do
local args = {
[1] = "UseItem",
[2] = 1,
[3] = { ["MouseHit"] = Vector3.new(-46,50,43)}
}

game:GetService("ReplicatedStorage"):WaitForChild("Server"):FireServer(unpack(args))

local args = {
[1] = "UseItem",
[2] = 3,
[3] = { ["MouseHit"] = Vector3.new(-46,50,43)}
} 
game:GetService("ReplicatedStorage"):WaitForChild("Server"):FireServer(unpack(args))
end
end)

local RebirthToggle = false

local rebirthToggleObj = ASection:NewToggle("Autobuy Rebirth when level 400", "Automatically Rebirth", function(State)
RebirthToggle = State

while RebirthToggle and wait(0.1) do
if Level.Value > 399 then
    local args = {
[1] = "UseItem",
[2] = 2,
[3] = { ["MouseHit"] = Vector3.new(-46,50,43)}
} 
game:GetService("ReplicatedStorage"):WaitForChild("Server"):FireServer(unpack(args))
end
end
end)

ASection:NewButton("AntiAFK", "You will not get disconnected for idling", function()
for i,v in pairs(getconnections(game:GetService("Players").LocalPlayer.Idled)) do
   v:Disable()
end
end)

local BTab = Window:NewTab("Fruits/Trees/Pickups")
local BSection = BTab:NewSection("Fruits/Trees/Pickups")

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local Mats = false
local loopRunning = false
local TP_DELAY = 0.15 -- time to wait on each part so the pickup registers

-- Which giver names you've ticked on. Only these get collected.
local selectedGivers = {}
-- Givers that already have a toggle in the UI (prevents duplicates)
local listedGivers = {}
-- Filled in by Load Config (Other tab); applied to toggles created afterwards
local savedConfig = nil
local materialToggleObjs = {} -- [giver key] = toggle object, for config load

-- The list entry for a part is the folder directly under MaterialGivers that
-- contains it (e.g. "Rocky Fruit", "Iron", "Mana Weed"), regardless of the inner
-- part/model names -- those don't reliably match the item you receive.
local function getGiverKey(part)
	local current = part
	while current and current.Parent do
		if current.Parent.Name == "MaterialGivers" then
			return current.Name
		end
		current = current.Parent
	end
	return part.Name
end

-- Types that have their own pickup subfolder inside the type folder.
-- For these, teleport to the pickup parts in that subfolder instead of
-- the Giver part under Model. Add a line here for any other type that
-- follows the same pattern.
local PREFERRED_SUBFOLDERS = {
	["Rocky Fruit"] = "Stones",
	["Sky Cherry"] = "Cherrys",
}

-- The parts to teleport to for one type folder. Rocky Fruit / Sky Cherry
-- use every BasePart under their pickup subfolder (Stones/Cherrys),
-- excluding any part named "Giver", instead of the Giver part under
-- Model; every other type uses its Giver parts as before. If a preferred
-- subfolder is missing entirely, falls back to the Giver parts; if it
-- exists but is empty, there is no pickup to teleport to.
-- Giver parts are BaseParts directly under a child of the type folder
-- (MaterialGivers > <Type> > <Giver container> > <Part>), so if there are
-- none for a type, there is no fruit there to teleport to.
local function getPartsForType(typeFolder, out)
	local subfolderName = PREFERRED_SUBFOLDERS[typeFolder.Name]
	local subfolder = subfolderName and typeFolder:FindFirstChild(subfolderName)

	if subfolder then
		for _, v in pairs(subfolder:GetDescendants()) do
			if v:IsA("BasePart") and v.Name ~= "Giver" then
				table.insert(out, v)
			end
		end
		return
	end

	for _, v in pairs(typeFolder:GetDescendants()) do
		if v:IsA("BasePart") and v.Parent and v.Parent.Parent == typeFolder then
			table.insert(out, v)
		end
	end
end

local function getFruitParts()
	local folder = Workspace:FindFirstChild("MaterialGivers")
	if not folder then
		return {}
	end

	local parts = {}
	for _, typeFolder in pairs(folder:GetChildren()) do
		getPartsForType(typeFolder, parts)
	end
	return parts
end

-- Only fruit parts whose giver name is ticked on
local function getMaterialParts()
	local parts = {}
	for _, v in pairs(getFruitParts()) do
		if selectedGivers[getGiverKey(v)] then
			table.insert(parts, v)
		end
	end
	return parts
end

local function addGiverToggle(key)
	if listedGivers[key] then
		return
	end
	listedGivers[key] = true
	selectedGivers[key] = false

	local toggleObj = BSection:NewToggle(key, "Only collect " .. key, function(State)
		selectedGivers[key] = State
	end)
	materialToggleObjs[key] = toggleObj

	if toggleObj and savedConfig and savedConfig.MaterialGivers and savedConfig.MaterialGivers[key] then
		task.spawn(function()
			toggleObj:UpdateToggle(nil, true)
		end)
	end
end

-- List every type folder directly under MaterialGivers, even if it has
-- no fruit spawned right now, so you can pre-tick it before one appears.
local function buildGiverList()
	local folder = Workspace:FindFirstChild("MaterialGivers")
	if not folder then
		return
	end

	for _, child in pairs(folder:GetChildren()) do
		addGiverToggle(child.Name)
	end
end

local function startGatherLoop()
	if loopRunning then
		return
	end
	loopRunning = true

	task.spawn(function()
		local startCFrame = nil

		while Mats do
			local character = LocalPlayer.Character
			local HRP = character and character:FindFirstChild("HumanoidRootPart")

			if HRP then
				local fruits = getMaterialParts()

				-- Only teleport if there are fruits of the ticked types right
				-- now. With none spawned, do nothing this tick and re-check.
				if #fruits > 0 then
					if not startCFrame then
						startCFrame = HRP.CFrame
					end

					for _, v in pairs(fruits) do
						if not Mats then
							break
						end
						if v.Parent and HRP.Parent then
							HRP.CFrame = v.CFrame
							task.wait(0.1)

							if Mats and v.Parent and firetouchinterest then
								pcall(function()
									firetouchinterest(HRP, v, 0)
								end)
								task.wait(0.05)
								pcall(function()
									firetouchinterest(HRP, v, 1)
								end)
							end

							task.wait(TP_DELAY)
						end
					end
				end
			end

			task.wait(0.1)
		end

		-- Return to where you were when you turn it off
		if startCFrame then
			local character = LocalPlayer.Character
			local HRP = character and character:FindFirstChild("HumanoidRootPart")
			if HRP then
				HRP.CFrame = startCFrame
			end
		end

		loopRunning = false
	end)
end

local gatherFruitsToggleObj = BSection:NewToggle("Gather Fruits", "Automatically gathers all fruits/trees", function(State)
	Mats = State
	if Mats then
		startGatherLoop()
	end
end)

BSection:NewButton("Refresh MaterialGivers List", "Re-scan MaterialGivers and add any new entries", function()
	buildGiverList()
end)

-- Build the list now, and add a toggle automatically when a new giver spawns in
task.spawn(function()
	local folder = Workspace:WaitForChild("MaterialGivers", 15)
	if not folder then
		return
	end

	buildGiverList()

	-- A brand-new type folder gets a toggle even before any fruit spawns in it
	folder.ChildAdded:Connect(function(child)
		addGiverToggle(child.Name)
	end)

	folder.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") and descendant.Parent then
			addGiverToggle(getGiverKey(descendant))
		end
	end)
end)

BSection:NewButton("Teleport To A Blue Star", "Teleports you to a blue star if it exists", function()
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
local WorkspaceD = workspace:GetDescendants()
   for i,v in next, WorkspaceD do 
      if v.Parent.Name == "Models" and v.Name == "BlueStar" and v.Parent.Parent.Parent == workspace then
         HRP.CFrame = v.CFrame
      end
   end
end)

BSection:NewButton("Teleport To A Star", "Teleports you to a star if it exists", function()
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
local WorkspaceD = workspace:GetDescendants()
   for i,v in next, WorkspaceD do 
      if v.Parent.Name == "Models" and v.Name == "Star" and v.Parent.Parent.Parent == workspace then
         HRP.CFrame = v.CFrame
      end
   end
end)

BSection:NewButton("Teleport To Meteorite", "Teleports you to the meteorite", function()
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
if HRP then
    HRP.CFrame = CFrame.new(-427, 232.5, -414)
end
end)

BSection:NewButton("Teleport To A Graveshard Grave", "Teleports you to a Grave if it exists (Mining Pickaxe)", function()
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
local WorkspaceD = workspace:GetDescendants()
   for i,v in next, WorkspaceD do 
      if v.Name == "Hitbox" and v.Parent == workspace then
         HRP.CFrame = v.CFrame
      end
   end
end)


BSection:NewButton("Teleport To A Dragonball", "Teleports you to a dragonball if it exists", function()
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
local WorkspaceD = workspace:GetDescendants()
   for i,v in next, WorkspaceD do 
      if v.Name == "Middle" and v.Parent.Parent == workspace and v.Parent.Name == "DragonBall" then
         HRP.CFrame = v.CFrame
      end
   end
end)

BSection:NewButton("Teleport To A Lily", "Teleports you to a lily if it exists", function()
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
local WorkspaceD = workspace:GetDescendants()
   for i,v in next, WorkspaceD do 
      if v.Name == "Middle" and v.Parent.Parent == workspace and v.Parent.Name == "Lily" then
         HRP.CFrame = v.CFrame
      end
   end
end)

BSection:NewButton("Teleport To A Deathbush/SweetLoveBush", "Teleports you to a Deathbush if it exists", function()
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
local WorkspaceD = workspace:GetDescendants()
   for i,v in next, WorkspaceD do 
      if v.Name == "Middle" and v.Parent.Parent == workspace and v.Parent.Name == "DeathBush" then
         HRP.CFrame = v.CFrame
      end
   end
end)

local CTab = Window:NewTab("Teleport")
local CSection = CTab:NewSection("Teleport")

local ArsenalTab = {}
local Arsenals = workspace:WaitForChild("Arsenals"):GetDescendants()

for i,v in pairs(Arsenals) do
    if v:IsA("BasePart") and v.Parent.Parent.Name == "Arsenals" then
        if not table.find(ArsenalTab,v.Parent.Name) then
            table.insert(ArsenalTab,v.Parent.Name)
        end
    end
end

table.insert(ArsenalTab,"Void")
table.insert(ArsenalTab,"Land Under The Waterfall")
table.sort(ArsenalTab)

CSection:NewDropdown("Teleport To Arsenal", "Teleports you to the selected arsenal", ArsenalTab, function(CurrentOption)
    local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
    if CurrentOption == "Land Under The Waterfall" then
        HRP.CFrame = CFrame.new(-19912,-110,-6258)
    elseif CurrentOption == "Void" then
        HRP.CFrame = CFrame.new(-19396,-73,-4085)
    else
        HRP.CFrame = workspace.Arsenals:FindFirstChild(CurrentOption):FindFirstChild("Base").CFrame
    end
end)

local NPCs = {}
table.insert(NPCs,"Smile (Hyper)")
table.insert(NPCs,"Bottle of ??? (Hunter)")
table.insert(NPCs,"Blind Grillby (Burning Head)")
table.insert(NPCs,"Cursed Altar (Cursed)")
table.insert(NPCs,"Gabriel (Ocean Glider)")
table.insert(NPCs,"Green Light Green Light (Portal)")
table.insert(NPCs,"Gears (Time Grinders)")
table.insert(NPCs,"Mixed Letter (Ghoul)")
table.insert(NPCs,"Holy Cross (Holy)")
table.insert(NPCs,"Bottle (Gravity Boots)")
table.insert(NPCs,"Ancient Paw (Pull)")
table.insert(NPCs,"Noob (Torch)")
table.insert(NPCs,"Broski (Bounty Hunter)")
table.insert(NPCs,"Jeff (Berserk)")
table.insert(NPCs,"Gem (Crystalized)")
table.insert(NPCs,"Avatar of Radismus (Blood Wipe)")


CSection:NewDropdown("Teleport To Chosen Relic NPC", "Teleports you to the chosen Relic NPC", NPCs, function(CurrentOption)
local HRP = game:GetService("Players").LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if CurrentOption == "Bottle of ??? (Hunter)" then HRP.CFrame = CFrame.new(-1040.1, 195.214, -4722.89)
    elseif CurrentOption == "Blind Grillby (Burning Head)" then HRP.CFrame = CFrame.new(156.598, 162.562, -2334.68)
    elseif CurrentOption == "Cursed Altar (Cursed)" then HRP.CFrame = CFrame.new(-201.773, -98.5357, 2893.72)
    elseif CurrentOption == "Gabriel (Ocean Glider)" then HRP.CFrame = CFrame.new(1721.16, 4.14446, -5437.34)
    elseif CurrentOption == "Green Light Green Light (Portal)" then HRP.CFrame = CFrame.new(-529.14,-92.2,2063.35)
    elseif CurrentOption == "Gears (Time Grinders)" then HRP.CFrame = CFrame.new(-1848,203.5,-3941.5)
    elseif CurrentOption == "Mixed Letter (Ghoul)" then HRP.CFrame = CFrame.new(-1092.88, -101, 2155.55)
    elseif CurrentOption == "Holy Cross (Holy)" then HRP.CFrame = CFrame.new(-1275, 493, 67)
    elseif CurrentOption == "Bottle (Gravity Boots)" then HRP.CFrame = CFrame.new(5319.36, 13.2782, -8510.45)
    elseif CurrentOption == "Ancient Paw (Pull)" then HRP.CFrame = CFrame.new(-904, 70, -2592.5)
    elseif CurrentOption == "Noob (Torch)" then HRP.CFrame = CFrame.new(-124.406, 43.0267, -415.472)
    elseif CurrentOption == "Broski (Bounty Hunter)" then HRP.CFrame = CFrame.new(569.595, 194.855, -2082.55)
    elseif CurrentOption == "Jeff (Berserk)" then HRP.CFrame = CFrame.new(311.894, 66.9847, -1380.45)
    elseif CurrentOption == "Gem (Crystalized)" then HRP.CFrame = CFrame.new(681.1, 34.6, -1334.6)
    elseif CurrentOption == "Avatar of Radismus (Blood Wipe)" then HRP.CFrame = CFrame.new(5230.36, 384.857, 1645.1)
    elseif CurrentOption == "Smile (Hyper)" then HRP.CFrame = CFrame.new(-1201, -123, 2573)
    end
end)

local NPCTable = {}
local NPCFol = workspace.QuestNPCs:GetDescendants()
table.insert(NPCTable,"Grani")
table.insert(NPCTable,"King Blubb")

for i,v in pairs(NPCFol) do
if v.Name == "HumanoidRootPart" and v.Parent:IsA("Model") then
if not table.find(NPCTable,v.Parent.Name) then
table.insert(NPCTable,v.Parent.Name)
end
end
end

CSection:NewDropdown("Teleport To QuestNPC (Grani/Blubb too)", "Teleports you to the chosen Quest NPC", NPCTable, function(CurrentOption)
local Player = game:GetService("Players").LocalPlayer 
local Character = Player.Character or Player.CharacterAdded:Wait()
HRP = Player.Character:FindFirstChild("HumanoidRootPart")
if HRP then
	if CurrentOption == "Grani" then
		HRP.CFrame = CFrame.new(6737.32, 144.011, 9794.26)
	elseif CurrentOption == "King Blubb" then
		HRP.CFrame = CFrame.new(-3723.83, 431.422, -5055.45)
	else  HRP.CFrame = workspace.QuestNPCs:FindFirstChild(CurrentOption).HumanoidRootPart.CFrame
	end
end
end)

local StatuesFol = workspace.Statues:GetDescendants()
local StatuesTable = {}

for i,v in pairs(StatuesFol) do
if v.Name == "ProximityPrompt" and v.Parent.Name == "Attachment" then
if not table.find(StatuesTable,v.Parent.Parent.Parent.Name) then
table.insert(StatuesTable,v.Parent.Parent.Parent.Name)
end
end
end

CSection:NewDropdown("Teleport To Class Statue", "Teleports you to the chosen Class Statue", StatuesTable, function(CurrentOption)
local Player = game:GetService("Players").LocalPlayer 
local Character = Player.Character or Player.CharacterAdded:Wait()
HRP = Player.Character:FindFirstChild("HumanoidRootPart")

if HRP then
HRP.CFrame = workspace.Statues:FindFirstChild(CurrentOption):FindFirstChild("ProximityPrompt", true).Parent.Parent.CFrame
end
end)

CSection:NewButton("Teleport To Blackmarket", "Teleports the player to blackmarket", function()
    local BlackMarket = workspace:FindFirstChild("Stalls"):FindFirstChild("Black Market"):GetDescendants()
for i,v in pairs(BlackMarket) do
if v.Name == "Grani" and v.Parent.Parent.Name == "Grani" then
	local HRP = game:GetService("Players").LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
HRP.CFrame = v.CFrame
end
end
end)

CSection:NewButton("Teleport To Vanessa", "Teleports the player to Vanessa(bluemoon fairy)", function()
local fairy = workspace:FindFirstChild("Vanessa")
if fairy ~= nil then
local LocalPlayer = game:GetService("Players").LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HRP = Character:FindFirstChild("HumanoidRootPart")
HRP.CFrame = fairy.HumanoidRootPart.CFrame
end
end)

CSection:NewButton("Teleport To Juliet", "Teleports the player to Juliet(bluemoon fairy)", function()
local fairy = workspace:FindFirstChild("Juliet")
if fairy ~= nil then
local LocalPlayer = game:GetService("Players").LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HRP = Character:FindFirstChild("HumanoidRootPart")
HRP.CFrame = fairy.HumanoidRootPart.CFrame
end
end)

CSection:NewButton("Teleport To Agail", "Teleports the player to Agail(bluemoon fairy)", function()
local fairy = workspace:FindFirstChild("Agail")
if fairy ~= nil then
local LocalPlayer = game:GetService("Players").LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HRP = Character:FindFirstChild("HumanoidRootPart")
HRP.CFrame = fairy.HumanoidRootPart.CFrame
end
end)

CSection:NewButton("Teleport To Harvestia", "Teleports the player to Harvestia", function()
local fairy = workspace:FindFirstChild("Harvestia")
if fairy ~= nil then
local LocalPlayer = game:GetService("Players").LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local HRP = Character:FindFirstChild("HumanoidRootPart")
HRP.CFrame = fairy.HumanoidRootPart.CFrame
end
end)

local Players = game:GetService("Players"):GetChildren()
local onJoinList = {}
local updateList = {}

local LocalPlayer = game:GetService("Players").LocalPlayer

for i,v in pairs(Players) do
    if not table.find(onJoinList,v.Name) and v.Name ~= LocalPlayer.Name then
        table.insert(onJoinList,v.Name)
    end
end

local dropdown = CSection:NewDropdown("Teleport To Player", "Teleports you to the player selected", onJoinList, function(CurrentOption)
local HRP = Player.Character:FindFirstChild("HumanoidRootPart")
local Players = game:GetService("Players"):GetChildren()
   for i,v in next, Players do 
      if v.Name == CurrentOption then
         HRP.CFrame = v.Character:FindFirstChild("HumanoidRootPart").CFrame
      end
   end
end)

CSection:NewButton("Update Playerlist", "Refreshes Playerlist", function()
local Players = game:GetService("Players"):GetChildren()
for i,v in pairs(Players) do
    if not table.find(updateList,tostring(v.Name)) and v.Name ~= LocalPlayer.Name then
        table.insert(updateList,tostring(v.Name))
    end
end
  dropdown:Refresh(updateList)
end)

local DTab = Window:NewTab("Other")
local DSection = DTab:NewSection("Other")

DSection:NewKeybind("Toggle UI Button", "Toggle UI Button", Enum.KeyCode.LeftControl, function()
	Library:ToggleUI()
end)

DSection:NewButton("Infinite Combo ComboSword", "Infinite Combo on any tier of ComboSword", function()
    -- Variable
local Player = game.Players.LocalPlayer
local De = game:GetService("Debris")

-- Function
function InfCombo(Plr)
    local head = Plr:WaitForChild("Head")
    head.DescendantAdded:Connect(function(v)
        if v:IsA("Script") then
            De:AddItem(v,0.5)
        end
    end)
end

-- Connect
player.CharacterAdded:Connect(InfCombo)
InfCombo(Player.Character)
end)

DSection:NewButton("InfiniteYield", "InfiniteYield", function()
    loadstring(game:HttpGet('https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source'))()
end)

DSection:NewButton("Open all Chests", "Opens all the chests", function()
    local ChestsFolder = workspace:FindFirstChild("Chests")
    if not ChestsFolder then
        return
    end

    local LocalPlayer = game:GetService("Players").LocalPlayer
    local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local HRP = Character:FindFirstChild("HumanoidRootPart")
    if not HRP then
        return
    end

    for i, v in pairs(ChestsFolder:GetDescendants()) do
        if v.Name == "TouchInterest" and v.Parent and v.Parent:IsA("BasePart") and v.Parent.Name == "Giver" and v.Parent.Parent and v.Parent.Parent.Parent and v.Parent.Parent.Parent.Name == "Chests" and v.Parent.Parent.Parent:IsA("Folder") then
            HRP.CFrame = v.Parent.CFrame
            task.wait(0.15)
        end
    end
end)

local BlubbToggle = false

local blubbToggleObj = DSection:NewToggle("Autobuy Blubb's Pizza", "Automatically buys blubb's pizza", function(State)
BlubbToggle = State
local args = {
[1] = "Buy5", [2]=workspace:WaitForChild("Stalls"):WaitForChild("Initus Bay"):WaitForChild("Item Shop"):WaitForChild("Shop"):WaitForChild("Blubb Pizza")
}
spawn(function()
while BlubbToggle and wait(0.1) do
local Gold = game:GetService("Players").LocalPlayer:FindFirstChild("leaderstats"):FindFirstChild("Gold")
if Gold.Value > 12500 then
game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("Effected"):FireServer(unpack(args))
end
end
end)
end)

-- Rejoin / auto-execute / config ---------------------------------------------
-- Set this to a raw link to this script (GitHub raw, gist, etc.) for Auto
-- Execute to work: a running loadstring chunk can't read its own source, so
-- the autoexec/queue loader can only fetch it from a URL. Left empty, Auto
-- Execute warns instead of writing anything. (Alternatively, manually put
-- LunaGUI.lua in your executor's autoexec folder.)
local SCRIPT_URL = "https://raw.githubusercontent.com/zpaxkz/script/refs/heads/main/crit.luau"
local CONFIG_FILE = "LunaGUI_Config.json"
local autoExecuteEnabled = false
local autoExecuteToggleObj = nil
local autoLoadEnabled = true
local autoLoadToggleObj = nil

local function buildLoader()
	if SCRIPT_URL == "" then
		return nil
	end
	return string.format("loadstring(game:HttpGet(%q))()", SCRIPT_URL)
end

local function applyLoadedConfig()
	if not savedConfig then
		return
	end

	local function turnOn(toggleObj)
		if toggleObj and toggleObj.UpdateToggle then
			task.spawn(function()
				toggleObj:UpdateToggle(nil, true)
			end)
		end
	end

	autoLoadEnabled = savedConfig.AutoLoad ~= false
	if autoLoadToggleObj then
		task.spawn(function()
			autoLoadToggleObj:UpdateToggle(nil, autoLoadEnabled)
		end)
	end

	if savedConfig.AutoOrb then turnOn(autoOrbToggleObj) end
	if savedConfig.AutoOrbTP then turnOn(autoOrbTPToggleObj) end
	if savedConfig.SpamAllActives then turnOn(spamActsToggleObj) end
	if savedConfig.AutobuyRebirth then turnOn(rebirthToggleObj) end
	if savedConfig.GatherFruits then turnOn(gatherFruitsToggleObj) end
	if savedConfig.AutobuyBlubb then turnOn(blubbToggleObj) end
	if savedConfig.AutoExecute then turnOn(autoExecuteToggleObj) end

	if savedConfig.MaterialGivers then
		for key, state in pairs(savedConfig.MaterialGivers) do
			if state and materialToggleObjs[key] then
				turnOn(materialToggleObjs[key])
			end
		end
	end
end

local function loadConfig()
	if not readfile then
		warn("[Luna GUI] readfile is not available in this executor, cannot load config")
		return false
	end

	local ok, contents = pcall(readfile, CONFIG_FILE)
	if not ok then
		warn("[Luna GUI] No saved config found (" .. CONFIG_FILE .. ")")
		return false
	end

	local decodeOk, decoded = pcall(function()
		return game:GetService("HttpService"):JSONDecode(contents)
	end)
	if not decodeOk or type(decoded) ~= "table" then
		warn("[Luna GUI] Saved config is corrupt, ignoring it")
		return false
	end

	savedConfig = decoded
	applyLoadedConfig()
	print("[Luna GUI] Config loaded")
	return true
end

local function saveConfig()
	if not writefile then
		warn("[Luna GUI] writefile is not available in this executor, cannot save config")
		return
	end

	local config = {
		AutoOrb = orb,
		AutoOrbTP = Tp,
		SpamAllActives = Acts,
		AutobuyRebirth = RebirthToggle,
		GatherFruits = Mats,
		AutobuyBlubb = BlubbToggle,
		AutoExecute = autoExecuteEnabled,
		AutoLoad = autoLoadEnabled,
		MaterialGivers = {},
	}
	for key, state in pairs(selectedGivers) do
		config.MaterialGivers[key] = state
	end

	local ok, err = pcall(function()
		writefile(CONFIG_FILE, game:GetService("HttpService"):JSONEncode(config))
	end)
	if ok then
		print("[Luna GUI] Config saved to " .. CONFIG_FILE)
	else
		warn("[Luna GUI] Config save failed: " .. tostring(err))
	end
end

DSection:NewButton("Server Hop", "Hops to a random different public server", function()
	local TeleportService = game:GetService("TeleportService")
	local LocalPlayer = game:GetService("Players").LocalPlayer

	local ok, err = pcall(function()
		local cursor = nil
		for attempt = 1, 5 do -- try a few pages/servers in case they're full or closing
			local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100" .. (cursor and ("&cursor=" .. cursor) or "")
			local servers = game:GetService("HttpService"):JSONDecode(game:HttpGet(url))

			local candidates = {}
			for _, server in ipairs(servers.data) do
				if server.id ~= game.JobId and server.playing < server.maxPlayers then
					table.insert(candidates, server.id)
				end
			end

			if #candidates > 0 then
				TeleportService:TeleportToPlaceInstance(game.PlaceId, candidates[Random.new():NextInteger(1, #candidates)], LocalPlayer)
				return
			end

			cursor = servers.nextPageCursor
			if not cursor then
				break
			end
		end

		-- No other public server found: fall back to a fresh public server
		TeleportService:TeleportToPlace(game.PlaceId, LocalPlayer)
	end)

	if not ok then
		warn("[Luna GUI] Server hop failed: " .. tostring(err))
		pcall(function()
			TeleportService:TeleportToPlace(game.PlaceId, LocalPlayer)
		end)
	end
end)

DSection:NewButton("Rejoin", "Rejoins the same server (works in private servers)", function()
	local TeleportService = game:GetService("TeleportService")
	local LocalPlayer = game:GetService("Players").LocalPlayer

	-- Private/VIP (reserved) servers can't be rejoined with
	-- TeleportToPlaceInstance + JobId -- that JobId isn't joinable like a
	-- public server's. TeleportToPlayer(LocalPlayer) rejoins the instance
	-- you're currently in, reserved servers included.
	local inPrivateServer = game.PrivateServerId ~= ""

	local ok = pcall(function()
		TeleportService:TeleportToPlayer(LocalPlayer)
	end)

	if not ok then
		ok = pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
		end)
	end

	if not ok then
		if inPrivateServer then
			warn("[Luna GUI] Could not rejoin this private server from the client. Rejoin via the game page > Servers > your private server, or use Server Hop to leave to a public server.")
		else
			pcall(function()
				TeleportService:TeleportToPlace(game.PlaceId, LocalPlayer)
			end)
		end
	end
end)

autoExecuteToggleObj = DSection:NewToggle("Auto Execute", "Writes an autoexec loader and queues this script to run again after teleports/rejoins (needs SCRIPT_URL set in the code)", function(State)
	autoExecuteEnabled = State
	local loader = buildLoader()
	if not loader then
		if State then
			warn("[Luna GUI] Auto Execute: set SCRIPT_URL in the script code to a raw link of LunaGUI.lua first")
		end
		return
	end

	if State then
		if writefile then
			local ok, err = pcall(writefile, "autoexec/LunaGUI.lua", loader)
			if not ok then
				warn("[Luna GUI] Auto Execute: autoexec write failed: " .. tostring(err))
			end
		end
		if queue_on_teleport then
			pcall(queue_on_teleport, loader)
		end
		print("[Luna GUI] Auto Execute on: script will run on inject and after teleports/rejoins")
	else
		if delfile then
			pcall(delfile, "autoexec/LunaGUI.lua")
		end
		print("[Luna GUI] Auto Execute off: autoexec file removed (an already-queued teleport loader may still run once)")
	end
end)

autoLoadToggleObj = DSection:NewToggle("Auto Load", "Automatically load the saved config on startup", function(State)
	autoLoadEnabled = State
end)

DSection:NewButton("Save Config", "Saves toggle + MaterialGiver settings to " .. CONFIG_FILE, function()
	saveConfig()
end)

DSection:NewButton("Load Config", "Loads saved toggle + MaterialGiver settings", function()
	loadConfig()
end)

-- Auto-load a saved config on startup, unless the saved config turned
-- Auto Load off. With it off, savedConfig stays nil so toggles created
-- later don't apply it either -- the Load Config button still can.
local function peekSavedAutoLoad()
	local ok, contents = pcall(readfile, CONFIG_FILE)
	if not ok then
		return true
	end
	local decodeOk, decoded = pcall(function()
		return game:GetService("HttpService"):JSONDecode(contents)
	end)
	if not decodeOk or type(decoded) ~= "table" then
		return true
	end
	return decoded.AutoLoad ~= false
end

local hasConfig = readfile and pcall(readfile, CONFIG_FILE)
if hasConfig then
	autoLoadEnabled = peekSavedAutoLoad()
	if autoLoadEnabled then
		loadConfig()
	elseif autoLoadToggleObj then
		task.spawn(function()
			autoLoadToggleObj:UpdateToggle(nil, false)
		end)
	end
elseif autoLoadToggleObj then
	task.spawn(function()
		autoLoadToggleObj:UpdateToggle(nil, true)
	end)
end

local FTab = Window:NewTab("Stats")
local FSection = FTab:NewSection("Stats")


FSection:NewButton("Auto Damage Stat", "Adds +1 to Damage repeatedly", function()
spawn(function()
while wait() do
	local args = {[1]="Invest",[2]="Damage",[3]=1}

game:GetService("ReplicatedStorage"):WaitForChild("Server"):FireServer(unpack(args))
end
end)
end)

FSection:NewButton("Auto Health Stat", "Adds +1 to Health repeatedly", function()
spawn(function()
while wait() do
	local args = {[1]="Invest",[2]="Health",[3]=1}

game:GetService("ReplicatedStorage"):WaitForChild("Server"):FireServer(unpack(args))
end
end)
end)

FSection:NewButton("Auto Magic Stat", "Adds +1 to Magic repeatedly", function()
spawn(function()
while wait() do
	local args = {[1]="Invest",[2]="Magic",[3]=100}

game:GetService("ReplicatedStorage"):WaitForChild("Server"):FireServer(unpack(args))
end
end)
end)

FSection:NewButton("Auto Mana Stat", "Adds +1 to Mana repeatedly", function()
spawn(function()
while wait() do
	local args = {[1]="Invest",[2]="Mana",[3]=1}

game:GetService("ReplicatedStorage"):WaitForChild("Server"):FireServer(unpack(args))
end
end)
end)

FSection:NewButton("Auto Shield Stat", "Adds +1 to Shield repeatedly", function()
spawn(function()
while wait() do
	local args = {[1]="Invest",[2]="Shield",[3]=1}

game:GetService("ReplicatedStorage"):WaitForChild("Server"):FireServer(unpack(args))
end
end) 
end)

--!strict
-- Klauen: Wesen aufheben, langsam zur eigenen Basis tragen. Der Besitzer wird gewarnt und kann den
-- Dieb mit der Quietsche-Gurke stoppen. Das Wesen wechselt erst den Besitzer, wenn der Dieb in
-- seiner Basis ankommt - und dann in einem einzigen Schritt (CreatureService.transfer).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Creatures = require(Shared.Creatures)
local Net = require(Shared.Net)
local RateLimiter = require(Shared.RateLimiter)

local BaseService = require(script.Parent.BaseService)
local CreatureService = require(script.Parent.CreatureService)
local Guard = require(script.Parent.Guard)
local PlayerDataService = require(script.Parent.PlayerDataService)

type Carry = {
	owner: Player,
	uid: string,
	model: Model,
	started: number,
	name: string,
}

local StealService = {}

local carries: { [Player]: Carry } = {}
local stealLimiter = RateLimiter.new(Config.Steal.Cooldown)
local squeakLimiter = RateLimiter.new(Config.Steal.SqueakCooldown)

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function setSpeed(player: Player, speed: number)
	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.WalkSpeed = speed
	end
end

function StealService.isProtected(owner: Player): boolean
	local untilTime = owner:GetAttribute("ProtectedUntil")
	return type(untilTime) == "number" and untilTime > now()
end

function StealService.isShielded(owner: Player): boolean
	local index = BaseService.getBaseIndex(owner)
	local base = index and BaseService.getBaseModel(index)
	local untilTime = base and base:GetAttribute("ShieldUntil")
	return type(untilTime) == "number" and untilTime > now()
end

local function isBeingCarried(uid: string): boolean
	for _, carry in carries do
		if carry.uid == uid then
			return true
		end
	end
	return false
end

local function sendState(player: Player, info: { [string]: any })
	Net.get("StealState"):FireClient(player, info)
end

-- Bricht einen Klau ab: Wesen springt nach Hause, nichts am Spielstand aendert sich.
local function cancel(thief: Player, reason: string)
	local carry = carries[thief]
	if not carry then
		return
	end
	carries[thief] = nil
	local model = carry.model
	if model.Parent then
		model:SetAttribute("Carried", nil)
		model:SetAttribute("CarrierUserId", nil)
		local home = model:GetAttribute("Home")
		if typeof(home) == "CFrame" then
			model:PivotTo(home)
		end
	end
	if thief.Parent then
		setSpeed(thief, Config.Steal.NormalSpeed)
		sendState(thief, { role = "thief", state = reason, name = carry.name })
	end
	if carry.owner.Parent then
		sendState(carry.owner, { role = "owner", state = reason, name = carry.name, other = thief.DisplayName })
	end
end

local function complete(thief: Player)
	local carry = carries[thief]
	if not carry then
		return
	end
	carries[thief] = nil
	local owner = carry.owner
	if not CreatureService.transfer(owner, thief, carry.uid) then
		-- z. B. Basis inzwischen voll: Wesen geht zurueck
		carries[thief] = carry
		cancel(thief, "failed")
		return
	end
	setSpeed(thief, Config.Steal.NormalSpeed)
	sendState(thief, { role = "thief", state = "done", name = carry.name })
	sendState(owner, { role = "owner", state = "done", name = carry.name, other = thief.DisplayName })
	-- Beide Spielstaende sofort speichern (Besitzer zuerst: im schlimmsten Fall geht eins verloren,
	-- es wird aber nie verdoppelt)
	task.spawn(function()
		PlayerDataService.save(owner, false)
		PlayerDataService.save(thief, false)
	end)
end

local function onStealTriggered(thief: Player, model: Model)
	local uid = model:GetAttribute("Uid")
	local ownerId = model:GetAttribute("OwnerUserId")
	if type(uid) ~= "string" or type(ownerId) ~= "number" or ownerId == thief.UserId then
		return
	end
	local owner = Players:GetPlayerByUserId(ownerId)
	if not owner or not model.Parent then
		return
	end
	if carries[thief] or isBeingCarried(uid) then
		return
	end
	local ownerData = PlayerDataService.get(owner)
	local thiefData = PlayerDataService.get(thief)
	local record = ownerData and ownerData.creatures[uid]
	if not record or not thiefData then
		return
	end
	-- Beide Spielstaende muessen speicherbar sein, sonst koennte ein Wesen verloren gehen
	if not PlayerDataService.canSave(owner) or not PlayerDataService.canSave(thief) then
		Guard.notify(thief, "error.saveOff")
		return
	end
	if StealService.isProtected(owner) then
		Guard.notify(thief, "error.protected")
		return
	end
	if StealService.isShielded(owner) then
		Guard.notify(thief, "error.shield")
		return
	end
	if not BaseService.getBaseIndex(thief) or not CreatureService.freeSlot(thief) then
		Guard.notify(thief, "error.baseFull")
		return
	end
	local position = Guard.rootPosition(thief)
	local root = model.PrimaryPart
	if not position or not root or (root.Position - position).Magnitude > Config.Steal.StartDistance then
		Guard.notify(thief, "error.far")
		return
	end
	if not stealLimiter:check(thief) then
		Guard.notify(thief, "error.slow")
		return
	end

	local kind = Creatures.getKind(record.kind)
	local name = if kind then kind.name else "?"
	carries[thief] = { owner = owner, uid = uid, model = model, started = os.clock(), name = name }
	model:SetAttribute("Carried", true)
	model:SetAttribute("CarrierUserId", thief.UserId)
	setSpeed(thief, Config.Steal.CarrySpeed)
	sendState(thief, { role = "thief", state = "start", name = name })
	sendState(owner, { role = "owner", state = "start", name = name, other = thief.DisplayName })
end

local function onSqueak(owner: Player)
	if not squeakLimiter:check(owner) then
		return
	end
	local ownerPos = Guard.rootPosition(owner)
	if not ownerPos then
		return
	end
	for thief, carry in carries do
		if carry.owner == owner then
			local thiefPos = Guard.rootPosition(thief)
			if thiefPos and (thiefPos - ownerPos).Magnitude <= Config.Steal.SqueakRange then
				Net.get("SqueakFx"):FireAllClients(thief.UserId)
				cancel(thief, "squeaked")
				-- Dieb kurz betaeubt
				setSpeed(thief, 0)
				task.delay(Config.Steal.StunTime, function()
					if thief.Parent and not carries[thief] then
						setSpeed(thief, Config.Steal.NormalSpeed)
					end
				end)
				return
			end
		end
	end
	Guard.notify(owner, "error.far")
end

function StealService.start()
	CreatureService.StealTriggered:Connect(function(thief, model)
		local ok, err = pcall(onStealTriggered, thief, model)
		if not ok then
			warn("[StealService]", err)
		end
	end)
	Guard.connect("Squeak", onSqueak)

	Players.PlayerRemoving:Connect(function(player)
		cancel(player, "failed")
		for thief, carry in carries do
			if carry.owner == player then
				cancel(thief, "failed")
			end
		end
		stealLimiter:forget(player)
		squeakLimiter:forget(player)
	end)

	-- Tragen: Wesen ueber dem Kopf, Ankunft pruefen
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		for thief, carry in carries do
			local character = thief.Character
			local rootPart = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = humanoidOf(thief)
			if
				not rootPart
				or not rootPart:IsA("BasePart")
				or not humanoid
				or humanoid.Health <= 0
				or not carry.model.Parent
			then
				cancel(thief, "failed")
			else
				carry.model:PivotTo(rootPart.CFrame * CFrame.new(0, 4.5, 0))
			end
		end
		accumulator += dt
		if accumulator < 0.15 then
			return
		end
		accumulator = 0
		for thief, carry in carries do
			if os.clock() - carry.started > Config.Steal.MaxCarryTime then
				cancel(thief, "failed")
			else
				local index = BaseService.getBaseIndex(thief)
				local position = Guard.rootPosition(thief)
				if index and position and BaseService.isInsideBase(index, position, -2) then
					complete(thief)
				end
			end
		end
	end)
end

return StealService

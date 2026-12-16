--!strict
-- Feedback: Plopp-Wolke, Kamerawackeln, Sounds. Alles sparsam, damit schwache Handys mitkommen.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared.Assets)

local Effects = {}

local MAX_ACTIVE_PARTS = 60
local activeParts = 0

local folder = Instance.new("Folder")
folder.Name = "LocalEffects"
folder.Parent = Workspace

-- Spielt einen Sound aus Assets.Sounds. Platzhalter (leer) werden still uebersprungen.
function Effects.sound(name: string, volume: number?, pitch: number?)
	local id = Assets.Sounds[name]
	if not id or id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume or 0.6
	sound.PlaybackSpeed = pitch or 1
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 4)
end

-- Kleine Wolke aus bunten Wuerfeln
function Effects.poof(position: Vector3, color: Color3?, amount: number?)
	local count = math.min(amount or 8, MAX_ACTIVE_PARTS - activeParts)
	for _ = 1, count do
		local part = Instance.new("Part")
		part.Size = Vector3.new(0.5, 0.5, 0.5)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = color or Color3.fromHSV(math.random(), 0.7, 1)
		part.CFrame = CFrame.new(position)
		part.Parent = folder
		activeParts += 1
		local direction = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5).Unit
		local target = position + direction * (2 + math.random() * 2.5)
		local tween = TweenService:Create(
			part,
			TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				CFrame = CFrame.new(target)
					* CFrame.Angles(math.random() * 6, math.random() * 6, 0),
				Size = Vector3.new(0.05, 0.05, 0.05),
			}
		)
		tween:Play()
		tween.Completed:Once(function()
			part:Destroy()
			activeParts -= 1
		end)
	end
end

-- Kamerawackeln ueber Humanoid.CameraOffset (stoert die Steuerung nicht)
local shakeToken = 0
function Effects.shake(strength: number, duration: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	shakeToken += 1
	local token = shakeToken
	task.spawn(function()
		local start = os.clock()
		while os.clock() - start < duration and token == shakeToken do
			local fade = 1 - (os.clock() - start) / duration
			humanoid.CameraOffset = Vector3.new(
				(math.random() - 0.5) * strength * fade,
				(math.random() - 0.5) * strength * fade,
				0
			)
			task.wait()
		end
		if token == shakeToken then
			humanoid.CameraOffset = Vector3.zero
		end
	end)
end

return Effects

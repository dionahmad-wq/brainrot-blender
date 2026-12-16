--!strict
-- Kleine Anzeige unter den Muenzen: laufendes Event mit Restzeit oder Zeit bis zum naechsten.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)

local ClientState = require(script.Parent.Parent.ClientState)
local Theme = require(script.Parent.Theme)
local Ui = require(script.Parent.Ui)

local EventHud = {}

function EventHud.init(gui: ScreenGui)
	local label = Ui.label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 104),
		Size = UDim2.fromOffset(280, 26),
		TextColor3 = Theme.Colors.Text,
		Parent = gui,
	})
	local last = 0
	RunService.Heartbeat:Connect(function()
		if os.clock() - last < 0.25 then
			return
		end
		last = os.clock()
		local now = Workspace:GetServerTimeNow()
		local id = Workspace:GetAttribute("EventId")
		local endsAt = Workspace:GetAttribute("EventEndsAt")
		if type(id) == "string" and id ~= "" and type(endsAt) == "number" then
			label.Text = "🎉 " .. ClientState.text("event.short." .. id) .. " " .. Format.time(endsAt - now)
			label.TextColor3 = Color3.fromHSV((os.clock() * 0.5) % 1, 0.6, 1)
		else
			local nextAt = Workspace:GetAttribute("NextEventAt")
			if type(nextAt) == "number" then
				label.Text = ClientState.text("event.next", { time = Format.time(nextAt - now) })
				label.TextColor3 = Theme.Colors.Text
			else
				label.Text = ""
			end
		end
	end)
end

return EventHud

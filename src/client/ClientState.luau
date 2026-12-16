--!strict
-- Was der Client ueber den eigenen Spielstand weiss (nur Anzeige, entscheiden tut der Server).
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Lang = require(Shared.Lang)
local Signal = require(Shared.Signal)

local ClientState = {}

ClientState.data = {} :: { [string]: any }
ClientState.baseIndex = nil :: number?
ClientState.language = Lang.fromLocale(LocalizationService.RobloxLocaleId) :: string

-- Feuert mit dem Feldnamen, z. B. "coins"
ClientState.Changed = Signal.new() :: Signal.Signal<string, any>
ClientState.LanguageChanged = Signal.new() :: Signal.Signal<string>
ClientState.BaseAssigned = Signal.new() :: Signal.Signal<number>

function ClientState.applyPatch(patch: { [string]: any })
	for key, value in patch do
		ClientState.data[key] = value
		ClientState.Changed:Fire(key, value)
	end
	local saved = patch.language
	if type(saved) == "string" and saved ~= ClientState.language then
		ClientState.setLanguage(saved)
	end
end

function ClientState.setLanguage(language: string)
	ClientState.language = language
	ClientState.LanguageChanged:Fire(language)
end

function ClientState.text(key: string, vars: { [string]: any }?): string
	return Lang.get(ClientState.language, key, vars)
end

function ClientState.ingredientName(id: string): string
	return ClientState.text("ing." .. id)
end

return ClientState

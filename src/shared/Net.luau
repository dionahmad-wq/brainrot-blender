--!strict
-- Alle RemoteEvents an einem Ort. Der Server legt sie an, der Client wartet auf sie.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

-- Richtung: C = Client -> Server, S = Server -> Client
Net.Names = {
	"BuyIngredient", -- C: (offerId: number)
	"RequestSync", -- C: () Client ist bereit und will alle Daten
	"State", -- S: (patch: table) Teile des Spielstands
	"Notify", -- S: (key: string, vars: table?, kind: string?) kurze Meldung
	"ConveyorSync", -- S: (offers: {Offer}) alle Angebote
	"ConveyorAdd", -- S: (offer: Offer)
	"ConveyorRemove", -- S: (offerId: number, buyerUserId: number?)
	"Bought", -- S: (ingredientId: string) Feedback fuer den Kaeufer
	"BaseAssigned", -- S: (baseIndex: number)
	"Mix", -- C: (ingredientA: string, ingredientB: string)
	"MixFx", -- S alle: (userId: number, a: string, b: string) Mixer-Show fuer alle
	"MixResult", -- S: (result: table) Enthuellung fuer den Mixer
	"Announce", -- S alle: (key: string, vars: table) grosse Durchsage
	"StealState", -- S: (info: table) Klau-Status fuer Besitzer und Dieb
	"Squeak", -- C: () Quietsche-Gurke gegen den Dieb
	"SqueakFx", -- S alle: (thiefUserId: number) Gurken-Bonk-Effekt
	"Shield", -- C: () Schutzschild einschalten
	"ClaimDaily", -- C: () taegliche Belohnung abholen
	"ClaimBook", -- C: (index: number) Sammelbuch-Meilenstein abholen
	"SetLanguage", -- C: (language: string)
	"TutorialDone", -- C: ()
	"BigMessage", -- S: (key: string, vars: table?) grosse Meldung nur fuer einen Spieler
	"BuySlot", -- C: () Stellplatz mit Muenzen kaufen
	"Rebirth", -- C: ()
}

local FOLDER_NAME = "Remotes"
local cache: { [string]: RemoteEvent } = {}

function Net.setupServer()
	assert(RunService:IsServer(), "Net.setupServer nur auf dem Server")
	local folder: Instance
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	for _, name in Net.Names do
		local remote = folder:FindFirstChild(name)
		if not remote then
			remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
		cache[name] = remote :: RemoteEvent
	end
end

function Net.get(name: string): RemoteEvent
	local cached = cache[name]
	if cached then
		return cached
	end
	assert(table.find(Net.Names, name), "Unbekanntes Remote: " .. name)
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
	local remote = folder:WaitForChild(name) :: RemoteEvent
	cache[name] = remote
	return remote
end

return Net

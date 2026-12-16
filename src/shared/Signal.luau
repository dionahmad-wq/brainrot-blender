--!strict
-- Minimales Signal (wie ein Event) fuer Code, der Aenderungen beobachten will.
local Signal = {}
Signal.__index = Signal

export type Connection = { Disconnect: (self: Connection) -> () }
export type Signal<T...> = {
	Connect: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
}

function Signal.new<T...>(): Signal<T...>
	local self = setmetatable({ _listeners = {} :: { [number]: (T...) -> () }, _nextId = 0 }, Signal)
	return self :: any
end

function Signal:Connect(callback)
	self._nextId += 1
	local id = self._nextId
	self._listeners[id] = callback
	local listeners = self._listeners
	return {
		Disconnect = function()
			listeners[id] = nil
		end,
	}
end

function Signal:Fire(...)
	for _, callback in table.clone(self._listeners) do
		callback(...)
	end
end

return Signal

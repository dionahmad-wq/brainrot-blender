--!strict
-- Minimales Signal (wie ein Event) fuer Code, der Aenderungen beobachten will.

export type Connection = { Disconnect: () -> () }
export type Signal<T...> = {
	Connect: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	local listeners: { [number]: (T...) -> () } = {}
	local nextId = 0
	local signal = {}

	function signal.Connect(_self: Signal<T...>, callback: (T...) -> ()): Connection
		nextId += 1
		local id = nextId
		listeners[id] = callback
		return {
			Disconnect = function()
				listeners[id] = nil
			end,
		}
	end

	function signal.Fire(_self: Signal<T...>, ...: T...)
		for _, callback in table.clone(listeners) do
			callback(...)
		end
	end

	return signal :: any
end

return Signal

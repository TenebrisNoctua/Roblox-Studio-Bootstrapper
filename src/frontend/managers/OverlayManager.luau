const Types = require("@Frontend/Types")

type Scope = Types.Scope

-- Foundation renders popovers, such as a dropdown's menu, on one overlay. Each window has its own, and
-- the one of the window in use is given to Foundation.
local OverlayManager = {}

local overlayProvider: { instance: any?, screen: any? }? = nil
local activeOverlay: any? = nil
local overlays: { any } = {}

--// Local Functions

local function forget(overlay: any)
	local index = table.find(overlays, overlay)
	if index then
		table.remove(overlays, index)
	end
end

--// Module Functions

-- Registers the main window's overlay, the one Foundation was initialized with
function OverlayManager.initialize(provider: { instance: any?, screen: any? }, overlay: any)
	overlayProvider = provider
	activeOverlay = overlay
	table.insert(overlays, overlay)
end

function OverlayManager.isInitialized(): boolean
	return overlayProvider ~= nil
end

-- Foundation renders floating content on this overlay from now on
function OverlayManager.activate(overlay: any)
	if not overlayProvider or activeOverlay == overlay then
		return
	end

	forget(overlay)
	table.insert(overlays, overlay)

	activeOverlay = overlay
	overlayProvider.instance = overlay
	overlayProvider.screen = overlay
end

--[[
	To be called when a window closes: if its overlay was the active one, the
	window used before it has the active one again.
]]
function OverlayManager.release(overlay: any)
	forget(overlay)
	local previous = overlays[#overlays]
	if activeOverlay == overlay and previous then
		OverlayManager.activate(previous)
	end
end

return OverlayManager

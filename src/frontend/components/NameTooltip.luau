local UDim2 = require("@Noctua/udim2")

local Packages = require("@Frontend/Packages")
local Types = require("@Frontend/Types")
local Style = require("@Frontend/Style")
local Fragment = require("@Foundation/Components/Fragment")

local Foundation = Packages.Foundation
local Datatypes = Packages.Datatypes

local Popover = Foundation.Popover
local ThemeProvider = Foundation.ThemeProvider
local View = Foundation.View

local PopoverAlign = Foundation.Enums.PopoverAlign
local PopoverSide = Foundation.Enums.PopoverSide
local Radius = Foundation.Enums.Radius

local unwrap = Foundation.Utility.unwrap

-- Wide enough for the longest names, which go on another line past it
local MAX_WIDTH = 480
local OFFSET = 4

--// Types

type Scope = Types.Scope

export type NameTooltipController = {
	-- Shows the name over the area it's cut off in, or nothing when it fits
	Show: (area: any, name: string) -> (),
	Hide: () -> ()
}

--// Return Constructor

--[[
	A name tooltip wrapper for better visibility.
]]
return function(scope: Scope): (any, NameTooltipController)
	local area = scope:Value(nil :: any)
	local name = scope:Value("")
	local tokens = unwrap(ThemeProvider().Tokens)

	local ruler = Style.Text(scope, name, {
		Name = "NameRuler",
		Size = UDim2.new(),
		AutomaticSize = Datatypes.Enum.AutomaticSize.XY,
		textStyle = { Color3 = Style.TEXT.Color3, Transparency = 1 }
	})

	local tooltip = Popover.Root {
		scope = scope,
		isOpen = scope:Computed(function(use)
			return unwrap(area, use) ~= nil
		end),
		children = Fragment {
			{ Popover.Anchor, { anchorInstance = area } },
			{ Popover.Content, {
				hasArrow = false,
				align = PopoverAlign.Start,
				side = { position = PopoverSide.Top, offset = OFFSET },
				radius = Radius.Small,
				backgroundStyle = tokens.Inverse.Surface.Surface_0,
				selectionGroup = false,
				children = {
					View {
						scope = scope,
						tag = "auto-xy padding-x-medium padding-y-small",
						children = {
							Foundation.Text {
								scope = scope,
								Text = name,
								tag = "auto-xy text-body-small text-wrap text-align-x-left content-inverse-default",
								sizeConstraint = { MaxSize = vector.create(MAX_WIDTH, math.huge, 0) },
							}
						}
					}
				}
			} }
		}
	}

	local function hide()
		area:set(nil)
	end

	return { Ruler = ruler, Tooltip = tooltip }, {
		Show = function(newArea: any, newName: string)
			name:set(newName)
			if unwrap(ruler).AbsoluteSize.x > newArea.AbsoluteSize.x then
				area:set(newArea)
			else
				hide()
			end
		end,
		Hide = hide
	}
end

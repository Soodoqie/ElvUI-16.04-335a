-- Compat335_Widgets.lua: Safe WoW 3.3.5a C++ widget metatable polyfills
-- Adds missing modern methods (:SetShown, :SetColorTexture, :RegisterUnitEvent, :SetAtlas,
-- :SetResizeBounds, :SetGradient, :CreateMaskTexture, :SetFromAlpha/:SetToAlpha/:SetToFinalAlpha,
-- :SetReverseFill, :SetDesaturation, :CreateLine, etc.) once at load time.

local _G = _G
local type, pairs, ipairs, next, select = type, pairs, ipairs, next, select
local getmetatable, setmetatable, rawget, pcall, unpack = getmetatable, setmetatable, rawget, pcall, unpack
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local strlower = string.lower

local Compat = _G.ElvUI_Compat335 or {}
_G.ElvUI_Compat335 = Compat

-------------------------------------------------------------------------------
-- 1. Wrath Atlas -> 3.3.5a Texture Mapping Table
-------------------------------------------------------------------------------
local ATLAS_MAP = {
	-- Role icons
	['roleicon-tiny-tank'] = { file = [[Interface\LFGFrame\UI-LFG-ICON-PORTRAITROLES]], left = 0, right = 19/64, top = 22/64, bottom = 41/64, width = 16, height = 16 },
	['roleicon-tiny-healer'] = { file = [[Interface\LFGFrame\UI-LFG-ICON-PORTRAITROLES]], left = 20/64, right = 39/64, top = 1/64, bottom = 20/64, width = 16, height = 16 },
	['roleicon-tiny-dps'] = { file = [[Interface\LFGFrame\UI-LFG-ICON-PORTRAITROLES]], left = 20/64, right = 39/64, top = 22/64, bottom = 41/64, width = 16, height = 16 },
	['groupfinder-icon-role-large-tank'] = { file = [[Interface\LFGFrame\UI-LFG-ICON-ROLES]], left = 0, right = 0.2617, top = 0.2617, bottom = 0.5234, width = 16, height = 16 },
	['groupfinder-icon-role-large-heal'] = { file = [[Interface\LFGFrame\UI-LFG-ICON-ROLES]], left = 0.2617, right = 0.5234, top = 0, bottom = 0.2617, width = 16, height = 16 },
	['groupfinder-icon-role-large-dps'] = { file = [[Interface\LFGFrame\UI-LFG-ICON-ROLES]], left = 0.2617, right = 0.5234, top = 0.2617, bottom = 0.5234, width = 16, height = 16 },
	-- Quest / Tracking / Mail / Minimap
	['questnormal'] = { file = [[Interface\GossipFrame\AvailableQuestIcon]], width = 16, height = 16 },
	['questturnin'] = { file = [[Interface\GossipFrame\ActiveQuestIcon]], width = 16, height = 16 },
	['questrepeatableturnin'] = { file = [[Interface\GossipFrame\DailyActiveQuestIcon]], width = 16, height = 16 },
	['ui-hud-minimap-mail-up'] = { file = [[Interface\Minimap\Tracking\Mailbox]], width = 16, height = 16 },
	['ui-hud-minimap-mail-reminder'] = { file = [[Interface\Minimap\Tracking\Mailbox]], width = 16, height = 16 },
	['ui-hud-minimap-tracking-up'] = { file = [[Interface\Minimap\Tracking\None]], width = 16, height = 16 },
	['ui-hud-minimap-tracking-down'] = { file = [[Interface\Minimap\Tracking\None]], width = 16, height = 16 },
	-- Ready check / Resurrection / Phase / Summon
	['common-icon-checkmark'] = { file = [[Interface\RaidFrame\ReadyCheck-Ready]], width = 16, height = 16 },
	['common-icon-redx'] = { file = [[Interface\RaidFrame\ReadyCheck-NotReady]], width = 16, height = 16 },
	['raidframe-icon-rez'] = { file = [[Interface\Icons\Spell_Holy_Resurrection]], width = 16, height = 16 },
	['raidframe-icon-summonpending'] = { file = [[Interface\Icons\Spell_Shadow_Twilight]], width = 16, height = 16 },
	['raidframe-icon-summonaccepted'] = { file = [[Interface\RaidFrame\ReadyCheck-Ready]], width = 16, height = 16 },
	['raidframe-icon-summondeclined'] = { file = [[Interface\RaidFrame\ReadyCheck-NotReady]], width = 16, height = 16 },
	-- Search / Close / Arrows
	['common-search-magnifyingglass'] = { file = [[Interface\Common\UI-Searchbox-Icon]], width = 14, height = 14 },
	['common-search-clearbutton'] = { file = [[Interface\Buttons\UI-Panel-MinimizeButton-Up]], width = 14, height = 14 },
	['transmog-icon-revert'] = { file = [[Interface\Buttons\UI-RefreshButton]], width = 16, height = 16 },
	-- Faction icons
	['alliance'] = { file = [[Interface\TargetingFrame\UI-PVP-Alliance]], left = 0.06, right = 0.60, top = 0.06, bottom = 0.60, width = 20, height = 20 },
	['horde'] = { file = [[Interface\TargetingFrame\UI-PVP-Horde]], left = 0.06, right = 0.60, top = 0.06, bottom = 0.60, width = 20, height = 20 },
	['neutral'] = { file = [[Interface\TargetingFrame\UI-PVP-FFA]], left = 0.06, right = 0.60, top = 0.06, bottom = 0.60, width = 20, height = 20 },
	['ui-hud-unitframe-player-pvp-allianceicon'] = { file = [[Interface\TargetingFrame\UI-PVP-Alliance]], left = 0.06, right = 0.60, top = 0.06, bottom = 0.60, width = 20, height = 20 },
	['ui-hud-unitframe-player-pvp-hordeicon'] = { file = [[Interface\TargetingFrame\UI-PVP-Horde]], left = 0.06, right = 0.60, top = 0.06, bottom = 0.60, width = 20, height = 20 },
	['ui-hud-unitframe-player-pvp-ffaicon'] = { file = [[Interface\TargetingFrame\UI-PVP-FFA]], left = 0.06, right = 0.60, top = 0.06, bottom = 0.60, width = 20, height = 20 },
	-- Coins
	['coin-gold'] = { file = [[Interface\MoneyFrame\UI-GoldIcon]], width = 14, height = 14 },
	['coin-silver'] = { file = [[Interface\MoneyFrame\UI-SilverIcon]], width = 14, height = 14 },
	['coin-copper'] = { file = [[Interface\MoneyFrame\UI-CopperIcon]], width = 14, height = 14 },
	-- Bags / Bank / Sorting
	['bags-button-autosort-up'] = { file = [[Interface\Icons\INV_Pet_Broom]], width = 16, height = 16 },
	['bags-junkcoin'] = { file = [[Interface\MoneyFrame\UI-GoldIcon]], width = 14, height = 14 },
	['bags-newitem'] = { file = [[Interface\Buttons\UI-ActionButton-Border]], width = 32, height = 32 },
	-- Threat / Combat / Resting
	['ui-hud-unitframe-player-combatIcon'] = { file = [[Interface\CharacterFrame\UI-StateIcon]], left = 0.5, right = 1, top = 0, bottom = 0.5, width = 16, height = 16 },
	['ui-hud-unitframe-player-rest-flipbook'] = { file = [[Interface\CharacterFrame\UI-StateIcon]], left = 0, right = 0.5, top = 0, bottom = 0.5, width = 16, height = 16 },
}

function Compat.GetAtlasTextureInfo(atlasName)
	if type(atlasName) ~= 'string' then return nil end
	return ATLAS_MAP[strlower(atlasName)]
end

-------------------------------------------------------------------------------
-- 2. RegisterUnitEvent Polyfill (real per-frame unit event filtering!)
-------------------------------------------------------------------------------
local unitEventRegistry = setmetatable({}, { __mode = 'k' })

local function wrapOnEventForUnitFilter(frame)
	local state = unitEventRegistry[frame]
	if not state or state.wrapped then return end
	state.wrapped = true

	local function installWrapper(handler)
		if type(handler) ~= 'function' then
			state.userHandler = nil
			return nil
		end
		state.userHandler = handler
		return function(self, event, arg1, ...)
			local st = unitEventRegistry[self]
			if st then
				local units = st.events[event]
				if units then
					if not (arg1 == units[1] or arg1 == units[2]) then
						return
					end
				end
			end
			return handler(self, event, arg1, ...)
		end
	end

	local origSetScript = frame.SetScript
	local existing = frame:GetScript('OnEvent')
	if existing then
		origSetScript(frame, 'OnEvent', installWrapper(existing))
	end

	-- Intercept future SetScript('OnEvent', fn) on this frame so oUF/ElvUI scripts keep filtering
	if not state.setScriptHooked then
		state.setScriptHooked = true
		frame.SetScript = function(self, scriptType, handler, ...)
			if scriptType == 'OnEvent' and unitEventRegistry[self] then
				return origSetScript(self, scriptType, installWrapper(handler), ...)
			end
			return origSetScript(self, scriptType, handler, ...)
		end
	end
end

local function makePolyfillRegisterUnitEvent(origRegisterEvent)
	return function(self, event, unit1, unit2)
		if not event then return end
		if not unit1 and not unit2 then
			return origRegisterEvent(self, event)
		end
		local state = unitEventRegistry[self]
		if not state then
			state = { events = {} }
			unitEventRegistry[self] = state
		end
		state.events[event] = { unit1, unit2 }
		wrapOnEventForUnitFilter(self)
		return origRegisterEvent(self, event)
	end
end

local function Polyfill_IsEventRegistered(origFn)
	return function(self, event)
		local isReg, u1, u2 = origFn(self, event)
		local state = unitEventRegistry[self]
		if isReg and state and state.events[event] then
			return true, state.events[event][1], state.events[event][2]
		end
		return isReg, u1, u2
	end
end

local function Polyfill_UnregisterEvent(origFn)
	return function(self, event)
		local state = unitEventRegistry[self]
		if state and state.events[event] then
			state.events[event] = nil
		end
		return origFn(self, event)
	end
end

local function Polyfill_UnregisterAllEvents(origFn)
	return function(self)
		local state = unitEventRegistry[self]
		if state then
			for k in pairs(state.events) do
				state.events[k] = nil
			end
		end
		return origFn(self)
	end
end

-------------------------------------------------------------------------------
-- 3. Dummy MaskTexture Proxy (safe for callers calling CreateMaskTexture)
-------------------------------------------------------------------------------
local DummyMaskMT = {
	__index = {
		SetAllPoints = function() end,
		SetPoint = function() end,
		ClearAllPoints = function() end,
		SetSize = function() end,
		SetWidth = function() end,
		SetHeight = function() end,
		SetTexture = function() end,
		SetAtlas = function() end,
		SetTexCoord = function() end,
		SetRotation = function() end,
		Show = function() end,
		Hide = function() end,
		SetShown = function() end,
		IsShown = function() return false end,
		GetObjectType = function() return 'MaskTexture' end,
		IsObjectType = function(_, t) return t == 'MaskTexture' or t == 'Texture' or t == 'Region' end,
		SetParent = function() end,
		GetParent = function(self) return self._parent end,
	},
}

-------------------------------------------------------------------------------
-- 4. Metatable Patcher across all 3.3.5a C++ Widget Types
-------------------------------------------------------------------------------
local function inject(mt, name, fn)
	if mt and rawget(mt, name) == nil then
		mt[name] = fn
	end
end

local function patchRegionMT(mt)
	if not mt then return end
	inject(mt, 'SetShown', function(self, shown)
		if shown then self:Show() else self:Hide() end
	end)
	inject(mt, 'IsForbidden', function() return false end)
	inject(mt, 'SetForbidden', function() end)
	inject(mt, 'SetIgnoreParentAlpha', function() end)
	inject(mt, 'IsIgnoringParentAlpha', function() return false end)
	inject(mt, 'SetIgnoreParentScale', function() end)
	inject(mt, 'IsIgnoringParentScale', function() return false end)
	inject(mt, 'SetMouseClickEnabled', function() end)
	inject(mt, 'IsMouseClickEnabled', function(self) return self.IsMouseEnabled and self:IsMouseEnabled() or false end)
	inject(mt, 'SetMouseMotionEnabled', function() end)
	inject(mt, 'IsMouseMotionEnabled', function(self) return self.IsMouseEnabled and self:IsMouseEnabled() or false end)
	inject(mt, 'SetPropagateMouseClicks', function() end)
	inject(mt, 'SetPropagateMouseMotion', function() end)
	inject(mt, 'GetRect', function(self)
		local left = self.GetLeft and self:GetLeft()
		local bottom = self.GetBottom and self:GetBottom()
		local width = self.GetWidth and self:GetWidth()
		local height = self.GetHeight and self:GetHeight()
		if left and bottom and width and height then
			return left, bottom, width, height
		end
	end)
	inject(mt, 'GetScaledRect', function(self)
		local left, bottom, width, height = self:GetRect()
		if not left then return end
		local scale = (self.GetEffectiveScale and self:GetEffectiveScale()) or 1
		return left * scale, bottom * scale, width * scale, height * scale
	end)
	inject(mt, 'GetEffectiveScale', function(self)
		local p = self.GetParent and self:GetParent()
		if p and p.GetEffectiveScale then
			return p:GetEffectiveScale()
		end
		return 1
	end)
	inject(mt, 'AdjustPointsOffset', function(self, x, y)
		local point, relTo, relPoint, ox, oy = self:GetPoint(1)
		if point then
			self:SetPoint(point, relTo, relPoint, (ox or 0) + (x or 0), (oy or 0) + (y or 0))
		end
	end)
	inject(mt, 'SetScale', function() end)
	inject(mt, 'IsAnchoringRestricted', function() return false end)
	inject(mt, 'GetDebugName', function(self)
		return (self.GetName and self:GetName()) or tostring(self)
	end)
	inject(mt, 'IsMouseMotionFocus', function(self)
		return self.IsMouseOver and self:IsMouseOver() or false
	end)
end

local function patchTextureMT(mt)
	if not mt then return end
	patchRegionMT(mt)
	-- Resolve numeric FileDataIDs (1-arg SetTexture(130939)) while preserving SetTexture(r, g, b, a)
	local origSetTexture = rawget(mt, 'SetTexture')
	if origSetTexture and not mt._compatTexIDWrapped then
		mt._compatTexIDWrapped = true
		mt.SetTexture = function(self, tex, g, b, a, ...)
			if type(tex) == 'number' and g == nil and Compat.ResolveTexture then
				tex = Compat.ResolveTexture(tex)
			end
			return origSetTexture(self, tex, g, b, a, ...)
		end
	end
	inject(mt, 'SetColorTexture', function(self, r, g, b, a)
		return origSetTexture and origSetTexture(self, r or 0, g or 0, b or 0, a ~= nil and a or 1) or self:SetTexture(r or 0, g or 0, b or 0, a ~= nil and a or 1)
	end)
	inject(mt, 'SetAtlas', function(self, atlasName, useAtlasSize)
		local info = Compat.GetAtlasTextureInfo(atlasName)
		if info and info.file then
			self:SetTexture(info.file)
			if info.left then
				self:SetTexCoord(info.left, info.right, info.top, info.bottom)
			else
				self:SetTexCoord(0, 1, 0, 1)
			end
			if useAtlasSize and info.width and info.height then
				self:SetSize(info.width, info.height)
			end
			self._compatAtlas = atlasName
		else
			self._compatAtlas = atlasName
			self:SetTexture(nil)
		end
	end)
	inject(mt, 'GetAtlas', function(self)
		return self._compatAtlas
	end)
	inject(mt, 'SetUseAtlasSize', function() end)
	inject(mt, 'SetDesaturation', function(self, desat)
		if self.SetDesaturated then
			self:SetDesaturated((tonumber(desat) or 0) > 0)
		end
	end)
	inject(mt, 'GetDesaturation', function(self)
		return (self.IsDesaturated and self:IsDesaturated()) and 1 or 0
	end)
	inject(mt, 'SetSnapToPixelGrid', function() end)
	inject(mt, 'IsSnappingToPixelGrid', function() return false end)
	inject(mt, 'SetTexelSnappingBias', function() end)
	inject(mt, 'GetTexelSnappingBias', function() return 0 end)
	inject(mt, 'SetHorizTile', function() end)
	inject(mt, 'SetVertTile', function() end)
	inject(mt, 'SetMask', function() end)
	inject(mt, 'AddMaskTexture', function() end)
	inject(mt, 'RemoveMaskTexture', function() end)
	inject(mt, 'GetNumMaskTextures', function() return 0 end)
	inject(mt, 'SetVertexOffset', function() end)
	inject(mt, 'SetSubLevel', function() end)
	inject(mt, 'GetSubLevel', function() return 0 end)
	-- Region script polyfill for Textures (WoW 3.3.5a Textures lack HookScript/SetScript)
	inject(mt, 'HookScript', function(self, scriptType, handler)
		if type(handler) ~= 'function' then return end
		if scriptType == 'OnShow' and _G.hooksecurefunc then
			_G.hooksecurefunc(self, 'Show', handler)
		elseif scriptType == 'OnHide' and _G.hooksecurefunc then
			_G.hooksecurefunc(self, 'Hide', handler)
		end
	end)
	inject(mt, 'SetScript', function(self, scriptType, handler)
		if type(handler) == 'function' and self.HookScript then
			self:HookScript(scriptType, handler)
		end
	end)
	inject(mt, 'GetScript', function() return nil end)
	inject(mt, 'HasScript', function(_, s) return s == 'OnShow' or s == 'OnHide' end)
	-- Adapt modern SetGradient(orientation, ColorMixin, ColorMixin) -> 3.3.5a SetGradientAlpha
	local origSetGradient = rawget(mt, 'SetGradient')
	if origSetGradient and not mt._compatGradientWrapped then
		mt._compatGradientWrapped = true
		mt.SetGradient = function(self, orientation, minColor, maxColor, ...)
			if type(minColor) == 'table' and type(maxColor) == 'table' then
				local r1, g1, b1, a1 = minColor.r or 1, minColor.g or 1, minColor.b or 1, minColor.a or 1
				local r2, g2, b2, a2 = maxColor.r or 1, maxColor.g or 1, maxColor.b or 1, maxColor.a or 1
				if self.SetGradientAlpha then
					return self:SetGradientAlpha(orientation, r1, g1, b1, a1, r2, g2, b2, a2)
				end
				return origSetGradient(self, orientation, r1, g1, b1, r2, g2, b2)
			end
			return origSetGradient(self, orientation, minColor, maxColor, ...)
		end
	end
end

local function patchFontStringMT(mt)
	if not mt then return end
	patchRegionMT(mt)
	inject(mt, 'SetWordWrap', function() end)
	inject(mt, 'SetIndentedWordWrap', function() end)
	inject(mt, 'GetIndentedWordWrap', function() return false end)
	inject(mt, 'SetMaxLines', function() end)
	inject(mt, 'GetMaxLines', function() return 0 end)
	inject(mt, 'GetUnboundedStringWidth', function(self)
		return self.GetStringWidth and self:GetStringWidth() or 0
	end)
	inject(mt, 'SetTextScale', function() end)
	inject(mt, 'GetTextScale', function() return 1 end)
	inject(mt, 'GetFontObjectForAlphabet', function(self) return self end)
	inject(mt, 'SetVertexColor', function(self, r, g, b, a)
		if self.SetTextColor then return self:SetTextColor(r, g, b, a) end
	end)
end

local function patchFrameMT(mt)
	if not mt then return end
	patchRegionMT(mt)

	if rawget(mt, 'RegisterUnitEvent') == nil then
		local origReg = rawget(mt, 'RegisterEvent')
		if origReg then
			mt.RegisterUnitEvent = makePolyfillRegisterUnitEvent(origReg)
			mt.RegisterEvent = function(self, event, ...)
				local state = unitEventRegistry[self]
				if state and event and state.events[event] then
					state.events[event] = nil
				end
				return origReg(self, event, ...)
			end
		end
		local origIsReg = rawget(mt, 'IsEventRegistered')
		if origIsReg then mt.IsEventRegistered = Polyfill_IsEventRegistered(origIsReg) end
		local origUnreg = rawget(mt, 'UnregisterEvent')
		if origUnreg then mt.UnregisterEvent = Polyfill_UnregisterEvent(origUnreg) end
		local origUnregAll = rawget(mt, 'UnregisterAllEvents')
		if origUnregAll then mt.UnregisterAllEvents = Polyfill_UnregisterAllEvents(origUnregAll) end
	end

	inject(mt, 'SetResizeBounds', function(self, minW, minH, maxW, maxH)
		if minW and minH and self.SetMinResize then
			self:SetMinResize(minW, minH)
		end
		if maxW and maxH and self.SetMaxResize then
			self:SetMaxResize(maxW, maxH)
		end
	end)
	inject(mt, 'GetResizeBounds', function(self)
		local minW, minH = self.GetMinResize and self:GetMinResize() or 0, 0
		local maxW, maxH = self.GetMaxResize and self:GetMaxResize() or 0, 0
		return minW, minH, maxW, maxH
	end)
	inject(mt, 'CreateMaskTexture', function(self)
		return setmetatable({ _parent = self }, DummyMaskMT)
	end)
	inject(mt, 'CreateLine', function(self, name, drawLayer, template, subLevel)
		local tex = self:CreateTexture(name, drawLayer or 'ARTWORK', template)
		tex._thickness = 1
		tex.SetThickness = function(line, px)
			line._thickness = px or 1
			line:SetHeight(line._thickness)
		end
		tex.GetThickness = function(line) return line._thickness or 1 end
		tex.SetStartPoint = function(line, point, relTo, ox, oy)
			line:SetPoint(point or 'LEFT', relTo or self, point or 'LEFT', ox or 0, oy or 0)
		end
		tex.SetEndPoint = function(line, point, relTo, ox, oy)
			line:SetPoint(point or 'RIGHT', relTo or self, point or 'RIGHT', ox or 0, oy or 0)
		end
		return tex
	end)
	inject(mt, 'SetClipsChildren', function() end)
	inject(mt, 'DoesClipChildren', function() return false end)
	inject(mt, 'SetFixedFrameStrata', function() end)
	inject(mt, 'HasFixedFrameStrata', function() return false end)
	inject(mt, 'SetFixedFrameLevel', function() end)
	inject(mt, 'HasFixedFrameLevel', function() return false end)
	inject(mt, 'SetPropagateKeyboardInput', function() end)
	inject(mt, 'GetPropagateKeyboardInput', function() return true end)
	inject(mt, 'SetHyperlinksEnabled', function() end)
	inject(mt, 'GetHyperlinksEnabled', function() return false end)
	inject(mt, 'SetPassThroughButtons', function() end)
	inject(mt, 'SetHyperlinkPropagate', function() end)
	inject(mt, 'ApplyBackdrop', function(self)
		if self.backdropInfo and self.SetBackdrop then
			self:SetBackdrop(self.backdropInfo)
		end
	end)
	inject(mt, 'ClearBackdrop', function(self)
		self.backdropInfo = nil
		if self.SetBackdrop then self:SetBackdrop(nil) end
	end)
	inject(mt, 'OnBackdropLoaded', function(self)
		if self.backdropInfo and self.SetBackdrop then
			self:SetBackdrop(self.backdropInfo)
		end
	end)
	inject(mt, 'HasBackdropInfo', function(self, info) return self.backdropInfo == info end)
	inject(mt, 'SetBorderBlendMode', function() end)
	inject(mt, 'SetToDefaults', function() end)
	inject(mt, 'IsAnchoringRestricted', function() return false end)
	inject(mt, 'SetDontSavePosition', function() end)
	inject(mt, 'SetFlattensRenderLayers', function() end)
	inject(mt, 'GetFlattensRenderLayers', function() return false end)
	inject(mt, 'SetEnabled', function(self, enabled)
		if enabled then
			if self.Enable then self:Enable() end
		else
			if self.Disable then self:Disable() end
		end
	end)
	inject(mt, 'SetCamDistanceScale', function() end)
	inject(mt, 'SetModelAlpha', function(self, a)
		if self.SetAlpha then self:SetAlpha(a) end
	end)
	inject(mt, 'GetModelAlpha', function(self)
		return self.GetAlpha and self:GetAlpha() or 1
	end)
	inject(mt, 'SetNormalAtlas', function(self, atlas)
		local tex = self.GetNormalTexture and self:GetNormalTexture()
		if tex and tex.SetAtlas then tex:SetAtlas(atlas) end
	end)
	inject(mt, 'SetPushedAtlas', function(self, atlas)
		local tex = self.GetPushedTexture and self:GetPushedTexture()
		if tex and tex.SetAtlas then tex:SetAtlas(atlas) end
	end)
	inject(mt, 'SetHighlightAtlas', function(self, atlas)
		local tex = self.GetHighlightTexture and self:GetHighlightTexture()
		if tex and tex.SetAtlas then tex:SetAtlas(atlas) end
	end)
	inject(mt, 'SetPortraitZoom', function() end)
	inject(mt, 'SetKeepModelOnHide', function() end)
	inject(mt, 'SetPaused', function() end)
	inject(mt, 'SetCustomCamera', function() end)
	inject(mt, 'SetAnimation', function(self, anim)
		if self.SetSequence then self:SetSequence(anim or 0) end
	end)
	inject(mt, 'SetMotionScriptsWhileDisabled', function() end)
	inject(mt, 'GetMotionScriptsWhileDisabled', function() return false end)
	inject(mt, 'ClearAttribute', function(self, name)
		if self.SetAttribute then self:SetAttribute(name, nil) end
	end)
	inject(mt, 'SetObeyStepOnDrag', function() end)
	inject(mt, 'GetObeyStepOnDrag', function() return false end)
	-- Resolve numeric FileDataIDs passed to Button:Set*Texture or Frame:SetBackdrop
	for _, fnName in ipairs({ 'SetNormalTexture', 'SetPushedTexture', 'SetHighlightTexture', 'SetDisabledTexture', 'SetCheckedTexture' }) do
		local origFn = rawget(mt, fnName)
		if origFn and not mt['_compat_' .. fnName] then
			mt['_compat_' .. fnName] = true
			mt[fnName] = function(self, tex, ...)
				if type(tex) == 'number' and Compat.ResolveTexture then
					tex = Compat.ResolveTexture(tex)
				end
				return origFn(self, tex, ...)
			end
		end
	end
	local origSetBackdrop = rawget(mt, 'SetBackdrop')
	if origSetBackdrop and not mt._compatBDWrapped then
		mt._compatBDWrapped = true
		mt.SetBackdrop = function(self, bd, ...)
			if type(bd) == 'table' and Compat.ResolveTexture then
				if type(bd.bgFile) == 'number' then bd.bgFile = Compat.ResolveTexture(bd.bgFile) end
				if type(bd.edgeFile) == 'number' then bd.edgeFile = Compat.ResolveTexture(bd.edgeFile) end
			end
			return origSetBackdrop(self, bd, ...)
		end
	end
end

local function patchStatusBarMT(mt)
	if not mt then return end
	patchFrameMT(mt)
	inject(mt, 'SetReverseFill', function(self, rev)
		self._compatReverseFill = rev and true or false
	end)
	inject(mt, 'GetReverseFill', function(self)
		return self._compatReverseFill == true
	end)
	inject(mt, 'SetFillStyle', function(self, style)
		self._compatFillStyle = style
		if style == 'REVERSE' then
			self._compatReverseFill = true
		elseif style == 'STANDARD' then
			self._compatReverseFill = false
		end
	end)
	inject(mt, 'GetFillStyle', function(self)
		return self._compatFillStyle or 'STANDARD'
	end)
	inject(mt, 'SetStatusBarDesaturated', function(self, desat)
		local tex = self.GetStatusBarTexture and self:GetStatusBarTexture()
		if tex and tex.SetDesaturated then
			tex:SetDesaturated(desat and true or false)
		end
	end)
	inject(mt, 'SetStatusBarDesaturation', function(self, desat)
		local tex = self.GetStatusBarTexture and self:GetStatusBarTexture()
		if tex and tex.SetDesaturated then
			tex:SetDesaturated((tonumber(desat) or 0) > 0)
		end
	end)
	inject(mt, 'GetRotatesTexture', function(self)
		return self._compatRotatesTexture == true
	end)
	local origSetRot = rawget(mt, 'SetRotatesTexture')
	if origSetRot and not mt._compatRotWrapped then
		mt._compatRotWrapped = true
		mt.SetRotatesTexture = function(self, rot)
			self._compatRotatesTexture = rot and true or false
			return origSetRot(self, rot)
		end
	end
end

local function patchCooldownMT(mt)
	if not mt then return end
	patchFrameMT(mt)
	inject(mt, 'SetHideCountdownNumbers', function(self, hide)
		self.noCooldownCount = hide and true or nil
	end)
	inject(mt, 'SetCountdownAbbrevThreshold', function() end)
	inject(mt, 'SetMinimumCountdownDuration', function() end)
	inject(mt, 'SetCountdownFormatter', function() end)
	inject(mt, 'SetCountdownFont', function() end)
	inject(mt, 'SetDrawEdge', function() end)
	inject(mt, 'SetDrawBling', function() end)
	inject(mt, 'SetDrawSwipe', function() end)
	inject(mt, 'SetSwipeColor', function() end)
	inject(mt, 'SetSwipeTexture', function() end)
	inject(mt, 'SetEdgeTexture', function() end)
	inject(mt, 'SetEdgeColor', function() end)
	inject(mt, 'SetBlingTexture', function() end)
	inject(mt, 'GetCooldownTimes', function(self)
		return (self._compatCDStart or 0) * 1000, (self._compatCDDur or 0) * 1000
	end)
	inject(mt, 'GetCooldownDuration', function(self)
		return (self._compatCDDur or 0) * 1000
	end)
	inject(mt, 'Clear', function(self)
		self._compatCDStart = 0
		self._compatCDDur = 0
		if self.SetCooldown then
			self:SetCooldown(0, 0)
		end
	end)
	inject(mt, 'SetCooldownFromDurationObject', function(self, durObj)
		if type(durObj) == 'table' and durObj.start and durObj.duration and self.SetCooldown then
			self:SetCooldown(durObj.start, durObj.duration)
		end
	end)
	-- Track SetCooldown values so GetCooldownTimes works
	local origSetCD = rawget(mt, 'SetCooldown')
	if origSetCD and not mt._compatCDWrapped then
		mt._compatCDWrapped = true
		mt.SetCooldown = function(self, start, duration, ...)
			self._compatCDStart = start or 0
			self._compatCDDur = duration or 0
			return origSetCD(self, start, duration, ...)
		end
	end
end

local function patchAnimationMT(groupMT, alphaMT)
	if groupMT then
		inject(groupMT, 'SetToFinalAlpha', function(self, enabled)
			self._compatToFinalAlpha = enabled and true or false
		end)
		inject(groupMT, 'IsSetToFinalAlpha', function(self)
			return self._compatToFinalAlpha == true
		end)
	end
	if alphaMT then
		local function syncChange(self)
			local fromA = self._compatFromAlpha
			local toA = self._compatToAlpha
			if fromA ~= nil and toA ~= nil and self.SetChange then
				self:SetChange(toA - fromA)
			end
		end
		local function ensureAlphaHooks(self)
			if self._compatAlphaHooked then return end
			self._compatAlphaHooked = true
			local group = self.GetParent and self:GetParent()
			if group and group.HookScript then
				group:HookScript('OnPlay', function()
					local target = self.GetRegionParent and self:GetRegionParent() or (group.GetParent and group:GetParent())
					if target and target.SetAlpha and self._compatFromAlpha ~= nil then
						target:SetAlpha(self._compatFromAlpha)
					end
				end)
				group:HookScript('OnFinished', function()
					if group._compatToFinalAlpha and self._compatToAlpha ~= nil then
						local target = self.GetRegionParent and self:GetRegionParent() or (group.GetParent and group:GetParent())
						if target and target.SetAlpha then
							target:SetAlpha(self._compatToAlpha)
						end
					end
				end)
			end
		end
		inject(alphaMT, 'SetFromAlpha', function(self, a)
			self._compatFromAlpha = a
			syncChange(self)
			ensureAlphaHooks(self)
		end)
		inject(alphaMT, 'GetFromAlpha', function(self)
			return self._compatFromAlpha or 0
		end)
		inject(alphaMT, 'SetToAlpha', function(self, a)
			self._compatToAlpha = a
			syncChange(self)
			ensureAlphaHooks(self)
		end)
		inject(alphaMT, 'GetToAlpha', function(self)
			return self._compatToAlpha or 1
		end)
	end
end

-- Instantiate one lightweight probe of each 3.3.5a widget type and patch its shared metatable
do
	local CreateFrame = _G.CreateFrame
	if type(CreateFrame) == 'function' then
		local seen = {}
		local function mtOf(obj)
			if not obj then return nil end
			local mt = getmetatable(obj)
			local idx = mt and mt.__index
			if type(idx) == 'table' and not seen[idx] then
				seen[idx] = true
				return idx
			end
			return nil
		end

		local probeFrame = CreateFrame('Frame')
		local frameMT = mtOf(probeFrame)
		patchFrameMT(frameMT)

		local probeTex = probeFrame:CreateTexture()
		patchTextureMT(mtOf(probeTex))

		local probeFS = probeFrame:CreateFontString()
		patchFontStringMT(mtOf(probeFS))

		if _G.GameFontNormal then
			local fontMT = mtOf(_G.GameFontNormal)
			if fontMT then
				inject(fontMT, 'GetFontObjectForAlphabet', function(self) return self end)
			end
		end
		if _G.CreateFont then
			local probeFont = _G.CreateFont('ElvUI_Compat335_ProbeFont')
			local fontMT = mtOf(probeFont)
			if fontMT then
				inject(fontMT, 'GetFontObjectForAlphabet', function(self) return self end)
			end
		end

		if probeFrame.CreateAnimationGroup then
			local probeGroup = probeFrame:CreateAnimationGroup()
			local groupMT = mtOf(probeGroup)
			local probeAlpha = probeGroup and probeGroup.CreateAnimation and probeGroup:CreateAnimation('Alpha')
			local alphaMT = mtOf(probeAlpha)
			patchAnimationMT(groupMT, alphaMT)
			if alphaMT then
				inject(alphaMT, 'SetStartDelay', function() end)
				inject(alphaMT, 'SetEndDelay', function() end)
			end
			for _, animType in ipairs({ 'Scale', 'Translation', 'Rotation', 'Animation' }) do
				local okA, probeA = pcall(probeGroup.CreateAnimation, probeGroup, animType)
				local aMT = okA and mtOf(probeA)
				if aMT then
					inject(aMT, 'SetStartDelay', function() end)
					inject(aMT, 'SetEndDelay', function() end)
				end
			end
		end

		local frameTypes = {
			'Button', 'CheckButton', 'Slider', 'EditBox',
			'ScrollingMessageFrame', 'ScrollFrame', 'MessageFrame',
			'Model', 'PlayerModel', 'DressUpModel', 'TabardModel',
			'SimpleHTML', 'ColorSelect', 'GameTooltip',
		}
		for _, ftype in ipairs(frameTypes) do
			local ok, obj = pcall(CreateFrame, ftype)
			if ok and obj then
				patchFrameMT(mtOf(obj))
				obj:Hide()
			end
		end

		local okSB, probeSB = pcall(CreateFrame, 'StatusBar')
		if okSB and probeSB then
			patchStatusBarMT(mtOf(probeSB))
			probeSB:Hide()
		end

		local okCD, probeCD = pcall(CreateFrame, 'Cooldown')
		if okCD and probeCD then
			patchCooldownMT(mtOf(probeCD))
			probeCD:Hide()
		end

		if _G.Minimap then
			patchFrameMT(mtOf(_G.Minimap))
		end

		probeFrame:Hide()
	end
end

-------------------------------------------------------------------------------
-- 5. Global Widget/UI Helper Shims
-------------------------------------------------------------------------------
if not _G.GetMouseFoci then
	local GetMouseFocus = _G.GetMouseFocus
	function _G.GetMouseFoci()
		local f = GetMouseFocus and GetMouseFocus()
		if f then return { f } end
		return {}
	end
end

if not _G.CreateFontFamily then
	local CreateFont = _G.CreateFont
	function _G.CreateFontFamily(name, members)
		local fontObj = _G[name] or (CreateFont and CreateFont(name))
		if fontObj and type(members) == 'table' and members[1] and members[1].fontObject then
			local base = members[1].fontObject
			if type(base) == 'string' then base = _G[base] end
			if base and fontObj.CopyFontObject then
				pcall(fontObj.CopyFontObject, fontObj, base)
			end
		end
		return fontObj
	end
end

if not _G.LoadAddOnWithErrorHandling then
	local LoadAddOn = _G.LoadAddOn
	function _G.LoadAddOnWithErrorHandling(addon)
		if not LoadAddOn then return false, 'MISSING' end
		local ok, loaded, reason = pcall(LoadAddOn, addon)
		if not ok then return false, loaded end
		return loaded, reason
	end
end

if not _G.UIParentLoadAddOn then
	_G.UIParentLoadAddOn = _G.LoadAddOn
end

-------------------------------------------------------------------------------
-- 6. Object / Frame / Texture / FontString Pool Shims (used by LibCustomGlow & ElvUI)
-------------------------------------------------------------------------------
do
	local PoolMT = {
		__index = {
			Acquire = function(self)
				local obj = table.remove(self.inactiveObjects)
				local isNew = false
				if not obj then
					obj = self.creationFunc(self)
					isNew = true
				end
				self.activeObjects[obj] = true
				self.numActiveObjects = self.numActiveObjects + 1
				return obj, isNew
			end,
			Release = function(self, obj)
				if not obj or not self.activeObjects[obj] then return false end
				self.activeObjects[obj] = nil
				self.numActiveObjects = self.numActiveObjects - 1
				if self.resetterFunc then
					self.resetterFunc(self, obj)
				elseif obj.Hide then
					obj:Hide()
					if obj.ClearAllPoints then obj:ClearAllPoints() end
				end
				table.insert(self.inactiveObjects, obj)
				return true
			end,
			ReleaseAll = function(self)
				for obj in pairs(self.activeObjects) do
					self:Release(obj)
				end
			end,
			EnumerateActive = function(self)
				return pairs(self.activeObjects)
			end,
			GetNextActive = function(self, current)
				return next(self.activeObjects, current)
			end,
			GetNumActive = function(self)
				return self.numActiveObjects
			end,
			IsActive = function(self, obj)
				return self.activeObjects[obj] == true
			end,
		},
	}

	local function createPool(creationFunc, resetterFunc)
		return setmetatable({
			creationFunc = creationFunc,
			resetterFunc = resetterFunc,
			activeObjects = {},
			inactiveObjects = {},
			numActiveObjects = 0,
		}, PoolMT)
	end

	if not _G.CreateObjectPool then
		_G.CreateObjectPool = createPool
	end

	if not _G.CreateFramePool then
		function _G.CreateFramePool(frameType, parent, frameTemplate, resetterFunc)
			return createPool(function()
				return _G.CreateFrame(frameType or 'Frame', nil, parent, frameTemplate)
			end, resetterFunc or function(_, f)
				f:Hide()
				f:ClearAllPoints()
			end)
		end
	end

	if not _G.CreateTexturePool then
		function _G.CreateTexturePool(parent, layer, subLayer, textureTemplate, resetterFunc)
			return createPool(function()
				return parent:CreateTexture(nil, layer or 'ARTWORK', textureTemplate, subLayer)
			end, resetterFunc or function(_, tex)
				tex:Hide()
				tex:ClearAllPoints()
			end)
		end
	end

	if not _G.CreateFontStringPool then
		function _G.CreateFontStringPool(parent, layer, subLayer, fontTemplate, resetterFunc)
			return createPool(function()
				return parent:CreateFontString(nil, layer or 'ARTWORK', fontTemplate)
			end, resetterFunc or function(_, fs)
				fs:Hide()
				fs:ClearAllPoints()
			end)
		end
	end
end

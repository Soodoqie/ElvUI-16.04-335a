-- Nameplates_335a.lua: Native WoW 3.3.5a WorldFrame Nameplate Skinner for ElvUI 16.04
-- WoW 3.3.5a lacks C_NamePlate and NAME_PLATE_UNIT_ADDED; this module skins Blizzard's
-- anonymous WorldFrame nameplate children in ElvUI 16.04's exact flat pixel visual style.

local E, L, V, P, G = unpack(ElvUI)
if not _G.ElvUI_Compat335 then return end

local NP = E:GetModule('NamePlates')
local LSM = E.Libs.LSM

local _G = _G
local select, pairs, unpack = select, pairs, unpack
local strfind, abs = string.find, math.abs
local CreateFrame = CreateFrame
local WorldFrame = WorldFrame
local UnitExists = UnitExists
local UnitName = UnitName

local skinnedPlates = {}
local lastNumChildren = -1

local function isBlizzardNameplate(frame)
	if not frame or skinnedPlates[frame] then return false end
	if frame.GetName and frame:GetName() then return false end
	local overlay = select(2, frame:GetRegions())
	if overlay and overlay.GetObjectType and overlay:GetObjectType() == 'Texture' then
		local tex = overlay:GetTexture()
		if type(tex) == 'string' and strfind(tex, 'Nameplate%-Border', 1, false) then
			return true
		end
	end
	return false
end

local function updatePlateAppearance(plate)
	local db = NP.db
	if not db then return end

	local hb = plate._elvHB
	local cb = plate._elvCB
	local statusTex = LSM:Fetch('statusbar', db.statusbar or 'ElvUI Norm')
	local font = LSM:Fetch('font', db.font or E.db.general.font)
	local fontSize = db.fontSize or 11
	local fontOutline = db.fontOutline or 'OUTLINE'

	if hb then
		hb:SetStatusBarTexture(statusTex)
		if hb._elvBG then
			hb._elvBG:SetTexture(statusTex)
		end
	end
	if cb then
		cb:SetStatusBarTexture(statusTex)
	end
	if plate._elvName then
		plate._elvName:FontTemplate(font, fontSize, fontOutline)
	end
	if plate._elvLevel then
		plate._elvLevel:FontTemplate(font, fontSize, fontOutline)
	end
end

local function onPlateShow(plate)
	local hb = plate._elvHB
	if hb and plate._elvName then
		plate._elvName:ClearAllPoints()
		plate._elvName:SetPoint('BOTTOMLEFT', hb, 'TOPLEFT', 0, 3)
		plate._elvName:SetPoint('BOTTOMRIGHT', hb, 'TOPRIGHT', -22, 3)
		plate._elvName:SetJustifyH('LEFT')
	end
	if hb and plate._elvLevel then
		plate._elvLevel:ClearAllPoints()
		plate._elvLevel:SetPoint('BOTTOMRIGHT', hb, 'TOPRIGHT', 0, 3)
		plate._elvLevel:SetJustifyH('RIGHT')
	end
	if hb and plate._elvRaidIcon then
		plate._elvRaidIcon:ClearAllPoints()
		plate._elvRaidIcon:SetPoint('RIGHT', hb, 'LEFT', -6, 0)
		plate._elvRaidIcon:SetSize(20, 20)
	end
end

local function onPlateUpdate(plate, elapsed)
	plate._elvTick = (plate._elvTick or 0) + elapsed
	if plate._elvTick < 0.08 then return end
	plate._elvTick = 0

	local hb = plate._elvHB
	if not hb or not hb._elvBorder then return end

	local isTarget = UnitExists('target') and (plate:GetAlpha() == 1) and plate._elvName and (plate._elvName:GetText() == UnitName('target'))
	if isTarget then
		local r, g, b = unpack(E.media.rgbvaluecolor)
		hb._elvBorder:SetBackdropBorderColor(r, g, b, 1)
	else
		local r, g, b = unpack(E.media.bordercolor)
		hb._elvBorder:SetBackdropBorderColor(r, g, b, 1)
	end
end

local function skinPlate(plate)
	skinnedPlates[plate] = true

	local healthBar, castBar = plate:GetChildren()
	local threatGlow, healthBorder, castBorder, castNoInterrupt, spellIcon, highlight, nameText, levelText, bossIcon, raidIcon, eliteIcon = plate:GetRegions()

	if threatGlow then threatGlow:SetTexCoord(0, 0, 0, 0) end
	if healthBorder then healthBorder:SetTexCoord(0, 0, 0, 0) end
	if castBorder then castBorder:SetTexCoord(0, 0, 0, 0) end
	if castNoInterrupt then castNoInterrupt:SetTexCoord(0, 0, 0, 0) end
	if highlight then highlight:SetTexture(nil) end
	if eliteIcon then eliteIcon:SetTexCoord(0, 0, 0, 0) end

	plate._elvHB = healthBar
	plate._elvCB = castBar
	plate._elvName = nameText
	plate._elvLevel = levelText
	plate._elvRaidIcon = raidIcon

	if healthBar then
		local border = CreateFrame('Frame', nil, healthBar)
		border:SetFrameLevel(healthBar:GetFrameLevel() > 0 and (healthBar:GetFrameLevel() - 1) or 0)
		border:SetPoint('TOPLEFT', healthBar, 'TOPLEFT', -1, 1)
		border:SetPoint('BOTTOMRIGHT', healthBar, 'BOTTOMRIGHT', 1, -1)
		border:SetTemplate('Transparent')
		healthBar._elvBorder = border

		local bg = healthBar:CreateTexture(nil, 'BACKGROUND')
		bg:SetAllPoints(healthBar)
		bg:SetVertexColor(0.12, 0.12, 0.12, 0.85)
		healthBar._elvBG = bg
	end

	if castBar then
		local cbBorder = CreateFrame('Frame', nil, castBar)
		cbBorder:SetFrameLevel(castBar:GetFrameLevel() > 0 and (castBar:GetFrameLevel() - 1) or 0)
		cbBorder:SetPoint('TOPLEFT', castBar, 'TOPLEFT', -1, 1)
		cbBorder:SetPoint('BOTTOMRIGHT', castBar, 'BOTTOMRIGHT', 1, -1)
		cbBorder:SetTemplate('Transparent')
		castBar._elvBorder = cbBorder

		if spellIcon then
			spellIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		end
	end

	updatePlateAppearance(plate)
	onPlateShow(plate)

	plate:HookScript('OnShow', onPlateShow)
	plate:HookScript('OnUpdate', onPlateUpdate)
end

local scanner = CreateFrame('Frame', 'ElvUI_NamePlates335_Scanner')
local scanElapsed = 0

scanner:SetScript('OnUpdate', function(_, elapsed)
	if not NP.Initialized or not E.private.nameplates.enable then return end
	scanElapsed = scanElapsed + elapsed
	if scanElapsed < 0.1 then return end
	scanElapsed = 0

	local num = WorldFrame:GetNumChildren()
	if num ~= lastNumChildren then
		lastNumChildren = num
		for i = 1, num do
			local child = select(i, WorldFrame:GetChildren())
			if isBlizzardNameplate(child) then
				skinPlate(child)
			end
		end
	end
end)

function NP:UpdateAllPlates335()
	for plate in pairs(skinnedPlates) do
		updatePlateAppearance(plate)
	end
end

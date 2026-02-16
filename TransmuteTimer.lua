-- TransmuteTimer.lua (WoW 1.12 / Turtle WoW)

local function TT_Log(msg)
  if DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage("|cffffff88<TransmuteTimer>|r " .. tostring(msg))
  end
end

local SPELLS = {
  { name = "Transmute: Elemental Fire",  short = "Fire",  color = { r = 1.0, g = 0.4, b = 0.1 } },
  { name = "Transmute: Elemental Water", short = "Water", color = { r = 0.3, g = 0.7, b = 1.0 } },
  { name = "Transmute: Elemental Earth", short = "Earth", color = { r = 0.6, g = 0.5, b = 0.2 } },
}

local TT_BoxAlpha = 0.6
local TT_BoxScale = 1.0
local TT_BoxLocked = 1
local TT_BigWarning = 0
local TT_FlashEnabled = 1
local TT_BoxEnabled = 1
local TT_Defaults = { alpha = 60, scale = 100, locked = 1, bigwarning = 0, flash = 1, boxenabled = 1, point = "CENTER", relPoint = "CENTER", x = 0, y = -180 }
local TT_ConfigFrame = nil
local TT_ApplyDefaults = nil

local CREATED_ITEMS = {
  ["Elemental Fire"]  = SPELLS[1],
  ["Elemental Water"] = SPELLS[2],
  ["Elemental Earth"] = SPELLS[3],
}

local function CreateTimerFrame()
  local f = CreateFrame("Frame", "TransmuteTimerFrame", UIParent)
  f:SetWidth(128)
  f:SetHeight(46)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
  f:SetFrameStrata("HIGH")
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:Hide()

  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(f)
  bg:SetTexture(0, 0, 0, TT_BoxAlpha)
  f.bg = bg

  local borderFrame = CreateFrame("Frame", nil, f)
  borderFrame:SetAllPoints(f)
  borderFrame:SetFrameLevel(f:GetFrameLevel() + 1)
  borderFrame:SetBackdrop({
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
  })
  borderFrame:SetBackdropBorderColor(1, 1, 1, 0.85)
  f.borderFrame = borderFrame

  local label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  label:SetPoint("TOP", f, "TOP", 0, -6)
  label:SetText("Transmute")
  label:SetWidth(120)
  if label.SetWordWrap then label:SetWordWrap(false) end
  if label.SetNonSpaceWrap then label:SetNonSpaceWrap(false) end
  f.label = label

  local timeText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
  timeText:SetPoint("BOTTOM", f, "BOTTOM", 0, 8)
  timeText:SetText("10:00")
  timeText:SetWidth(120)
  if timeText.SetWordWrap then timeText:SetWordWrap(false) end
  if timeText.SetNonSpaceWrap then timeText:SetNonSpaceWrap(false) end
  f.timeText = timeText

  return f
end

local function CreateFlashFrame()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetAllPoints(UIParent)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:Hide()

  local tex = f:CreateTexture(nil, "FULLSCREEN")
  tex:SetAllPoints(f)
  tex:SetTexture(1, 1, 1, 1)
  f.tex = tex

  return f
end

local timerFrame = CreateTimerFrame()
local flashFrame = CreateFlashFrame()
local warnFrame = nil

local function TT_ApplySaved()
  if not TransmuteTimerDB then
    TransmuteTimerDB = {}
  end
  if not TransmuteTimerDB.alpha then TransmuteTimerDB.alpha = TT_Defaults.alpha end
  if not TransmuteTimerDB.scale then TransmuteTimerDB.scale = TT_Defaults.scale end
  if not TransmuteTimerDB.locked then TransmuteTimerDB.locked = TT_Defaults.locked end
  if not TransmuteTimerDB.bigwarning then TransmuteTimerDB.bigwarning = TT_Defaults.bigwarning end
  if not TransmuteTimerDB.flash then TransmuteTimerDB.flash = TT_Defaults.flash end
  if not TransmuteTimerDB.boxenabled then TransmuteTimerDB.boxenabled = TT_Defaults.boxenabled end
  if not TransmuteTimerDB.point then TransmuteTimerDB.point = TT_Defaults.point end
  if not TransmuteTimerDB.relPoint then TransmuteTimerDB.relPoint = TT_Defaults.relPoint end
  if not TransmuteTimerDB.x then TransmuteTimerDB.x = TT_Defaults.x end
  if not TransmuteTimerDB.y then TransmuteTimerDB.y = TT_Defaults.y end

  TT_BoxAlpha = TransmuteTimerDB.alpha / 100
  TT_BoxScale = TransmuteTimerDB.scale / 100
  TT_BoxLocked = TransmuteTimerDB.locked
  TT_BigWarning = TransmuteTimerDB.bigwarning
  TT_FlashEnabled = TransmuteTimerDB.flash
  TT_BoxEnabled = TransmuteTimerDB.boxenabled

  timerFrame:ClearAllPoints()
  timerFrame:SetScale(TT_BoxScale)
  timerFrame:SetPoint(TransmuteTimerDB.point, UIParent, TransmuteTimerDB.relPoint, TransmuteTimerDB.x, TransmuteTimerDB.y)
  timerFrame.bg:SetTexture(0, 0, 0, TT_BoxAlpha)

  if TT_BoxLocked == 1 then
    timerFrame:EnableMouse(false)
    timerFrame:SetMovable(false)
  else
    timerFrame:EnableMouse(true)
    timerFrame:SetMovable(true)
  end
end

timerFrame:RegisterForDrag("LeftButton")
timerFrame:SetScript("OnDragStart", function()
  if TT_BoxLocked ~= 1 then
    timerFrame:StartMoving()
  end
end)
timerFrame:SetScript("OnDragStop", function()
  timerFrame:StopMovingOrSizing()
  if TransmuteTimerDB then
    local point, _, relPoint, x, y = timerFrame:GetPoint()
    if point then
      TransmuteTimerDB.point = point
      TransmuteTimerDB.relPoint = relPoint or point
      TransmuteTimerDB.x = x
      TransmuteTimerDB.y = y
    end
  end
end)

local function TriggerFlash(color)
  if TT_FlashEnabled ~= 1 then return end
  flashFrame.tex:SetTexture(color.r, color.g, color.b, 1)
  flashFrame.startTime = GetTime()
  flashFrame.duration = 0.8
  flashFrame:SetAlpha(0.8)
  flashFrame:Show()

  flashFrame:SetScript("OnUpdate", function()
    local elapsed = GetTime() - flashFrame.startTime
    local pct = elapsed / flashFrame.duration
    if pct >= 1 then
      flashFrame:Hide()
      flashFrame:SetScript("OnUpdate", nil)
      return
    end
    flashFrame:SetAlpha(0.8 * (1 - pct))
  end)
end

local function CreateWarnFrame()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetAllPoints(UIParent)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:Hide()

  local text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  text:SetPoint("CENTER", f, "CENTER", 0, 0)
  text:SetText("Transmute complete!")
  text:SetTextColor(1, 0.9, 0.3)
  local fontPath, fontSize, fontFlags = text:GetFont()
  if fontPath and fontSize then
    text:SetFont(fontPath, fontSize * 2, fontFlags)
  end
  f.text = text

  return f
end

-- Countdown timer
TT_Active = 0
TT_EndTime = 0

local function TT_Start(seconds, showBox)
  if showBox == nil then showBox = (TT_BoxEnabled == 1) end
  TT_Active = 1
  TT_EndTime = GetTime() + seconds
  if showBox then
    timerFrame:Show()
  else
    timerFrame:Hide()
  end
end

local function TT_Stop()
  TT_Active = 0
  timerFrame:Hide()
end

local function TT_ShowWarning(text)
  if TT_BigWarning ~= 1 then return end
  if not warnFrame then
    warnFrame = CreateWarnFrame()
  end
  warnFrame.text:SetText(text)
  warnFrame.startTime = GetTime()
  warnFrame.duration = 4.5
  warnFrame:SetAlpha(1)
  warnFrame:Show()
  warnFrame:SetScript("OnUpdate", function()
    local elapsed = GetTime() - warnFrame.startTime
    if elapsed >= warnFrame.duration then
      warnFrame:Hide()
      warnFrame:SetScript("OnUpdate", nil)
      return
    end
  end)
end

timerFrame:SetScript("OnUpdate", function()
  if TT_Active ~= 1 then return end
  local remaining = TT_EndTime - GetTime()
  if remaining <= 0 then
    TT_Active = 0
    timerFrame:Hide()
    TriggerFlash({ r = 0.8, g = 0.8, b = 0.8 })
    if TT_LastSpellShort then
      TT_ShowWarning("Transmute: " .. TT_LastSpellShort .. " complete!")
    else
      TT_ShowWarning("Transmute complete!")
    end
    return
  end
  local total = math.floor(remaining)
  local m = math.floor(total / 60)
  local s = total - (m * 60)
  local ss = tostring(s)
  if s < 10 then ss = "0" .. ss end
  timerFrame.timeText:SetText(tostring(m) .. ":" .. ss)
end)

local function CreatedItemMatches(text)
  if not text then return nil end
  if string.find(text, "You create ", 1, true) then
    local item = string.gsub(text, "You create ", "")
    item = string.gsub(item, "%.$", "")
    return CREATED_ITEMS[item]
  end
  return nil
end

local function StartTransmuteTimer(spell)
  if not spell then return end
  TT_LastSpellShort = spell.short
  timerFrame.label:SetText("Transmute: " .. spell.short)
  timerFrame.bg:SetTexture(spell.color.r, spell.color.g, spell.color.b, TT_BoxAlpha)
  if timerFrame.label then
    timerFrame.label:SetAlpha(TT_BoxAlpha)
  end
  if timerFrame.timeText then
    timerFrame.timeText:SetAlpha(TT_BoxAlpha)
  end
  TT_Start(600, TT_BoxEnabled == 1)
  TT_Log("started: " .. spell.short)
end

local function TT_UpdateConfigUI()
  if not TT_ConfigFrame then return end
  if TT_ConfigFrame.alphaValue then
    TT_ConfigFrame.alphaValue:SetText(tostring(math.floor(TT_BoxAlpha * 100 + 0.5)))
  end
  if TT_ConfigFrame.scaleValue then
    TT_ConfigFrame.scaleValue:SetText(tostring(math.floor(TT_BoxScale * 100 + 0.5)))
  end
  if TT_ConfigFrame.lockBtn then
    TT_ConfigFrame.lockBtn:SetText(TT_BoxLocked == 1 and "Box Position: Unlock" or "Box Position: Lock")
  end
  if TT_ConfigFrame.warnBtn then
    TT_ConfigFrame.warnBtn:SetText(TT_BigWarning == 1 and "Transmute Ready Text: On" or "Transmute Ready Text: Off")
  end
  if TT_ConfigFrame.boxBtn then
    TT_ConfigFrame.boxBtn:SetText(TT_BoxEnabled == 1 and "Box: On" or "Box: Off")
  end
  if TT_ConfigFrame.showBtn then
    TT_ConfigFrame.showBtn:SetText(timerFrame:IsShown() and "Test Box: On" or "Test Box: Off")
  end
  if TT_ConfigFrame.flashBtn then
    TT_ConfigFrame.flashBtn:SetText(TT_FlashEnabled == 1 and "Screen Flash: On" or "Screen Flash: Off")
  end
end

local function TT_SetConfigEnabled(enabled)
  if not TT_ConfigFrame or not TT_ConfigFrame.controls then return end
  local i
  for i = 1, table.getn(TT_ConfigFrame.controls) do
    local btn = TT_ConfigFrame.controls[i]
    if btn and btn.Enable and btn.Disable then
      if enabled then
        btn:Enable()
      else
        btn:Disable()
      end
    end
  end
end

local function TT_SetAlpha(n)
  if n < 0 then n = 0 end
  if n > 100 then n = 100 end
  TT_BoxAlpha = n / 100
  timerFrame.bg:SetTexture(0, 0, 0, TT_BoxAlpha)
  if timerFrame.label then
    timerFrame.label:SetAlpha(TT_BoxAlpha)
  end
  if timerFrame.timeText then
    timerFrame.timeText:SetAlpha(TT_BoxAlpha)
  end
  if TransmuteTimerDB then
    TransmuteTimerDB.alpha = n
  end
  TT_UpdateConfigUI()
end

local function TT_SetScale(n)
  if n < 50 then n = 50 end
  if n > 200 then n = 200 end
  n = math.floor(n / 10) * 10
  local point, _, relPoint, x, y = timerFrame:GetPoint()
  TT_BoxScale = n / 100
  timerFrame:SetScale(TT_BoxScale)
  if point then
    timerFrame:ClearAllPoints()
    timerFrame:SetPoint(point, UIParent, relPoint or point, x, y)
  end
  if TransmuteTimerDB then
    TransmuteTimerDB.scale = n
  end
  TT_UpdateConfigUI()
end

local function TT_SetBoxEnabled(on)
  TT_BoxEnabled = on and 1 or 0
  if TransmuteTimerDB then
    TransmuteTimerDB.boxenabled = TT_BoxEnabled
  end
  if TT_BoxEnabled ~= 1 then
    TT_Active = 0
    timerFrame:Hide()
  end
  TT_UpdateConfigUI()
end

local function TT_SetLocked(locked)
  if locked then
    TT_BoxLocked = 1
    timerFrame:EnableMouse(false)
    timerFrame:SetMovable(false)
    if TransmuteTimerDB then TransmuteTimerDB.locked = 1 end
  else
    TT_BoxLocked = 0
    timerFrame:EnableMouse(true)
    timerFrame:SetMovable(true)
    if TransmuteTimerDB then TransmuteTimerDB.locked = 0 end
  end
  TT_UpdateConfigUI()
end

local function TT_SetBigWarning(on)
  TT_BigWarning = on and 1 or 0
  if TransmuteTimerDB then
    TransmuteTimerDB.bigwarning = TT_BigWarning
  end
  TT_UpdateConfigUI()
end

local function TT_SetFlashEnabled(on)
  TT_FlashEnabled = on and 1 or 0
  if TransmuteTimerDB then
    TransmuteTimerDB.flash = TT_FlashEnabled
  end
  TT_UpdateConfigUI()
end

local function TT_CreateConfig()
  if TT_ConfigFrame then return end

  local f = CreateFrame("Frame", "TransmuteTimerConfigFrame", UIParent)
  f:SetWidth(220)
  f:SetHeight(440)
  f:SetPoint("CENTER", UIParent, "CENTER", 220, 0)
  f:SetFrameStrata("DIALOG")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function() f:StartMoving() end)
  f:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
  f:Hide()

  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(f)
  bg:SetTexture(0, 0, 0, 0.6)

  local border = CreateFrame("Frame", nil, f)
  border:SetAllPoints(f)
  border:SetFrameLevel(f:GetFrameLevel() + 1)
  border:SetBackdrop({
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
  })
  border:SetBackdropBorderColor(1, 1, 1, 0.85)

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", f, "TOP", 0, -8)
  title:SetJustifyH("CENTER")
  title:SetWidth(200)
  title:SetText("Trasmute Timer\nv1.0.0 by Motguts")

  local line1 = f:CreateTexture(nil, "BORDER")
  line1:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -44)
  line1:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -44)
  line1:SetHeight(1)
  line1:SetTexture(1, 1, 1, 0.35)

  local alphaLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  alphaLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -52)
  alphaLabel:SetText("Box Transparency")
  local alf, als, alfl = alphaLabel:GetFont()
  if alf and als then
    alphaLabel:SetFont(alf, als * 1.2, alfl)
  end

  local alphaValue = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  alphaValue:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -52)
  alphaValue:SetText(tostring(math.floor(TT_BoxAlpha * 100 + 0.5)))
  local avf, avs, avfl = alphaValue:GetFont()
  if avf and avs then
    alphaValue:SetFont(avf, avs * 2, avfl)
  end
  f.alphaValue = alphaValue

  local minusBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  minusBtn:SetWidth(32)
  minusBtn:SetHeight(26)
  minusBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 77, -78)
  minusBtn:SetText("-")
  minusBtn:SetScript("OnClick", function()
    local v = math.floor(TT_BoxAlpha * 100 + 0.5) - 5
    TT_SetAlpha(v)
  end)

  local plusBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  plusBtn:SetWidth(32)
  plusBtn:SetHeight(26)
  plusBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 115, -78)
  plusBtn:SetText("+")
  plusBtn:SetScript("OnClick", function()
    local v = math.floor(TT_BoxAlpha * 100 + 0.5) + 5
    TT_SetAlpha(v)
  end)

  local scaleLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  scaleLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -98)
  scaleLabel:SetText("Box Scaling")
  local slf, sls, slfl = scaleLabel:GetFont()
  if slf and sls then
    scaleLabel:SetFont(slf, sls * 1.2, slfl)
  end

  local scaleValue = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  scaleValue:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -98)
  scaleValue:SetText(tostring(math.floor(TT_BoxScale * 100 + 0.5)))
  local svf, svs, svfl = scaleValue:GetFont()
  if svf and svs then
    scaleValue:SetFont(svf, svs * 2, svfl)
  end
  f.scaleValue = scaleValue

  local scaleMinus = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  scaleMinus:SetWidth(32)
  scaleMinus:SetHeight(26)
  scaleMinus:SetPoint("TOPLEFT", f, "TOPLEFT", 77, -124)
  scaleMinus:SetText("-")
  scaleMinus:SetScript("OnClick", function()
    local v = math.floor(TT_BoxScale * 100 + 0.5) - 10
    TT_SetScale(v)
  end)

  local scalePlus = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  scalePlus:SetWidth(32)
  scalePlus:SetHeight(26)
  scalePlus:SetPoint("TOPLEFT", f, "TOPLEFT", 115, -124)
  scalePlus:SetText("+")
  scalePlus:SetScript("OnClick", function()
    local v = math.floor(TT_BoxScale * 100 + 0.5) + 10
    TT_SetScale(v)
  end)

  local boxBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  boxBtn:SetWidth(110)
  boxBtn:SetHeight(22)
  boxBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -150)
  boxBtn:SetText("Box: On")
  boxBtn:SetScript("OnClick", function()
    TT_SetBoxEnabled(TT_BoxEnabled ~= 1)
  end)
  f.boxBtn = boxBtn

  local lockBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  lockBtn:SetWidth(170)
  lockBtn:SetHeight(22)
  lockBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -178)
  lockBtn:SetText("Box Position: Lock")
  lockBtn:SetScript("OnClick", function()
    TT_SetLocked(TT_BoxLocked ~= 1)
  end)
  f.lockBtn = lockBtn

  local showBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  showBtn:SetWidth(170)
  showBtn:SetHeight(22)
  showBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -206)
  showBtn:SetText("Test Box: Off")
  showBtn:SetScript("OnClick", function()
    if timerFrame:IsShown() then
      timerFrame:Hide()
    else
      timerFrame:Show()
    end
    TT_UpdateConfigUI()
  end)
  f.showBtn = showBtn

  local warnBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  warnBtn:SetWidth(200)
  warnBtn:SetHeight(22)
  warnBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -242)
  warnBtn:SetText("Transmute Ready Text: Off")
  warnBtn:SetScript("OnClick", function()
    TT_SetBigWarning(TT_BigWarning ~= 1)
  end)
  f.warnBtn = warnBtn

  local flashBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  flashBtn:SetWidth(160)
  flashBtn:SetHeight(22)
  flashBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -270)
  flashBtn:SetText("Screen Flash: On")
  flashBtn:SetScript("OnClick", function()
    TT_SetFlashEnabled(TT_FlashEnabled ~= 1)
  end)
  f.flashBtn = flashBtn

  local resetBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  resetBtn:SetWidth(140)
  resetBtn:SetHeight(22)
  resetBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -306)
  resetBtn:SetText("Reset All Settings")
  resetBtn:SetScript("OnClick", function()
    if f.helpFrame and f.helpFrame:IsShown() then
      f.helpFrame:Hide()
    end
    if f.confirmReset then
      f.confirmReset:Show()
      if f.resetOverlay then f.resetOverlay:Show() end
      TT_SetConfigEnabled(false)
      return
    end
    local overlay = CreateFrame("Frame", nil, f)
    overlay:SetAllPoints(f)
    overlay:SetFrameStrata("DIALOG")
    overlay:SetFrameLevel(f:GetFrameLevel() + 10)
    overlay:EnableMouse(true)
    local obg = overlay:CreateTexture(nil, "BACKGROUND")
    obg:SetAllPoints(overlay)
    obg:SetTexture(0, 0, 0, 0.6)
    f.resetOverlay = overlay
    TT_SetConfigEnabled(false)

    local c = CreateFrame("Frame", nil, f)
    c:SetWidth(220)
    c:SetHeight(120)
    c:ClearAllPoints()
    c:SetPoint("TOPRIGHT", f, "TOPLEFT", -12, 0)
    c:SetFrameStrata("DIALOG")
    c:SetFrameLevel(f:GetFrameLevel() + 11)
    c:EnableMouse(true)

    local cbg = c:CreateTexture(nil, "BACKGROUND")
    cbg:SetAllPoints(c)
    cbg:SetTexture(0, 0, 0, 0.75)

    local cborder = CreateFrame("Frame", nil, c)
    cborder:SetAllPoints(c)
    cborder:SetFrameLevel(c:GetFrameLevel() + 1)
    cborder:SetBackdrop({
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      edgeSize = 12,
      insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    cborder:SetBackdropBorderColor(1, 1, 1, 0.85)

    local ctext = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ctext:SetPoint("CENTER", c, "CENTER", 0, 10)
    ctext:SetText("Reset all TransmuteTimer settings?")

    local yesBtn = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
    yesBtn:SetWidth(60)
    yesBtn:SetHeight(18)
    yesBtn:SetPoint("CENTER", c, "CENTER", -35, -16)
    yesBtn:SetText("Yes")
    yesBtn:SetScript("OnClick", function()
      c:Hide()
      if f.resetOverlay then f.resetOverlay:Hide() end
      TT_SetConfigEnabled(true)
      TT_ApplyDefaults()
    end)

    local noBtn = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
    noBtn:SetWidth(60)
    noBtn:SetHeight(18)
    noBtn:SetPoint("CENTER", c, "CENTER", 35, -16)
    noBtn:SetText("No")
    noBtn:SetScript("OnClick", function()
      c:Hide()
      if f.resetOverlay then f.resetOverlay:Hide() end
      TT_SetConfigEnabled(true)
    end)

    f.confirmReset = c
    c:Show()
  end)

  local testBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  testBtn:SetWidth(140)
  testBtn:SetHeight(22)
  testBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -334)
  testBtn:SetText("Test Settings")
  testBtn:SetScript("OnClick", function()
    timerFrame.label:SetText("Transmute: Test")
    timerFrame.bg:SetTexture(0.9, 0.7, 0.2, TT_BoxAlpha)
    timerFrame.label:SetAlpha(TT_BoxAlpha)
    timerFrame.timeText:SetAlpha(TT_BoxAlpha)
    TT_LastSpellShort = "Test"
    TT_Start(10, true)
  end)

  local helpBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  helpBtn:SetWidth(80)
  helpBtn:SetHeight(22)
  helpBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -362)
  helpBtn:SetText("Help")
  helpBtn:SetScript("OnClick", function()
    if f.helpFrame then
      if f.helpFrame:IsShown() then
        f.helpFrame:Hide()
      else
        f.helpFrame:Show()
      end
      return
    end
    local h = CreateFrame("Frame", nil, f)
    h:SetWidth(220)
    h:SetHeight(260)
    h:ClearAllPoints()
    h:SetPoint("TOPRIGHT", f, "TOPLEFT", -12, 0)
    h:SetFrameStrata("DIALOG")
    h:EnableMouse(true)

    local hbg = h:CreateTexture(nil, "BACKGROUND")
    hbg:SetAllPoints(h)
    hbg:SetTexture(0, 0, 0, 0.75)

    local hborder = CreateFrame("Frame", nil, h)
    hborder:SetAllPoints(h)
    hborder:SetFrameLevel(h:GetFrameLevel() + 1)
    hborder:SetBackdrop({
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      edgeSize = 12,
      insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    hborder:SetBackdropBorderColor(1, 1, 1, 0.85)

    local htitle = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    htitle:SetPoint("TOP", h, "TOP", 0, -12)
    htitle:SetText("Transmute Timer Help")

    local hline = h:CreateTexture(nil, "BORDER")
    hline:SetPoint("TOPLEFT", h, "TOPLEFT", 8, -28)
    hline:SetPoint("TOPRIGHT", h, "TOPRIGHT", -8, -28)
    hline:SetHeight(1)
    hline:SetTexture(1, 1, 1, 0.35)

    local htext = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    htext:SetPoint("TOPLEFT", h, "TOPLEFT", 12, -40)
    htext:SetPoint("TOPRIGHT", h, "TOPRIGHT", -12, -40)
    htext:SetJustifyH("LEFT")
    htext:SetWidth(196)
    htext:SetHeight(220)
    if htext.SetJustifyV then htext:SetJustifyV("TOP") end
    if htext.SetWordWrap then htext:SetWordWrap(true) end
    if htext.SetNonSpaceWrap then htext:SetNonSpaceWrap(false) end
    local hf, hs, hfl = htext:GetFont()
    if hf and hs then
      htext:SetFont(hf, hs * 1.2, hfl)
    end
    htext:SetText(
      "- Tracks Transmute: Elemental Fire/Water/Earth.\n\n" ..
      "- Timer starts on successful \"You create Elemental X\" chat.\n\n" ..
      "- Box Settings: alpha, scale, enable, and position lock.\n\n" ..
      "- Alerts: screen flash and optional big text when ready.\n\n" ..
      "- Use /ttconfig to open this panel."
    )

    local hclose = CreateFrame("Button", nil, h, "UIPanelButtonTemplate")
    hclose:SetWidth(60)
    hclose:SetHeight(18)
    hclose:SetPoint("BOTTOM", h, "BOTTOM", 0, 12)
    hclose:SetText("Close")
    hclose:SetScript("OnClick", function() h:Hide() end)

    f.helpFrame = h
    h:Show()
  end)

  local closeBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  closeBtn:SetWidth(80)
  closeBtn:SetHeight(22)
  closeBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -390)
  closeBtn:SetText("Close")
  closeBtn:SetScript("OnClick", function() f:Hide() end)

  f.controls = {
    boxBtn, lockBtn, showBtn, warnBtn, flashBtn,
    resetBtn, testBtn, helpBtn, closeBtn,
    minusBtn, plusBtn, scaleMinus, scalePlus
  }

  TT_ConfigFrame = f
  TT_UpdateConfigUI()
end

local function TT_ToggleConfig()
  TT_CreateConfig()
  if TT_ConfigFrame:IsShown() then
    TT_ConfigFrame:Hide()
  else
    TT_ConfigFrame:Show()
  end
end

TT_ApplyDefaults = function()
  if not TransmuteTimerDB then
    TransmuteTimerDB = {}
  end
  TransmuteTimerDB.alpha = TT_Defaults.alpha
  TransmuteTimerDB.scale = TT_Defaults.scale
  TransmuteTimerDB.locked = TT_Defaults.locked
  TransmuteTimerDB.bigwarning = TT_Defaults.bigwarning
  TransmuteTimerDB.flash = TT_Defaults.flash
  TransmuteTimerDB.boxenabled = TT_Defaults.boxenabled
  TransmuteTimerDB.point = TT_Defaults.point
  TransmuteTimerDB.relPoint = TT_Defaults.relPoint
  TransmuteTimerDB.x = TT_Defaults.x
  TransmuteTimerDB.y = TT_Defaults.y

  TT_BoxAlpha = TT_Defaults.alpha / 100
  TT_BoxScale = TT_Defaults.scale / 100
  TT_BoxLocked = TT_Defaults.locked
  TT_BigWarning = TT_Defaults.bigwarning
  TT_FlashEnabled = TT_Defaults.flash
  TT_BoxEnabled = TT_Defaults.boxenabled

  if timerFrame.SetScale then
    timerFrame:SetScale(TT_BoxScale)
  end
  timerFrame.bg:SetTexture(0, 0, 0, TT_BoxAlpha)
  if timerFrame.label and timerFrame.label.SetAlpha then
    timerFrame.label:SetAlpha(TT_BoxAlpha)
  end
  if timerFrame.timeText and timerFrame.timeText.SetAlpha then
    timerFrame.timeText:SetAlpha(TT_BoxAlpha)
  end

  if TT_BoxLocked == 1 then
    timerFrame:EnableMouse(false)
    timerFrame:SetMovable(false)
  else
    timerFrame:EnableMouse(true)
    timerFrame:SetMovable(true)
  end

  timerFrame:ClearAllPoints()
  timerFrame:SetPoint(TT_Defaults.point, UIParent, TT_Defaults.relPoint, TT_Defaults.x, TT_Defaults.y)
  if TT_BoxEnabled ~= 1 then
    TT_Active = 0
    timerFrame:Hide()
  end

  TT_UpdateConfigUI()
  TT_Log("settings reset")
end

SLASH_TRANSMUTETIMER1 = "/tt"
SlashCmdList["TRANSMUTETIMER"] = function(cmd)
  TT_Log("/tt ok")
end

SLASH_TRANSMUTETIMERSPELL1 = "/ttspell"
SlashCmdList["TRANSMUTETIMERSPELL"] = function(cmd)
  TT_Log("spells: " .. tostring(table.getn(SPELLS)))
end

SLASH_TRANSMUTETIMERSHOW1 = "/ttshow"
SlashCmdList["TRANSMUTETIMERSHOW"] = function(cmd)
  timerFrame:Show()
  TT_Log("shown")
end

SLASH_TRANSMUTETIMERHIDE1 = "/tthide"
SlashCmdList["TRANSMUTETIMERHIDE"] = function(cmd)
  timerFrame:Hide()
  TT_Log("hidden")
end

SLASH_TRANSMUTETIMERFLASH1 = "/ttflash"
SlashCmdList["TRANSMUTETIMERFLASH"] = function(cmd)
  TriggerFlash({ r = 1.0, g = 0.2, b = 0.2 })
  TT_Log("flash")
end

SLASH_TRANSMUTETIMERBOXALPHA1 = "/ttboxalpha"
SlashCmdList["TRANSMUTETIMERBOXALPHA"] = function(cmd)
  local n = tonumber(cmd or "")
  if not n then
    TT_Log("usage: /ttboxalpha 0-100")
    return
  end
  TT_SetAlpha(n)
  TT_Log("box alpha: " .. tostring(n))
end

SLASH_TRANSMUTETIMERBOXSCALE1 = "/ttboxscale"
SlashCmdList["TRANSMUTETIMERBOXSCALE"] = function(cmd)
  local n = tonumber(cmd or "")
  if not n then
    TT_Log("usage: /ttboxscale 50-200")
    return
  end
  TT_SetScale(n)
  TT_Log("box scale: " .. tostring(n))
end

SLASH_TRANSMUTETIMERBOXON1 = "/ttboxon"
SlashCmdList["TRANSMUTETIMERBOXON"] = function(cmd)
  TT_SetBoxEnabled(true)
  TT_Log("box enabled")
end

SLASH_TRANSMUTETIMERBOXOFF1 = "/ttboxoff"
SlashCmdList["TRANSMUTETIMERBOXOFF"] = function(cmd)
  TT_SetBoxEnabled(false)
  TT_Log("box disabled")
end

SLASH_TRANSMUTETIMERBOXLOCK1 = "/ttboxlock"
SlashCmdList["TRANSMUTETIMERBOXLOCK"] = function(cmd)
  TT_SetLocked(true)
  TT_Log("box locked")
end

SLASH_TRANSMUTETIMERBOXUNLOCK1 = "/ttboxunlock"
SlashCmdList["TRANSMUTETIMERBOXUNLOCK"] = function(cmd)
  TT_SetLocked(false)
  TT_Log("box unlocked")
end

SLASH_TRANSMUTETIMERLOCK1 = "/ttlock"
SlashCmdList["TRANSMUTETIMERLOCK"] = function(cmd)
  SlashCmdList["TRANSMUTETIMERBOXLOCK"](cmd)
end

SLASH_TRANSMUTETIMERUNLOCK1 = "/ttunlock"
SlashCmdList["TRANSMUTETIMERUNLOCK"] = function(cmd)
  SlashCmdList["TRANSMUTETIMERBOXUNLOCK"](cmd)
end

SLASH_TRANSMUTETIMERBIGWARN1 = "/ttbigwarning"
SlashCmdList["TRANSMUTETIMERBIGWARN"] = function(cmd)
  local c = string.lower(tostring(cmd or ""))
  if c == "on" or c == "1" then
    TT_SetBigWarning(true)
  elseif c == "off" or c == "0" then
    TT_SetBigWarning(false)
  else
    TT_SetBigWarning(TT_BigWarning ~= 1)
  end
  TT_Log("big warning: " .. (TT_BigWarning == 1 and "on" or "off"))
end

SLASH_TRANSMUTETIMERCONFIG1 = "/ttconfig"
SlashCmdList["TRANSMUTETIMERCONFIG"] = function(cmd)
  TT_ToggleConfig()
end

SLASH_TRANSMUTETIMERTEST1 = "/tttest"
SlashCmdList["TRANSMUTETIMERTEST"] = function(cmd)
  timerFrame.label:SetText("Transmute: Test")
  TT_Start(10)
  TT_Log("timer started")
end

SLASH_TRANSMUTETIMERSTOP1 = "/ttstop"
SlashCmdList["TRANSMUTETIMERSTOP"] = function(cmd)
  TT_Stop()
  TT_Log("timer stopped")
end


-- Spell detection via chat events
local f = CreateFrame("Frame")
f:RegisterEvent("CHAT_MSG_SPELL_SELF_BUFF")
f:RegisterEvent("CHAT_MSG_SPELL_SELF_DAMAGE")
f:RegisterEvent("CHAT_MSG_SPELL_TRADESKILLS")
f:RegisterEvent("CHAT_MSG_SPELL_SELF_MISC")
f:RegisterEvent("CHAT_MSG_SYSTEM")
f:RegisterEvent("PLAYER_LOGIN")

f:SetScript("OnEvent", function()
  if event == "PLAYER_LOGIN" then
    TT_ApplySaved()
    TT_Log("Loaded. /ttconfig for settings.")
    return
  end
  local spell = CreatedItemMatches(arg1)
  if spell then
    StartTransmuteTimer(spell)
  end
end)

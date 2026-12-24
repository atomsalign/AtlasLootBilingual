-- AtlasLoot Bilingual: Chinese item names for AtlasLoot, for groups with
-- Chinese and English players. Click 中文 on an AtlasLoot page to show the
-- Chinese names. Shift-click an item to link it with its Chinese name.
-- Type a Chinese name in the search box to find it.

local NAMES = AtlasLootBilingual_Names
local realGetItemInfo = GetItemInfo
local ADDON = "|cffff7d0aAtlasLoot|r|cffbbbbbbBilingual|r"

local function Print(msg)
  DEFAULT_CHAT_FRAME:AddMessage(ADDON .. ": " .. msg)
end

local function On()
  return AtlasLootBilingualDB and AtlasLootBilingualDB.chinese
end

-- Chinese name for an AtlasLoot entry: items by ID, crafting spells by the
-- item they make
local function ChineseFor(entryID)
  local id = tonumber(entryID)
  if id then return NAMES[id] end
  if type(entryID) == "string" and string.sub(entryID, 1, 1) == "s" then
    local db = GetSpellInfoAtlasLootDB and GetSpellInfoAtlasLootDB["craftspells"]
    local spell = db and db[tonumber(string.sub(entryID, 2))]
    local item = spell and tonumber(spell["craftItem"])
    if item then return NAMES[item] end
  end
  return nil
end

-- Page buttons -------------------------------------------------------------------

local function ColorOf(text)
  local _, _, color = string.find(text or "", "^(|c%x%x%x%x%x%x%x%x)")
  return color
end

local function ApplyPage()
  if not On() then return end
  for i = 1, 30 do
    local button = _G["AtlasLootItem_" .. i]
    if button and button:IsShown() and button.itemID then
      local zh = ChineseFor(button.itemID)
      if zh then
        local text = button._Name:GetText()
        button.bilingualEnglish = text
        local color = ColorOf(text)
        button._Name:SetText(color and (color .. zh .. "|r") or zh)
      end
    end
  end
end

local function Refresh()
  local frame = AtlasLootItemsFrame
  if frame and frame:IsShown() and frame.refresh and frame.refresh[1] then
    AtlasLoot.ShowItemsFrame(frame.refresh[1], frame.refresh[2], frame.refresh[3])
  end
end

-- Chat links -----------------------------------------------------------------------

-- the open chat box, or nil
local function ChatBox()
  local box = WIM_EditBoxInFocus or ChatFrameEditBox
  if box and box:IsVisible() then return box end
end

-- Run click(), which makes AtlasLoot insert a link in the chat box, and put
-- the Chinese name inside that link: [反对者]. The item ID stays the same, so
-- the link works for everyone. With /alb link: [Ironfoe] (反对者).
local function LinkInChinese(box, zh, click)
  if AtlasLootBilingualDB.nameAfterLink then
    click()
    box:Insert(" (" .. zh .. ")")
    return
  end
  local own = rawget(box, "Insert")
  local insert = box.Insert
  box.Insert = function(self, text)
    text = string.gsub(text, "|h%[.-%]|h", function() return "|h[" .. zh .. "]|h" end)
    insert(self, text)
  end
  local ok, err = pcall(click)
  box.Insert = own
  if not ok then error(err) end
end

-- Toggle button --------------------------------------------------------------------

local toggle
local function UpdateToggle()
  if not toggle then return end
  toggle:SetText(On() and "EN" or "中文")
end

local function Toggle()
  AtlasLootBilingualDB.chinese = not On()
  UpdateToggle()
  Refresh()
end

local function CreateToggle()
  if toggle or not AtlasLootItemsFrame then return end
  toggle = CreateFrame("Button", "AtlasLootBilingualToggle", AtlasLootItemsFrame, "UIPanelButtonTemplate")
  toggle:SetWidth(52)
  toggle:SetHeight(20)
  toggle:SetPoint("TOPRIGHT", AtlasLootItemsFrame, "TOPRIGHT", -36, -12)
  toggle:SetScript("OnClick", Toggle)
  toggle:SetScript("OnShow", function() this:SetFrameLevel(AtlasLootItemsFrame:GetFrameLevel() + 2) end)
  toggle:SetScript("OnEnter", function()
    GameTooltip:SetOwner(this, "ANCHOR_RIGHT")
    GameTooltip:AddLine("AtlasLoot Bilingual")
    GameTooltip:AddLine(On() and "Show English item names" or "Show Chinese item names", 1, 1, 1)
    GameTooltip:AddLine("Shift-click an item to link it with its Chinese name.", 0.7, 0.7, 0.7, 1)
    GameTooltip:Show()
  end)
  toggle:SetScript("OnLeave", function() GameTooltip:Hide() end)
  UpdateToggle()
end

-- Hooks ----------------------------------------------------------------------------

local function Hook()
  if not (AtlasLoot and AtlasLoot.ShowItemsFrame) then
    Print("AtlasLoot not found. This addon needs AtlasLoot.")
    return
  end

  local origShow = AtlasLoot.ShowItemsFrame
  AtlasLoot.ShowItemsFrame = function(a1, a2, a3, a4, a5)
    -- always draw with the real GetItemInfo, also when a Chinese search
    -- opens its result page
    local current = GetItemInfo
    GetItemInfo = realGetItemInfo
    local ok, r1, r2, r3 = pcall(origShow, a1, a2, a3, a4, a5)
    GetItemInfo = current
    if not ok then error(r1) end
    ApplyPage()
    return r1, r2, r3
  end

  -- page items: AtlasLoot builds the link from the button text when the
  -- item is not cached, so give it the English text back during the click
  local origClick = AtlasLoot.ItemButton_OnClick
  AtlasLoot.ItemButton_OnClick = function(self, button)
    local english = self.bilingualEnglish
    local zh = On() and self.itemID and ChineseFor(self.itemID)
    local box = zh and IsShiftKeyDown() and ChatBox()
    -- without an open chat box AtlasLoot posts the item itself, with the
    -- button text as the name: leave that Chinese for a Chinese link
    local post = zh and IsShiftKeyDown() and not box and tonumber(self.itemID)
      and not AtlasLootBilingualDB.nameAfterLink
    local chinese
    if zh and english and not post then
      chinese = self._Name:GetText()
      self._Name:SetText(english)
    end
    if box then
      LinkInChinese(box, zh, function() origClick(self, button) end)
    else
      origClick(self, button)
    end
    if chinese and self._Name:GetText() == english then self._Name:SetText(chinese) end
  end

  -- items inside containers (icon grids)
  local origContainer = AtlasLoot.ContainerItem_OnClick
  AtlasLoot.ContainerItem_OnClick = function(self, button)
    local zh = On() and self.itemID and ChineseFor(self.itemID)
    local box = zh and IsShiftKeyDown() and button == "LeftButton" and GetItemInfo(self.itemID) and ChatBox()
    if box then
      LinkInChinese(box, zh, function() origContainer(self, button) end)
    else
      origContainer(self, button)
    end
  end

  -- search: a query with Chinese characters matches the Chinese names
  local origSearch = AtlasLoot.Search
  AtlasLoot.Search = function(text)
    if not (text and string.find(text, "[\128-\255]")) then
      return origSearch(text)
    end
    GetItemInfo = function(id)
      local zh = NAMES[tonumber(id)]
      if not zh then return nil end
      local _, link, quality = realGetItemInfo(id)
      return zh, link, quality
    end
    local ok, err = pcall(origSearch, text)
    GetItemInfo = realGetItemInfo
    if not ok then error(err) end
  end

  CreateToggle()
end

-- Start ----------------------------------------------------------------------------

local f = CreateFrame("Frame")
f:RegisterEvent("VARIABLES_LOADED")
f:SetScript("OnEvent", function()
  if type(AtlasLootBilingualDB) ~= "table" then AtlasLootBilingualDB = {} end
  Hook()
end)

SLASH_ATLASLOOTBILINGUAL1 = "/alb"
SlashCmdList["ATLASLOOTBILINGUAL"] = function(msg)
  if string.lower(msg or "") == "link" then
    local after = not AtlasLootBilingualDB.nameAfterLink
    AtlasLootBilingualDB.nameAfterLink = after or nil
    Print(after and "Links show the English name, with the Chinese name after the link."
      or "Links show the Chinese name.")
    return
  end
  Toggle()
  Print(On() and "Chinese item names on." or "English item names on.")
end

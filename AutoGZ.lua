-- AutoGZ v2 – Combined detection via chat filters and guild news

-- Direct access to the options
SLASH_AUTOGZOPTIONS1 = "/gzoptions"
SLASH_AUTOGZOPTIONS2 = "/autogoptions"
SlashCmdList["AUTOGZOPTIONS"] = function(msg)
  -- Create the options frame if it doesn't exist
  if not AutoGZOptionsFrame then
    CreateInterfaceOptions()
  end
  
  -- Toggle the frame visibility
  if AutoGZOptionsFrame:IsShown() then
    AutoGZOptionsFrame:Hide()
  else
    AutoGZOptionsFrame:Show()
    if UpdateMessagesList then
      UpdateMessagesList()
    end
  end
end

-- Standard-Configuration
local defaultMessages = {
  "Grats %s! Now off to world domination!",
  "Finally %s! Thought you'd never make it ;)",
  "I knew you had it in you – eventually!",
  "That achievement deserves you more than you deserve it!",
  "You're officially no longer a noob – at least for this achievement ;)",
  "Another chapter in the saga of your greatness!",
  "Congrats %s, one more pixel of glory!",
  "The gods of Azeroth quietly applaud you, %s.",
  "You did it %s! Now just the other 9999 achievements to go!",
  "Wow, you actually did it! Now you can call yourself 'Successful'!",
  "Grats, you godlike legend!",
  "Come on, admit it – that was an accident. Grats ;)",
  "Grats %s, you're a machine!",
  "Credit where credit's due – nicely done, %s!",
  "Boom! %s strikes again!",
  "GG %s – epic achievement!",
  "%s, you've earned the title 'Legend'!",
  "Everyone give it up for %s!",
  "%s did it! And we're celebrating with you!",
}

-- Local variables
local messages       = defaultMessages
local globalCooldown = 10
local playerCooldown = 120
local lastGlobalTime = 0
local playerLastTime = {}
local Enabled        = true
local Initialized    = false
local lastNewsIndex  = 0

-- Function: Send congratulations
local function Congratulate(playerName)
  if not Enabled then return end
  local now = GetTime()
  if playerName == UnitName("player") then return end
  if now - lastGlobalTime < globalCooldown then return end
  if now - (playerLastTime[playerName] or 0) < playerCooldown then return end

  local text = string.format(messages[random(#messages)], playerName)
  SendChatMessage(text, "GUILD")

  lastGlobalTime = now
  playerLastTime[playerName] = now
end

-- Check if name is in guild
local function InGuild(name)
  if not IsInGuild() then return false end
  for i = 1, GetNumGuildMembers() do
    local n = GetGuildRosterInfo(i)
    if n and n:match("([^%%-]+)") == name then return true end
  end
  return false
end

-- Chat filter to intercept achievement messages
local function AchievementFilter(self, event, msg, author, ...)
  local name
  if event == "CHAT_MSG_SYSTEM" then
    name = msg:match("^%[?([^%]%s]+)%]? has earned the achievement")
  else
    name = author
  end
  if name then
    name = name:match("([^%%-]+)")
    if name ~= UnitName("player") and InGuild(name) then
      Congratulate(name)
    end
  end
  return false
end

ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", AchievementFilter)
ChatFrame_AddMessageEventFilter("CHAT_MSG_GUILD_ACHIEVEMENT", AchievementFilter)
ChatFrame_AddMessageEventFilter("CHAT_MSG_ACHIEVEMENT", AchievementFilter)


-- Slash command /gz
SLASH_GZ1 = "/gz"
SlashCmdList["GZ"] = function(msg)
  local args = {}
  for w in msg:gmatch("%S+") do
    table.insert(args, w)
  end
  local cmd = (args[1] or ""):lower()

  if cmd == "test" then
    -- Test mode: whisper to yourself, without cooldown or guild chat
    local name = args[2] or UnitName("player")
    local text = string.format(messages[random(#messages)], name)
    SendChatMessage(text, "WHISPER", nil, UnitName("player"))
    return
  end

  if cmd == "toggle" then
    Enabled = not Enabled
    AutoGZDB.enabled = Enabled
    print("AutoGZ is now " .. (Enabled and "|cff00ff00enabled|r" or "|cffff0000disabled|r"))
    return

  elseif cmd == "cooldown" then
    local sub = args[2] and args[2]:lower()
    local val = tonumber(args[3])
    if sub == "global" and val then
      globalCooldown = val
      AutoGZDB.globalCooldown = val
      print("Global cooldown set to " .. val .. " sec.")
    elseif sub == "player" and val then
      playerCooldown = val
      AutoGZDB.playerCooldown = val
      print("Player cooldown set to " .. val .. " sec.")
    else
      print("/gz cooldown [global|player] [seconds]")
    end
    return

elseif cmd == "add" then
  -- /gz add <Text>
  local text = table.concat(args, " ", 2)
  if text ~= "" then
    table.insert(messages, text)
    AutoGZDB.messages = messages
    print("New message (#" .. #messages .. "): " .. text)
  else
    print("Usage: /gz add <Text>")
  end
  return

elseif cmd == "remove" then
  -- /gz remove <Index>
  local idx = tonumber(args[2])
  if idx and messages[idx] then
    local old = messages[idx]
    table.remove(messages, idx)
    AutoGZDB.messages = messages
    print("Message #" .. idx .. " removed: " .. old)
  else
    print("Invalid index. Use /gz list to see the numbers.")
  end
  return

  elseif cmd == "list" then
    -- /gz list
    print("|cff00ff00Aktuelle GZ‑Sprüche:|r")
    for i, v in ipairs(messages) do
      print(i .. ". " .. v)
    end
    return

  elseif cmd == "options" or cmd == "config" or msg == "options" or msg == "config" then
  -- Open standalone options
  if not AutoGZOptionsFrame then
    CreateInterfaceOptions()
  end
  
  if AutoGZOptionsFrame:IsShown() then
    AutoGZOptionsFrame:Hide()
  else
    AutoGZOptionsFrame:Show()
    UpdateMessagesList()
  end
  return

else
  -- Help
  print("|cff00ff00AutoGZ Commands:|r")
  print("/gz test [Name]      – Test output via whisper")
  print("/gz toggle           – Enable/Disable")
  print("/gz cooldown [..]    – Set cooldowns")
  print("/gz add <Text>       – Add a new message")
  print("/gz remove <Index>   – Delete a message")
  print("/gz list             – List all messages")
  print("/gz options          – Open settings menu")
  return
end
end

-- Create standalone user interface
local AutoGZOptionsFrame = nil

local function CreateOptionsFrame()
  -- Return if the frame already exists
  if AutoGZOptionsFrame then
    return AutoGZOptionsFrame
  end
  
  -- Create main frame
  AutoGZOptionsFrame = CreateFrame("Frame", "AutoGZOptionsFrame", UIParent, "BackdropTemplate")
  AutoGZOptionsFrame:SetFrameStrata("DIALOG")
  AutoGZOptionsFrame:SetWidth(480)
  AutoGZOptionsFrame:SetHeight(500) -- Reverted to original height for smaller screens
  AutoGZOptionsFrame:SetPoint("CENTER")
  AutoGZOptionsFrame:SetMovable(true)
  AutoGZOptionsFrame:EnableMouse(true)
  AutoGZOptionsFrame:RegisterForDrag("LeftButton")
  AutoGZOptionsFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  AutoGZOptionsFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  AutoGZOptionsFrame:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true,
    tileSize = 32,
    edgeSize = 32,
    insets = { left = 8, right = 8, top = 8, bottom = 8 }
  })
  AutoGZOptionsFrame:SetBackdropColor(0, 0, 0, 1)
  AutoGZOptionsFrame:Hide()
  
  -- Title bar
  local titleBar = CreateFrame("Frame", nil, AutoGZOptionsFrame)
  titleBar:SetPoint("TOPLEFT", 12, -8)
  titleBar:SetPoint("TOPRIGHT", -12, -8)
  titleBar:SetHeight(24)
  local title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOP", titleBar, "TOP", 0, -6)
title:SetText("AutoGZ – Automatic Achievement Congratulations")

-- Close button
local closeButton = CreateFrame("Button", nil, AutoGZOptionsFrame, "UIPanelCloseButton")
closeButton:SetPoint("TOPRIGHT", -5, -5)

-- Scroll container for the entire content
local scrollContainer = CreateFrame("ScrollFrame", "AutoGZOptionsScrollFrame", AutoGZOptionsFrame, "UIPanelScrollFrameTemplate")
scrollContainer:SetPoint("TOPLEFT", 26, -32) -- More space on the left edge (from 16 to 26)
scrollContainer:SetPoint("BOTTOMRIGHT", -36, 16) -- Space for scrollbar

-- Content frame
local contentFrame = CreateFrame("Frame", "AutoGZOptionsContent", scrollContainer)
contentFrame:SetWidth(scrollContainer:GetWidth())
scrollContainer:SetScrollChild(contentFrame)

-- Set width for content (important for ScrollFrame)
contentFrame:SetWidth(410)
contentFrame:SetHeight(600) -- Increased height for content and enough space for buttons

-- Enable checkbox
local enableCheckbox = CreateFrame("CheckButton", "AutoGZStandaloneEnableCheckbox", contentFrame, "ChatConfigCheckButtonTemplate")
enableCheckbox:SetPoint("TOPLEFT", contentFrame, "TOPLEFT", 10, -15) -- More margin from edge and top
_G[enableCheckbox:GetName() .. "Text"]:SetText("Enable AutoGZ")
enableCheckbox:SetChecked(Enabled)
enableCheckbox:SetScript("OnClick", function(self)
  Enabled = self:GetChecked()
  AutoGZDB.enabled = Enabled
  print("AutoGZ is now " .. (Enabled and "|cff00ff00enabled|r" or "|cffff0000disabled|r"))
end)

-- Cooldown settings header
local cooldownHeader = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
cooldownHeader:SetPoint("TOPLEFT", enableCheckbox, "BOTTOMLEFT", 0, -20) -- More spacing below
cooldownHeader:SetText("Cooldown Settings")

-- Global cooldown
local globalCooldownLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
globalCooldownLabel:SetPoint("TOPLEFT", cooldownHeader, "BOTTOMLEFT", 10, -12) -- Indented and spaced
globalCooldownLabel:SetText("Global Cooldown (sec):")

local globalCooldownSlider = CreateFrame("Slider", "AutoGZStandaloneGlobalCooldownSlider", contentFrame, "OptionsSliderTemplate")
globalCooldownSlider:SetPoint("TOPLEFT", globalCooldownLabel, "BOTTOMLEFT", 0, -15) -- More space between label and slider
globalCooldownSlider:SetWidth(200)
globalCooldownSlider:SetMinMaxValues(0, 60)
globalCooldownSlider:SetValueStep(1)
globalCooldownSlider:SetValue(globalCooldown)
globalCooldownSlider.tooltipText = "Time in seconds between two congratulations in guild chat"
_G[globalCooldownSlider:GetName() .. "Low"]:SetText("0")
_G[globalCooldownSlider:GetName() .. "High"]:SetText("60")
_G[globalCooldownSlider:GetName() .. "Text"]:SetText(globalCooldown)

globalCooldownSlider:SetScript("OnValueChanged", function(self, value)
  value = math.floor(value)
  globalCooldown = value
  AutoGZDB.globalCooldown = value
  _G[self:GetName() .. "Text"]:SetText(value)
end)

-- Player cooldown
local playerCooldownLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
playerCooldownLabel:SetPoint("TOPLEFT", globalCooldownSlider, "BOTTOMLEFT", 0, -25) -- More spacing below
playerCooldownLabel:SetText("Player Cooldown (sec):")

local playerCooldownSlider = CreateFrame("Slider", "AutoGZStandalonePlayerCooldownSlider", contentFrame, "OptionsSliderTemplate")
playerCooldownSlider:SetPoint("TOPLEFT", playerCooldownLabel, "BOTTOMLEFT", 0, -15) -- More space between label and slider
playerCooldownSlider:SetWidth(200)
playerCooldownSlider:SetMinMaxValues(10, 300)
playerCooldownSlider:SetValueStep(10)
playerCooldownSlider:SetValue(playerCooldown)
playerCooldownSlider.tooltipText = "Time in seconds before a player can receive another congratulations"
_G[playerCooldownSlider:GetName() .. "Low"]:SetText("10")
_G[playerCooldownSlider:GetName() .. "High"]:SetText("300")
_G[playerCooldownSlider:GetName() .. "Text"]:SetText(playerCooldown)

playerCooldownSlider:SetScript("OnValueChanged", function(self, value)
  value = math.floor(value / 10) * 10  -- Round to nearest 10
  playerCooldown = value
  AutoGZDB.playerCooldown = value
  _G[self:GetName() .. "Text"]:SetText(value)
end)

-- Message management header
local messagesHeader = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
-- Anchor directly below the player cooldown slider, but offset to align with main section
messagesHeader:SetPoint("TOPLEFT", playerCooldownSlider, "BOTTOMLEFT", -10, -25) -- Spacing below and remove indentation
messagesHeader:SetText("Message Management")

-- Add new message
local newMessageLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
newMessageLabel:SetPoint("TOPLEFT", messagesHeader, "BOTTOMLEFT", 10, -12) -- Indented and spaced
newMessageLabel:SetText("New Message:")

local newMessageEditBox = CreateFrame("EditBox", "AutoGZStandaloneNewMessageEditBox", contentFrame, "InputBoxTemplate")
newMessageEditBox:SetPoint("TOPLEFT", newMessageLabel, "BOTTOMLEFT", 0, -8) -- No extra indentation
newMessageEditBox:SetWidth(260) -- Narrower to make room for button
newMessageEditBox:SetHeight(20)
newMessageEditBox:SetAutoFocus(false)

local addMessageButton = CreateFrame("Button", "AutoGZStandaloneAddMessageButton", contentFrame, "UIPanelButtonTemplate")
addMessageButton:SetPoint("LEFT", newMessageEditBox, "RIGHT", 10, 0)
addMessageButton:SetWidth(100)
addMessageButton:SetHeight(22)
addMessageButton:SetText("Add")
addMessageButton:SetScript("OnClick", function()
  local text = newMessageEditBox:GetText()
  if text ~= "" then
    table.insert(messages, text)
    AutoGZDB.messages = messages
    print("New message (#" .. #messages .. "): " .. text)
    newMessageEditBox:SetText("")
    UpdateMessagesList()
  end
end)
  
  -- Message List
local messagesListLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
messagesListLabel:SetPoint("TOPLEFT", newMessageLabel, "TOPLEFT", 0, -50) -- Same horizontal position as "New Message:"
messagesListLabel:SetText("Existing Messages:")

-- Create ScrollFrame for the messages
local listFrame = CreateFrame("Frame", "AutoGZStandaloneMessagesListFrame", contentFrame)
listFrame:SetPoint("TOPLEFT", messagesListLabel, "BOTTOMLEFT", 0, -8) -- Not indented
listFrame:SetWidth(400) -- Full width
listFrame:SetHeight(270) -- Optimized height for 13 entries

-- ScrollFrame background
local listBg = listFrame:CreateTexture(nil, "BACKGROUND")
listBg:SetAllPoints()
listBg:SetColorTexture(0, 0, 0, 0.2)

-- Create FauxScrollFrame
local scrollFrame = CreateFrame("ScrollFrame", "AutoGZStandaloneMessagesScrollFrame", listFrame, "FauxScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 0, 0)
scrollFrame:SetPoint("BOTTOMRIGHT", -30, 0)

-- Message objects for the list
local messageItems = {}
for i = 1, 9 do -- Reduced number to 9 visible entries for larger spacing
  local item = CreateFrame("Button", "AutoGZStandaloneMessageItem" .. i, scrollFrame)
  item:SetHeight(25) -- Standard button height, dynamically adjusted
  item:SetWidth(370)

  -- We set the position later in UpdateMessagesList to allow dynamic adjustment

  -- Message text
  item.text = item:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  item.text:SetPoint("TOPLEFT", 5, -1) -- Minimal top margin
  item.text:SetWidth(340)
  item.text:SetJustifyH("LEFT")
  item.text:SetSpacing(1) -- More compact line spacing within the text
  -- Delete Button
item.delete = CreateFrame("Button", "AutoGZStandaloneDeleteButton" .. i, item)
item.delete:SetPoint("RIGHT", 0, 0)
item.delete:SetWidth(20)
item.delete:SetHeight(20)
item.delete:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-UP")
item.delete:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
item.delete:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
item.delete.id = 0

item.delete:SetScript("OnClick", function(self)
  local id = self.id
  if id and messages[id] then
    local old = messages[id]
    table.remove(messages, id)
    AutoGZDB.messages = messages
    print("Message #" .. id .. " removed: " .. old)
    UpdateMessagesList()
  end
end)

messageItems[i] = item
end

-- Create Buttons Frame (separate container for the buttons)
local buttonsFrame = CreateFrame("Frame", "AutoGZButtonsFrame", contentFrame)
-- Positioning directly below the message list
buttonsFrame:SetPoint("TOPLEFT", listFrame, "BOTTOMLEFT", 0, -20) -- 20px spacing below the list
buttonsFrame:SetWidth(400)
buttonsFrame:SetHeight(40)

-- Test button in the separate container
local testButton = CreateFrame("Button", "AutoGZStandaloneTestButton", buttonsFrame, "UIPanelButtonTemplate")
testButton:SetPoint("CENTER", buttonsFrame, "CENTER", -75, 0) -- Left of center in the container
testButton:SetWidth(110)
testButton:SetHeight(26) -- Larger for better visibility
testButton:SetText("Test")
testButton:SetScript("OnClick", function()
  local name = UnitName("player")
  local text = string.format(messages[random(#messages)], name)
  SendChatMessage(text, "WHISPER", nil, UnitName("player"))
end)

-- Reset button for standard messages in the separate container
local resetButton = CreateFrame("Button", "AutoGZStandaloneResetButton", buttonsFrame, "UIPanelButtonTemplate")
resetButton:SetPoint("CENTER", buttonsFrame, "CENTER", 75, 0) -- Right of center in the container
resetButton:SetWidth(150)
resetButton:SetHeight(26) -- Larger for better visibility
resetButton:SetText("Default Messages")
resetButton:SetScript("OnClick", function()
  StaticPopupDialogs["AUTOGZ_RESET_CONFIRM"] = {
    text = "Do you really want to reset all messages to their default values?",
    button1 = "Yes",
    button2 = "No",
    OnAccept = function()
      messages = CopyTable(defaultMessages)
      AutoGZDB.messages = messages
      print("AutoGZ: Messages have been reset to default values.")
      UpdateMessagesList()
      -- Scroll to the beginning of the scroll frame
      if _G["AutoGZResetScroll"] then
        _G["AutoGZResetScroll"]()
      end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
  }
  StaticPopup_Show("AUTOGZ_RESET_CONFIRM")
end)

-- Define the update function for the list as a global variable
_G["UpdateMessagesList"] = function()
  local numMessages = #messages
  FauxScrollFrame_Update(scrollFrame, numMessages, 9, 20) -- Reduced to 9 visible entries
  local offset = FauxScrollFrame_GetOffset(scrollFrame)
  
  -- Uniform spacing between list elements
  local ITEM_SPACING = 15 -- Reduced spacing between messages for more room
  
  for i = 1, 9 do -- 9 visible entries for optimal display with increased spacing
    local index = i + offset
    local item = messageItems[i]
    
    if index <= numMessages then
      -- Format and display message
      local message = messages[index]
      -- Format with indentation for multi-line messages
      local formattedMsg = index .. ". " .. message:gsub("\n", "\n     ")
      item.text:SetText(formattedMsg)
      
      -- Dynamically adjust height based on the number of lines
      local lineCount = 1
      for _ in message:gmatch("\n") do
        lineCount = lineCount + 1
      end
      
      -- Set dynamic height based on line count, optimized for 13 entries
      local textHeight = 11 * lineCount + 6 -- Optimized base height + line height
      item:SetHeight(textHeight)
      
      -- Set the position of the first element
      if i == 1 then
        item:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 5, 0)
      else
        -- Clear previous points and set new ones
        item:ClearAllPoints()
        item:SetPoint("TOPLEFT", messageItems[i-1], "BOTTOMLEFT", 0, -ITEM_SPACING)
      end
      
      item.delete.id = index
      item:Show()
    else
      item:Hide()
    end
  end
end

scrollFrame:SetScript("OnVerticalScroll", function(self, offset)
  FauxScrollFrame_OnVerticalScroll(self, offset, 20, UpdateMessagesList) -- Reduced line height for scrolling
end)

-- Position the buttons below the list with optimal spacing
local function UpdateButtonsPosition()
  -- Ensure buttons are always below the list
  buttonsFrame:ClearAllPoints()
  buttonsFrame:SetPoint("TOPLEFT", listFrame, "BOTTOMLEFT", 0, -20) -- 20px spacing below the list
  buttonsFrame:Show()
end

AutoGZOptionsFrame:SetScript("OnShow", function()
  UpdateMessagesList()
end)

-- Scroll to the beginning of the scroll frame after resetting messages
local function ResetScroll()
  scrollContainer:SetVerticalScroll(0)
end

-- Make the ScrollToTop function globally available
_G["AutoGZResetScroll"] = ResetScroll

-- Adjust the height of the content frame, considering the button position
local function UpdateContentHeight()
  -- Calculate the necessary height based on the button position
  local requiredHeight = math.abs(buttonsFrame:GetBottom() - contentFrame:GetTop()) + 30
  
  -- Set height, but with an optimized minimum value for exactly 13 entries
  contentFrame:SetHeight(math.max(requiredHeight, 430))
  
  -- Ensure the buttons are visible
  buttonsFrame:Show()
end

-- After changes to the message list, also update the size
local originalUpdateMessagesList = _G["UpdateMessagesList"]
_G["UpdateMessagesList"] = function()
  originalUpdateMessagesList()
  -- Reposition buttons and then adjust height
  UpdateButtonsPosition()
  C_Timer.After(0.05, UpdateContentHeight)
end

-- To ensure all elements are properly positioned, the initial function call is delayed.


-- Delay the initial function call so that all elements are positioned correctly
C_Timer.After(0.1, UpdateContentHeight)

return AutoGZOptionsFrame
end

-- Create interface options
local function CreateInterfaceOptions()

-- Title
local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("AutoGZ - Automatic Achievement Congratulations")

-- Enable Checkbox
local enableCheckbox = CreateFrame("CheckButton", "AutoGZEnableCheckbox", panel, "InterfaceOptionsCheckButtonTemplate")
enableCheckbox:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
_G[enableCheckbox:GetName() .. "Text"]:SetText("Enable AutoGZ")
enableCheckbox:SetChecked(Enabled)
enableCheckbox:SetScript("OnClick", function(self)
  Enabled = self:GetChecked()
  AutoGZDB.enabled = Enabled
  print("AutoGZ is now " .. (Enabled and "|cff00ff00enabled|r" or "|cffff0000disabled|r"))
end)

-- Cooldown settings header
local cooldownHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
cooldownHeader:SetPoint("TOPLEFT", enableCheckbox, "BOTTOMLEFT", 0, -16)
cooldownHeader:SetText("Cooldown Settings")

-- Global Cooldown
local globalCooldownLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
globalCooldownLabel:SetPoint("TOPLEFT", cooldownHeader, "BOTTOMLEFT", 0, -8)
globalCooldownLabel:SetText("Global Cooldown (Sec.):")

local globalCooldownSlider = CreateFrame("Slider", "AutoGZGlobalCooldownSlider", panel, "OptionsSliderTemplate")
globalCooldownSlider:SetPoint("TOPLEFT", globalCooldownLabel, "BOTTOMLEFT", 0, -8)
globalCooldownSlider:SetWidth(200)
globalCooldownSlider:SetMinMaxValues(0, 60)
globalCooldownSlider:SetValueStep(1)
globalCooldownSlider:SetValue(globalCooldown)
globalCooldownSlider.tooltipText = "Time in seconds between two congratulations in guild chat"
_G[globalCooldownSlider:GetName() .. "Low"]:SetText("0")
_G[globalCooldownSlider:GetName() .. "High"]:SetText("60")
_G[globalCooldownSlider:GetName() .. "Text"]:SetText(globalCooldown)

globalCooldownSlider:SetScript("OnValueChanged", function(self, value)
  value = math.floor(value)
  globalCooldown = value
  AutoGZDB.globalCooldown = value
  _G[self:GetName() .. "Text"]:SetText(value)
end)

-- Player Cooldown
local playerCooldownLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
playerCooldownLabel:SetPoint("TOPLEFT", globalCooldownSlider, "BOTTOMLEFT", 0, -16)
playerCooldownLabel:SetText("Player Cooldown (Sec.):")

local playerCooldownSlider = CreateFrame("Slider", "AutoGZPlayerCooldownSlider", panel, "OptionsSliderTemplate")
playerCooldownSlider:SetPoint("TOPLEFT", playerCooldownLabel, "BOTTOMLEFT", 0, -8)
playerCooldownSlider:SetWidth(200)
playerCooldownSlider:SetMinMaxValues(10, 300)
playerCooldownSlider:SetValueStep(10)
playerCooldownSlider:SetValue(playerCooldown)
playerCooldownSlider.tooltipText = "Time in seconds before a player can receive another congratulation"
_G[playerCooldownSlider:GetName() .. "Low"]:SetText("10")
_G[playerCooldownSlider:GetName() .. "High"]:SetText("300")
_G[playerCooldownSlider:GetName() .. "Text"]:SetText(playerCooldown)

playerCooldownSlider:SetScript("OnValueChanged", function(self, value)
  value = math.floor(value / 10) * 10 -- Round to steps of 10
  playerCooldown = value
  AutoGZDB.playerCooldown = value
  _G[self:GetName() .. "Text"]:SetText(value)
end)

-- Message management header
local messagesHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
messagesHeader:SetPoint("TOPLEFT", playerCooldownSlider, "BOTTOMLEFT", 0, -16)
messagesHeader:SetText("Message Management")

-- Add new message
local newMessageLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
newMessageLabel:SetPoint("TOPLEFT", messagesHeader, "BOTTOMLEFT", 0, -8)
newMessageLabel:SetText("New Message:")

local newMessageEditBox = CreateFrame("EditBox", "AutoGZNewMessageEditBox", panel, "InputBoxTemplate")
newMessageEditBox:SetPoint("TOPLEFT", newMessageLabel, "BOTTOMLEFT", 0, -8)
newMessageEditBox:SetWidth(300)
newMessageEditBox:SetHeight(20)
newMessageEditBox:SetAutoFocus(false)

local addMessageButton = CreateFrame("Button", "AutoGZAddMessageButton", panel, "UIPanelButtonTemplate")
addMessageButton:SetPoint("LEFT", newMessageEditBox, "RIGHT", 10, 0)
addMessageButton:SetWidth(100)
addMessageButton:SetHeight(22)
addMessageButton:SetText("Add")
addMessageButton:SetScript("OnClick", function()
  local text = newMessageEditBox:GetText()
  if text ~= "" then
    table.insert(messages, text)
    AutoGZDB.messages = messages
    print("New saying (#" .. #messages .. "): " .. text)
    newMessageEditBox:SetText("")
    UpdateMessagesList()
  end
end)

-- Message list
local messagesListLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
messagesListLabel:SetPoint("TOPLEFT", newMessageEditBox, "BOTTOMLEFT", 0, -16)
messagesListLabel:SetText("Existing Messages:")

-- Create scroll frame for the messages
local listFrame = CreateFrame("Frame", "AutoGZMessagesListFrame", panel)
listFrame:SetPoint("TOPLEFT", messagesListLabel, "BOTTOMLEFT", 0, -8)
listFrame:SetWidth(400)
listFrame:SetHeight(200)

-- Scroll frame background
local listBg = listFrame:CreateTexture(nil, "BACKGROUND")
listBg:SetAllPoints()
listBg:SetColorTexture(0, 0, 0, 0.2)

-- Create FauxScrollFrame
local scrollFrame = CreateFrame("ScrollFrame", "AutoGZMessagesScrollFrame", listFrame, "FauxScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 0, 0)
scrollFrame:SetPoint("BOTTOMRIGHT", -30, 0)

-- Message objects for the list
local messageItems = {}
for i = 1, 8 do -- 8 visible entries
  local item = CreateFrame("Button", "AutoGZMessageItem" .. i, scrollFrame)
  item:SetHeight(25)
  item:SetWidth(370)

  if i == 1 then
    item:SetPoint("TOPLEFT", 5, 0)
  else
    item:SetPoint("TOPLEFT", messageItems[i-1], "BOTTOMLEFT", 0, 0)
  end

  -- Message text
  item.text = item:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  item.text:SetPoint("LEFT", 5, 0)
  item.text:SetWidth(340)
  item.text:SetJustifyH("LEFT")

  -- Delete button
  item.delete = CreateFrame("Button", "AutoGZDeleteButton" .. i, item)
  item.delete:SetPoint("RIGHT", 0, 0)
  item.delete:SetWidth(20)
  item.delete:SetHeight(20)
  item.delete:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-UP")
  item.delete:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
  item.delete:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
  item.delete.id = 0

  item.delete:SetScript("OnClick", function(self)
    local id = self.id
    if id and messages[id] then
      local old = messages[id]
      table.remove(messages, id)
      AutoGZDB.messages = messages
      print("Saying #" .. id .. " removed: " .. old)
      UpdateMessagesList()
    end
  end)

  messageItems[i] = item
end

-- Update function for the list (globally defined)
_G["UpdateMessagesList"] = function()
  local numMessages = #messages
  FauxScrollFrame_Update(scrollFrame, numMessages, 8, 25)
  local offset = FauxScrollFrame_GetOffset(scrollFrame)

  for i = 1, 8 do
    local index = i + offset
    local item = messageItems[i]

    if index <= numMessages then
      item.text:SetText(index .. ". " .. messages[index])
      item.delete.id = index
      item:Show()
    else
      item:Hide()
    end
  end
end

scrollFrame:SetScript("OnVerticalScroll", function(self, offset)
  FauxScrollFrame_OnVerticalScroll(self, offset, 25, UpdateMessagesList)
end)

panel:SetScript("OnShow", function()
  UpdateMessagesList()
end)

-- Test button
local testButton = CreateFrame("Button", "AutoGZTestButton", panel, "UIPanelButtonTemplate")
testButton:SetPoint("TOPLEFT", listFrame, "BOTTOMLEFT", 0, -16)
testButton:SetWidth(100)
testButton:SetHeight(22)
testButton:SetText("Test")
testButton:SetScript("OnClick", function()
  local name = UnitName("player")
  local text = string.format(messages[random(#messages)], name)
  SendChatMessage(text, "WHISPER", nil, UnitName("player"))
end)

-- We have already implemented the options in CreateOptionsFrame(), so we don't need to do anything here.
enableCheckbox:SetPoint("TOPLEFT", 10, -10)
getglobal(enableCheckbox:GetName() .. "Text"):SetText("Enable AutoGZ")
enableCheckbox:SetChecked(Enabled)
enableCheckbox:SetScript("OnClick", function(self)
  Enabled = self:GetChecked()
  AutoGZDB.enabled = Enabled
  print("AutoGZ is now " .. (Enabled and "|cff00ff00enabled|r" or "|cffff0000disabled|r"))
end)

-- Cooldown settings header
local cooldownHeader = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
cooldownHeader:SetPoint("TOPLEFT", enableCheckbox, "BOTTOMLEFT", 0, -16)
cooldownHeader:SetText("Cooldown Settings")

-- Global Cooldown
local globalCooldownLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
globalCooldownLabel:SetPoint("TOPLEFT", cooldownHeader, "BOTTOMLEFT", 0, -8)
globalCooldownLabel:SetText("Global Cooldown (Sec.):")

local globalCooldownSlider = CreateFrame("Slider", "AutoGZGlobalCooldownSlider", contentFrame, "OptionsSliderTemplate")
globalCooldownSlider:SetPoint("TOPLEFT", globalCooldownLabel, "BOTTOMLEFT", 0, -8)
globalCooldownSlider:SetWidth(200)
globalCooldownSlider:SetMinMaxValues(0, 60)
globalCooldownSlider:SetValueStep(1)
globalCooldownSlider:SetValue(globalCooldown)
globalCooldownSlider.tooltipText = "Time in seconds between two congratulations in guild chat"
_G[globalCooldownSlider:GetName() .. "Low"]:SetText("0")
_G[globalCooldownSlider:GetName() .. "High"]:SetText("60")
_G[globalCooldownSlider:GetName() .. "Text"]:SetText(globalCooldown)

globalCooldownSlider:SetScript("OnValueChanged", function(self, value)
  value = math.floor(value)
  globalCooldown = value
  AutoGZDB.globalCooldown = value
  _G[self:GetName() .. "Text"]:SetText(value)
end)

-- Player Cooldown
local playerCooldownLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
playerCooldownLabel:SetPoint("TOPLEFT", globalCooldownSlider, "BOTTOMLEFT", 0, -16)
playerCooldownLabel:SetText("Player Cooldown (Sec.):")

local playerCooldownSlider = CreateFrame("Slider", "AutoGZPlayerCooldownSlider", contentFrame, "OptionsSliderTemplate")
playerCooldownSlider:SetPoint("TOPLEFT", playerCooldownLabel, "BOTTOMLEFT", 0, -8)
playerCooldownSlider:SetWidth(200)
playerCooldownSlider:SetMinMaxValues(10, 300)
playerCooldownSlider:SetValueStep(10)
playerCooldownSlider:SetValue(playerCooldown)
playerCooldownSlider.tooltipText = "Time in seconds before a player can receive another congratulation"
_G[playerCooldownSlider:GetName() .. "Low"]:SetText("10")
_G[playerCooldownSlider:GetName() .. "High"]:SetText("300")
_G[playerCooldownSlider:GetName() .. "Text"]:SetText(playerCooldown)

playerCooldownSlider:SetScript("OnValueChanged", function(self, value)
  value = math.floor(value / 10) * 10 -- Round to steps of 10
  playerCooldown = value
  AutoGZDB.playerCooldown = value
  _G[self:GetName() .. "Text"]:SetText(value)
end)

-- Message management header
local messagesHeader = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
messagesHeader:SetPoint("TOPLEFT", playerCooldownSlider, "BOTTOMLEFT", 0, -16)
messagesHeader:SetText("Message Management")

-- Add new message
local newMessageLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
newMessageLabel:SetPoint("TOPLEFT", messagesHeader, "BOTTOMLEFT", 0, -8)
newMessageLabel:SetText("New Message:")

local newMessageEditBox = CreateFrame("EditBox", "AutoGZNewMessageEditBox", contentFrame, "InputBoxTemplate")
newMessageEditBox:SetPoint("TOPLEFT", newMessageLabel, "BOTTOMLEFT", 0, -8)
newMessageEditBox:SetWidth(300)
newMessageEditBox:SetHeight(20)
newMessageEditBox:SetAutoFocus(false)

local addMessageButton = CreateFrame("Button", "AutoGZAddMessageButton", contentFrame, "UIPanelButtonTemplate")
addMessageButton:SetPoint("LEFT", newMessageEditBox, "RIGHT", 10, 0)
addMessageButton:SetWidth(100)
addMessageButton:SetHeight(22)
addMessageButton:SetText("Add")
addMessageButton:SetScript("OnClick", function()
  local text = newMessageEditBox:GetText()
  if text ~= "" then
    table.insert(messages, text)
    AutoGZDB.messages = messages
    print("New saying (#" .. #messages .. "): " .. text)
    newMessageEditBox:SetText("")
    UpdateMessagesList()
  end
end)

-- Message list
local messagesListLabel = contentFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
messagesListLabel:SetPoint("TOPLEFT", newMessageEditBox, "BOTTOMLEFT", 0, -16)
messagesListLabel:SetText("Existing Messages:")

-- Create a scroll frame for the messages
local listFrame = CreateFrame("Frame", "AutoGZMessagesListFrame", contentFrame)
listFrame:SetPoint("TOPLEFT", messagesListLabel, "BOTTOMLEFT", 0, -8)
listFrame:SetWidth(400)
listFrame:SetHeight(200)

-- Scroll frame background
local listBg = listFrame:CreateTexture(nil, "BACKGROUND")
listBg:SetAllPoints()
listBg:SetColorTexture(0, 0, 0, 0.2)

-- Create FauxScrollFrame
local scrollFrame = CreateFrame("ScrollFrame", "AutoGZMessagesScrollFrame", listFrame, "FauxScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 0, 0)
scrollFrame:SetPoint("BOTTOMRIGHT", -30, 0)

-- Message objects for the list
local messageItems = {}
for i = 1, 8 do -- 8 visible entries
  local item = CreateFrame("Button", "AutoGZMessageItem" .. i, scrollFrame)
  item:SetHeight(25)
  item:SetWidth(370)

  if i == 1 then
    item:SetPoint("TOPLEFT", 5, 0)
  else
    item:SetPoint("TOPLEFT", messageItems[i-1], "BOTTOMLEFT", 0, 0)
  end

  -- Message text
  item.text = item:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  item.text:SetPoint("LEFT", 5, 0)
  item.text:SetWidth(340)
  item.text:SetJustifyH("LEFT")

  -- Delete button
  item.delete = CreateFrame("Button", "AutoGZDeleteButton" .. i, item)
  item.delete:SetPoint("RIGHT", 0, 0)
  item.delete:SetWidth(20)
  item.delete:SetHeight(20)
  item.delete:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-UP")
  item.delete:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
  item.delete:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
  item.delete.id = 0

  item.delete:SetScript("OnClick", function(self)
    local id = self.id
    if id and messages[id] then
      local old = messages[id]
      table.remove(messages, id)
      AutoGZDB.messages = messages
      print("Saying #" .. id .. " removed: " .. old)
      UpdateMessagesList()
    end
  end)

  messageItems[i] = item
end

-- Update function for the list (globally defined)
_G["UpdateMessagesList"] = function()
  local numMessages = #messages
  FauxScrollFrame_Update(scrollFrame, numMessages, 8, 25)
  local offset = FauxScrollFrame_GetOffset(scrollFrame)

  for i = 1, 8 do
    local index = i + offset
    local item = messageItems[i]

    if index <= numMessages then
      item.text:SetText(index .. ". " .. messages[index])
      item.delete.id = index
      item:Show()
    else
      item:Hide()
    end
  end
end

scrollFrame:SetScript("OnVerticalScroll", function(self, offset)
  FauxScrollFrame_OnVerticalScroll(self, offset, 25, UpdateMessagesList)
end)

-- Initial update
optionsFrame:SetScript("OnShow", function()
  if UpdateMessagesList then
    UpdateMessagesList()
  end
end)

-- Test button
local testButton = CreateFrame("Button", "AutoGZTestButton", contentFrame, "UIPanelButtonTemplate")
testButton:SetPoint("TOPLEFT", listFrame, "BOTTOMLEFT", 0, -16)
testButton:SetWidth(100)
testButton:SetHeight(22)
testButton:SetText("Test")
testButton:SetScript("OnClick", function()
  local name = UnitName("player")
  local text = string.format(messages[random(#messages)], name)
  SendChatMessage(text, "WHISPER", nil, UnitName("player"))
end)

-- Title
local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("AutoGZ - Automatic Achievement Congratulations")

-- Enable Checkbox
local enableCheckbox = CreateFrame("CheckButton", "AutoGZEnableCheckbox", panel, "InterfaceOptionsCheckButtonTemplate")
enableCheckbox:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
enableCheckbox.Text:SetText("Enable AutoGZ")
enableCheckbox:SetChecked(Enabled)
enableCheckbox:SetScript("OnClick", function(self)
  Enabled = self:GetChecked()
  AutoGZDB.enabled = Enabled
  print("AutoGZ is now " .. (Enabled and "|cff00ff00enabled|r" or "|cffff0000disabled|r"))
end)

-- Cooldown settings header
local cooldownHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
cooldownHeader:SetPoint("TOPLEFT", enableCheckbox, "BOTTOMLEFT", 0, -16)
cooldownHeader:SetText("Cooldown Settings")

-- Global Cooldown
local globalCooldownLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
globalCooldownLabel:SetPoint("TOPLEFT", cooldownHeader, "BOTTOMLEFT", 0, -8)
globalCooldownLabel:SetText("Global Cooldown (Sec.):")

local globalCooldownSlider = CreateFrame("Slider", "AutoGZGlobalCooldownSlider", panel, "OptionsSliderTemplate")
globalCooldownSlider:SetPoint("TOPLEFT", globalCooldownLabel, "BOTTOMLEFT", 0, -8)
globalCooldownSlider:SetWidth(200)
globalCooldownSlider:SetMinMaxValues(0, 60)
globalCooldownSlider:SetValueStep(1)
globalCooldownSlider:SetValue(globalCooldown)
globalCooldownSlider.tooltipText = "Time in seconds between two congratulations in guild chat"
getglobal(globalCooldownSlider:GetName() .. "Low"):SetText("0")
getglobal(globalCooldownSlider:GetName() .. "High"):SetText("60")
getglobal(globalCooldownSlider:GetName() .. "Text"):SetText(globalCooldown)

globalCooldownSlider:SetScript("OnValueChanged", function(self, value)
  value = math.floor(value)
  globalCooldown = value
  AutoGZDB.globalCooldown = value
  getglobal(self:GetName() .. "Text"):SetText(value)
end)

-- Player Cooldown
local playerCooldownLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
playerCooldownLabel:SetPoint("TOPLEFT", globalCooldownSlider, "BOTTOMLEFT", 0, -16)
playerCooldownLabel:SetText("Player Cooldown (Sec.):")

local playerCooldownSlider = CreateFrame("Slider", "AutoGZPlayerCooldownSlider", panel, "OptionsSliderTemplate")
playerCooldownSlider:SetPoint("TOPLEFT", playerCooldownLabel, "BOTTOMLEFT", 0, -8)
playerCooldownSlider:SetWidth(200)
playerCooldownSlider:SetMinMaxValues(10, 300)
playerCooldownSlider:SetValueStep(10)
playerCooldownSlider:SetValue(playerCooldown)
playerCooldownSlider.tooltipText = "Time in seconds before a player can receive another congratulation"
getglobal(playerCooldownSlider:GetName() .. "Low"):SetText("10")
getglobal(playerCooldownSlider:GetName() .. "High"):SetText("300")
getglobal(playerCooldownSlider:GetName() .. "Text"):SetText(playerCooldown)

playerCooldownSlider:SetScript("OnValueChanged", function(self, value)
  value = math.floor(value / 10) * 10 -- Round to steps of 10
  playerCooldown = value
  AutoGZDB.playerCooldown = value
  getglobal(self:GetName() .. "Text"):SetText(value)
end)

-- Message management header
local messagesHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
messagesHeader:SetPoint("TOPLEFT", playerCooldownSlider, "BOTTOMLEFT", 0, -16)
messagesHeader:SetText("Message Management")

-- Add new message
local newMessageLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
newMessageLabel:SetPoint("TOPLEFT", messagesHeader, "BOTTOMLEFT", 0, -8)
newMessageLabel:SetText("New Message:")

local newMessageEditBox = CreateFrame("EditBox", "AutoGZNewMessageEditBox", panel, "InputBoxTemplate")
newMessageEditBox:SetPoint("TOPLEFT", newMessageLabel, "BOTTOMLEFT", 0, -8)
newMessageEditBox:SetWidth(300)
newMessageEditBox:SetHeight(20)
newMessageEditBox:SetAutoFocus(false)

local addMessageButton = CreateFrame("Button", "AutoGZAddMessageButton", panel, "UIPanelButtonTemplate")
addMessageButton:SetPoint("LEFT", newMessageEditBox, "RIGHT", 10, 0)
addMessageButton:SetWidth(100)
addMessageButton:SetHeight(22)
addMessageButton:SetText("Add")
addMessageButton:SetScript("OnClick", function()
  local text = newMessageEditBox:GetText()
  if text ~= "" then
    table.insert(messages, text)
    AutoGZDB.messages = messages
    print("New saying (#" .. #messages .. "): " .. text)
    newMessageEditBox:SetText("")
    panel.messagesList:Update()
  end
end)


-- Message list
local messagesListLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
messagesListLabel:SetPoint("TOPLEFT", newMessageEditBox, "BOTTOMLEFT", 0, -16)
messagesListLabel:SetText("Existing Messages:")

-- Create a scroll frame for the messages
local listFrame = CreateFrame("Frame", "AutoGZMessagesListFrame", panel)
listFrame:SetPoint("TOPLEFT", messagesListLabel, "BOTTOMLEFT", 0, -8)
listFrame:SetWidth(400)
listFrame:SetHeight(200)

-- Scroll frame background
local listBg = listFrame:CreateTexture(nil, "BACKGROUND")
listBg:SetAllPoints()
listBg:SetColorTexture(0, 0, 0, 0.2)

-- Create FauxScrollFrame
local scrollFrame = CreateFrame("ScrollFrame", "AutoGZMessagesScrollFrame", listFrame, "FauxScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 0, 0)
scrollFrame:SetPoint("BOTTOMRIGHT", -30, 0)

-- Message objects for the list
local messageItems = {}
for i = 1, 8 do -- 8 visible entries
  local item = CreateFrame("Button", "AutoGZMessageItem" .. i, scrollFrame)
  item:SetHeight(25)
  item:SetWidth(370)

  if i == 1 then
    item:SetPoint("TOPLEFT", 5, 0)
  else
    item:SetPoint("TOPLEFT", messageItems[i-1], "BOTTOMLEFT", 0, 0)
  end

  -- Message text
  item.text = item:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  item.text:SetPoint("LEFT", 5, 0)
  item.text:SetWidth(340)
  item.text:SetJustifyH("LEFT")

  -- Delete button
  item.delete = CreateFrame("Button", "AutoGZDeleteButton" .. i, item)
  item.delete:SetPoint("RIGHT", 0, 0)
  item.delete:SetWidth(20)
  item.delete:SetHeight(20)
  item.delete:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-UP")
  item.delete:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
  item.delete:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight")
  item.delete.id = 0

  item.delete:SetScript("OnClick", function(self)
    local id = self.id
    if id and messages[id] then
      local old = messages[id]
      table.remove(messages, id)
      AutoGZDB.messages = messages
      print("Saying #" .. id .. " removed: " .. old)
      panel.messagesList:Update()
    end
  end)

  messageItems[i] = item
end

-- Update function for the list
panel.messagesList = {}
panel.messagesList.Update = function()
  local numMessages = #messages
  FauxScrollFrame_Update(scrollFrame, numMessages, 8, 25)
  local offset = FauxScrollFrame_GetOffset(scrollFrame)

  for i = 1, 8 do
    local index = i + offset
    local item = messageItems[i]

    if index <= numMessages then
      item.text:SetText(index .. ". " .. messages[index])
      item.delete.id = index
      item:Show()
    else
      item:Hide()
    end
  end
end

scrollFrame:SetScript("OnVerticalScroll", function(self, offset)
  FauxScrollFrame_OnVerticalScroll(self, offset, 25, panel.messagesList.Update)
end)

panel:SetScript("OnShow", function()
  panel.messagesList:Update()
end)

-- Test button
local testButton = CreateFrame("Button", "AutoGZTestButton", panel, "UIPanelButtonTemplate")
testButton:SetPoint("TOPLEFT", listFrame, "BOTTOMLEFT", 0, -16)
testButton:SetWidth(100)
testButton:SetHeight(22)
testButton:SetText("Test")
testButton:SetScript("OnClick", function()
  local name = UnitName("player")
  local text = string.format(messages[random(#messages)], name)
  SendChatMessage(text, "WHISPER", nil, UnitName("player"))
end)

return AutoGZOptionsFrame
end

-- Frame & Events
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("GUILD_NEWS_UPDATE")

-- Minimap button for the options
local MinimapButton = CreateFrame("Button", "AutoGZMinimapButton", Minimap)
MinimapButton:SetSize(31, 31) -- Like TomeOfTeleportation
MinimapButton:SetFrameStrata("MEDIUM")
MinimapButton:SetMovable(true)
MinimapButton:EnableMouse(true)
MinimapButton:RegisterForDrag("LeftButton")
MinimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")

-- Position on the minimap (default position: 45 degrees)
MinimapButton.position = 45
-- Initial position is set by UpdateMinimapButtonPosition()

-- Texture and appearance
MinimapButton.icon = MinimapButton:CreateTexture(nil, "BACKGROUND")
MinimapButton.icon:SetSize(18, 18) -- Like TomeOfTeleportation
MinimapButton.icon:SetPoint("CENTER", MinimapButton, "CENTER", 0, 0) -- Precisely centered
MinimapButton.icon:SetTexture(236669)
MinimapButton.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- Standard round TexCoords

-- Border and highlight
MinimapButton.border = MinimapButton:CreateTexture(nil, "OVERLAY")
MinimapButton.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
MinimapButton.border:SetSize(50, 50) -- Like TomeOfTeleportation
MinimapButton.border:SetPoint("TOPLEFT", MinimapButton, "TOPLEFT")

-- Bring button to life
MinimapButton:SetScript("OnEnter", function(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:AddLine("AutoGZ Options")
  GameTooltip:AddLine("Left-click: Open options", 0.8, 0.8, 0.8)
  GameTooltip:AddLine("Right-click: " .. (Enabled and "disable AutoGZ" or "enable AutoGZ"), 0.8, 0.8, 0.8)
  GameTooltip:Show()
end)

MinimapButton:SetScript("OnLeave", function(self)
  GameTooltip:Hide()
end)

-- Functionality on click
MinimapButton:SetScript("OnClick", function(self, button)
  if button == "LeftButton" then
    -- Show options menu
    local frame = CreateOptionsFrame()

    if frame:IsShown() then
      frame:Hide()
    else
      frame:Show()
      if UpdateMessagesList then
        UpdateMessagesList()
      end
    end
  elseif button == "RightButton" then
    -- Toggle AutoGZ (without slash command)
    Enabled = not Enabled
    AutoGZDB.enabled = Enabled
    print("AutoGZ is now " .. (Enabled and "|cff00ff00enabled|r" or "|cffff0000disabled|r"))
  end
end)

-- Movement on the minimap
local function UpdateMinimapButtonPosition()
  -- Large radius like LibDBIcon so the button sits outside the minimap
  local radius = 110
  local angle = math.rad(MinimapButton.position or 45)
  local x = math.cos(angle) * radius
  local y = math.sin(angle) * radius

  -- Remove old anchors and set new ones
  MinimapButton:ClearAllPoints()
  MinimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

-- Instead of making the button freely movable, we follow the mouse on a circular path around the minimap
MinimapButton:SetScript("OnDragStart", function(self)
  self:RegisterForDrag("LeftButton")
  self.isMoving = true
end)

MinimapButton:SetScript("OnDragStop", function(self)
  self.isMoving = false

  -- Save position
  if AutoGZDB then
    AutoGZDB.minimapPos = MinimapButton.position
  end
end)

-- OnUpdate to let the button follow the mouse along the edge of the minimap
MinimapButton:SetScript("OnUpdate", function(self)
  if self.isMoving then
    local mx, my = Minimap:GetCenter()
    local px, py = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()

    px, py = px / scale, py / scale

    -- Calculate angle between minimap center and mouse
    local dx, dy = px - mx, py - my
    local angle = math.deg(math.atan2(dy, dx))

    -- Update position
    MinimapButton.position = angle
    UpdateMinimapButtonPosition()
  end
end)

-- Load position from settings
local function InitializeMinimapButton()
  if AutoGZDB and AutoGZDB.minimapPos then
    MinimapButton.position = AutoGZDB.minimapPos
  end
  UpdateMinimapButtonPosition()
  MinimapButton:Show()
end

frame:SetScript("OnEvent", function(self, event, addon, ...)
  if event == "ADDON_LOADED" then
    if addon == "AutoGZ" and not Initialized then
      Initialized       = true
      AutoGZDB          = AutoGZDB or {}
      Enabled           = AutoGZDB.enabled        ~= false
      messages          = AutoGZDB.messages       or defaultMessages
      globalCooldown    = AutoGZDB.globalCooldown or 10
      playerCooldown    = AutoGZDB.playerCooldown or 120

      -- Guild News API removed, so no initialization needed

      -- Initialize minimap button
      InitializeMinimapButton()

      -- Print load message
      print("AutoGZ loaded – Status: " .. (Enabled and "|cff00ff00enabled|r" or "|cffff0000disabled|r") .. " (Click the minimap button for options)")
    end
  -- GUILD_NEWS_UPDATE no longer needed
  end
end)

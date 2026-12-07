--------------------------------------------------------------------------------
-- Mentor - LifeLogGraph.lua
-- The gold graph of the Life log ("Gold graph" button in the Life log
-- window): your gold over time for the last 7 days, 30 days or everything
-- recorded. The points are recorded by LifeLog.lua
-- (characterDB.moneyHistory). Kept in its own file because LifeLog.lua is
-- close to Lua's limit of 200 local variables per file.
--
-- What it draws:
--   * a dark plot area with faint gold guide lines (gold values on the left)
--     and date lines (dates under the plot)
--   * the gold line with a soft glow, and a gold fill under it that fades
--     towards the bottom
--   * the highest and lowest point marked, with their value
--   * hover the plot: a line and dot follow the mouse, and a tooltip says
--     your gold at that time
--   * above the plot: gold now, the change in the range (and %), the peak
--     and the average change a day
--------------------------------------------------------------------------------

local _, Mentor = ...
local lifeLog = Mentor.LifeLog
local mainFrame = _G["MentorLifeLogFrame"]
local MENTOR_GOLD = { 1.00, 0.78, 0.10 }
local GAIN_COLOR = "|cff40ff40"
local LOSS_COLOR = "|cffff5050"

local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local GRAPH_WIDTH = 460
local GRAPH_HEIGHT = 300
local PLOT_LEFT, PLOT_RIGHT, PLOT_TOP, PLOT_BOTTOM = 64, 16, 78, 34
local GUIDE_LINE_COUNT = 5            -- horizontal lines, bottom to top
local DATE_LINE_COUNT = 4             -- vertical lines with a date under them
local FILL_COLUMN_WIDTH = 2           -- the fill under the line is drawn in columns this wide
local LINE_THICKNESS = 2
local GLOW_THICKNESS = 6
local MARKER_SIZE = 8
local SECONDS_PER_DAY = 86400
local GRAPH_RANGES = {
    { key = "week",  label = "7 days",  seconds = 7 * SECONDS_PER_DAY },
    { key = "month", label = "30 days", seconds = 30 * SECONDS_PER_DAY },
    { key = "all",   label = "All",     seconds = nil },
}
local MAX_PLOTTED_POINTS = 120
local goldGraph
local selectedGraphRange = "month"
local plottedPoints = {}              -- { time, copper, x, y } of the current drawing (for hovering)

local function FormatGoldShort(copperAmount)
    return lifeLog.FormatGold(copperAmount)
end

-- Short values for the axis: "1,250g", "45s".
local GOLD_ICON = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER_ICON = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local function FormatAxisGold(copperAmount)
    copperAmount = math.max(0, math.floor(copperAmount))
    if copperAmount >= 10000 then
        local goldText = tostring(math.floor(copperAmount / 10000 + 0.5)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
        return goldText .. GOLD_ICON
    end
    return math.floor(copperAmount / 100 + 0.5) .. SILVER_ICON
end

-- A faded fill colour from the line down (newer clients: SetGradient with
-- colour objects; older: SetGradientAlpha; else a flat transparent colour).
local function ApplyFillGradient(texture)
    texture:SetColorTexture(1, 1, 1, 1)
    if CreateColor and pcall(texture.SetGradient, texture, "VERTICAL",
        CreateColor(MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], 0.02),
        CreateColor(MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], 0.28)) then
        return
    end
    if texture.SetGradientAlpha and pcall(texture.SetGradientAlpha, texture, "VERTICAL",
        MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], 0.02, MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], 0.28) then
        return
    end
    texture:SetColorTexture(MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], 0.15)
end

local function CreateMarker(parentFrame, red, green, blue)
    local marker = parentFrame:CreateTexture(nil, "OVERLAY")
    marker:SetTexture("Interface\\COMMON\\Indicator-Gray")
    marker:SetVertexColor(red, green, blue, 1)
    marker:SetSize(MARKER_SIZE, MARKER_SIZE)
    marker:Hide()
    return marker
end

local function BuildGoldGraph()
    -- A WoW window ("Gold over time" in the title bar, Mentor's portrait) or
    -- Mentor's own box. The WoW window is taller: its title bar takes room.
    local nativeWindow = Mentor.NativeFrame and Mentor.NativeFrame.CreateWindow("MentorLifeLogGoldGraph", mainFrame, "Gold over time")
    local contentShift = nativeWindow and 6 or 0
    goldGraph = nativeWindow or CreateFrame("Frame", "MentorLifeLogGoldGraph", mainFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    goldGraph:SetSize(GRAPH_WIDTH, GRAPH_HEIGHT + contentShift)
    goldGraph:SetPoint("TOPLEFT", mainFrame, "TOPRIGHT", 2, 0)
    if nativeWindow then
        Mentor.NativeFrame.SetCloseAction(nativeWindow, function() goldGraph:Hide() end)
    elseif goldGraph.SetBackdrop then
        goldGraph:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        goldGraph:SetBackdropBorderColor(MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], 0.9)
        goldGraph.title = goldGraph:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        goldGraph.title:SetPoint("TOPLEFT", 12, -10)
        goldGraph.title:SetText("Gold over time")
    end

    -- Gold now (big) and the range's numbers, beside the portrait.
    local summaryLeft = nativeWindow and Mentor.NativeFrame.SUBTITLE_LEFT or 12
    local summaryTop = nativeWindow and (Mentor.NativeFrame.SUBTITLE_TOP + 2) or 28
    goldGraph.nowText = goldGraph:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    goldGraph.nowText:SetPoint("TOPLEFT", summaryLeft, -summaryTop)
    goldGraph.nowText:SetJustifyH("LEFT")
    goldGraph.summary = goldGraph:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    goldGraph.summary:SetPoint("TOPLEFT", goldGraph.nowText, "BOTTOMLEFT", 0, -3)
    goldGraph.summary:SetJustifyH("LEFT")

    -- Range buttons (top right, under the title bar).
    goldGraph.rangeButtons = {}
    local previousButton
    for rangeIndex = #GRAPH_RANGES, 1, -1 do
        local graphRange = GRAPH_RANGES[rangeIndex]
        local rangeButton = CreateFrame("Button", nil, goldGraph, "UIPanelButtonTemplate")
        rangeButton:SetSize(58, 20)
        if previousButton then
            rangeButton:SetPoint("RIGHT", previousButton, "LEFT", -3, 0)
        else
            rangeButton:SetPoint("TOPRIGHT", -12, nativeWindow and -32 or -9)
        end
        rangeButton:SetText(graphRange.label)
        rangeButton:SetScript("OnClick", function()
            selectedGraphRange = graphRange.key
            goldGraph.drawingSignature = nil
            lifeLog.RefreshGoldGraph()
        end)
        goldGraph.rangeButtons[graphRange.key] = rangeButton
        previousButton = rangeButton
    end

    -- The plot: a dark area with a thin gold edge.
    goldGraph.plot = CreateFrame("Frame", nil, goldGraph, BackdropTemplateMixin and "BackdropTemplate" or nil)
    goldGraph.plot:SetPoint("TOPLEFT", PLOT_LEFT, -PLOT_TOP - contentShift)
    goldGraph.plot:SetPoint("BOTTOMRIGHT", -PLOT_RIGHT, PLOT_BOTTOM)
    if goldGraph.plot.SetBackdrop then
        goldGraph.plot:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        goldGraph.plot:SetBackdropColor(0, 0, 0, 0.45)
        goldGraph.plot:SetBackdropBorderColor(MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], 0.25)
    end

    goldGraph.guideLines, goldGraph.guideLabels = {}, {}
    for guideIndex = 1, GUIDE_LINE_COUNT do
        local guideLine = goldGraph.plot:CreateTexture(nil, "BACKGROUND", nil, 1)
        guideLine:SetColorTexture(MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], 0.10)
        guideLine:SetHeight(1)
        goldGraph.guideLines[guideIndex] = guideLine
        local guideLabel = goldGraph:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        guideLabel:SetJustifyH("RIGHT")
        guideLabel:SetWidth(PLOT_LEFT - 8)
        guideLabel:SetTextColor(0.8, 0.8, 0.8)
        goldGraph.guideLabels[guideIndex] = guideLabel
    end
    goldGraph.dateLines, goldGraph.dateLabels = {}, {}
    for dateIndex = 1, DATE_LINE_COUNT do
        local dateLine = goldGraph.plot:CreateTexture(nil, "BACKGROUND", nil, 1)
        dateLine:SetColorTexture(MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], 0.07)
        dateLine:SetWidth(1)
        goldGraph.dateLines[dateIndex] = dateLine
        local dateLabel = goldGraph:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        goldGraph.dateLabels[dateIndex] = dateLabel
    end

    goldGraph.fillColumns = {}
    goldGraph.glowSegments, goldGraph.segments = {}, {}
    goldGraph.highMarker = CreateMarker(goldGraph.plot, 0.25, 1, 0.25)
    goldGraph.lowMarker = CreateMarker(goldGraph.plot, 1, 0.35, 0.35)
    goldGraph.highLabel = goldGraph.plot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    goldGraph.lowLabel = goldGraph.plot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

    -- Hover: a line and a dot follow the mouse.
    goldGraph.hoverLine = goldGraph.plot:CreateTexture(nil, "OVERLAY")
    goldGraph.hoverLine:SetColorTexture(1, 1, 1, 0.35)
    goldGraph.hoverLine:SetWidth(1)
    goldGraph.hoverLine:Hide()
    goldGraph.hoverMarker = CreateMarker(goldGraph.plot, MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3])
    goldGraph.plot:EnableMouse(true)
    goldGraph.plot:SetScript("OnUpdate", function(plotFrame)
        lifeLog.UpdateGoldGraphHover(plotFrame)
    end)
    goldGraph.plot:SetScript("OnLeave", function()
        goldGraph.hoverLine:Hide()
        goldGraph.hoverMarker:Hide()
        GameTooltip:Hide()
    end)

    goldGraph.emptyText = goldGraph.plot:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    goldGraph.emptyText:SetPoint("CENTER")
    goldGraph.emptyText:SetText("Not enough data yet - play a little and come back.")
    goldGraph:Hide()
end

-- A line between two points of the plot (a Line where the client has them,
-- otherwise a small dot at the end point).
local function GetLineSegment(segmentList, segmentIndex, thickness, alpha, drawLayer)
    local segment = segmentList[segmentIndex]
    if not segment then
        if goldGraph.plot.CreateLine then
            segment = goldGraph.plot:CreateLine(nil, drawLayer)
            segment:SetThickness(thickness)
        else
            segment = goldGraph.plot:CreateTexture(nil, drawLayer)
            segment:SetSize(thickness + 1, thickness + 1)
        end
        segment:SetColorTexture(MENTOR_GOLD[1], MENTOR_GOLD[2], MENTOR_GOLD[3], alpha)
        segmentList[segmentIndex] = segment
    end
    return segment
end

local function PlaceSegment(segment, startX, startY, endX, endY)
    if segment.SetStartPoint then
        segment:SetStartPoint("BOTTOMLEFT", goldGraph.plot, startX, startY)
        segment:SetEndPoint("BOTTOMLEFT", goldGraph.plot, endX, endY)
    else
        segment:ClearAllPoints()
        segment:SetPoint("CENTER", goldGraph.plot, "BOTTOMLEFT", endX, endY)
    end
    segment:Show()
end

local function GetFillColumn(columnIndex)
    local fillColumn = goldGraph.fillColumns[columnIndex]
    if not fillColumn then
        fillColumn = goldGraph.plot:CreateTexture(nil, "BORDER")
        ApplyFillGradient(fillColumn)
        goldGraph.fillColumns[columnIndex] = fillColumn
    end
    return fillColumn
end

-- Height of the line at plot position x (between the points around it).
local function GetLineHeightAt(plotX)
    for pointIndex = 1, #plottedPoints - 1 do
        local leftPoint, rightPoint = plottedPoints[pointIndex], plottedPoints[pointIndex + 1]
        if plotX <= rightPoint.x then
            local span = rightPoint.x - leftPoint.x
            local fraction = span > 0 and math.max(0, (plotX - leftPoint.x) / span) or 0
            return leftPoint.y + (rightPoint.y - leftPoint.y) * fraction
        end
    end
    return plottedPoints[#plottedPoints] and plottedPoints[#plottedPoints].y or 0
end

local function HideDrawing()
    for _, drawnList in ipairs({ goldGraph.segments, goldGraph.glowSegments, goldGraph.fillColumns }) do
        for _, drawnPart in ipairs(drawnList) do
            drawnPart:Hide()
        end
    end
    for _, drawnPart in ipairs({ goldGraph.highMarker, goldGraph.lowMarker, goldGraph.highLabel, goldGraph.lowLabel,
        goldGraph.hoverLine, goldGraph.hoverMarker }) do
        drawnPart:Hide()
    end
end

-- Marks a point (highest / lowest) with a dot and its value beside it.
local function PlaceMarker(marker, markerLabel, plotPoint, isAbove, plotWidth)
    marker:ClearAllPoints()
    marker:SetPoint("CENTER", goldGraph.plot, "BOTTOMLEFT", plotPoint.x, plotPoint.y)
    marker:Show()
    markerLabel:ClearAllPoints()
    -- Keep the label inside the plot: left of the dot near the right edge.
    local horizontalPoint = plotPoint.x > plotWidth * 0.75 and "RIGHT" or "LEFT"
    local verticalPoint = isAbove and "BOTTOM" or "TOP"
    markerLabel:SetPoint(verticalPoint .. horizontalPoint, marker, (isAbove and "TOP" or "BOTTOM") .. horizontalPoint,
        0, isAbove and 2 or -2)
    markerLabel:SetText(FormatGoldShort(plotPoint.copper))
    markerLabel:Show()
end

function lifeLog.RefreshGoldGraph()
    local characterDB = lifeLog.GetCharacterDB()
    if not (goldGraph and goldGraph:IsShown() and characterDB) then
        return
    end
    for rangeKey, rangeButton in pairs(goldGraph.rangeButtons) do
        rangeButton:SetEnabled(rangeKey ~= selectedGraphRange)
    end
    -- The points in the chosen range (plus "now").
    local rangeSeconds
    for _, graphRange in ipairs(GRAPH_RANGES) do
        if graphRange.key == selectedGraphRange then
            rangeSeconds = graphRange.seconds
        end
    end
    local now = time()
    local points = {}
    for _, moneyPoint in ipairs(characterDB.moneyHistory or {}) do
        if not rangeSeconds or now - moneyPoint.time <= rangeSeconds then
            table.insert(points, moneyPoint)
        end
    end
    local currentMoney = GetMoney()
    if not IsSecret(currentMoney) then
        table.insert(points, { time = now, copper = currentMoney })
    end
    -- The Life log asks for a redraw every second; only redraw when something
    -- changed (a new point, other gold, another range, or a new minute), so
    -- the hover line and tooltip stay steady.
    local lastStoredPoint = characterDB.moneyHistory and characterDB.moneyHistory[#characterDB.moneyHistory]
    local drawingSignature = table.concat({ selectedGraphRange, #points, lastStoredPoint and lastStoredPoint.copper or 0,
        IsSecret(currentMoney) and 0 or currentMoney, math.floor(now / 60) }, ":")
    if drawingSignature == goldGraph.drawingSignature then
        return
    end
    goldGraph.drawingSignature = drawingSignature
    -- Thin out to at most MAX_PLOTTED_POINTS points.
    if #points > MAX_PLOTTED_POINTS then
        local thinnedPoints, step = {}, #points / MAX_PLOTTED_POINTS
        for plotIndex = 0, MAX_PLOTTED_POINTS - 1 do
            table.insert(thinnedPoints, points[math.floor(plotIndex * step) + 1])
        end
        table.insert(thinnedPoints, points[#points])
        points = thinnedPoints
    end

    HideDrawing()
    wipe(plottedPoints)
    local hasEnoughData = #points >= 2 and points[#points].time > points[1].time
    goldGraph.emptyText:SetShown(not hasEnoughData)
    for guideIndex = 1, GUIDE_LINE_COUNT do
        goldGraph.guideLines[guideIndex]:SetShown(hasEnoughData)
        goldGraph.guideLabels[guideIndex]:SetShown(hasEnoughData)
    end
    for dateIndex = 1, DATE_LINE_COUNT do
        goldGraph.dateLines[dateIndex]:SetShown(hasEnoughData)
        goldGraph.dateLabels[dateIndex]:SetShown(hasEnoughData)
    end
    goldGraph.nowText:SetText(FormatGoldShort(IsSecret(currentMoney) and 0 or currentMoney))
    if not hasEnoughData then
        goldGraph.summary:SetText("")
        return
    end

    local firstTime, lastTime = points[1].time, points[#points].time
    local lowestCopper, highestCopper = math.huge, 0
    local lowestPointIndex, highestPointIndex = 1, 1
    for pointIndex, plotPoint in ipairs(points) do
        if plotPoint.copper < lowestCopper then
            lowestCopper, lowestPointIndex = plotPoint.copper, pointIndex
        end
        if plotPoint.copper > highestCopper then
            highestCopper, highestPointIndex = plotPoint.copper, pointIndex
        end
    end
    -- Some room above and below the line.
    local copperSpan = math.max(highestCopper - lowestCopper, 100)
    local bottomCopper = math.max(0, lowestCopper - copperSpan * 0.12)
    local topCopper = highestCopper + copperSpan * 0.12
    local plotWidth = GRAPH_WIDTH - PLOT_LEFT - PLOT_RIGHT
    local plotHeight = GRAPH_HEIGHT - PLOT_TOP - PLOT_BOTTOM
    for _, plotPoint in ipairs(points) do
        table.insert(plottedPoints, {
            time = plotPoint.time, copper = plotPoint.copper,
            x = (plotPoint.time - firstTime) / (lastTime - firstTime) * plotWidth,
            y = (plotPoint.copper - bottomCopper) / (topCopper - bottomCopper) * plotHeight,
        })
    end

    -- Fill under the line, then the glow, then the line itself.
    local columnCount = math.floor(plotWidth / FILL_COLUMN_WIDTH)
    for columnIndex = 1, columnCount do
        local columnX = (columnIndex - 1) * FILL_COLUMN_WIDTH
        local columnHeight = GetLineHeightAt(columnX + FILL_COLUMN_WIDTH / 2)
        if columnHeight >= 1 then
            local fillColumn = GetFillColumn(columnIndex)
            fillColumn:ClearAllPoints()
            fillColumn:SetPoint("BOTTOMLEFT", goldGraph.plot, "BOTTOMLEFT", columnX, 1)
            fillColumn:SetSize(FILL_COLUMN_WIDTH, columnHeight)
            fillColumn:Show()
        end
    end
    for segmentIndex = 1, #plottedPoints - 1 do
        local startPoint, endPoint = plottedPoints[segmentIndex], plottedPoints[segmentIndex + 1]
        PlaceSegment(GetLineSegment(goldGraph.glowSegments, segmentIndex, GLOW_THICKNESS, 0.18, "ARTWORK"),
            startPoint.x, startPoint.y, endPoint.x, endPoint.y)
        PlaceSegment(GetLineSegment(goldGraph.segments, segmentIndex, LINE_THICKNESS, 1, "OVERLAY"),
            startPoint.x, startPoint.y, endPoint.x, endPoint.y)
    end
    if highestCopper > lowestCopper then
        PlaceMarker(goldGraph.highMarker, goldGraph.highLabel, plottedPoints[highestPointIndex], true, plotWidth)
        PlaceMarker(goldGraph.lowMarker, goldGraph.lowLabel, plottedPoints[lowestPointIndex], false, plotWidth)
    end

    -- Guide lines with their gold values, date lines with their dates.
    for guideIndex = 1, GUIDE_LINE_COUNT do
        local fraction = (guideIndex - 1) / (GUIDE_LINE_COUNT - 1)
        local guideY = fraction * plotHeight
        local guideLine = goldGraph.guideLines[guideIndex]
        guideLine:ClearAllPoints()
        guideLine:SetPoint("BOTTOMLEFT", goldGraph.plot, "BOTTOMLEFT", 0, guideY)
        guideLine:SetPoint("BOTTOMRIGHT", goldGraph.plot, "BOTTOMRIGHT", 0, guideY)
        local guideLabel = goldGraph.guideLabels[guideIndex]
        guideLabel:ClearAllPoints()
        guideLabel:SetPoint("RIGHT", goldGraph.plot, "BOTTOMLEFT", -6, guideY)
        guideLabel:SetText(FormatAxisGold(bottomCopper + fraction * (topCopper - bottomCopper)))
    end
    local isShortRange = lastTime - firstTime < 2 * SECONDS_PER_DAY
    for dateIndex = 1, DATE_LINE_COUNT do
        local fraction = (dateIndex - 1) / (DATE_LINE_COUNT - 1)
        local dateX = fraction * plotWidth
        local dateLine = goldGraph.dateLines[dateIndex]
        dateLine:ClearAllPoints()
        dateLine:SetPoint("TOPLEFT", goldGraph.plot, "TOPLEFT", dateX, 0)
        dateLine:SetPoint("BOTTOMLEFT", goldGraph.plot, "BOTTOMLEFT", dateX, 0)
        local dateLabel = goldGraph.dateLabels[dateIndex]
        dateLabel:ClearAllPoints()
        local labelPoint = (dateIndex == 1 and "TOPLEFT") or (dateIndex == DATE_LINE_COUNT and "TOPRIGHT") or "TOP"
        dateLabel:SetPoint(labelPoint, goldGraph.plot, "BOTTOMLEFT", dateX, -4)
        local labelTime = firstTime + fraction * (lastTime - firstTime)
        dateLabel:SetText(date(isShortRange and "%d %b %H:%M" or "%d %b", labelTime))
    end

    -- Summary: change in the range (and %), peak, and per day.
    local change = points[#points].copper - points[1].copper
    local changeColor = change >= 0 and GAIN_COLOR .. "+" or LOSS_COLOR .. "-"
    local percentText = points[1].copper > 0 and string.format(" (%s%.0f%%)", change >= 0 and "+" or "-",
        math.abs(change) / points[1].copper * 100) or ""
    local days = math.max(1, (lastTime - firstTime) / SECONDS_PER_DAY)
    local perDay = change / days
    goldGraph.summary:SetText(string.format("Change %s%s%s|r   Peak %s   Per day %s%s|r",
        changeColor, FormatGoldShort(math.abs(change)), percentText, FormatGoldShort(highestCopper),
        perDay >= 0 and GAIN_COLOR .. "+" or LOSS_COLOR .. "-", FormatGoldShort(math.abs(perDay))))
end

-- Hover: the point nearest the mouse gets a line, a dot and a tooltip.
function lifeLog.UpdateGoldGraphHover(plotFrame)
    if #plottedPoints < 2 or not plotFrame:IsMouseOver() then
        if goldGraph.hoverLine:IsShown() then
            goldGraph.hoverLine:Hide()
            goldGraph.hoverMarker:Hide()
            GameTooltip:Hide()
        end
        return
    end
    local cursorX = GetCursorPosition() / plotFrame:GetEffectiveScale()
    local mouseX = cursorX - plotFrame:GetLeft()
    local nearestPoint = plottedPoints[1]
    for _, plotPoint in ipairs(plottedPoints) do
        if math.abs(plotPoint.x - mouseX) < math.abs(nearestPoint.x - mouseX) then
            nearestPoint = plotPoint
        end
    end
    if goldGraph.hoveredPoint == nearestPoint and goldGraph.hoverLine:IsShown() then
        return
    end
    goldGraph.hoveredPoint = nearestPoint
    goldGraph.hoverLine:ClearAllPoints()
    goldGraph.hoverLine:SetPoint("TOPLEFT", plotFrame, "TOPLEFT", nearestPoint.x, 0)
    goldGraph.hoverLine:SetPoint("BOTTOMLEFT", plotFrame, "BOTTOMLEFT", nearestPoint.x, 0)
    goldGraph.hoverLine:Show()
    goldGraph.hoverMarker:ClearAllPoints()
    goldGraph.hoverMarker:SetPoint("CENTER", plotFrame, "BOTTOMLEFT", nearestPoint.x, nearestPoint.y)
    goldGraph.hoverMarker:Show()
    GameTooltip:SetOwner(plotFrame, "ANCHOR_CURSOR")
    GameTooltip:AddLine(date("%d %b %Y, %H:%M", nearestPoint.time), 1, 0.82, 0)
    GameTooltip:AddLine(FormatGoldShort(nearestPoint.copper), 1, 1, 1)
    GameTooltip:Show()
end

function lifeLog.ToggleGoldGraph()
    if not goldGraph then
        BuildGoldGraph()
    end
    -- Right of the Life log window, or left of it when there is no room.
    goldGraph:ClearAllPoints()
    local windowRight = mainFrame:GetRight()
    local screenWidth = UIParent:GetWidth() or 0
    if windowRight and screenWidth > 0 and windowRight + GRAPH_WIDTH + 2 > screenWidth then
        goldGraph:SetPoint("TOPRIGHT", mainFrame, "TOPLEFT", -2, 0)
    else
        goldGraph:SetPoint("TOPLEFT", mainFrame, "TOPRIGHT", 2, 0)
    end
    goldGraph:SetShown(not goldGraph:IsShown())
    goldGraph.drawingSignature = nil       -- always draw when opened
    lifeLog.RefreshGoldGraph()
end

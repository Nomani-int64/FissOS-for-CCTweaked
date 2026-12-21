-- FissOS, controls and displays the status of a Mekanism fission reactor

local monitor = peripheral.find("monitor")
local reactor = peripheral.find("fissionReactorLogicAdapter")
local relay = peripheral.find("redstone_relay")

local start = false
local sizex = -1
local sizey = -1
local setHeatedPerc = 0.5
local setWastePerc = 0.5
local setTemperature = 1100
local setDamaged = 0.02
local setBurnRate = 0.1
local maxBurnRate = -1
local activated = false
local dangerScrammed = false
local dangerCause = "unknown cause"

local switchReactorStatus = function ()
    activated = not activated
    if activated then reactor.activate() else reactor.scram() end
end
local incrSetHeatedPerc = function () setHeatedPerc = math.min(1, setHeatedPerc + 0.05) end
local decrSetHeatedPerc = function () setHeatedPerc = math.max(0, setHeatedPerc - 0.05) end
local incrSetWastePerc = function () setWastePerc = math.min(1, setWastePerc + 0.05) end
local decrSetWastePerc = function () setWastePerc = math.max(0, setWastePerc - 0.05) end
local incrSetTemperature = function () setTemperature = math.min(1200, setTemperature + 50) end
local decrSetTemperature = function () setTemperature = math.max(0, setTemperature - 50) end
local incrSetDamaged = function () setDamaged = math.min(1, setDamaged + 0.01) end
local decrSetDamaged = function () setDamaged = math.max(0, setDamaged - 0.01) end
local incrBurnRate = function ()
    setBurnRate = math.min(maxBurnRate, setBurnRate + 0.05)
    reactor.setBurnRate(setBurnRate)
end
local decrBurnRate = function ()
    setBurnRate = math.max(0, setBurnRate - 0.05)
    reactor.setBurnRate(setBurnRate)
end

-- Button format: {y, x, dy, dx, func}
-- The button area is (y, x) to (y + dy - 1, x + dx - 1), when clicked 'func' will be called once
-- Buttons are only areas and are not responsble for rendering
local buttonAreas = {{25, 1, 9, 1, switchReactorStatus}}

local function prints (y, x, texts, textColor, backColor)
    local xb = x
    if textColor ~= nil then monitor.setTextColor(textColor) end
    if backColor ~= nil then monitor.setBackgroundColor(backColor) end
    for idx, text in ipairs(texts) do
        monitor.setCursorPos(y, xb)
        monitor.write(text)
        xb = xb + 1
    end
end

local function println (x, text, textColor, backColor)
    if textColor ~= nil then monitor.setTextColor(textColor) end
    if backColor ~= nil then monitor.setBackgroundColor(backColor) end
    monitor.setCursorPos(1, x)
    monitor.clearLine()
    monitor.write(text)
end

local valunit = {'m', '', 'k', 'M', 'G'}
local function vfmt (val, unit, pidx, isinteger)
    if unit == '%' then
        return string.format('%.1f%%', val * 100)
    end
    pidx = pidx + 2 -- -1 is mX, 0 is X, etc.
    isinteger = isinteger == nil and true
    while val >= 1000 and pidx <= #valunit do
        val = val / 1000
        pidx = pidx + 1
        isinteger = false
    end
    if isinteger then
        return string.format("%d%s%s", math.floor(val), valunit[pidx], unit)
    end
    return string.format("%.1f%s%s", val, valunit[pidx], unit)
end

local function progress (x, value, setValue, leftText, rightText, bottomColor, barColor, setColor, textColor)
    -- Nil handling
    x = x or 1
    value = value or 0.5
    -- setValue is nil-able so we skip
    leftText = leftText or 'Unnamed Bar'
    rightText = rightText or string.format('%.2f', value)
    bottomColor = bottomColor or "7"
    barColor = barColor or "8"
    setColor = setColor or "1"
    textColor = textColor or "0"

    -- Make the bar string
    local width = sizey - 2
    local leftLen = string.len(leftText)
    local leftCap = width - string.len(rightText) - 1
    local leftActualText, barString
    if leftCap >= leftLen then
        leftActualText = leftText .. string.rep(" ", leftCap - leftLen)
    elseif leftCap < 0 then
        leftActualText = ""
    elseif leftCap <= 3 and leftLen >= 4 then
        leftActualText = string.rep("#", leftCap)
    else
        leftActualText = string.sub(leftText, 1, leftCap - 3) .. "..."
    end
    if leftCap < 0 then
        if string.len(rightText) == width then
            barString = rightText
        else
            barString = string.sub(rightText, 1, sizey - 5) .. "..."
        end
    else
        barString = leftActualText .. " " .. rightText
    end

    -- Make the color strings
    local barTextColor = string.rep(textColor, width)
    local barLength = math.ceil(value * width)
    local barBackColor = string.rep(barColor, barLength) .. string.rep(bottomColor, width - barLength)
    -- print(barBackColor)
    if setValue ~= nil then
        local barSetPos = math.floor(setValue * width) + (setValue == 1 and 0 or 1)
        -- print(barSetPos)
        barBackColor = string.sub(barBackColor, 1, barSetPos - 1) .. setColor .. string.sub(barBackColor, barSetPos + 1)
    end

    -- DEBUG
    -- print(barString)
    -- print(barBackColor)
    -- print(string.len(barBackColor), barLength)

    -- Rendering
    monitor.setCursorPos(2, x)
    monitor.blit(barString, barTextColor, barBackColor)
end

local function dangerCheck (heatedPerc, wastePerc, temperature, damaged)
    -- return heatedPerc >= setHeatedPerc or wastePerc >= setWastePerc or temperature >= setTemperature or damaged >= setDamaged
    if damaged >= setDamaged then
        dangerScrammed = true
        dangerCause = "severe damage"
    elseif temperature >= setTemperature then
        dangerScrammed = true
        dangerCause = "exceeded temperature"
    elseif wastePerc >= setWastePerc then
        dangerScrammed = true
        dangerCause = "blocked waste output"
    elseif heatedPerc >= setHeatedPerc then
        dangerScrammed = true
        dangerCause = "blocked h. coolant output"
    else
        dangerScrammed = false
        dangerCause = "unknown cause"
    end
end

local function monitorClickHandle ()
    while start do
        local _, side, y, x = os.pullEvent("monitor_touch")
        for idx, area in ipairs(buttonAreas) do
            if area[1] <= y and y < area[1] + area[3] and area[2] <= x and x < area[2] + area[4] then
                area[5]()
                break
            end
        end
        sleep(0)
    end
end

local function init ()
    -- Hardware checks
    if monitor == nil then
        print("No monitor connected, please check your connection.")
        return
    end

    monitor.setCursorPos(1, 1)
    monitor.setBackgroundColor(colors.white)
    monitor.setTextColor(colors.black)
    monitor.clear()
    
    local textSize = 3
    monitor.setTextScale(textSize)
    local sy, sx = monitor.getSize()
    while sy < 48 or sx < 17 do
        textSize = textSize - 0.5
        if textSize <= 0 then break end
        monitor.setTextScale(textSize)
        sy, sx = monitor.getSize()
    end
    if textSize <= 0 then
        monitor.write("Too Small")
        monitor.setCursorPos(1, 2)
        monitor.write(">= 17 x 48")
        return
    elseif reactor == nil then
        prints(1, 7, {
            "No fission reactor connected",
            "Please connect a Fission Reactor Logic Adapter",
            "into the network"
        })
        return
    elseif not reactor.isFormed() then
        prints(5, 7, {
            "Fission reactor not formed",
            "Please check your reactor construction"
        })
        return
    end
    if relay == nil then
        print("Redstone relay not connected. FissOS is still able to run, but will not output any redstone signals.")
    end

    sizex = sx
    sizey = sy
    start = true

    -- Button areas
    table.insert(buttonAreas, {1,         7, 10, 1, decrSetHeatedPerc})
    table.insert(buttonAreas, {sizey - 9, 7, 10, 1, incrSetHeatedPerc})
    table.insert(buttonAreas, {1,         9, 10, 1, decrSetWastePerc})
    table.insert(buttonAreas, {sizey - 9, 9, 10, 1, incrSetWastePerc})
    table.insert(buttonAreas, {1,         11, 10, 1, decrSetTemperature})
    table.insert(buttonAreas, {sizey - 9, 11, 10, 1, incrSetTemperature})
    table.insert(buttonAreas, {1,         13, 10, 1, decrSetDamaged})
    table.insert(buttonAreas, {sizey - 9, 13, 10, 1, incrSetDamaged})
    table.insert(buttonAreas, {1,         15, 10, 1, decrBurnRate})
    table.insert(buttonAreas, {sizey - 9, 15, 10, 1, incrBurnRate})

    -- Static renders
    prints(1, 1, {"FissOS v0.1"}, colors.black, colors.white)
    prints(1,     7, {"-", "", "-", "", "-", "", "-", "", "-"}, colors.blue, colors.white)
    prints(sizey, 7, {"+", "", "+", "", "+", "", "+", "", "+"}, colors.blue, colors.white)
end

local function loop ()
    while start do
        -- Values
        local reactorSizeX = reactor.getLength()
        local reactorSizeY = reactor.getHeight()
        local reactorSizeZ = reactor.getWidth()
        local coolantAmount = reactor.getCoolant().amount
        local coolantIsWater = reactor.getCoolant().name == "minecraft:water"
        local coolantCapacity = reactor.getCoolantCapacity()
        local coolantPerc = reactor.getCoolantFilledPercentage()
        local fuelAmount = reactor.getFuel().amount
        local fuelCapacity = reactor.getFuelCapacity()
        local fuelPerc = reactor.getFuelFilledPercentage()
        local heatedAmount = reactor.getHeatedCoolant().amount
        local heatedCapacity = reactor.getHeatedCoolantCapacity()
        local heatedPerc = reactor.getHeatedCoolantFilledPercentage()
        local wasteAmount = reactor.getWaste().amount
        local wasteCapacity = reactor.getWasteCapacity()
        local wastePerc = reactor.getWasteFilledPercentage()
        local temperature = reactor.getTemperature()
        local temperaturePerc = math.min(temperature / 1200, 1)
        local damaged = reactor.getDamagePercent() / 100
        local burnRate = reactor.getActualBurnRate()

        setBurnRate = reactor.getBurnRate()
        maxBurnRate = reactor.getMaxBurnRate()
        local burnPerc = burnRate / maxBurnRate
        local setBurnPerc = setBurnRate / maxBurnRate
        local setTemperaturePerc = math.min(setTemperature / 1200, 1)
        activated = reactor.getStatus()

        -- Auto status control
        if activated then
            dangerCheck(heatedPerc, wastePerc, temperature, damaged)
            if dangerScrammed then
                activated = false
                reactor.scram()
            end
        end
        if relay ~= nil then
            relay.setOutput("top", dangerScrammed)
        end

        -- Renderings
        if activated then prints(25, 1, {"ACTIVATED"}, colors.white, colors.lime)
        else prints(25, 1, {" STOPPED "}, colors.white, colors.red) end
        println(2, string.format("Reactor size: %d * %d * %d", reactorSizeX, reactorSizeY, reactorSizeZ), colors.black, colors.white)
        progress(3, coolantPerc, nil, "Coolant", vfmt(coolantAmount, "B", -1) .. "/" .. vfmt(coolantCapacity, "B", -1),
                "f", coolantIsWater and "b" or "3", "1", "0")
        progress(5, fuelPerc, nil, "Fuel", vfmt(fuelAmount, "B", -1) .. "/" .. vfmt(fuelCapacity, "B", -1),
                "f", "d", "1", "0")
        progress(7, heatedPerc, setHeatedPerc, "H. Coolant", vfmt(heatedAmount, "B", -1) .. "(" .. vfmt(setHeatedPerc * heatedCapacity, "B", -1) .. ")/" .. vfmt(heatedCapacity, "B", -1),
                "f", "8", "1", "0")
        progress(9, wastePerc, setWastePerc, "Waste", vfmt(wasteAmount, "B", -1) .. "(" .. vfmt(setWastePerc * wasteCapacity, "B", -1) .. ")/" .. vfmt(wasteCapacity, "B", -1),
                "f", "c", "1", "0")
        progress(11, temperaturePerc, setTemperaturePerc, "Temperature", vfmt(temperature, "K", 0, false) .. "(" .. vfmt(setTemperature, "K", 0) .. ")",
                "f", "4", "1", "0")
        progress(13, damaged, setDamaged, "Damaged", vfmt(damaged, "%", false) .. "(" .. vfmt(setDamaged, "%") .. ")",
                "f", "e", "1", "0")
        progress(15, burnPerc, setBurnPerc, "Burn Rate", vfmt(burnRate, "B/t", -1, false) .. "(" .. vfmt(setBurnRate, "B/t", -1, false) .. ")",
                "f", "5", "1", "0")

        if dangerScrammed then
            println(17, "Reactor scrammed due to " .. dangerCause .. "!", colors.red, colors.white)
        elseif activated then
            println(17, "Reactor is working.", colors.black, colors.white)
        else
            println(17, "Reactor is stopped safely.", colors.black, colors.white)
        end
        sleep(0)
    end
end

init()
parallel.waitForAny(loop, monitorClickHandle)

local player = require "src.player"
local cfg    = require "src.config"
local cycle  = require "src.cycle"
local power  = require "src.power"
local radar  = require "src.radar"
local rocket = require "src.rocket"
local lang   = require "src.lang"
local fonts  = require "src.fonts"
local utils  = require "src.utils"

local hud = {}

-- the colors of the interface: the four oxygen tints run from the red of the danger to the blue of
-- the earth, the same blue a button wear when it is active
local colors = {
    text            = {1, 1, 1},
    textDone        = {0.66, 0.67, 0.71}, -- a ressource of the objective already gathered

    barBackground   = {0.15, 0.15, 0.15},
    oxygenDanger    = {1, 0, 0},
    oxygenAttention = {221 / 255, 215 / 255, 9 / 255},
    oxygenGood      = {0, 1, 0},
    oxygenPerfect   = {27 / 255, 129 / 255, 196 / 255}
}

-- the whole interface is placed in fraction of the window, so it follow any resolution
local layout = {
    margin    = 0.05,  -- the distance from the left and the bottom edges, taken on the height
    topY      = 0.012, -- the objective and the time hold the top edge, the log stack under them
    barWidth  = 0.11,  -- the oxygen bar, on the width
    barHeight = 0.028, -- the oxygen bar, on the height
    lineGap   = 0.046, -- the vertical distance between two lines of the left column
    barInset  = 0.18   -- the text inside the oxygen bar, taken on the height of the bar
}

-- function that draw the oxygen bar: a dark background, a fill as long as what is left of it, and
-- the count written over the two
function hud.drawOxygen(x, y, width, height)
    local oxygen    = player.oxygen
    local maxOxygen = cfg.player.maxOxygen

    local ratio   = oxygen / maxOxygen
    local percent = ratio * 100

    -- first tier = danger, second tier = attention, last tier = good, and perfect is just perfect
    local color = (percent < 33 and colors.oxygenDanger)
               or (percent < 66 and colors.oxygenAttention)
               or (percent < 99 and colors.oxygenGood)
               or colors.oxygenPerfect

    -- background of the bar
    love.graphics.setColor(colors.barBackground)
    love.graphics.rectangle('fill', x, y, width, height)

    -- fill of the bar, rounded like every other length: a fill ending on a half pixel is blurry
    love.graphics.setColor(color)
    love.graphics.rectangle('fill', x, y, utils.round(width * ratio), height)

    -- the text
    local inset = utils.round(height * layout.barInset)
    love.graphics.setColor(colors.text)
    love.graphics.print(string.format("%d/%d", oxygen, maxOxygen), x + inset, y + inset)
end

-- function that draw the day and the hour, ending at the given right edge instead of starting at it
function hud.drawTime(right, y)
    love.graphics.setColor(colors.text)
    utils.printRight(cycle.format(), right, y)
end

function hud.drawPower(x, y)
    love.graphics.setColor(colors.text)
    love.graphics.print(lang.t("hud.power", power.current, power.getCapacity()), x, y)
end

function hud.drawRadar(x, y)
    love.graphics.setColor(colors.text)
    love.graphics.print(lang.t("hud.radar", radar.level, radar.visibility), x, y)
end

-- function that draw the step of the repair the player is working on, and where he stand on each
-- ressource it ask for. a ressource already gathered is dimmed: what is left to find stays white
function hud.drawObjective(x, y, lineHeight)
    local step = rocket.getCurrentStep()

    -- there is no step left to show once the rocket is repaired
    if step == nil then return end

    love.graphics.setColor(colors.text)
    love.graphics.print(lang.t("objective.title", lang.t("rocket." .. step.id)), x, y)

    local cost = rocket.getStepCost()
    for i = 1, #cost do
        local line = cost[i]
        love.graphics.setColor(line.inventory >= line.cost and colors.textDone or colors.text)
        love.graphics.print(lang.t("objective.cost", lang.t("item." .. line.id), line.inventory, line.cost),
            x, y + i * lineHeight)
    end
end

function hud.draw()
    local screenWidth, screenHeight = love.graphics.getDimensions()
    local margin = utils.round(screenHeight * layout.margin)
    local topY   = utils.round(screenHeight * layout.topY)

    -- the interface carry its own font, it does not rely on the one the frame starts with
    love.graphics.setFont(fonts.hud)

    -- the two top corners: the objective on the left, the day and the hour on the right
    hud.drawObjective(margin, topY, fonts.hud:getHeight())
    hud.drawTime(screenWidth - margin, topY)

    -- the left column is a stack read from the bottom of the window up: oxygen, power, then radar
    local barWidth  = utils.round(screenWidth * layout.barWidth)
    local barHeight = utils.round(screenHeight * layout.barHeight)
    local lineGap   = utils.round(screenHeight * layout.lineGap)

    local y = screenHeight - margin - barHeight
    hud.drawOxygen(margin, y, barWidth, barHeight)

    y = y - lineGap
    hud.drawPower(margin, y)

    y = y - lineGap
    hud.drawRadar(margin, y)
end

return hud

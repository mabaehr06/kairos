local cfg = require "src.config"
local map = require "src.map"
local items = require "src.items"
local utils = require "src.utils"
local log = require "src.debug.log"
local game = require "src.game"
local lang = require "src.lang"

local rocket = {}

rocket.pos = {}
rocket.pos.x = 0
rocket.pos.y = 0
rocket.size = {}
rocket.size.x = cfg.rocket.sizeX
rocket.size.y = cfg.rocket.sizeY

rocket.maximalStep = #items.rocket
rocket.images = {}

-- function that load the sprite for each repair state (0 = at the start, 5 = fully repaired)
function rocket.loadImages()
    for step = 0, rocket.maximalStep do
        rocket.images[step] = love.graphics.newImage("assets/rocket/rocket_" .. step .. ".png")
    end
end

function rocket.load()
    local mapWidth, mapHeight = map.getWidth(), map.getHeight()

    rocket.pos.x, rocket.pos.y = math.random(1, mapWidth - (rocket.size.x - 1)), math.random(1, mapHeight - (rocket.size.y - 1))

    for x = rocket.pos.x, rocket.pos.x + rocket.size.x - 1 do
        for y = rocket.pos.y, rocket.pos.y + rocket.size.y - 1 do
            map.tiles[y][x].containObject = true
        end
    end

    rocket.currentStep = 1
    rocket.repaired = false
end

function rocket.draw()
    local ts = cfg.map.tileSize
    local completedSteps = rocket.repaired and rocket.maximalStep or (rocket.currentStep - 1)
    local image = rocket.images[completedSteps]

    local x = (rocket.pos.x - 1) * ts
    local y = (rocket.pos.y - 1) * ts
    local scaleX = (cfg.rocket.sizeX * ts) / image:getWidth()
    local scaleY = (cfg.rocket.sizeY * ts) / image:getHeight()

    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(image, x, y, 0, scaleX, scaleY)
end

function rocket.isPlayerAround()
    local x, y = map.getTilesPlayerOn()
    
    for i = x - 1, x + 1 do
        for j = y - 1, y + 1 do
            if not map.isInBounds(i, j) then goto continue end
            
            if i >= rocket.pos.x and i <= rocket.pos.x + rocket.size.x - 1 then
                if j >= rocket.pos.y and j <= rocket.pos.y + rocket.size.y - 1 then
                    return true
                end
            end

            ::continue::
        end
    end
    return false
end

-- function that return the step of the repair the player is working on, nil once the rocket is
-- fully repaired: there is no step left after the last one
function rocket.getCurrentStep()
    return items.rocket[rocket.currentStep]
end

-- function that return what the current step ask for: one entry per ressource, with what the player
-- holds and what the step cost. sorted by id, so the hud and the inventory, which both show it,
-- always read in the same order. nil once the rocket is repaired
function rocket.getStepCost()
    local step = rocket.getCurrentStep()
    if step == nil then return nil end

    local cost = {}
    for ressourceId, quantity in pairs(step.cost) do
        table.insert(cost, {
            id        = ressourceId,
            inventory = player.inventory[ressourceId],
            cost      = quantity
        })
    end

    table.sort(cost, function(a, b) return a.id < b.id end)
    return cost
end

function rocket.deposit()
    local step      = rocket.getCurrentStep()

    -- finding if the player have enough quantity of each required item before processing to the upgrade
    -- case: the player doesn't have enough ressources to buy the step
    if not player.hasRessources(step.cost) then
        log.add(lang.t("log.rocket.cant"))
        return
    end

    -- case: the player have enough item to buy the step and advance to the next one
    for ressourceId, quantity in pairs(step.cost) do
        player.inventory[ressourceId] = player.inventory[ressourceId] - quantity
    end
    log.add(lang.t("log.rocket.upgraded", lang.t("rocket." .. step.id), rocket.currentStep, rocket.maximalStep))
    rocket.currentStep = rocket.currentStep + 1

    -- case rocket is repaired
    if rocket.currentStep > rocket.maximalStep then
        rocket.repaired = true
    end
end

-- victory function
function rocket.launch()
    game.win()
end

-- interact function, to repair the rocket if not, and then win
function rocket.interact()
    if not rocket.repaired then
        rocket.deposit()
        return
    end

    rocket.launch()
end

return rocket




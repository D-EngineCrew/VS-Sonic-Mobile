local FALL_STEP    = 158
local RESET_STEP   = 270

local STAGGER      = 0.07
local POP          = 260
local GRAVITY      = 2600
local SPIN         = 260
local BOUNCE       = 0.3
local FLOOR_GAP    = 10

local falling = false
local fallDone, resetDone = false, false
local arrows = {}

function onStepHit()
    if not fallDone and curStep >= FALL_STEP and curStep < RESET_STEP then
        fallDone = true
        startFall()
    end
    if not resetDone and curStep >= RESET_STEP then
        resetDone = true
        resetArrows()
    end
end

function startFall()
    local screenH = getPropertyFromClass('flixel.FlxG', 'height')
    local count = getProperty('playerStrums.length')

    local order = {}
    for i = 0, count - 1 do order[#order + 1] = i end
    for i = #order, 2, -1 do
        local j = getRandomInt(1, i)
        order[i], order[j] = order[j], order[i]
    end

    for n, i in ipairs(order) do
        local y = getPropertyFromGroup('playerStrums', i, 'y')
        arrows[i] = {
            baseY = y,
            baseAngle = getPropertyFromGroup('playerStrums', i, 'angle'),
            y = y,
            vy = -POP * getRandomFloat(0.7, 1.2),
            angle = getPropertyFromGroup('playerStrums', i, 'angle'),
            spin = SPIN * getRandomFloat(0.6, 1.3) * (getRandomBool(50) and 1 or -1),
            delay = (n - 1) * STAGGER,
            floorY = screenH - getPropertyFromGroup('playerStrums', i, 'height') - FLOOR_GAP,
            landed = false,
        }
    end
    falling = true
end

function onUpdatePost(elapsed)
    if not falling then return end
    local dt = elapsed * playbackRate

    for i, a in pairs(arrows) do
        if a.delay > 0 then
            a.delay = a.delay - dt
        elseif not a.landed then
            a.vy = a.vy + GRAVITY * dt
            a.y = a.y + a.vy * dt
            a.angle = a.angle + a.spin * dt

            if a.y >= a.floorY then
                a.y = a.floorY
                if math.abs(a.vy) > 200 and BOUNCE > 0 then
                    a.vy = -a.vy * BOUNCE
                    a.spin = a.spin * 0.4
                else
                    a.landed = true
                end
            end

            setPropertyFromGroup('playerStrums', i, 'y', a.y)
            setPropertyFromGroup('playerStrums', i, 'angle', a.angle)
        end
    end
end

function resetArrows()
    falling = false
    for i, a in pairs(arrows) do
        setPropertyFromGroup('playerStrums', i, 'y', a.baseY)
        setPropertyFromGroup('playerStrums', i, 'angle', a.baseAngle)
    end
end

function onGameOver()
    if falling then resetArrows() end
end

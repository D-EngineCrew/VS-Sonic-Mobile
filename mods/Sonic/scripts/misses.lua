local SONGS = { ['thriller-gen'] = true, ['maigo'] = true, ['trinity'] = true }
local RED_SONGS = { ['trinity'] = true }
local RED_AT_MISSES = 6

local LABEL_COLOUR = 'E7E700'
local VALUE_COLOUR = 'FFFFFF'
local FLASH_TIME = 0.2
local RED_COLOUR = 'E80000'
local LINE_GAP = 45

local active = false
local isRed = false
local lastMisses = 0
local flashLeft = 0

local HIDE_SONGS = { ['trinity'] = true }
local HIDE_STEP = 4560
local HIDE_TIME = 0.5
local HIDE_X = -600
local hideT = -1
local hideFromX = {}

local function makeText(tag, text, colour)
    makeLuaText(tag, text, 0, 0, 0)
    setTextFont(tag, 'sonic-1-hud-font.ttf')
    setTextSize(tag, 40)
    setTextColor(tag, colour)
    setTextAlignment(tag, 'left')
    setObjectCamera(tag, 'hud')
    addLuaText(tag)
end

function onCreatePost()
    active = SONGS[songPath] == true
    if not active then return end

    makeText('missesLabelShadow', 'MISSES', '000000')
    makeText('missesValueShadow', '0', '000000')
    makeText('missesLabel', 'MISSES', LABEL_COLOUR)
    makeText('missesValue', '0', VALUE_COLOUR)
    followHealth()
end

function followHealth()
    local gap = downscroll and -LINE_GAP or LINE_GAP
    local pairsToFollow = {
        { 'missesLabelShadow', 'healthLabelShadow' },
        { 'missesLabel',       'healthLabel' },
        { 'missesValueShadow', 'healthValueShadow' },
        { 'missesValue',       'healthValue' },
    }
    local widthDiff = getProperty('missesLabel.width') - getProperty('healthLabel.width')
    for i, p in ipairs(pairsToFollow) do
        local x = getProperty(p[2] .. '.x')
        if i >= 3 then x = x + widthDiff end
        if hideT >= 0 then
            local from = hideFromX[i] or x
            local to = HIDE_X + (from - hideFromX[2])
            local e = hideT * hideT
            x = from + (to - from) * e
        end
        setProperty(p[1] .. '.x', x)
        setProperty(p[1] .. '.y', getProperty(p[2] .. '.y') + gap)
        setProperty(p[1] .. '.alpha', getProperty(p[2] .. '.alpha'))
        setProperty(p[1] .. '.visible', getProperty(p[2] .. '.visible'))
    end
end

function onUpdatePost(elapsed)
    if not active then return end

    local m = getProperty('songMisses')
    setTextString('missesValue', tostring(m))
    setTextString('missesValueShadow', tostring(m))

    if RED_SONGS[songPath] and not isRed and m >= RED_AT_MISSES then
        isRed = true
    end

    if m > lastMisses then flashLeft = FLASH_TIME end
    lastMisses = m
    if flashLeft > 0 then flashLeft = flashLeft - elapsed end

    local flashing = flashLeft > 0
    setTextColor('missesLabel', (flashing or isRed) and RED_COLOUR or LABEL_COLOUR)
    setTextColor('missesValue', flashing and RED_COLOUR or VALUE_COLOUR)

    if HIDE_SONGS[songPath] and hideT < 0 and curStep >= HIDE_STEP then
        hideT = 0
        hideFromX = {
            getProperty('missesLabelShadow.x'), getProperty('missesLabel.x'),
            getProperty('missesValueShadow.x'), getProperty('missesValue.x'),
        }
    end
    if hideT >= 0 and hideT < 1 then hideT = math.min(1, hideT + elapsed / HIDE_TIME) end

    followHealth()
end

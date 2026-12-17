-- MISSES counter under the HEALTH counter (same font, size and shadow as scripts/health.lua).
-- Only in Thriller Gen Encore, Maigo and Trinity Encore.
-- The "MISSES" label is yellow (like HEALTH); every miss flashes the label and the number red for a moment.
-- Trinity Encore: the moment you reach 6 misses (= no more good ending) the "MISSES" label turns red, for good.
-- It follows the HEALTH counter around (its moves, shakes and fade-outs), one line below it.

local SONGS = { ['thriller-gen'] = true, ['maigo'] = true, ['trinity'] = true }
local RED_SONGS = { ['trinity'] = true }
local RED_AT_MISSES = 6            -- (health.lua's good ending allows 5)

local LABEL_COLOUR = 'E7E700'      -- same yellow as the HEALTH label
local VALUE_COLOUR = 'FFFFFF'
local FLASH_TIME = 0.2             -- how long each miss flash lasts (seconds)
local RED_COLOUR = 'E80000'        -- same red as the flashing HEALTH label
local LINE_GAP = 45                -- distance below the HEALTH line (above it on downscroll)

local active = false
local isRed = false
local lastMisses = 0
local flashLeft = 0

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

    -- shadows first so they sit behind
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
    -- "MISSES" may be a bit wider/narrower than "HEALTH": shift the number by the difference so it never overlaps
    local widthDiff = getProperty('missesLabel.width') - getProperty('healthLabel.width')
    for i, p in ipairs(pairsToFollow) do
        local x = getProperty(p[2] .. '.x')
        if i >= 3 then x = x + widthDiff end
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
        isRed = true -- permanent from here on
    end

    -- flash red on every miss
    if m > lastMisses then flashLeft = FLASH_TIME end
    lastMisses = m
    if flashLeft > 0 then flashLeft = flashLeft - elapsed end

    local flashing = flashLeft > 0
    setTextColor('missesLabel', (flashing or isRed) and RED_COLOUR or LABEL_COLOUR)
    setTextColor('missesValue', flashing and RED_COLOUR or VALUE_COLOUR)

    followHealth()
end

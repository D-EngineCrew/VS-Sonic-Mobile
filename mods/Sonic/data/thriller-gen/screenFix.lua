local HEALTH_X = 20
local HEALTH_GAP = 130
local SHADOW = 5

function onUpdatePost(elapsed)
    local W = getPropertyFromClass('flixel.FlxG', 'width')
    local H = getPropertyFromClass('flixel.FlxG', 'height')

    setProperty('healthLabel.x', HEALTH_X)
    setProperty('healthLabelShadow.x', HEALTH_X + SHADOW)
    setProperty('healthValue.x', HEALTH_X + HEALTH_GAP)
    setProperty('healthValueShadow.x', HEALTH_X + HEALTH_GAP + SHADOW)

    if luaTextExists('lyrics') and getProperty('lyrics.fieldWidth') ~= W then
        setProperty('lyrics.fieldWidth', W)
        setProperty('lyrics.x', 0)
    end
    if luaTextExists('lyricsShadow') and getProperty('lyricsShadow.fieldWidth') ~= W then
        setProperty('lyricsShadow.fieldWidth', W)
        setProperty('lyricsShadow.x', 3)
    end

    if luaSpriteExists('image') then
        local fh = getProperty('image.frameHeight')
        if fh > 0 then
            local s = H / fh
            if getProperty('image.scale.y') ~= s then
                setProperty('image.scale.x', s)
                setProperty('image.scale.y', s)
                updateHitbox('image')
                setProperty('image.antialiasing', false)

                setObjectCamera('image', 'other')
                setObjectOrder('image', 0)
            end
            setProperty('image.x', (W - getProperty('image.width')) / 2)
            setProperty('image.y', (H - getProperty('image.height')) / 2)
        end
    end
end

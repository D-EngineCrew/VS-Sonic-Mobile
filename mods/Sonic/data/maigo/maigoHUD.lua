local HEALTH_X = 20
local HEALTH_GAP = 130
local SHADOW = 5

function onCreatePost()
    setProperty('healthBar.visible', false)
    setProperty('healthBarBG.visible', false)
    setProperty('iconP1.visible', false)
    setProperty('iconP2.visible', false)

    setProperty('timeBar.visible', false)
    setProperty('timeBarBG.visible', false)
    setProperty('timeTxt.visible', false)

    setProperty('scoreTxt.visible', false)

    setProperty('showRating', false)
    setProperty('showComboNum', false)
    setProperty('showCombo', false)
    setProperty('comboGroup.visible', false)
end

function onUpdatePost(elapsed)
    setProperty('healthLabel.x', HEALTH_X)
    setProperty('healthLabelShadow.x', HEALTH_X + SHADOW)
    setProperty('healthValue.x', HEALTH_X + HEALTH_GAP)
    setProperty('healthValueShadow.x', HEALTH_X + HEALTH_GAP + SHADOW)

    local W = getPropertyFromClass('flixel.FlxG', 'width')
    if luaTextExists('lyrics') and getProperty('lyrics.fieldWidth') ~= W then
        setProperty('lyrics.fieldWidth', W)
        setProperty('lyrics.x', 0)
    end
    if luaTextExists('lyricsShadow') and getProperty('lyricsShadow.fieldWidth') ~= W then
        setProperty('lyricsShadow.fieldWidth', W)
        setProperty('lyricsShadow.x', 3)
    end
end

function onCreatePost()
    -- Hide health bar
    setProperty('healthBar.visible', false)
    setProperty('healthBarBG.visible', false)

    -- Hide icons
    setProperty('iconP1.visible', false)
    setProperty('iconP2.visible', false)

    -- Hide time
    setProperty('timeBar.visible', false)
    setProperty('timeBarBG.visible', false)
    setProperty('timeTxt.visible', false)

    -- Hide score and combo
    setProperty('scoreTxt.visible', false)
    setProperty('comboGroup.visible', false)

    -- Hide GF
    setProperty('gf.visible', false)

    -- Hide opponent notes
    setProperty('opponentStrums.visible', false)

    for i = 0, getProperty('opponentStrums.length') - 1 do
        setPropertyFromGroup('opponentStrums', i, 'visible', false)
    end
end

function onMoveCamera(focus)
    if focus == 'dad' then
        setProperty('camFollow.y', getProperty('camFollow.y') + 100)
    end
end
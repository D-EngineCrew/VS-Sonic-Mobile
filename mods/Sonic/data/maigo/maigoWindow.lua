local TARGET_WIDTH = 820
local TARGET_HEIGHT = 720

local previousWindowWidth = 0
local previousWindowHeight = 0
local previousWindowX = 0
local previousWindowY = 0
local squareActive = false

function setWindowPos(x, y)
    setPropertyFromClass('openfl.Lib', 'application.window.x', x)
    setPropertyFromClass('openfl.Lib', 'application.window.y', y)

    setPropertyFromClass('lime.app.Application', 'current.window.x', x)
    setPropertyFromClass('lime.app.Application', 'current.window.y', y)
end

function forceWindowSize()
    previousWindowWidth = getPropertyFromClass('lime.app.Application', 'current.window.width')
    previousWindowHeight = getPropertyFromClass('lime.app.Application', 'current.window.height')
    previousWindowX = getPropertyFromClass('lime.app.Application', 'current.window.x')
    previousWindowY = getPropertyFromClass('lime.app.Application', 'current.window.y')

    runHaxeCode([[
        setVar('oldScaleMode', FlxG.scaleMode);

        // a fullscreen or maximized window ignores resizing
        FlxG.fullscreen = false;
        FlxG.stage.window.maximized = false;
        FlxG.resizeWindow(]] .. TARGET_WIDTH .. [[, ]] .. TARGET_HEIGHT .. [[);
    ]])
    fitGameToWindow()

    runTimer('refitGame', 0.1)
    runTimer('refitGame2', 0.5)

    squareActive = true

    local screenX = getPropertyFromClass('lime.app.Application', 'current.window.display.bounds.x')
    local screenY = getPropertyFromClass('lime.app.Application', 'current.window.display.bounds.y')
    local screenW = getPropertyFromClass('lime.app.Application', 'current.window.display.bounds.width')
    local screenH = getPropertyFromClass('lime.app.Application', 'current.window.display.bounds.height')

    setWindowPos(math.floor(screenX + (screenW - TARGET_WIDTH) / 2), math.floor(screenY + (screenH - TARGET_HEIGHT) / 2))
end

function fitGameToWindow()
    addHaxeLibrary('StageSizeScaleMode', 'flixel.system.scaleModes')
    runHaxeCode([[
        var win = FlxG.stage.window;

        // the game doesn't notice when a script resizes the window,
        // so send it the same "window was resized" signal a mouse drag would
        win.onResize.dispatch(win.width, win.height);

        // the game screen becomes exactly the window size
        FlxG.scaleMode = new StageSizeScaleMode();

        // make every camera (stage, HUD, pause menu) exactly the size of the game screen
        for (cam in FlxG.cameras.list) cam.setSize(FlxG.width, FlxG.height);
        FlxG.cameras.resize();
    ]])
end

function restoreGameScaling()
    runHaxeCode([[
        var old = getVar('oldScaleMode');
        if (old != null) FlxG.scaleMode = old;
    ]])
end

function restoreWindowSize()
    if not squareActive then return end
    squareActive = false

    runHaxeCode([[
        FlxG.resizeWindow(]] .. previousWindowWidth .. [[, ]] .. previousWindowHeight .. [[);
        FlxG.stage.window.onResize.dispatch(]] .. previousWindowWidth .. [[, ]] .. previousWindowHeight .. [[);
    ]])
    restoreGameScaling()

    setWindowPos(previousWindowX, previousWindowY)
end

function onTimerCompleted(tag)
    if tag == 'refitGame' or tag == 'refitGame2' then
        fitGameToWindow()
    end
end

function onCreate()
    forceWindowSize()
end

function onCreatePost()
    placeNotesInMiddle()
end

function onUpdatePost(elapsed)
    placeNotesInMiddle()
end

function placeNotesInMiddle()
    local middle = getPropertyFromClass('flixel.FlxG', 'width') / 2

    for i = 0, 3 do
        setPropertyFromGroup('opponentStrums', i, 'x', -500)
        setPropertyFromGroup('opponentStrums', i, 'visible', false)
        setPropertyFromGroup('playerStrums', i, 'x', middle - 224 + (i * 112))
    end
end

function onSpawnNote(id, direction, noteType, isSustainNote)
    if not getPropertyFromGroup('notes', id, 'mustPress') then
        setPropertyFromGroup('notes', id, 'visible', false)
    end
end

function fixGameOverCamera()
    runHaxeCode([[
        game.camOther.setSize(1280, 720);
        game.camOther.x = -230; // tweens are paused on the game over screen
    ]])
end

function onGameOver()
    fixGameOverCamera()
end

function onGameOverStart()
    fixGameOverCamera()
end

function onDestroy()
    restoreWindowSize()
end

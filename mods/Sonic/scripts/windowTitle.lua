local WINDOW_TITLE = 'VS Sonic (Pico-Mix)'

function onCreate()
    setPropertyFromClass('openfl.Lib', 'application.window.title', WINDOW_TITLE)
end

function onDestroy()
    setPropertyFromClass('openfl.Lib', 'application.window.title', WINDOW_TITLE)
end

--[[
    Version: 1.0.0
    Author: Ralsi (https://gamebanana.com/members/1939328)
    GB Page: https://gamebanana.com/tools/12925
    Crediting: If used in a mod, not necessary, but very much appreciated. Do not remove or edit all this info tho.

    VS Sonic MOBILE PORT version:
    the PC version uses LuaJIT ffi + the Windows API (SetLayeredWindowAttributes) to make the colour
    0x131313 see-through, so your real desktop shows behind the game.
    On the phone the game runs inside a simulated Windows window with its own desktop, so the same
    colour is made see-through there with setWindowTransparentColor / clearWindowTransparency.
    The steps are exactly the same as in the original script.
]]

    --massive thanks to Ralsi for porting this code to lua, makes my job easier lmao - snow

local KEY_COLOR = 0x131313
local transparent = nil

local function setTransparent(on)
    if on == transparent then return end
    transparent = on
    if on then
        setWindowTransparentColor(KEY_COLOR)
    else
        clearWindowTransparency()
    end
end

function onCreatePost()
    setTransparent(false)
end

function onStepHit()
    -- 3840-4319: see-through, 4320-4815: normal, 4816-4857: see-through, 4858+: normal
    -- (on PC both blocks ran on the same steps and the second one won, this is the same result)
    local want = (curStep >= 3840 and curStep < 4320) or (curStep >= 4816 and curStep < 4858)
    setTransparent(want)
end

function onDestroy()
    clearWindowTransparency()
end

function onGameOver()
    setTransparent(false)
end

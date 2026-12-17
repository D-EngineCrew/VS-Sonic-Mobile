function onDestroy()
    runHaxeCode([[
        for (cam in [game.camGame, game.camHUD, game.camOther])
            if (cam != null) cam.setFilters([]);
    ]])
end

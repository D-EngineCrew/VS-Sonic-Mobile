local shaderName = "ntsc"

function onCreate()
    if shadersEnabled then
        shaderCoordFix() -- initialize a fix for textureCoord when resizing game window

        makeLuaSprite("ntsc")
        makeGraphic("shaderImage", screenWidth, screenHeight)

        setSpriteShader("shaderImage", "ntsc")


        runHaxeCode([[
            var shaderName = "]] .. shaderName .. [[";
        
            game.initLuaShader(shaderName);
        
            var shader0 = game.createRuntimeShader(shaderName);
            game.camGame.setFilters([new ShaderFilter(shader0)]);
            game.getLuaObject("ntsc").shader = shader0; // setting it into temporary sprite so luas can set its shader uniforms/properties
            game.camHUD.setFilters([new ShaderFilter(game.getLuaObject("ntsc").shader)]);
            game.camOther.setFilters([new ShaderFilter(game.getLuaObject("ntsc").shader)]);
            return;
        ]])
    end
end

function onCreatePost(elapsed)
    if shadersEnabled then
        setShaderFloat("ntsc", "iTime", os.clock())
    end
end

function shaderCoordFix()
    runHaxeCode([[
        resetCamCache = function(?spr) {
            if (spr == null || spr.filters == null) return;
            spr.__cacheBitmap = null;
            spr.__cacheBitmapData = null;
        }
        
        fixShaderCoordFix = function(?_) {
            resetCamCache(game.camGame.flashSprite);
            resetCamCache(game.camHUD.flashSprite);
            resetCamCache(game.camOther.flashSprite);
        }
    
        FlxG.signals.gameResized.add(fixShaderCoordFix);
        fixShaderCoordFix();
        return;
    ]])
    
    local temp = onDestroy
    function onDestroy()
        runHaxeCode([[
            FlxG.signals.gameResized.remove(fixShaderCoordFix);
            return;
        ]])
        if (temp) then temp() end
    end
end

function onBeatHit()
    if curBeat == 4 then
        doTweenAlpha('shaderFadeTest', 'shader0', 0, 1, 'linear');
        doTweenAlpha('shaderFadeTest2', 'shaderImage', 0, 1, 'linear');
    end
end
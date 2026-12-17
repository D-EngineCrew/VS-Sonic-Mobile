local SECRET_SONGS = { ['thriller-gen'] = true }

function onEndSong()
    if SECRET_SONGS[songPath] then
        runHaxeCode('FlxG.save.data.secretAfterSong = true;')
    end
end

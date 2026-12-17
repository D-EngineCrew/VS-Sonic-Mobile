local DISCORD_NAME = 'Thriller Gen (Encore) [Pico-Mix]'

local function applyDiscordName()
    local remaining = getProperty('songLength') - getSongPosition()
    if remaining == nil or remaining < 0 then remaining = 0 end
    changeDiscordPresence(DISCORD_NAME, nil, nil, remaining > 0, remaining)
end

function onCreatePost()
    changeDiscordPresence(DISCORD_NAME, nil)
end

function onSongStart()
    applyDiscordName()

    runTimer('thrillerGenDiscord', 5, 0)
end

function onPause()
    runHaxeCode([[
        var discord = Type.resolveClass("backend.DiscordClient");
        if (discord == null) discord = Type.resolveClass("DiscordClient");
        if (discord != null) {
            FlxG.signals.postUpdate.addOnce(function() {
                Reflect.callMethod(discord, Reflect.field(discord, "changePresence"), ["]] .. DISCORD_NAME .. [[", "Paused", null, false, 0]);
            });
        }
    ]])
end

function onResume()
    applyDiscordName()
end

function onTimerCompleted(tag)
    if tag == 'thrillerGenDiscord' then
        applyDiscordName()
    end
end

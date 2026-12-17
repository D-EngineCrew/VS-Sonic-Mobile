import backend.Discord;
import backend.Conductor;

// Shows the Pico-Mix name on Discord while this song is playing.
// Put this file in the song's data folder (e.g. mods/Sonic/data/thriller-gen/).
// For Trinity, put a copy in Trinity's data folder and change the name below.

var discordName:String = "Thriller Gen (Encore) [Pico-Mix]";
var discordTimer:FlxTimer;

// Show the name, with the time left in the song
function applyDiscordName()
{
    var remaining:Float = game.songLength - Conductor.songPosition;
    if (remaining < 0) remaining = 0;
    DiscordClient.changePresence(discordName, null, null, remaining > 0, remaining);
}

// During the countdown
function onCreatePost()
{
    DiscordClient.changePresence(discordName, null);
}

function onSongStart()
{
    applyDiscordName();

    // the game sometimes puts its own status back (pausing, clicking off the window),
    // so re-apply ours every 5 seconds
    discordTimer = new FlxTimer().start(5, function(tmr) {
        applyDiscordName();
    }, 0);
}

function onResume()
{
    applyDiscordName();
}

function onDestroy()
{
    if (discordTimer != null) discordTimer.cancel();
}

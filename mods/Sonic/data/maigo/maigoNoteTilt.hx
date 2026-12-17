// MAIGO: your notes tilt on every "Add Camera Zoom" event - left, then right, then left... -
// and ease back upright in between. (The falling notes tilt with them.)

var TILT:Float = 6;        // how far they tilt each time, in degrees
var EASE_SPEED:Float = 6;  // how fast they ease back upright (bigger = quicker)

var tilt:Float = 0;
var dir:Int = -1;          // -1 = left first

function onEvent(name, value1, value2, strumTime)
{
    if (name != 'Add Camera Zoom') return;
    tilt = TILT * dir;
    dir = -dir;
}

function onUpdatePost(elapsed:Float)
{
    if (tilt == 0) return;

    tilt *= Math.exp(-elapsed * EASE_SPEED * game.playbackRate);
    if (Math.abs(tilt) < 0.01) tilt = 0;

    for (strum in game.playerStrums.members)
        if (strum != null) strum.angle = tilt;
}

// every HScript in this mod needs an onDestroy, or the game hard-crashes when the song closes (SScript bug)
function onDestroy() {}

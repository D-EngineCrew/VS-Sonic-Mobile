import backend.Conductor;

// MAIGO: from step 256 to step 384 (Sonic's part) your notes get funky:
// - the whole row sways left and right, snapping over on every beat (with a little overshoot)
// - the arrows nod in pairs: 1st + 3rd dip while 2nd + 4th pop up, swapping on every beat
// It eases in and out, and the notes end up exactly where they were.
// Works alongside maigoNoteTilt.hx (the tilts still play on top).

var START_STEP:Int = 256;
var END_STEP:Int = 384;

var SWAY:Float = 24;         // how far the row sways left/right, in pixels
var NOD:Float = 10;          // how far the pairs dip/pop up, in pixels
var SNAP:Float = 0.25;       // how quickly they snap over on each beat (fraction of a beat)
var OVERSHOOT:Float = 1.8;   // how much they overshoot when they snap (0 = none)
var EASE_TIME:Float = 0.5;   // seconds it takes to ease in at the start and out at the end

var grooving:Bool = false;
var strength:Float = 0;
var target:Float = 0;
var started:Bool = false;
var ended:Bool = false;
var baseY:Array<Float> = [];

// 0 -> 1 with a springy overshoot
function snapEase(t:Float):Float
{
    if (t >= 1) return 1;
    var c1 = OVERSHOOT;
    var c3 = c1 + 1;
    return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2);
}

function onStepHit()
{
    if (!started && curStep >= START_STEP && curStep < END_STEP)
    {
        started = true;
        for (i in 0...game.playerStrums.members.length)
            baseY[i] = game.playerStrums.members[i].y;
        grooving = true;
        target = 1;
    }

    if (started && !ended && curStep >= END_STEP)
    {
        ended = true;
        target = 0;
    }
}

function onUpdatePost(elapsed:Float)
{
    if (!grooving) return;

    var amount = elapsed * game.playbackRate / EASE_TIME;
    if (strength < target) strength = Math.min(target, strength + amount);
    else if (strength > target) strength = Math.max(target, strength - amount);

    var beat:Float = Conductor.songPosition / Conductor.crochet;
    var whole:Int = Math.floor(beat);
    var f:Float = beat - whole;

    // which side we're snapping to this beat (+1 / -1), moving from the other side
    var side:Float = (whole % 2 == 0) ? 1 : -1;
    var s:Float = snapEase(Math.min(1, f / SNAP));
    var swing:Float = -side + 2 * side * s; // goes from -side to +side

    for (i in 0...game.playerStrums.members.length)
    {
        var strum = game.playerStrums.members[i];
        if (strum == null || baseY[i] == null) continue;

        var pair:Float = (i % 2 == 0) ? 1 : -1;
        // x: maigoWindow.lua re-centres the arrows every frame before this runs, so just add to it
        strum.x += SWAY * swing * strength;
        strum.y = baseY[i] + NOD * swing * pair * strength;
    }

    if (ended && strength <= 0)
    {
        grooving = false;
        for (i in 0...game.playerStrums.members.length)
        {
            var strum = game.playerStrums.members[i];
            if (strum != null && baseY[i] != null) strum.y = baseY[i];
        }
    }
}

// every HScript in this mod needs an onDestroy, or the game hard-crashes when the song closes (SScript bug)
function onDestroy() {}

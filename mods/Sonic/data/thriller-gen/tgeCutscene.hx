import hxvlc.flixel.FlxVideoSprite;
import flixel.FlxCamera;

// TGE cutscene script
// plays videos/tgeCutscene when a "tgescene" event is hit in the chart
// put this file in your new song's data folder (next to its chart)

var tgeVideo:FlxVideoSprite;
var camCutscene:FlxCamera; // sits between the stage and the HUD, so the notes show on top of the video

var tgeDone:Bool = false;

function onCreate()
{
    // own camera for the video, slotted in just below the HUD camera
    // (stage underneath, video in the middle, notes + HUD on top)
    camCutscene = new FlxCamera();
    camCutscene.bgColor = 0x00000000; // see-through when the video isn't showing

    // take off the HUD camera and every camera above it, add the cutscene camera,
    // then put them all back in the same order (same trick the snow script uses)
    var hudIndex:Int = FlxG.cameras.list.indexOf(game.camHUD);
    var above:Array<FlxCamera> = FlxG.cameras.list.slice(hudIndex);
    for (cam in above) FlxG.cameras.remove(cam, false);
    FlxG.cameras.add(camCutscene, false);
    for (cam in above) FlxG.cameras.add(cam, false);

    tgeVideo = new FlxVideoSprite();
    tgeVideo.load(Paths.video('tgeCutscene'));
    tgeVideo.bitmap.rate = game.playbackRate;
    tgeVideo.alpha = 0.001; // nearly invisible instead of hidden, so it's loaded and ready
    tgeVideo.antialiasing = false; // keep the cutscene sharp (no smoothing)
    tgeVideo.cameras = [camCutscene]; // below the HUD, so the notes stay visible over the cutscene
    game.add(tgeVideo);
}

function onCreatePost()
{
    // start and instantly pause, so it doesn't lag or start late when the event hits
    tgeVideo.play();
    new FlxTimer().start(0.0001, function(tmr) {
        tgeVideo.pause();
        tgeVideo.bitmap.time = 0;
    });
}

function onEvent(name, v1, v2, strumTime)
{
    if (name == "tgescene") playTGE();
}

function playTGE()
{
    if (tgeVideo == null || tgeDone) return;

    tgeVideo.alpha = 1;
    tgeVideo.bitmap.time = 0;
    tgeVideo.resume();
    fitVideo();

    // 19.00 = how long the cutscene plays for, in seconds
    new FlxTimer().start(19.00 / game.playbackRate, function(tmr) {
        hideVideo();
    });
}

function hideVideo()
{
    if (tgeVideo == null || tgeDone) return;
    if (tgeVideo.alpha != 1) return; // not playing yet (stops the preload from hiding it)

    tgeDone = true;
    tgeVideo.alpha = 0.001;
    tgeVideo.pause();
}

// scale the video to fill the screen height and centre it, whatever the window size is
function fitVideo()
{
    if (tgeVideo.frameHeight <= 0) return; // video size not known yet
    var s:Float = FlxG.height / tgeVideo.frameHeight;
    tgeVideo.scale.set(s, s);
    tgeVideo.updateHitbox();
    tgeVideo.screenCenter();
}

function onUpdatePost(e)
{
    if (tgeVideo != null && tgeVideo.alpha == 1) fitVideo();
}

// pause / resume with the game and when the window loses focus
function onPause()     { if (tgeVideo != null && tgeVideo.alpha == 1) tgeVideo.pause(); }
function onResume()    { if (tgeVideo != null && tgeVideo.alpha == 1) tgeVideo.resume(); }
function onFocusLost() { if (tgeVideo != null && tgeVideo.alpha == 1) tgeVideo.pause(); }
function onFocus()     { if (!game.paused && tgeVideo != null && tgeVideo.alpha == 1) tgeVideo.resume(); }

function onDestroy()
{
    if (tgeVideo != null) tgeVideo.destroy();
    if (camCutscene != null && FlxG.cameras.list.indexOf(camCutscene) != -1) FlxG.cameras.remove(camCutscene);
}

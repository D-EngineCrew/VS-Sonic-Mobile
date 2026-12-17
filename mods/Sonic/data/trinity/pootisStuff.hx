import hxvlc.flixel.FlxVideoSprite;
import flixel.FlxCamera;
import backend.Conductor;
import Main;

// previously the video playing script was stolen from a silly billy port. THAT CHANGES NOW.
// NO MORE RANDOM CRASHES. IT'S TIME.
// :happyhuggy:

// This script also handles checkpoints and noteskin swaps
// God bless happy wappy.
// -pootis

var majinVideo:FlxVideoSprite;
var xVideo:FlxVideoSprite;
var fusionVideo:FlxVideoSprite;
var lxVideo:FlxVideoSprite;
var rewriteVideo:FlxVideoSprite;

// TRINITY GOOD ENDING: videos/picoGoodEnding.mp4 plays at GOOD_ENDING_STEP if the good ending was earned
// (getVar('picoGoodEnding'), decided at step 4560 in scripts/health.lua). The notes stay in front of it.
var endingVideo:FlxVideoSprite;

// Rewrite running cutscene (videos/RewriteRunCutscene.mp4)
var rewriteRunVideo:FlxVideoSprite;
var REWRITE_RUN_STEP:Int = 3552;
var REWRITE_RUN_LENGTH:Float = 23.48; // seconds (the video's length: step 3552 to step 3792)
var rewriteRunPlayed:Bool = false;
// the video stays up (holding its last frame) until this step, so it also covers snow's glitch flash at steps 3790-3791
// (that flash showed the characters for a split second); after it the screen is black until the next part
var REWRITE_RUN_END_STEP:Int = 3791; // the video ends here (a step before the white flash at 3792)
// until this step the video's camera stays on top showing black (so snow's glitch at 3790-3791 and the
// character flashes stay hidden); the white flash fades over that black. Then everything goes back to normal
var REWRITE_RUN_LOWER_STEP:Int = 3796;
var videoCamOldBg:Int = 0;
var videoCamBlack:Bool = false;

// "After we play" cutscene (videos/AfterWePlayCutscene.mp4, 1.49s), same layering as the running cutscene
var flash3792Done:Bool = false;
var afterWePlayVideo:FlxVideoSprite;
var AFTER_WE_PLAY_STEP:Int = 3840;
var AFTER_WE_PLAY_LENGTH:Float = 1.49; // seconds (the video's length)
var afterWePlayPlayed:Bool = false;
// while it plays, the video camera is moved above everything except the HUD and the notes
var camsAboveVideo:Array<FlxCamera> = null;
// sprites on the HUD camera that belong to the fullscreen intro: hidden while the cutscene plays so only the real HUD shows over it
var HUD_CUTSCENE_SPRITES:Array<String> = ["fullScreenIntro", "fullScreenRunning", "sa2Posing", "sa2Posing2", "sa2PosingShadow",
    "sa2Posing2Shadow", "pillarWipe", "ring", "boyfriendRing", "jumpscare",
    "glitchIntro"]; // glitchIntro = the character flashes from the introGlitch event (steps 3776-3791)
var hiddenHudSprites:Array<String> = [];
// the lyrics (custom_events/lyrics.lua, normally on camOther) move onto the video's camera while it plays.
// They were added after the video, so they draw in front of it ("well shit-" at step 3559)
var LYRIC_OBJECTS:Array<String> = ["lyricsShadow", "lyrics", "round2Lyrics"];
var GOOD_ENDING_STEP:Int = 4776;
var GOOD_ENDING_LENGTH:Float = 8.80; // seconds (length of picoGoodEnding.mp4)
var endingPlayed:Bool = false;

var videoArray:Array<FlxVideoSprite> = [];
var videoStarts:Array<Float> = [];
var videosPaused:Bool = false;
var videosToDestroy:Array<FlxVideoSprite> = [];

// Pico's arrows replace the normal ones in this song: whenever the normal skin (NOTE_assets) would be used
// (at the start, and when a setNoteskin event goes back to it), images/noteSkins/NOTEPICO_assets is used instead.
// The FNF and Internal X skins are unchanged. Pico's arrows show the colours drawn in the sheet
// (the arrow colour shader is turned off for them, otherwise they'd look like the normal arrows).
var PICO_NOTESKIN:String = "NOTEPICO_assets";
var texture:String = "NOTE_assets";

var defaultColors:Array = ClientPrefs.data.arrowRGB;

var fnfColors:Array = [
    [0xFFC24B99, 0xFFFFFFFF, 0xFF3C1F56],
    [0xFF00FFFF, 0xFFFFFFFF, 0xFF1542B7],
    [0xFF12FA05, 0xFFFFFFFF, 0xFF0A4447],
    [0xFFF9393F, 0xFFFFFFFF, 0xFF651038]
];

var internalColors:Array = [
    [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF],
    [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF],
    [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF],
    [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF]
];

function onCreate()
{
	FlxG.autoPause = false;

	majinVideo = new FlxVideoSprite();
	majinVideo.load(Paths.video('majincutscene'));

    xVideo = new FlxVideoSprite();
	xVideo.load(Paths.video('xcutscenealt'));

    fusionVideo = new FlxVideoSprite();
	fusionVideo.load(Paths.video('fusioncutscene'));

    lxVideo = new FlxVideoSprite();
	lxVideo.load(Paths.video('lordxcutscene'));

    rewriteVideo = new FlxVideoSprite();
	rewriteVideo.load(Paths.video('rewriteCutscene'));
    // safety net: hide it the moment the video actually ends, even if REWRITE_LENGTH is too long
    rewriteVideo.bitmap.onEndReached.add(function() {
        if (rewriteVideo != null && rewriteVideo.alpha == 1) {
            rewriteVideo.alpha = 0.001;
            if (!videosToDestroy.contains(rewriteVideo)) videosToDestroy.push(rewriteVideo);
        }
    });

    endingVideo = new FlxVideoSprite();
    endingVideo.load(Paths.video('picoGoodEnding'));

    rewriteRunVideo = new FlxVideoSprite();
    rewriteRunVideo.load(Paths.video('RewriteRunCutscene'));
    // (no hide-on-end here: it holds its last frame until REWRITE_RUN_END_STEP)

    // (AfterWePlayCutscene video replaced by the PicoCutsceneJumpscare sprite in snowModchartStuffLMAO.lua)
    videoArray = [majinVideo, xVideo, fusionVideo, lxVideo, rewriteVideo, endingVideo, rewriteRunVideo];
    for (i in videoArray) videoStarts.push(0);
    for (i in videoArray)
    {
        i.bitmap.rate = game.playbackRate;
        i.alpha = 0.001;
        i.antialiasing = false; // keep the cutscenes sharp (no smoothing)
        i.cameras = [i == majinVideo ? game.camOther : game.camVideo];
        game.add(i);
    }

    //PlayState.checkpointTime = 135000; // legacy
    //PlayState.checkpointTime = 277500; // rewrite

    Paths.image("noteSkins/internalX_Notes");
    Paths.image("noteSkins/NOTE_assets-FNF");
    Paths.image("noteSkins/NOTE_assets");
    Paths.image("noteSkins/" + PICO_NOTESKIN);

    Main.fpsVar.defaultColor = 0xFFFFFFFF;
}

function onCreatePost()
{
    for (i in videoArray)
    {
        i.play(); // This fixes a visual issue where the video doesnt play until a little bit after it should
		new FlxTimer().start(0.0001, function(tmr) {
			i.pause();
            i.bitmap.time = 0;
		});
    }

    FlxG.autoPause = true;

    swapNoteskin(PICO_NOTESKIN); // Pico's arrows from the start
}

function swapNoteskin(tex)
{
    if (tex == "NOTE_assets") tex = PICO_NOTESKIN; // the normal arrows are Pico's in this song
    if (ClientPrefs.data.lowQuality && tex != PICO_NOTESKIN) return;

    for (i in game.strumLineNotes) {
        i.texture = "noteSkins/" + tex;
        // Pico's arrows: no colour shader. Other skins: shader back on (it's applied when they're pressed)
        i.useRGBShader = (tex != PICO_NOTESKIN);
        if (tex == PICO_NOTESKIN) i.rgbShader.enabled = false;
    }
    texture = tex;

    switch (tex)
    {
        case "NOTE_assets", "NOTEPICO_assets":
            for (i in game.strumLineNotes) {
                i.rgbShader.r = defaultColors[i.noteData][0];
                i.rgbShader.g = defaultColors[i.noteData][1];
                i.rgbShader.b = defaultColors[i.noteData][2];
            }

        case "internalX_Notes":
            for (i in game.strumLineNotes) {
                i.rgbShader.r = internalColors[i.noteData][0];
                i.rgbShader.g = internalColors[i.noteData][1];
                i.rgbShader.b = internalColors[i.noteData][2];
            }
    }
}

function onSpawnNote(n) {
    if (texture != "NOTE_assets" && (!ClientPrefs.data.lowQuality || texture == PICO_NOTESKIN)) {
        n.texture = "noteSkins/" + texture;

        switch (texture)
        {
            case "NOTE_assets-FNF":
                n.rgbShader.r = fnfColors[n.noteData][0];
                n.rgbShader.g = fnfColors[n.noteData][1];
                n.rgbShader.b = fnfColors[n.noteData][2];

            case "internalX_Notes":
                n.rgbShader.r = internalColors[n.noteData][0];
                n.rgbShader.g = internalColors[n.noteData][1];
                n.rgbShader.b = internalColors[n.noteData][2];

            case "NOTEPICO_assets":
                n.rgbShader.enabled = false; // show the sheet's own colours

            default: // do nothing
        }
    }
}

function onSongStart() {
    game.getLuaObject("transColour").cameras = [game.camFX];
    game.getLuaObject("transColour").scale.set(2000, 2000);

    // starting from the "i'll make you a part of me" checkpoint (step 4304): steps 3919/3920 below never run, so do them now
    if (PlayState.checkpointTime >= 438000) {
        for (i in ["redClouds", "blackMask", "transColour", "fleshBG", "trippyBG", "lalalaBackground"])
            if (game.getLuaObject(i) != null) game.getLuaObject(i).cameras = [game.camFX];
        if (ClientPrefs.data.shaders) game.camFX.setFilters([new ShaderFilter(game.getLuaObject('fisheyeShader').shader)]);
    }
    return;
}

function onStepHit()
{
    // good ending cutscene (checked with >= so a lag spike can't skip it)
    if (!endingPlayed && curStep >= GOOD_ENDING_STEP && getVar('picoGoodEnding') == true) {
        endingPlayed = true;
        playVideo(endingVideo, GOOD_ENDING_LENGTH, Conductor.songPosition);
    }

    // Rewrite running cutscene
    if (!rewriteRunPlayed && curStep >= REWRITE_RUN_STEP && curStep < REWRITE_RUN_STEP + 8) {
        rewriteRunPlayed = true;
        playVideo(rewriteRunVideo, REWRITE_RUN_LENGTH, Conductor.songPosition);
    }
    // "After we play" cutscene
    if (afterWePlayVideo != null && !afterWePlayPlayed && curStep >= AFTER_WE_PLAY_STEP && curStep < AFTER_WE_PLAY_STEP + 8) {
        afterWePlayPlayed = true;
        playVideo(afterWePlayVideo, AFTER_WE_PLAY_LENGTH, Conductor.songPosition);
    }

    // white flash at step 3792, lasting a second. On the video's camera, which is above everything at that point
    // (except the HUD/notes, which snow hides then)
    if (!flash3792Done && curStep >= 3792 && curStep < 3800) {
        flash3792Done = true;
        game.camVideo.flash(0xFFFFFFFF, 1 / game.playbackRate, null, true);
    }

    if (rewriteRunPlayed && rewriteRunVideo != null && rewriteRunVideo.alpha == 1 && curStep >= REWRITE_RUN_END_STEP) {
        rewriteRunVideo.alpha = 0.001;
        if (!videosToDestroy.contains(rewriteRunVideo)) videosToDestroy.push(rewriteRunVideo);
        // black on the (still top) video camera until REWRITE_RUN_LOWER_STEP
        videoCamOldBg = game.camVideo.bgColor;
        game.camVideo.bgColor = 0xFF000000;
        videoCamBlack = true;
    }
    if (videoCamBlack && curStep >= REWRITE_RUN_LOWER_STEP) {
        videoCamBlack = false;
        game.camVideo.bgColor = videoCamOldBg;
        lowerVideoCam();
    }

    switch (curStep)
    {
        case 208:
            if (majinVideo != null) majinVideo.destroy(); //majins video is very inconsistent, sometimes it ends properly, sometimes it cuts away early, im fucking sick of it, lol
            FlxG.camera.alpha = 1;

        case 2507, 3920: if (ClientPrefs.data.shaders) game.camFX.setFilters([new ShaderFilter(game.getLuaObject('fisheyeShader').shader)]);

        case 2912: Main.fpsVar.defaultColor = 0xFF000000;
        case 3568: Main.fpsVar.defaultColor = 0xFFFFFFFF;

        case 3919:
            for (i in ["redClouds", "blackMask", "transColour", "fleshBG", "trippyBG", "lalalaBackground"])
                if (game.getLuaObject(i) != null) game.getLuaObject(i).cameras = [game.camFX];
    }
}

function onPause() {
    pauseVideos();
    return;
}

function onCustomSubstateCreate(name) {
    if (name == "pauseMenu") pauseVideos();
    return;
}

function onResume() {
    resumeVideos();
    return;
}

function onFocusLost() {
    pauseVideos();
    return;
}

function onFocus() {
    if (!game.paused) resumeVideos();
    return;
}

function pauseVideos() {
    videosPaused = true;
    for (i in videoArray)
        if (i != null && i.alpha == 1 && i.bitmap != null) i.pause();
    return;
}

function resumeVideos() {
    videosPaused = false;
    for (n in 0...videoArray.length) {
        var vid = videoArray[n];
        if (vid == null || vid.alpha != 1 || vid.bitmap == null) continue;
        var ms:Float = Conductor.songPosition - videoStarts[n];
        if (ms < 0) ms = 0;
        vid.bitmap.time = Std.int(ms);
        vid.resume();
    }
    return;
}

function onUpdatePost(e) { // snow was having issues with the videos not centering
    if (videosPaused && !game.paused) resumeVideos();
    if (camsAboveVideo != null) keepHudClean();
    for (i in videoArray) if (i.alpha == 1) i.screenCenter();

    // With Pico's arrows: the strums are only made when the countdown starts (after the song has
    // loaded), so any strum not using them yet gets them here. The game also turns the colour shader
    // back on when a strum is pressed or hit, so keep it off every frame (after key presses, before drawing)
    if (texture == PICO_NOTESKIN)
        for (i in game.strumLineNotes) {
            if (i.texture != "noteSkins/" + PICO_NOTESKIN) {
                i.texture = "noteSkins/" + PICO_NOTESKIN;
                i.useRGBShader = false;
            }
            i.rgbShader.enabled = false;
        }

    game.camFX.x = FlxG.camera.x;
    game.camFX.y = FlxG.camera.y;
    game.camFX.width = FlxG.camera.width;
    game.camFX.height = FlxG.camera.height;
    game.camFX.zoom = FlxG.camera.zoom;
    game.camFX.angle = FlxG.camera.angle;

    // safety net bullshit thank you snow for the idea
    if (videosToDestroy.length > 0) for (i in videosToDestroy) if (i != null) i.destroy();
}

function onEvent(e, v1, v2, sT) 
{
    switch (e)
    {
        case "majin": playVideo(majinVideo, 20.00, sT); //20.00

        case "xscene": playVideo(xVideo, 18.05, sT); //18.05

        case "fusion": playVideo(fusionVideo, 25.45, sT); // 25.45

        case "lxscene": playVideo(lxVideo, 18.00, sT); // 18.00

        case "rewritescene": playVideo(rewriteVideo, 19.00, sT); // 19.00

        case "setNoteskin": swapNoteskin(v1);
    }
}

function playVideo(vid:FlxVideoSprite, endTime:Float, strumTime:Float)
{
    if (strumTime < PlayState.checkpointTime) return;

    // the good ending video is 4K: shrink it to the same 1280-wide size as the other cutscenes
    if (vid == endingVideo) {
        var fit:Float = vid.frameWidth > 0 ? 1280 / vid.frameWidth : 1 / 3;
        vid.scale.set(fit, fit);
    }

    // the Rewrite running cutscene is ultra-wide (2560x1012): scale it to fill the full 720 height
    // (the sides that don't fit are cropped, like the other cutscenes in the small window)
    if ((vid == rewriteRunVideo || vid == afterWePlayVideo) && vid.frameWidth > 0) {
        var cover:Float = Math.max(1280 / vid.frameWidth, 720 / vid.frameHeight) * 1.03;
        vid.scale.set(cover, cover);
    }

    vid.screenCenter();
    vid.alpha = 1;
    vid.bitmap.time = 0;
    var startIndex:Int = videoArray.indexOf(vid);
    if (startIndex >= 0) videoStarts[startIndex] = strumTime;
    vid.resume();
    vid.offset.x = -230;

    if (vid == majinVideo) {
        new FlxTimer().start(0.1 / game.playbackRate, function(tmr) {
            game.camHUD.alpha = 1;
        });
    }

    if (vid == rewriteRunVideo || vid == afterWePlayVideo) {
        lowerVideoCam(); // (in case the previous one is somehow still up)
        raiseVideoCam();
        Main.fpsVar.visible = false; // the FPS counter is drawn above every camera, so hide it (snow hides it from step 3600 anyway)
    }

    if (vid != rewriteRunVideo) new FlxTimer().start(endTime / game.playbackRate, function(tmr) {
        vid.alpha = 0.001;
        if (vid == afterWePlayVideo) lowerVideoCam();
        if (vid == majinVideo) FlxG.camera.alpha = 1;
        videosToDestroy.push(vid);
    });

    if (vid == lxVideo) game.camVideo.flash(0xFF000000, 1);
}

// put camVideo on top of every other camera (remembers which ones were above it)
function raiseVideoCam() {
    if (camsAboveVideo != null) return;
    var list = FlxG.cameras.list;
    var idx:Int = list.indexOf(game.camVideo);
    if (idx < 0) return;
    camsAboveVideo = [];
    for (j in (idx + 1)...list.length) camsAboveVideo.push(list[j]);
    FlxG.cameras.remove(game.camVideo, false);
    FlxG.cameras.add(game.camVideo, false);

    for (n in LYRIC_OBJECTS) {
        var obj = game.getLuaObject(n);
        if (obj != null) obj.cameras = [game.camVideo];
    }

    // the HUD and the notes go back in front of the video
    for (c in [game.camHUD, getVar('camNotes')]) {
        if (c != null && FlxG.cameras.list.contains(c)) {
            FlxG.cameras.remove(c, false);
            FlxG.cameras.add(c, false);
        }
    }
}

// called every frame while the cutscene is up: keep the fullscreen-intro sprites off the HUD
function keepHudClean() {
    for (n in HUD_CUTSCENE_SPRITES) {
        var spr = game.getLuaObject(n);
        if (spr != null && spr.visible) {
            spr.visible = false;
            if (!hiddenHudSprites.contains(n)) hiddenHudSprites.push(n);
        }
    }
    // (the HUD/notes fading in and out is left to snow's modchart)
    game.camHUD.stopFX(); // no white flash over the video (step 3664)
}

// put the cameras that were above camVideo back on top (so the notes stay over the good-ending video etc.)
function lowerVideoCam() {
    if (camsAboveVideo == null) return;
    for (c in camsAboveVideo) {
        if (c != null && FlxG.cameras.list.contains(c)) {
            FlxG.cameras.remove(c, false);
            FlxG.cameras.add(c, false);
        }
    }
    camsAboveVideo = null;

    for (n in LYRIC_OBJECTS) {
        var obj = game.getLuaObject(n);
        if (obj != null) obj.cameras = [game.camOther];
    }

    for (n in hiddenHudSprites) {
        var spr = game.getLuaObject(n);
        // glitchIntro stays hidden: its 'hide' event at step 3792 already happened behind the video
        if (spr != null && n != "glitchIntro") spr.visible = true;
    }
    hiddenHudSprites = [];
}

function onGameOver() {
    Main.fpsVar.defaultColor = 0xFFFFFFFF;
    return;
}

function onDestroy() {
    for (i in videoArray) if (i != null) i.destroy();
    Main.fpsVar.defaultColor = 0xFFFFFFFF;
}
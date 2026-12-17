import openfl.Lib;
import backend.ClientPrefs;
import backend.Highscore;
import backend.Controls;
import backend.Song;
import backend.MusicBeatState;
import backend.Discord;
import states.CreditsState;
import states.PlayState;
import states.LoadingState;
import states.CustomState;
import options.OptionsState;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.transition.FlxTransitionableState;
import flixel.text.FlxText;
import flixel.text.FlxTextBorderStyle;
import substates.GameplayChangersSubstate;

// ALSO PLAY VS REPHRASE -pootis

var bg:FlxSprite;
var clouds:FlxBackdrop;
var special:FlxBackdrop;
var curTransform:Bool = true;
var menuTitle:FlxSprite;

var menuItems:Array = [["TRACKS", true, null], ["SETTINGS", true, null], ["GALLERY", false, null], ["CREDITS", false, null]]; // Item, Unlocked by default, FlxText object (added later)
var sonicText:FlxText;
var selector:FlxSprite;
var curSelected:Int = 0;
var curSelectedRemix:Int = 0;
var curSelectedFile:Int = 0;
var selectedSomething:Bool = false;

var bf:FlxSprite;
var dataSelector:FlxSprite;
var arrows:FlxSprite;
var blueFade:FlxSprite;

var menuMode:Bool = false; // false = main, true = tracks
var trinityRevealPending:Bool = false;
var debug:Bool = false;
var inSubstate:Bool = false;
var leaving:Bool = false;

var songs:Array = [["Thriller Gen", true, false], ["Trinity", false, false]]; // Song name, unlocked by default, has remixes (off: the Legacy/Remixed songs were removed)
var remixes:Array = [["", true]]; // Remix name, unlocked by default (only the main version now, the Legacy/Remixed ones were removed)
var files:Array = [[], []];

var page:Int = 0;

// SECRET BOOT: the first time the main menu opens after the game boots (when freakyMenu starts),
// whenever you come back to it after finishing a song (scripts/secretAfterSong.lua), and every
// SECRET_IDLE_TIME seconds while you're just sitting in the menu, there's a rare chance music/secret.ogg plays over it and the five Midareta pieces
// (images/spookySega1-5, cut from spookySega.png) flash onto the screen one after another, then fade away.
// freakyMenu is muted until they fade away, then comes back. The background slowly turns red as the
// first piece gets close; while they're up the screen flashes red, the background sprites glitch out
// and creepy Japanese text glitches around the screen. Then it all goes back to normal.
var SECRET_BOOT_CHANCE:Float = 50;   // % chance the first time the menu opens after booting (only once Thriller Gen has been beaten)
var SECRET_SONG_CHANCE:Float = 100;  // % chance when you come back after finishing Thriller Gen (scripts/secretAfterSong.lua)
var SECRET_IDLE_CHANCE:Float = 20;   // % chance every SECRET_IDLE_TIME seconds while sitting in the menu
var SECRET_IDLE_TIME:Float = 30;     // while sitting in the menu, it rolls again every this many seconds
var SECRET_TIMES:Array<Float> = [4.78, 4.93, 5.07, 5.22, 5.38]; // when each piece appears, in secret.ogg time
var SECRET_SPOTS:Array<Array<Int>> = [[0, 125], [180, 132], [55, 0], [18, 29], [181, 0]]; // each piece's spot in spookySega.png
var SECRET_FADE_AT:Float = 6;     // when they all fade away, in secret.ogg time
var SECRET_FADE_TIME:Float = 0.5; // seconds the fade takes
var SECRET_FLICKER:Float = 0.12;  // seconds each piece glitches (flickers) as it appears
var SECRET_RED:Int = 0xFFFF0000;  // the red it flashes
var SECRET_RED_MAX:Float = 0.45;  // how strong the red tint flickers up to while they're on screen (0 to 1)
// the creepy text (uses the Japanese pixel font fonts/nosutaru.ttf)
var SECRET_WORDS:Array<String> = ["みつけた", "にげられない", "ずっと いっしょ", "たすけて", "まいご", "ピコは たすけて くれない", "かえして"];
var SECRET_TEXT_COUNT:Int = 6;    // how many bits of text are on screen at once
var SECRET_TEXT_SIZE:Int = 32;

var SECRET_BG_RED:Array<Int> = [255, 40, 40]; // the red the background turns (R, G, B)
var SECRET_BG_GLITCH:Float = 18; // how far the background sprites jump around while glitching, in pixels
var SECRET_WINDOW_SHAKE:Float = 10; // how much the game window shakes while they're up, in pixels
var SECRET_WINDOW_BUILDUP:Float = 8; // how hard the window is shaking by the time the first piece appears (it builds up from 0)
var SECRET_WINDOW_KICK:Float = 28;  // the extra jolt the window gets as each piece appears, in pixels

// the window title slowly corrupts into "乱れた" (Midareta) as the first piece gets close, then goes back
var SECRET_TITLE_NORMAL:String = "VS Sonic (Pico-Mix)";
var SECRET_TITLE_MIDARETA:String = "乱れた";
var SECRET_TITLE_GLITCH:String = "ミダレタ乱れた゛゜ｦｧｨｩｪｫｬｭｮｯﾐﾀﾞﾚ#%&?!";
var SECRET_TITLE_RATE:Float = 0.07; // how often the title changes, in seconds
var secretTitleTimer:Float = 0;

var secretWindowX:Int = 0;
var secretWindowY:Int = 0;
var secretKick:Float = 0;
var secretShaking:Bool = false;

var secretRed:FlxSprite = null;
var secretTexts:Array<FlxText> = [];

var SECRET_GOD_SCALE:Float = 2.5; // size of the "GOD!" on each Midareta (images/godText, cut from iAmGodTxt)
var SECRET_GOD_JITTER:Float = 6;  // how much each "GOD!" shakes, in pixels
var secretGods:Array<FlxSprite> = [];
var secretGodSpots:Array<Array<Float>> = [];

var secretSound = null;
var secretPieces:Array<FlxSprite> = [];
var secretShownAt:Array<Float> = [];
var secretFading:Bool = false;

// Song icons always fill the same box on screen, whatever size the image is.
// The box is the old 80x56 icon at 3.51x scale (about 281x197 on screen),
// so 80x56, 320x224 or any other 10:7 image will fit it exactly.
var ICON_W:Float = 80 * 3.51;
var ICON_H:Float = 56 * 3.51;
var iconCenters:Array = []; // centre point of each file's icon box

function fitIcon(i:Int)
{
    var icon:FlxSprite = files[i][1];
    icon.scale.set(ICON_W / icon.frameWidth, ICON_H / icon.frameHeight);
    icon.x = iconCenters[i][0] - icon.frameWidth / 2;
    icon.y = iconCenters[i][1] - icon.frameHeight / 2;
}

using StringTools;

function onCreate()
{
    Paths.clearStoredMemory();

    DiscordClient.changePresence("Main Menu", null);
    Highscore.load();

    FlxG.scaleMode = PlayState.getStageSizeScaleMode();
    Lib.application.window.borderless = false;
    resizeWindow(820, 720);
    Lib.application.window.title = "VS Sonic (Pico-Mix)"; // the game itself is built with "VS Sonic"

    FlxG.mouse.visible = false;

    FlxTransitionableState.skipNextTransIn = true;
    FlxTransitionableState.skipNextTransOut = true;

    FlxG.camera.alpha = 0;
    new FlxTimer().start(0.001, function(tmr) {
        FlxG.camera.alpha = 1;
        FlxG.camera.flash(0xFF000000, 0.6);
    });

    if (!debug && FlxG.save.data.beatenTG == true && FlxG.save.data.trinityRevealed != true) {
        if (FlxG.save.data.secretAfterSong == true) trinityRevealPending = true;
        else {
            FlxG.save.data.trinityRevealed = true;
            FlxG.save.flush();
        }
    }
    if ((FlxG.save.data.beatenTG && FlxG.save.data.trinityRevealed == true) || debug) for (i in songs) if (i[0] == "Trinity") i[1] = true;

    if (FlxG.save.data.beatenTrinity || debug) {
        menuItems[2][1] = true;
        menuItems[3][1] = true;

        for (i in remixes) i[1] = true;
    }

    PlayState.checkpointTime = 0;
    PlayState.deathCounter = 0;
    PlayState.campaignMisses = 0;

    var firstMenuThisBoot:Bool = FlxG.sound.music == null;
    if (FlxG.sound.music == null) {
        FlxG.sound.playMusic(Paths.music("freakyMenu"), 1);
        FlxG.sound.music.looped = true;
    }
    FlxG.sound.music.volume = 1;

    bg = new FlxSprite().loadGraphic(Paths.image("menus/main/bg"));
    bg.setGraphicSize(FlxG.width, FlxG.height);

    clouds = new FlxBackdrop(Paths.image("menus/main/clouds"), 0x01);
    clouds.velocity.x = 10;

    special = new FlxBackdrop(Paths.image("menus/main/clouds"), 0x01);
    special.frames = Paths.getSparrowAtlas("menus/main/special");
    special.animation.addByPrefix("swap", "special", 8, false);
    special.velocity.x = FlxG.random.float(-8, -19);

    special.animation.finishCallback = function (fin) {
        clouds.velocity.x = curTransform ? 10 : -10;
        special.velocity.x = curTransform ? FlxG.random.float(-8, -19) : FlxG.random.float(8, 19);
    }

    new FlxTimer().start(10, function(tmr) {
        special.velocity.x = 0;
        curTransform = !curTransform;
        special.animation.play("swap", true, curTransform);
    }, 0);

    menuTitle = new FlxSprite();
    menuTitle.frames = Paths.getSparrowAtlas("menus/main/menuTitles");
    menuTitle.animation.addByPrefix("mainMenu", "mainMenu", 1, true);
    menuTitle.animation.addByPrefix("dataSelect", "dataSelect", 1, true);
    menuTitle.animation.play("mainMenu");

    for (i in [bg, clouds, special, menuTitle]) {
        if (i != bg) i.scale.set(i == menuTitle ? 2.75 : 4, i == menuTitle ? 2.75 : 4);
        i.screenCenter();
        game.add(i);
    }

    menuTitle.y -= 290;

    for (i in 0...menuItems.length) {
        var menuText = new FlxText(0, 0, FlxG.width, menuItems[i][0]);
        menuText.setFormat(Paths.font("sonic2HUD.ttf"), 55, menuItems[i][1] ? 0xFFFFFFFF : 0xFFB4B4B4, "center", FlxTextBorderStyle.SHADOW, 0xFF000000);
        menuText.shadowOffset.x += 1;
        menuText.shadowOffset.y += 3;
        menuText.screenCenter();
        menuText.y += i * 70 - 80;
        menuItems[i][2] = menuText;
        game.add(menuText);
    }

    sonicText = new FlxText(0, 550, FlxG.width, "PLAY SONIC'S GAME TO ACCESS THIS OPTION");
    sonicText.setFormat(Paths.font("sonic2HUD.ttf"), 45, 0xFFFF0000, "center", FlxTextBorderStyle.SHADOW, 0xFF000000);
    sonicText.shadowOffset.x += 1;
    sonicText.shadowOffset.y += 3;
    sonicText.screenCenter(0x01);
    sonicText.visible = false;
    game.add(sonicText);

    selector = new FlxSprite().loadGraphic(Paths.image("menus/main/selector"));
    selector.scale.set(4, 4);
    selector.screenCenter(0x01);
    game.add(selector);

    changeSelection(0, true);
    Paths.sound("confirmMenu");

    for (i in 0...2)
    {
        var file = new FlxSprite().loadGraphic(Paths.image("menus/main/file"));
        file.scale.set(3.5, 3.5);
        file.alpha = 0.001;
        file.screenCenter(0x10);
        file.x = 160 + i * 407;
        file.y += 50;
        files[i].push(file);
        game.add(file);

        var icon = new FlxSprite().loadGraphic(Paths.image("menus/main/icons/Thriller Gen"));
        icon.scale.set(3.51, 3.51);
        icon.alpha = 0.001;
        icon.x = file.x - 2;
        icon.y = file.y - 112;
        files[i].push(icon);
        game.add(icon);
        iconCenters.push([file.x - 2 + 40, file.y - 112 + 28]); // same spot the old 80x56 icon was centred on
        fitIcon(i);

        var title = new FlxSprite().loadGraphic(Paths.image("menus/main/titles/Thriller Gen"));
        title.scale.set(3.5, 3.5);
        title.alpha = 0.001;
        title.x = file.x + 10;
        title.y = file.y + 100;
        files[i].push(title);
        game.add(title);

        var lock = new FlxSprite().loadGraphic(Paths.image("menus/main/x")); // honestly just for trinity but might as well put it here
        lock.scale.set(3.5, 3.5);
        lock.alpha = 0.001;
        lock.visible = false;
        lock.x = file.x + 25;
        lock.y = file.y + 240;
        files[i].push(lock);
        game.add(lock);

        var staticSprite = new FlxSprite();
        staticSprite.frames = Paths.getSparrowAtlas("menus/main/static");
        staticSprite.animation.addByPrefix("static", "static", 12, true);
        staticSprite.animation.play("static");
        staticSprite.scale.set(3.51, 3.51);
        staticSprite.alpha = 0.001;
        staticSprite.x = icon.x;
        staticSprite.y = icon.y;
        staticSprite.visible = false;
        files[i].push(staticSprite);
        game.add(staticSprite);

        var song:Array = [];
        files[i].push(song);
    }

    bf = new FlxSprite(0, 560).loadGraphic(Paths.image("menus/main/boyfriend"));
    bf.scale.set(4, 4);
    bf.alpha = 0.001;
    game.add(bf);

    dataSelector = new FlxSprite(0, 320).loadGraphic(Paths.image("menus/main/select"));
    dataSelector.scale.set(3.5, 3.5);
    dataSelector.alpha = 0.001;
    game.add(dataSelector);

    arrows = new FlxSprite(250, 205).loadGraphic(Paths.image("menus/main/arrows"));
    arrows.scale.set(3.5, 3.5);
    arrows.alpha = 0.001;
    if (FlxG.save.data.beatenTrinity || debug) game.add(arrows);

    blueFade = new FlxSprite(0, 0).makeGraphic(100, 100, 0xFF0000FF);
    blueFade.scale.set(100, 100);
    blueFade.screenCenter();
    blueFade.blend = 9;
    blueFade.alpha = 0.001;
    game.add(blueFade);

    new FlxTimer().start(0.5, function(tmr) {
        arrows.visible = !arrows.visible;
    }, 0);
    
    if (CustomState.dataSelect) changeMenus(true);

    // SECRET BOOT: roll the chance after finishing Thriller Gen, or the first time the menu opens this boot
    // (that one only once Thriller Gen has been beaten)
    var afterSong:Bool = FlxG.save.data.secretAfterSong == true;
    FlxG.save.data.secretAfterSong = false;
    if (trinityRevealPending) {
        startSecret();
    } else if (afterSong) {
        if (FlxG.random.bool(SECRET_SONG_CHANCE)) startSecret();
    } else if (firstMenuThisBoot && FlxG.save.data.beatenTG == true) {
        if (FlxG.random.bool(SECRET_BOOT_CHANCE)) startSecret();
    }

    // ...and again every SECRET_IDLE_TIME seconds while you're just sitting in the menu
    new FlxTimer().start(SECRET_IDLE_TIME, function(tmr) {
        if (selectedSomething || leaving || inSubstate || secretRunning()) return;
        if (FlxG.random.bool(SECRET_IDLE_CHANCE)) startSecret();
    }, 0);

    Paths.clearUnusedMemory();
}

// the five Midareta pieces, laid out over the whole screen the way they sit in spookySega.png
// (256x224 stretched to fill the window), then secret.ogg
// true while the secret is still going (from secret.ogg starting until everything has faded)
function secretRunning():Bool
{
    return secretSound != null && (secretSound.playing || !secretFading);
}

// gets rid of everything from the last time it happened, so it can happen again
function clearSecret()
{
    for (spr in secretPieces) { game.remove(spr, true); spr.destroy(); }
    for (spr in secretGods) { game.remove(spr, true); spr.destroy(); }
    for (txt in secretTexts) { game.remove(txt, true); txt.destroy(); }
    if (secretRed != null) { game.remove(secretRed, true); secretRed.destroy(); }
    secretPieces = [];
    secretShownAt = [];
    secretGods = [];
    secretGodSpots = [];
    secretTexts = [];
    secretRed = null;
    secretFading = false;
    secretKick = 0;
    secretTitleTimer = 0;
    if (secretSound != null && secretSound.playing) secretSound.stop();
    secretSound = null;
}

function startSecret()
{
    clearSecret();

    var scale:Float = Math.min(FlxG.width / 256, FlxG.height / 224);
    var left:Float = (FlxG.width - 256 * scale) / 2;
    var top:Float = (FlxG.height - 224 * scale) / 2;

    for (n in 0...5) {
        var piece = new FlxSprite().loadGraphic(Paths.image("spookySega" + (n + 1)));
        piece.antialiasing = false;
        piece.origin.set(0, 0);
        piece.scale.set(scale, scale);
        piece.x = left + SECRET_SPOTS[n][0] * scale;
        piece.y = top + SECRET_SPOTS[n][1] * scale;
        piece.visible = false;
        game.add(piece);
        secretPieces.push(piece);
        secretShownAt.push(-1);
    }

    // a wobbling "GOD!" on top of each Midareta
    for (n in 0...5) {
        var piece = secretPieces[n];
        var god = new FlxSprite();
        god.frames = Paths.getSparrowAtlas("godText");
        god.animation.addByPrefix("god", "god", 15, true);
        god.animation.play("god", true, false, FlxG.random.int(0, 7));
        god.antialiasing = false;
        god.scale.set(SECRET_GOD_SCALE, SECRET_GOD_SCALE);
        god.updateHitbox();
        // centred on its Midareta, kept on screen
        var gx:Float = piece.x + piece.frameWidth * piece.scale.x / 2 - god.width / 2;
        var gy:Float = piece.y + piece.frameHeight * piece.scale.y / 2 - god.height / 2;
        gx = Math.max(0, Math.min(FlxG.width - god.width, gx));
        gy = Math.max(0, Math.min(FlxG.height - god.height, gy));
        god.setPosition(gx, gy);
        god.visible = false;
        game.add(god);
        secretGods.push(god);
        secretGodSpots.push([gx, gy]);
    }

    // red tint over everything
    secretRed = new FlxSprite().makeGraphic(1, 1, SECRET_RED);
    secretRed.scale.set(FlxG.width * 2, FlxG.height * 2);
    secretRed.screenCenter();
    secretRed.alpha = 0;
    game.add(secretRed);

    // creepy text, hidden until the first piece appears
    for (n in 0...SECRET_TEXT_COUNT) {
        var txt = new FlxText(0, 0, 0, "", SECRET_TEXT_SIZE);
        txt.setFormat(Paths.font("nosutaru.ttf"), SECRET_TEXT_SIZE, SECRET_RED, "left", FlxTextBorderStyle.OUTLINE, 0xFF000000);
        txt.borderSize = 2;
        txt.antialiasing = false;
        txt.visible = false;
        game.add(txt);
        secretTexts.push(txt);
    }

    // where the window sits (it shakes around this spot)
    secretWindowX = Lib.application.window.x;
    secretWindowY = Lib.application.window.y;

    // freakyMenu goes silent until they fade away
    if (FlxG.sound.music != null) FlxG.sound.music.volume = 0;

    secretSound = FlxG.sound.play(Paths.music("secret"));
}

// tints the menu background towards red (0 = normal, 1 = fully red; dark = a darker red for flickers)
function tintSecretBg(k:Float, ?dark:Bool = false)
{
    if (k < 0) k = 0;
    if (k > 1) k = 1;
    var mult:Float = dark ? 0.45 : 1;
    var r:Int = Std.int((255 + (SECRET_BG_RED[0] - 255) * k) * (dark ? mult : 1));
    var g:Int = Std.int((255 + (SECRET_BG_RED[1] - 255) * k) * (dark ? mult : 1));
    var b:Int = Std.int((255 + (SECRET_BG_RED[2] - 255) * k) * (dark ? mult : 1));
    var col:Int = 0xFF000000 | (r << 16) | (g << 8) | b;
    for (spr in [bg, clouds, special]) if (spr != null) spr.color = col;
}

// a random character from the glitch set
function secretGlitchChar():String
{
    var i:Int = FlxG.random.int(0, SECRET_TITLE_GLITCH.length - 1);
    return SECRET_TITLE_GLITCH.charAt(i);
}

// the window title, corrupted by k (0 = normal, 1 = fully "乱れた")
function setSecretTitle(k:Float)
{
    var title:String = "";
    if (k < 0.85) {
        // the normal title with more and more letters swapped for glitchy ones
        for (i in 0...SECRET_TITLE_NORMAL.length) {
            var c:String = SECRET_TITLE_NORMAL.charAt(i);
            title += (c != " " && FlxG.random.bool(k * 100)) ? secretGlitchChar() : c;
        }
        // it slowly falls apart from the end
        var keep:Int = Std.int(SECRET_TITLE_NORMAL.length * (1 - k * 0.6));
        title = title.substr(0, keep);
    } else {
        // nearly there: "乱れた" fighting through the glitches
        for (i in 0...SECRET_TITLE_MIDARETA.length)
            title += FlxG.random.bool((k - 0.85) / 0.15 * 100) ? SECRET_TITLE_MIDARETA.charAt(i) : secretGlitchChar();
    }
    Lib.application.window.title = title;
}

// puts the game window back on its spot
function stopSecretShake()
{
    if (!secretShaking) return;
    secretShaking = false;
    Lib.application.window.title = SECRET_TITLE_NORMAL;
    Lib.application.window.x = secretWindowX;
    Lib.application.window.y = secretWindowY;
}

// puts the background sprites back in place (after glitching)
function resetSecretBg()
{
    for (spr in [bg, clouds, special]) {
        if (spr == null) continue;
        spr.offset.set(0, 0);
        spr.alpha = 1;
    }
    if (clouds != null) clouds.flipY = false;
    if (special != null) special.flipY = false;
}

// moves a bit of creepy text somewhere random with a random word
function shuffleSecretText(txt:FlxText)
{
    txt.text = SECRET_WORDS[FlxG.random.int(0, SECRET_WORDS.length - 1)];
    txt.x = FlxG.random.float(0, Math.max(0, FlxG.width - txt.width));
    txt.y = FlxG.random.float(0, Math.max(0, FlxG.height - txt.height));
}

// show each piece when secret.ogg reaches its time (with a glitchy flicker), then fade them all away
function updateSecret()
{
    if (secretSound == null || secretPieces.length == 0) return;
    if (!secretSound.playing && !secretFading) return;
    if (secretFading) return; // the fade-back runs on its own tweens
    var t:Float = secretSound.time / 1000;

    // the background slowly turns red and the window starts shaking harder and harder
    // as the first piece gets close
    if (t < SECRET_TIMES[0]) {
        var k:Float = t / SECRET_TIMES[0];
        tintSecretBg(k * k); // starts subtle, gets redder faster near the end

        secretTitleTimer -= FlxG.elapsed;
        if (secretTitleTimer <= 0) {
            secretTitleTimer = SECRET_TITLE_RATE;
            setSecretTitle(k);
        }

        secretShaking = true;
        var build:Float = SECRET_WINDOW_BUILDUP * k * k;
        Lib.application.window.x = Std.int(secretWindowX + FlxG.random.float(-build, build));
        Lib.application.window.y = Std.int(secretWindowY + FlxG.random.float(-build, build));
    }

    for (n in 0...secretPieces.length) {
        var piece = secretPieces[n];
        if (secretShownAt[n] < 0 && t >= SECRET_TIMES[n]) {
            secretShownAt[n] = t;
            FlxG.camera.shake(0.01, 0.1);
            FlxG.camera.flash(SECRET_RED, 0.2);
            secretKick = SECRET_WINDOW_KICK;
        }
        if (secretShownAt[n] >= 0 && !secretFading) {
            if (t - secretShownAt[n] < SECRET_FLICKER) piece.visible = FlxG.random.bool(60);
            else piece.visible = true;

            // its "GOD!" glitches in with it and keeps shaking
            var god = secretGods[n];
            god.visible = (t - secretShownAt[n] < SECRET_FLICKER) ? FlxG.random.bool(60) : FlxG.random.bool(92);
            god.x = secretGodSpots[n][0] + FlxG.random.float(-SECRET_GOD_JITTER, SECRET_GOD_JITTER);
            god.y = secretGodSpots[n][1] + FlxG.random.float(-SECRET_GOD_JITTER, SECRET_GOD_JITTER);
        }
    }

    // red flicker + glitching background + glitching text from the first piece until the fade
    if (!secretFading && t >= SECRET_TIMES[0]) {
        secretRed.alpha = FlxG.random.float(SECRET_RED_MAX * 0.3, SECRET_RED_MAX);

        // background sprites glitch: jump about, flicker darker red, sometimes flip or blink out
        tintSecretBg(1, FlxG.random.bool(30));
        for (spr in [bg, clouds, special]) {
            if (spr == null) continue;
            if (FlxG.random.bool(60)) spr.offset.set(FlxG.random.float(-SECRET_BG_GLITCH, SECRET_BG_GLITCH), FlxG.random.float(-SECRET_BG_GLITCH, SECRET_BG_GLITCH) * 0.4);
            else spr.offset.set(0, 0);
            spr.alpha = FlxG.random.bool(10) ? 0.3 : 1;
        }
        if (clouds != null) clouds.flipY = FlxG.random.bool(12);
        if (special != null) special.flipY = FlxG.random.bool(12);

        // the window title is "乱れた" now, glitching now and then
        secretTitleTimer -= FlxG.elapsed;
        if (secretTitleTimer <= 0) {
            secretTitleTimer = SECRET_TITLE_RATE;
            Lib.application.window.title = FlxG.random.bool(80) ? SECRET_TITLE_MIDARETA : (secretGlitchChar() + secretGlitchChar() + secretGlitchChar());
        }

        // the game window shakes, with a jolt as each piece appears
        secretShaking = true;
        var amount:Float = SECRET_WINDOW_SHAKE + secretKick;
        Lib.application.window.x = Std.int(secretWindowX + FlxG.random.float(-amount, amount));
        Lib.application.window.y = Std.int(secretWindowY + FlxG.random.float(-amount, amount));
        secretKick *= 0.85;
        for (txt in secretTexts) {
            if (!txt.visible || FlxG.random.bool(15)) shuffleSecretText(txt); // jump about now and then
            txt.visible = FlxG.random.bool(85);
            txt.offset.x = FlxG.random.float(-3, 3);
        }
    }

    if (!secretFading && t >= SECRET_FADE_AT) {
        secretFading = true;
        for (piece in secretPieces) {
            piece.visible = true;
            FlxTween.tween(piece, {alpha: 0}, SECRET_FADE_TIME);
        }
        for (n in 0...secretGods.length) {
            var god = secretGods[n];
            god.visible = secretShownAt[n] >= 0;
            god.setPosition(secretGodSpots[n][0], secretGodSpots[n][1]);
            FlxTween.tween(god, {alpha: 0}, SECRET_FADE_TIME);
        }
        FlxTween.tween(secretRed, {alpha: 0}, SECRET_FADE_TIME);
        for (txt in secretTexts) {
            txt.visible = true;
            FlxTween.tween(txt, {alpha: 0}, SECRET_FADE_TIME);
        }
        // freakyMenu comes back
        if (FlxG.sound.music != null) FlxTween.tween(FlxG.sound.music, {volume: 1}, SECRET_FADE_TIME);

        // the background stops glitching and fades back from red to normal, and the window settles
        resetSecretBg();
        stopSecretShake();
        FlxTween.num(1, 0, SECRET_FADE_TIME, null, function(v:Float) { tintSecretBg(v); });

        if (trinityRevealPending) new FlxTimer().start(SECRET_FADE_TIME, function(tmr) { revealTrinity(); });
    }
}

function revealTrinity()
{
    if (!trinityRevealPending) return;
    trinityRevealPending = false;

    for (i in songs) if (i[0] == "Trinity") i[1] = true;
    FlxG.save.data.trinityRevealed = true;
    FlxG.save.flush();

    var lock:FlxSprite = null;
    for (i in 0...files.length) if (files[i][5] != null && files[i][5][0] == "Trinity") lock = files[i][3];

    if (!menuMode || lock == null || !lock.visible) {
        if (menuMode) changeSelection(0, true);
        return;
    }

    var lockX:Float = lock.x;
    var lockY:Float = lock.y;
    new FlxTimer().start(0.04, function(tmr) {
        if (tmr.loopsLeft > 0) {
            lock.visible = FlxG.random.bool(55);
            lock.x = lockX + FlxG.random.float(-6, 6);
            lock.y = lockY + FlxG.random.float(-4, 4);
            lock.color = FlxG.random.bool(50) ? 0xFFFF0000 : 0xFFFFFFFF;
            return;
        }
        lock.setPosition(lockX, lockY);
        lock.color = 0xFFFFFFFF;
        lock.visible = false;
        FlxG.camera.flash(0xFFFFFFFF, 0.4);
        FlxG.camera.shake(0.006, 0.15);
        FlxG.sound.play(Paths.sound("confirmMenu"));
        changeSelection(0, true);
        return;
    }, 18);
    return;
}

function reloadSongs()
{
    for (i in 0...files.length) {
        var num = i + page;
        files[i][1].loadGraphic(Paths.image("menus/main/icons/" + songs[num][0] + remixes[curSelectedRemix][0]));
        fitIcon(i);
        files[i][2].loadGraphic(Paths.image("menus/main/titles/" + songs[num][0] + remixes[curSelectedRemix][0]));
        files[i][5] = songs[num];
    }
}

function changeSelection(change, silent)
{
    if (!silent) FlxG.sound.play(Paths.sound("scrollMenu"), 0.8);

    if (!menuMode) {
        curSelected += change;
        if (curSelected > menuItems.length - 1) curSelected = 0;
        if (curSelected < 0) curSelected = menuItems.length - 1;

        for (i in 0...menuItems.length) {
            if (i == curSelected) {
                menuItems[i][2].color = menuItems[i][1] ? 0xFFFCFC00 : 0xFFB5B500;
            } else {
                menuItems[i][2].color = menuItems[i][1] ? 0xFFFFFFFF : 0xFFB4B4B4;
            }
        }

        selector.y = menuItems[curSelected][2].y + 25;
        selector.color = menuItems[curSelected][2].color;
    } else {
        curSelected += change;
        if (curSelected > songs.length - 1) curSelected = 0;
        if (curSelected < 0) curSelected = songs.length - 1;

        curSelectedFile += change;
        if (curSelectedFile > files.length - 1) curSelectedFile = 0;
        if (curSelectedFile < 0) curSelectedFile = files.length - 1;

        curSelectedRemix = 0;

        if (curSelected % 2 == 0) page = curSelected;
        if (change == -1 && curSelected == 1) page = 0; // im brain damaged so shitty fix
        if (change == -1 && curSelected == 3) page = 2;

        reloadSongs();

        dataSelector.x = files[curSelectedFile][0].x - 10;
        bf.x = files[curSelectedFile][0].x + 20;
        bf.alpha = files[curSelectedFile][5][1] ? 1 : 0.001;
        arrows.x = files[curSelectedFile][0].x + 30;

        for (i in 0...files.length) {
            FlxTween.cancelTweensOf(files[i][4]);
            files[i][4].alpha = 1;
            if (!files[i][5][1] == false) {
                files[i][4].visible = (i != curSelectedFile) ? true : false;
            } else {
                files[i][4].visible = true;
            }

            if (i == curSelectedFile) {
                if (files[i][5][2]) {
                    arrows.alpha = files[i][5][1] ? 1 : 0.001;
                } else {
                    arrows.alpha = 0.001;
                }
            }
            files[i][3].visible = files[i][5][1] ? false : true;
        }
    }

    updateMenuPresence();
}

// Name shown on Discord for a song + remix
function getPresenceName(song:String, remix:String):String
{
    if (remix == "") return song + " (Encore) [Pico-Mix]"; // e.g. "Thriller Gen (Encore) [Pico-Mix]"
    return song + remix + " [Pico-Mix]"; // e.g. "Trinity Legacy [Pico-Mix]"
}

// Updates Discord to show what's highlighted in the menu
function updateMenuPresence()
{
    if (!menuMode) {
        DiscordClient.changePresence("Main Menu", null);
        return;
    }

    var song:Array = files[curSelectedFile][5];
    if (song == null || song.length == 0 || !song[1]) {
        DiscordClient.changePresence("Selecting a Track", null); // locked songs stay secret
        return;
    }

    DiscordClient.changePresence("Selecting a Track", getPresenceName(song[0], remixes[curSelectedRemix][0]));
}

function changeMix(change, ?silent = false)
{
    if (!menuMode || !files[curSelectedFile][5][1] || !files[curSelectedFile][5][2] || !FlxG.save.data.beatenTrinity && !debug) return;

    if (!silent) FlxG.sound.play(Paths.sound("scrollMenu"), 0.8);

    curSelectedRemix += change;
    if (curSelectedRemix > remixes.length - 1) curSelectedRemix = 0;
    if (curSelectedRemix < 0) curSelectedRemix = remixes.length - 1;

    if (remixes[curSelectedRemix][1] == false) {
        changeMix(change + 1, true);
        return;
    }

    files[curSelectedFile][1].loadGraphic(Paths.image("menus/main/icons/" + files[curSelectedFile][5][0] + remixes[curSelectedRemix][0]));
    fitIcon(curSelectedFile);
    files[curSelectedFile][2].loadGraphic(Paths.image("menus/main/titles/" + files[curSelectedFile][5][0] + remixes[curSelectedRemix][0]));

    FlxTween.cancelTweensOf(files[curSelectedFile][4]);
    files[curSelectedFile][4].visible = true;
    files[curSelectedFile][4].alpha = 1;
    FlxTween.tween(files[curSelectedFile][4], {alpha: 0.001}, 0.5, {onComplete: function (twn) {
        files[curSelectedFile][4].visible = false;
        files[curSelectedFile][4].alpha = 1;
    }});

    updateMenuPresence();
}

function changeMenus(which:Bool = false)
{
    CustomState.dataSelect = which;

    menuMode = which;
    curSelected = 0;
    curSelectedFile = 0;
    curSelectedRemix = 0;
    changeSelection(0, true);
    selectedSomething = false;
    menuTitle.animation.play(which ? "dataSelect" : "mainMenu");
    menuTitle.offset.x = which ? 20 : 0;

    if (menuMode) {
        for (i in menuItems) i[2].alpha = 0.001;
        for (i in [selector, sonicText]) i.alpha = 0.001;
        for (i in files) for (o in i) if (o != i[5]) o.alpha = 1;
        for (i in [bf, dataSelector, arrows]) i.alpha = 1;
    } else {
        for (i in menuItems) i[2].alpha = 1;
        for (i in [selector, sonicText]) i.alpha = 1; 
        for (i in files) for (o in i) {
            if (o == i[4]) FlxTween.cancelTweensOf(o);
            if (o != i[5]) o.alpha = 0.001;
        }
        for (i in [bf, dataSelector, arrows]) i.alpha = 0.001;
    }
}

function switchState(state:String, stopMusic:Bool = false)
{
    FlxTween.tween(blueFade, {alpha: 1}, 0.5);
    FlxG.camera.fade(0xFF000000, 0.7);
    new FlxTimer().start(0.75, function(tmr) {
        if (stopMusic) {
            FlxG.sound.music.stop();
            FlxG.sound.music = null;
        }
        MusicBeatState.switchState(new CustomState(), Paths.hscript(state));
    });
}

function selectSomething()
{
    if (!menuMode) {
        selectedSomething = true;
        if (menuItems[curSelected][1]) {
            FlxG.sound.play(Paths.sound("confirmMenu"));
            var selected:Bool = true;
            new FlxTimer().start(0.05, function(tmr) {
                selected = !selected;
                menuItems[curSelected][2].color = selected ? 0xFFFFFFFF : 0xFFFCFC00;
                selector.color = menuItems[curSelected][2].color;
            }, 21);

            new FlxTimer().start(1.4, function(tmr) {
                switch (curSelected)
                {
                    case 0: changeMenus(true);
                    case 1: switchState("states/OptionsState", false);
                    case 2: switchState("states/GalleryState", true);
                    case 3: switchState("states/CreditsState", false);
                    case 4: switchState("states/EndCreditsState", true);
                }
            });
        } else {
            new FlxTimer().start(0.05, function(tmr) {
                sonicText.visible = !sonicText.visible;
            }, 16);

            FlxG.sound.play(Paths.sound("denied"));

            new FlxTimer().start(0.8, function(tmr) {
                selectedSomething = false;
            });
        }
    } else {
        selectedSomething = true;
        if (!songs[curSelected][1]) {
            FlxG.sound.play(Paths.sound("denied"));
            new FlxTimer().start(0.8, function(tmr) {
                selectedSomething = false;
            });
        } else {
            FlxG.sound.play(Paths.sound("selectSong"));
            FlxG.camera.fade(0xFF000000, 1.25);

            new FlxTimer().start(0.05, function(tmr) {
                dataSelector.visible = !dataSelector.visible;
            }, 21);

            FlxTween.tween(blueFade, {alpha: 1}, 1.1);
            FlxTween.tween(FlxG.sound.music, {volume: 0}, 0.9);

            DiscordClient.changePresence("Starting", getPresenceName(files[curSelectedFile][5][0], remixes[curSelectedRemix][0]));

            var songName:String = files[curSelectedFile][5][0] + remixes[curSelectedRemix][0];
            var difficName:String = files[curSelectedFile][5][0] + remixes[curSelectedRemix][0];

            if (remixes[curSelectedRemix][0] == " Remixed") {
                songName = files[curSelectedFile][5][0] + " Legacy";
                difficName = files[curSelectedFile][5][0] + " Legacy-remixed";
            }

            new FlxTimer().start(1.25, function(tmr) {
                PlayState.SONG = Song.loadFromJson(difficName, songName);
                PlayState.isStoryMode = false;
                PlayState.storyDifficulty = 0;
                PlayState.songVariation = remixes[curSelectedRemix][0] == " Remixed" ? "remixed" : null;
                FlxG.mouse.visible = false;
                resizeWindow(1280, 720);
                FlxTimer.globalManager.forEach(function(tmr:FlxTimer) tmr.active = false);
                FlxTween.globalManager.forEach(function(twn:FlxTween) twn.active = false);
                PlayState.checkpointTime = 0;
                LoadingState.loadAndSwitchState(new PlayState());
            });
        }
    }
}

function resizeWindow(width:Int, height:Int)
{
    FlxG.resizeWindow(width, height);
    FlxG.resizeGame(width, height);
    var resolutionX = Math.ceil(Lib.current.stage.window.display.currentMode.width * Lib.current.stage.window.scale);
    var resolutionY = Math.ceil(Lib.current.stage.window.display.currentMode.height * Lib.current.stage.window.scale);
    Lib.application.window.x = (resolutionX - Lib.application.window.width) / 2;
    Lib.application.window.y = (resolutionY - Lib.application.window.height) / 2;
}

function onUpdate(e)
{
    updateSecret();
    if (controls.justPressed("debug_1") && debug && !selectedSomething) {
        FlxG.camera.alpha = 0;
        MusicBeatState.switchState(new CustomState(), Paths.hscript("states/MasterEditorState"));
    }

    if (inSubstate) {
        if (controls.BACK) {
            selectedSomething = false;
            new FlxTimer().start(0.001, function(tmr) {
                inSubstate = false;
            });
        }
    }

    if (!selectedSomething) {
        if (controls.UI_UP_P) if (!menuMode) changeSelection(-1, false) else changeMix(-1);
        if (controls.UI_DOWN_P) if (!menuMode) changeSelection(1, false) else changeMix(1);
        if (controls.UI_LEFT_P && menuMode) changeSelection(-1, false);
        if (controls.UI_RIGHT_P && menuMode) changeSelection(1, false);
        if (controls.ACCEPT) selectSomething();
        if (FlxG.keys.justPressed.CONTROL && debug) {
            inSubstate = true;
            selectedSomething = true;
            game.persistentUpdate = true;
			openSubState(new GameplayChangersSubstate());
        }
        if (controls.BACK && !inSubstate && !leaving) { 
            if (menuMode) {
                changeMenus(false);
                FlxG.sound.play(Paths.sound("cancelMenu"));
            } else {
                leaving = true;
                FlxG.camera.fade(0xFF000000, 0.9);
                FlxTween.tween(FlxG.sound.music, {volume: 0}, 0.9);
                FlxTween.tween(blueFade, {alpha: 1}, 0.6);
                new FlxTimer().start(0.95, function(tmr) {
                    MusicBeatState.switchState(new CustomState(), Paths.hscript("states/TitleState"));
                });
            }
        }
    }
}

function onDestroy() { // this is needed or it will crash on state switch/reset. sscript is so fucking bad
    if (trinityRevealPending) {
        trinityRevealPending = false;
        FlxG.save.data.trinityRevealed = true;
        FlxG.save.flush();
    }
    // leaving the menu before the secret finished: don't leave freakyMenu muted
    if (secretSound != null && !secretFading && FlxG.sound.music != null) FlxG.sound.music.volume = 1;
    stopSecretShake();
}
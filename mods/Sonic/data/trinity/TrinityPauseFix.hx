import psychlua.CustomSubstate;

// Trinity-only fix: centres the pause menu.
// Put this file in Trinity's data folder (the same folder as Trinity's other song scripts).
// It doesn't replace pauseScreen.hx - it just moves that menu into the middle after it opens.

var needsCentering:Bool = false;

function onCustomSubstateCreate(tag)
{
    if (tag == "pauseMenu") needsCentering = true;
}

function onCustomSubstateUpdate(tag, e)
{
    if (tag != "pauseMenu" || !needsCentering) return;
    needsCentering = false; // once per pause, before the first frame is drawn
    centerPauseMenu();
}

function centerPauseMenu()
{
    var sub = CustomSubstate.instance;
    if (sub == null) return;

    // the middle of what's actually visible, worked out from the pause menu's camera
    var cam = game.camOther;
    var zoom:Float = (cam.zoom == 0) ? 1 : cam.zoom;
    var mid:Float = (FlxG.width / 2 - cam.x - cam.width / 2) / zoom + cam.width / 2 + cam.scroll.x;

    // find the "PAUSED" title (the sprite with the "pause" animation)
    var title = null;
    for (m in sub.members) {
        if (m != null && Std.isOfType(m, FlxSprite) && m.animation.getByName("pause") != null) {
            title = m;
            break;
        }
    }
    if (title == null) return;

    // how far the menu is off-centre (0 if it's already in the middle)
    var shift:Float = mid - (title.x + title.width / 2);
    if (Math.abs(shift) < 1) return;

    // move the title, buttons and labels together (not the dark background)
    for (m in sub.members) {
        if (m == null || !Std.isOfType(m, FlxSprite)) continue;
        if (m.scale.x >= 100) continue; // the dark background is a hugely scaled-up sprite
        m.x += shift;
    }
}

function onDestroy() {} // needed or it can crash on state reset/switch

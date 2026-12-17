import openfl.Lib;

function onCreate() {
    var w = Lib.application.window;
    var wrongSize = FlxG.width != 1280 || FlxG.height != 720 || w.width != 1280 || w.height != 720;
    if (!PlayState.chartingMode && !wrongSize) return;

    FlxG.scaleMode = PlayState.getStageSizeScaleMode();
    Lib.application.window.borderless = false;
    FlxG.resizeWindow(1280, 720);
    FlxG.resizeGame(1280, 720);

    for (cam in FlxG.cameras.list) {
        cam.x = 0;
        cam.y = 0;
        cam.setSize(1280, 720);
    }

    var display = Lib.current.stage.window.display;
    if (display != null) {
        var resolutionX = Math.ceil(display.currentMode.width * Lib.current.stage.window.scale);
        var resolutionY = Math.ceil(display.currentMode.height * Lib.current.stage.window.scale);
        Lib.application.window.x = Std.int((resolutionX - Lib.application.window.width) / 2);
        Lib.application.window.y = Std.int((resolutionY - Lib.application.window.height) / 2);
    }
    return;
}

function onDestroy() {
    return;
}

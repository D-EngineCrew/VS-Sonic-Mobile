package;

import debug.FPSCounter;
import flixel.FlxGame;
import haxe.io.Path;
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.display.StageScaleMode;
import lime.system.System as LimeSystem;
import openfl.events.KeyboardEvent;
import mobile.states.CopyState;
import mobile.objects.MobileControls;
#if linux
import lime.graphics.Image;

@:cppInclude('./external/gamemode_client.h')
@:cppFileCode('
	#define GAMEMODE_AUTO
')
#end
class Main extends Sprite
{
	var game = {
		width: 1280, // WINDOW width
		height: 720, // WINDOW height
		initialState: states.CustomState, // initial game state (runs mods/Sonic/states/TitleState.hx)
		zoom: -1.0, // game state bounds
		framerate: 60, // default framerate
		skipSplash: true, // if the default flixel splash screen should be skipped
		startFullscreen: false // if the game should start at fullscreen mode
	};

	public static var fpsVar:FPSCounter;

	public static final platform:String = #if mobile "Phones" #else "PCs" #end;
	
	// You can pretty much ignore everything from here on - your code should go in your states.

	public static function main():Void
	{
		Lib.current.addChild(new Main());
		#if cpp
		cpp.NativeGc.enable(true);
		#elseif hl
		hl.Gc.enable(true);
		#end
	}

	public function new()
	{
		super();
        #if (android && EXTERNAL || MEDIA)
        SUtil.doPermissionsShit();
        #end
        #if mobile
        Sys.setCwd(#if (android)Path.addTrailingSlash(#end SUtil.getStorageDirectory()#if (android))#end);
        // SScript reads $HOME the first time a script is created: Android apps don't have it
        try {
            var home = Sys.getEnv('HOME');
            if (home == null || home.length == 0) Sys.putEnv('HOME', SUtil.getStorageDirectory());
        } catch (e:Dynamic) {}
        #end
		mobile.backend.CrashHandler.init();
		backend.LastStep.mark('Juego abierto');

		#if windows
		@:functionCode("
		#include <windows.h>
		#include <winuser.h>
		setProcessDPIAware() // allows for more crisp visuals
		DisableProcessWindowsGhosting() // lets you move the window and such if it's not responding
		")
		#end

		if (stage != null) init();
		else addEventListener(Event.ADDED_TO_STAGE, init);
	}

	private function init(?E:Event):Void
	{
		if (hasEventListener(Event.ADDED_TO_STAGE))
			removeEventListener(Event.ADDED_TO_STAGE, init);

		setupGame();
	}

	private function setupGame():Void
	{
		var stageWidth:Int = Lib.current.stage.stageWidth;
		var stageHeight:Int = Lib.current.stage.stageHeight;

		if (game.zoom == -1.0)
		{
			var ratioX:Float = stageWidth / game.width;
			var ratioY:Float = stageHeight / game.height;
			game.zoom = Math.min(ratioX, ratioY);
			game.width = Math.ceil(stageWidth / game.zoom);
			game.height = Math.ceil(stageHeight / game.zoom);
		}

		Controls.instance = new Controls();

		#if VIRTUAL_WINDOW
		// the phone screen becomes a small Windows desktop and the game lives inside a fake window
		mobile.VirtualWindow.init(this);
		#end

		var flxGame = new FlxGame(1280, 720, #if (mobile && MODS_ALLOWED) CopyState #else game.initialState #end, game.framerate, game.framerate, game.skipSplash, game.startFullscreen);
		#if VIRTUAL_WINDOW
		mobile.VirtualWindow.addGame(flxGame);
		#else
		addChild(flxGame);
		#end
		fpsVar = new FPSCounter(10, 3, 0xFFFFFF);
		addChild(fpsVar);

		#if TOUCH_OVERLAY
		mobile.TouchOverlay.init();
		#end
		#if VIRTUAL_WINDOW
		// the first state may already have picked its own scale mode (the title screen uses StageSizeScaleMode)
		if (!Std.isOfType(FlxG.scaleMode, flixel.system.scaleModes.StageSizeScaleMode))
			FlxG.scaleMode = new flixel.system.scaleModes.RatioScaleMode();
		mobile.VirtualWindow.instance.relayout(true);
		#end
		if(fpsVar != null)
			fpsVar.visible = ClientPrefs.data.showFPS;
		Lib.current.stage.align = "tl";
		Lib.current.stage.scaleMode = StageScaleMode.NO_SCALE;
		FlxG.game.stage.quality = openfl.display.StageQuality.LOW;

		#if linux
		var icon = Image.fromFile("icon.png");
		Lib.current.stage.window.setIcon(icon);
		#end
		
		#if ACHIEVEMENTS_ALLOWED Achievements.load(); #end
		#if DISCORD_ALLOWED DiscordClient.prepare(); #end
		#if LUA_ALLOWED llua.Lua.set_callbacks_function(cpp.Callable.fromStaticFunction(psychlua.CallbackHandler.call)); #end
		ClientPrefs.loadDefaultKeys();

		MobileControls.initSave();

		#if desktop FlxG.stage.addEventListener(KeyboardEvent.KEY_UP, toggleFullScreen); #end

		#if android FlxG.android.preventDefaultKeys = [BACK]; #end

		#if mobile LimeSystem.allowScreenTimeout = ClientPrefs.data.screensaver; #end

		// optimization: no "lost focus" screen and less work when the phone is busy
		FlxG.autoPause = true;
		FlxG.fixedTimestep = false;

		// shader coords fix
		FlxG.signals.gameResized.add(function (w, h) {
			if(fpsVar != null)
				fpsVar.positionFPS(10, 3, Math.min(w / 1280, h / 720));
		     if (FlxG.cameras != null) {
			   for (cam in FlxG.cameras.list) {
				if (cam != null && cam.filters != null)
					resetSpriteCache(cam.flashSprite);
			   }
			}

			if (FlxG.game != null)
			resetSpriteCache(FlxG.game);
		});
	}

	static function resetSpriteCache(sprite:Sprite) {
		@:privateAccess {
		    sprite.__cacheBitmap = null;
			sprite.__cacheBitmapData = null;
		}
	}

	function toggleFullScreen(event:KeyboardEvent) {
		if(Controls.instance.justReleased('fullscreen'))
			FlxG.fullscreen = !FlxG.fullscreen;
	}
}

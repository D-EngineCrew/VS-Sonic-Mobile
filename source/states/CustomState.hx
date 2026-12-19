package states;

import flixel.FlxBasic;
import flixel.FlxState;
import flixel.FlxSubState;
import flixel.group.FlxGroup;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.util.FlxAxes;
import haxe.Int64;
#if HSCRIPT_ALLOWED
import psychlua.HScript;
#end

/**
 * VS Sonic: a state that is 100% made by a HScript file (mods/Sonic/states/*.hx).
 * Title screen, main menu, options, gallery, credits... are all CustomStates.
 *
 * Usage from scripts:
 *     MusicBeatState.switchState(new CustomState(), Paths.hscript("states/MainMenuState"));
 *
 * Script functions: onCreate, onCreatePost, onUpdate(elapsed), onUpdatePost(elapsed), onBeatHit,
 * onStepHit, onSectionHit, onCloseSubstate, onOpenSubstate, onFullscreen, onDestroy
 */
class CustomState extends MusicBeatState
{
	/** script used when the state is created/reset (the game starts with the title screen) */
	public static var customStateScriptName:String = 'states/TitleState';

	/** shared flag the VS Sonic menus use to jump straight to the "Data Select" menu */
	public static var dataSelect:Bool = false;

	public static var initialized:Bool = false;


	#if HSCRIPT_ALLOWED
	public var hscript:HScript;
	#end

	var scriptPath:String;
	var errorText:FlxText;
	/** the menu reads the mouse: taps stay clicks there (double tap = accept) */
	var scriptUsesMouse:Bool = false;

	public function new(?scriptPath:String)
	{
		super();
		if (scriptPath != null)
			customStateScriptName = scriptPath;
		this.scriptPath = customStateScriptName;
	}

	/** Used by `MusicBeatState.switchState(state, path)` */
	public function setScript(path:String)
	{
		if (path == null) return;
		customStateScriptName = path;
		scriptPath = path;
	}

	override function create()
	{
		if (!initialized)
		{
			initialized = true;
			// makes sure every class the scripts import is built into the game
			trace('script classes: ' + backend.ScriptClasses.list.length);
			#if MODS_ALLOWED
			Mods.pushGlobalMods();
			#end
			Mods.loadTopMod();
		}

		Paths.clearStoredMemory();

		#if VIRTUAL_WINDOW
		// leaving a song: the desktop goes back to normal
		mobile.VirtualWindow.resetEffects();
		#end

		var path:String = resolvePath(scriptPath);
		backend.LastStep.mark('Menu: ' + scriptPath);

		#if HSCRIPT_ALLOWED
		if (path != null)
		{
			try
			{
				hscript = new HScript(null, path, {
					CustomState: CustomState,
					MusicBeatState: MusicBeatState,
					DiscordClient: backend.Discord.DiscordClient,
					FlxTextBorderStyle: FlxTextBorderStyle,
					outline_fast: FlxTextBorderStyle.OUTLINE_FAST,
					shadow: FlxTextBorderStyle.SHADOW,
					controls: controls,
					initPsychCamera: initPsychCamera,
					createGroup: createGroup,
					addIntToInt64: addIntToInt64,
					fromRGB: fromRGB,
					getAxes: getAxes,
					getBorderStyle: getBorderStyle,
					game: this,
					add: this.add,
					insert: this.insert,
					remove: this.remove
				});

				@:privateAccess
				if (hscript.parsingException != null)
				{
					showError('ERROR ON LOADING ($path): ${hscript.parsingException.message}');
					hscript = null;
				}
				else if (!hscript.exists('onCreate'))
				{
					showError('"$path" contains no "onCreate" function, stopping script.');
					hscript = null;
				}
				else
				{
					trace('initialized hscript interp successfully: $path');
					@:privateAccess var code:String = hscript.script;
					scriptUsesMouse = code != null && (code.indexOf('FlxG.mouse.justPressed') >= 0 || code.indexOf('mouse.overlaps') >= 0);
				}
			}
			catch (e:Dynamic)
			{
				showError('ERROR ON LOADING ($path): $e');
				hscript = null;
			}
		}
		else
			showError('Missing script: $scriptPath');
		#end

		callOnHScript('onCreate');
		super.create();
		callOnHScript('onCreatePost');

		#if VIRTUAL_WINDOW
		// the window title follows the state unless the script changes it itself
		#end
	}

	/** Back to the VS Sonic main menu (end of a song, "exit" in the pause menu...) */
	public static function goToMainMenu()
	{
		if (FlxG.sound.music == null || !FlxG.sound.music.playing)
		{
			FlxG.sound.playMusic(Paths.music('freakyMenu'), 1);
			if (FlxG.sound.music != null) FlxG.sound.music.looped = true;
		}
		PlayState.checkpointTime = 0;
		PlayState.songVariation = null;
		MusicBeatState.switchState(new CustomState(), Paths.hscript('states/MainMenuState'));
	}

	/**
	 * VS Sonic replaces Psych's menus with scripts. If one of the old hardcoded menus is opened
	 * (editors menu "back", chart editor exit...), this sends the game to the scripted one.
	 */
	public static function redirect(script:String):Bool
	{
		if (resolvePath(script) == null) return false;
		flixel.addons.transition.FlxTransitionableState.skipNextTransIn = true;
		flixel.addons.transition.FlxTransitionableState.skipNextTransOut = true;
		MusicBeatState.switchState(new CustomState(), Paths.hscript(script));
		return true;
	}

	/** The VS Sonic options menu */
	public static function goToOptions()
	{
		MusicBeatState.switchState(new CustomState(), Paths.hscript('states/OptionsState'));
	}

	public static function resolvePath(path:String):String
	{
		if (path == null) return null;
		#if sys
		if (FileSystem.exists(path)) return path;
		var p = Paths.hscript(path);
		if (p != null && FileSystem.exists(p)) return p;
		return null;
		#else
		return Paths.hscript(path);
		#end
	}

	override function update(elapsed:Float)
	{
		#if TOUCH_OVERLAY
		// scripted menus: arrows + A + B on screen (the mouse/touch parts of the menus keep working too)
		if (subState == null)
		{
			mobile.TouchOverlay.requestMenuPad();
			if (scriptUsesMouse) mobile.TouchOverlay.useTapsAsClicks();
		}
		#end

		callOnHScript('onUpdate', [elapsed]);
		super.update(elapsed);
		callOnHScript('onUpdatePost', [elapsed]);
	}

	override function beatHit()
	{
		super.beatHit();
		callOnHScript('onBeatHit');
	}

	override function stepHit()
	{
		super.stepHit();
		callOnHScript('onStepHit');
	}

	override function sectionHit()
	{
		super.sectionHit();
		callOnHScript('onSectionHit');
	}

	override function openSubState(sub:FlxSubState)
	{
		super.openSubState(sub);
		callOnHScript('onOpenSubstate', [sub]);
	}

	override function closeSubState()
	{
		super.closeSubState();
		callOnHScript('onCloseSubstate');
	}

	override function destroy()
	{
		callOnHScript('onDestroy');
		#if HSCRIPT_ALLOWED
		if (hscript != null)
		{
			try hscript.destroy() catch (e:Dynamic) {}
			hscript = null;
		}
		#end
		super.destroy();
	}

	public function callOnHScript(funcName:String, ?args:Array<Dynamic>):Dynamic
	{
		#if HSCRIPT_ALLOWED
		if (hscript == null || !hscript.exists(funcName)) return null;
		try
		{
			var call = hscript.executeFunction(funcName, args == null ? [] : args);
			if (call == null) return null;
			if (!call.succeeded)
			{
				var e = call.exceptions[0];
				if (e != null) showError('$scriptPath: $funcName - ${e.message}');
				return null;
			}
			return call.returnValue;
		}
		catch (e:Dynamic)
		{
			showError('$scriptPath: $funcName - $e');
		}
		#end
		return null;
	}

	function showError(msg:String)
	{
		trace(msg);
		#if mobile
		backend.ScriptErrors.log(msg);
		#end
		if (!ClientPrefs.data.showScriptErrors) return;

		if (errorText == null || !members.contains(errorText))
		{
			errorText = new FlxText(8, 8, FlxG.width - 16, '', 14);
			errorText.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.RED, LEFT, OUTLINE, FlxColor.BLACK);
			errorText.scrollFactor.set();
			add(errorText);
		}
		errorText.text = (msg + '\n' + errorText.text).substr(0, 1200);
	}

	// ---- helpers the VS Sonic scripts use ----

	public function createGroup():FlxTypedGroup<FlxBasic>
		return new FlxTypedGroup<FlxBasic>();

	public static function addIntToInt64(a:Int64, b:Int):Int64
		return a + Int64.ofInt(b);

	public static function fromRGB(r:Int, g:Int, b:Int, a:Int = 255):FlxColor
		return FlxColor.fromRGB(r, g, b, a);

	public static function getAxes(axes:String):FlxAxes
		return switch (axes == null ? '' : axes.toLowerCase())
		{
			case 'x': FlxAxes.X;
			case 'y': FlxAxes.Y;
			case 'none' | '': FlxAxes.NONE;
			default: FlxAxes.XY;
		}

	public static function getBorderStyle(style:String):FlxTextBorderStyle
		return switch (style == null ? '' : style.toLowerCase())
		{
			case 'shadow': FlxTextBorderStyle.SHADOW;
			case 'outline': FlxTextBorderStyle.OUTLINE;
			case 'outline_fast' | 'outlinefast': FlxTextBorderStyle.OUTLINE_FAST;
			default: FlxTextBorderStyle.NONE;
		}
}

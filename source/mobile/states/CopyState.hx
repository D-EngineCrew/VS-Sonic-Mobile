package mobile.states;

import flixel.addons.transition.FlxTransitionableState;
import lime.utils.Assets as LimeAssets;
import openfl.utils.Assets as OpenflAssets;
import haxe.io.Path;

/**
 * First launch (and after every update of the APK): copies the game files that are inside the APK
 * (assets/ and mods/Sonic/) to the phone storage, because Psych Engine and the VS Sonic scripts read
 * them as normal files.
 *
 * Copies a few files every frame so the screen keeps moving, then starts the game.
 */
class CopyState extends MusicBeatState
{
	static final BUILD_ID:String = macros.BuildInfo.buildId();
	static inline var MARKER:String = '.vssonic_build';

	var files:Array<String> = [];
	var index:Int = 0;
	var failed:Array<String> = [];
	var started:Bool = false;
	var finished:Bool = false;

	var bar:FlxSprite;
	var barBG:FlxSprite;
	var infoText:FlxText;
	var fileText:FlxText;

	public static function checkExistingFiles():Bool
		return false;

	override function create()
	{
		FlxTransitionableState.skipNextTransIn = true;
		FlxTransitionableState.skipNextTransOut = true;

		var recopyAll:Bool = true;
		#if sys
		try
		{
			if (FileSystem.exists(MARKER) && File.getContent(MARKER).trim() == BUILD_ID)
				recopyAll = false;
		}
		catch (e:Dynamic) {}
		#end

		for (file in OpenflAssets.list())
		{
			if (!file.startsWith('assets/') && !file.startsWith('mods/')) continue;
			if (!recopyAll && FileSystem.exists(file)) continue;
			files.push(file);
		}

		super.create();

		if (files.length == 0)
		{
			finish();
			return;
		}

		FlxG.camera.bgColor = 0xFF0B1220;

		var title = new FlxText(0, FlxG.height * 0.30, FlxG.width, 'VS SONIC', 64);
		title.setFormat(Paths.font('vcr.ttf'), 64, 0xFFFFFFFF, CENTER, OUTLINE, 0xFF000000);
		add(title);

		infoText = new FlxText(0, FlxG.height * 0.48, FlxG.width, recopyAll ? 'Preparando los archivos del juego...' : 'Copiando archivos que faltan...', 24);
		infoText.setFormat(Paths.font('vcr.ttf'), 24, 0xFFCFE0FF, CENTER);
		add(infoText);

		barBG = new FlxSprite(FlxG.width * 0.15, FlxG.height * 0.60).makeGraphic(Std.int(FlxG.width * 0.7), 22, 0xFF26324A);
		add(barBG);
		bar = new FlxSprite(barBG.x + 3, barBG.y + 3).makeGraphic(1, 16, 0xFF3D7BFF);
		bar.origin.set(0, 0);
		add(bar);

		fileText = new FlxText(0, barBG.y + 34, FlxG.width, '', 16);
		fileText.setFormat(Paths.font('vcr.ttf'), 16, 0xFF8EA2C8, CENTER);
		add(fileText);

		var hint = new FlxText(0, FlxG.height - 40, FlxG.width, 'Solo pasa la primera vez (y despues de actualizar). No cierres el juego.', 16);
		hint.setFormat(Paths.font('vcr.ttf'), 16, 0xFF6F7FA0, CENTER);
		add(hint);

		started = true;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (!started || finished) return;

		// copy for ~45ms every frame
		var start:Float = haxe.Timer.stamp();
		while (index < files.length && haxe.Timer.stamp() - start < 0.045)
		{
			copyFile(files[index]);
			index++;
		}

		var p:Float = files.length > 0 ? index / files.length : 1;
		bar.scale.x = Math.max(1, (barBG.width - 6) * p);
		fileText.text = '$index / ${files.length}  (${Math.floor(p * 100)}%)';

		if (index >= files.length)
		{
			finished = true;
			if (failed.length > 0)
			{
				try
				{
					if (!FileSystem.exists('logs')) FileSystem.createDirectory('logs');
					File.saveContent('logs/copy_failed.txt', failed.join('\n'));
				}
				catch (e:Dynamic) {}
			}
			finish();
		}
	}

	function copyFile(file:String)
	{
		try
		{
			var dir = Path.directory(file);
			if (dir != '' && !FileSystem.exists(dir)) SUtil.mkDirs(dir);

			var id = getFile(file);
			var bytes = OpenflAssets.getBytes(id);
			if (bytes != null)
			{
				File.saveBytes(file, bytes);
				return;
			}
			var text = OpenflAssets.getText(id);
			if (text != null)
			{
				File.saveContent(file, text);
				return;
			}
			failed.push('$file (empty)');
		}
		catch (e:Dynamic)
		{
			failed.push('$file ($e)');
		}
	}

	function finish()
	{
		#if sys
		try File.saveContent(MARKER, BUILD_ID) catch (e:Dynamic) {}
		// VS Sonic is the only mod and it is always on
		try
		{
			if (!FileSystem.exists('modsList.txt') || File.getContent('modsList.txt').indexOf('Sonic|') < 0)
				File.saveContent('modsList.txt', 'Sonic|1');
		}
		catch (e:Dynamic) {}
		#end
		// the copy used a lot of memory
		Paths.clearUnusedMemory();
		Paths.resetCaseIndex();
		states.CustomState.customStateScriptName = 'states/TitleState';
		MusicBeatState.switchState(new states.CustomState());
	}

	public static function getFile(file:String):String
	{
		@:privateAccess
		for (library in LimeAssets.libraries.keys())
		{
			if (library != 'default' && OpenflAssets.exists('$library:$file'))
				return '$library:$file';
		}
		return file;
	}
}

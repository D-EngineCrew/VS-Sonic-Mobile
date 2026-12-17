package mobile;

/**
 * VS Sonic mobile port.
 *
 * The mod's scripts talk to the REAL desktop window (`Lib.application.window.x = ...`,
 * `FlxG.resizeWindow(820, 720)`, `FlxTween.tween(Lib.application.window, {width: ...})`...).
 * On a phone that window is the whole screen and can't move, so the scripts are pointed to the
 * simulated window (mobile.VirtualWindow) instead. The script files themselves are not changed.
 */
class ScriptPatcher
{
	static var rules:Array<{from:EReg, to:String}>;

	static function init()
	{
		rules = [
			{from: ~/(?:openfl\.)?Lib\.application\.window\b/g, to: 'VWin'},
			{from: ~/(?:lime\.app\.)?Application\.current\.window\b/g, to: 'VWin'},
			{from: ~/FlxG\.game\.stage\.window\b/g, to: 'VWin'},
			{from: ~/FlxG\.stage\.window\b/g, to: 'VWin'},
			{from: ~/(?:openfl\.)?Lib\.current\.stage\b/g, to: 'VWin.stage'},
			{from: ~/FlxG\.resizeWindow\s*\(/g, to: 'VWin.resize('},
			{from: ~/FlxG\.resizeGame\s*\(/g, to: 'VWin.resizeGame('},
			{from: ~/FlxG\.fullscreen\b/g, to: 'VWin.fullscreen'}
		];
	}

	/** HScript code (also the code sent by Lua's runHaxeCode). */
	public static function patchHaxe(code:String):String
	{
		#if VIRTUAL_WINDOW
		if (code == null || !VirtualWindow.enabled) return code;
		if (code.indexOf('window') < 0 && code.indexOf('Lib.current.stage') < 0 && code.indexOf('resize') < 0
			&& code.indexOf('fullscreen') < 0)
			return code;
		if (rules == null) init();
		for (rule in rules)
			code = rule.from.replace(code, rule.to);
		#end
		return code;
	}

	/**
	 * Lua's get/setPropertyFromClass('openfl.Lib', 'application.window.x') etc.
	 * @return the object to use instead of the class and the rest of the path, or null
	 */
	public static function windowTarget(classVar:String, variable:String):{obj:Dynamic, path:String}
	{
		#if VIRTUAL_WINDOW
		if (!VirtualWindow.enabled || classVar == null || variable == null) return null;
		var win:VirtualWindow = VirtualWindow.instance;

		inline function after(prefix:String):String
			return variable == prefix ? '' : variable.substr(prefix.length + 1);

		inline function starts(prefix:String):Bool
			return variable == prefix || StringTools.startsWith(variable, prefix + '.');

		switch (classVar)
		{
			case 'openfl.Lib' | 'flash.Lib':
				if (starts('application.window')) return {obj: win, path: after('application.window')};
				if (starts('current.stage.window')) return {obj: win, path: after('current.stage.window')};
				if (starts('current.stage')) return {obj: win.stage, path: after('current.stage')};
			case 'lime.app.Application':
				if (starts('current.window')) return {obj: win, path: after('current.window')};
			case 'flixel.FlxG':
				if (starts('stage.window')) return {obj: win, path: after('stage.window')};
				if (starts('game.stage.window')) return {obj: win, path: after('game.stage.window')};
				if (variable == 'fullscreen') return {obj: win, path: 'fullscreen'};
			case 'mobile.VirtualWindow':
				return null;
		}
		#end
		return null;
	}
}

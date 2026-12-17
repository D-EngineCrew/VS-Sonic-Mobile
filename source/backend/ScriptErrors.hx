package backend;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * VS Sonic mobile port: script errors are not shown on screen by default
 * (Options > Mobile > Show Script Errors turns them back on).
 * They are still written to logs/script_errors.txt so problems can be found.
 */
class ScriptErrors
{
	static var count:Int = 0;
	static var lastMessage:String = null;
	static inline var MAX_LINES:Int = 400;

	public static function log(msg:String)
	{
		if (msg == null || msg == lastMessage) return;
		lastMessage = msg;
		trace(msg);
		#if sys
		if (count >= MAX_LINES) return;
		count++;
		try
		{
			if (!FileSystem.exists('logs')) FileSystem.createDirectory('logs');
			var f = File.append('logs/script_errors.txt', false);
			f.writeString('[' + Date.now().toString() + '] ' + msg + '\n');
			f.close();
		}
		catch (e:Dynamic) {}
		#end
	}

	public static inline function visible():Bool
		return ClientPrefs.data.showScriptErrors == true;
}

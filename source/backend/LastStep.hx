package backend;

/**
 * VS Sonic mobile port: writes what the game is doing to logs/ultimo_paso.txt.
 * If the app closes by itself (a crash that can't show an error), the last line of that file
 * says where it happened. The file is started again on every launch.
 */
class LastStep
{
	static inline var FILE:String = 'logs/ultimo_paso.txt';
	static var started:Bool = false;

	public static function mark(step:String)
	{
		#if sys
		try
		{
			if (!FileSystem.exists('logs')) FileSystem.createDirectory('logs');
			var line:String = DateTools.format(Date.now(), '%H:%M:%S') + '  ' + step + '\n';
			if (!started)
			{
				started = true;
				File.saveContent(FILE, line);
				return;
			}
			var out = File.append(FILE, false);
			out.writeString(line);
			out.close();
		}
		catch (e:Dynamic) {}
		#end
	}
}

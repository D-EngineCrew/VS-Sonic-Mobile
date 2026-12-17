package macros;

/**
 * Compile time info (used to know when the files copied to the phone are from an older APK).
 */
class BuildInfo
{
	public static macro function buildId():haxe.macro.Expr
	{
		return macro $v{Std.string(Math.floor(Date.now().getTime() / 1000))};
	}
}

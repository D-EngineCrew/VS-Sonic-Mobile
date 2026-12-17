package options;

/**
 * VS Sonic: "MOD OPTIONS" (the scripted options menu uses its own page, this is the classic version).
 */
class RewriteSettingsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = 'Mod Options';
		rpcTitle = 'Mod Options Menu';

		var option:Option = new Option('Window Moving',
			"If checked, the game will be allowed to move its window during certain segments.",
			'windowFuckery',
			'bool');
		addOption(option);

		var option:Option = new Option('Taskbar Hiding',
			"If checked, the game will be allowed to hide the taskbar.",
			'windowClosing',
			'bool');
		addOption(option);

		#if mobile
		var option:Option = new Option('Fullscreen Window',
			"If checked, the game fills the whole screen instead of showing the simulated Windows window.",
			'vwFullscreen',
			'bool');
		option.onChange = function() {
			#if VIRTUAL_WINDOW mobile.VirtualWindow.applyPrefs(); #end
		};
		addOption(option);

		var option:Option = new Option('Show Script Errors',
			"If checked, script errors are shown on screen (they are always saved in logs/script_errors.txt).",
			'showScriptErrors',
			'bool');
		addOption(option);
		#end

		super();
	}
}

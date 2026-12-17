package backend;

/**
 * Classes that only the VS Sonic scripts use (imported from .hx files or created from Lua).
 * Haxe only builds classes that the code mentions, so they are listed here to be sure they exist.
 */
@:keep
class ScriptClasses
{
	public static var list(default, null):Array<Dynamic> = [
		objects.MaigoSpeaker,
		options.RewriteSettingsSubState,
		options.VisualsUISubState,
		options.ControlsSubState,
		options.GameplaySettingsSubState,
		options.GraphicsSettingsSubState,
		options.NoteOffsetState,
		options.NotesSubState,
		options.OptionsState,
		states.FlashingState,
		states.CreditsState,
		states.LoadingState,
		states.editors.ChartingState,
		states.editors.CharacterEditorState,
		states.editors.NoteSplashDebugState,
		substates.PauseSubState,
		substates.GameplayChangersSubstate,
		psychlua.CustomSubstate,
		objects.Bar,
		objects.Character,
		flixel.addons.display.FlxBackdrop,
		flixel.addons.text.FlxTypeText,
		flixel.addons.transition.FlxTransitionableState,
		flixel.text.FlxText.FlxTextFormat,
		flixel.text.FlxText.FlxTextFormatMarkerPair,
		flixel.system.scaleModes.RatioScaleMode,
		flixel.system.scaleModes.StageSizeScaleMode,
		flixel.system.scaleModes.FillScaleMode,
		flixel.system.scaleModes.FixedScaleMode,
		flixel.sound.FlxSound,
		flixel.math.FlxMath,
		flixel.FlxCamera,
		backend.Highscore,
		backend.Song,
		backend.Mods,
		backend.CoolUtil,
		backend.Conductor,
		backend.Discord.DiscordClient,
		openfl.Lib,
		openfl.filters.ShaderFilter,
		#if VIDEOS_ALLOWED
		hxvlc.flixel.FlxVideoSprite,
		hxvlc.flixel.FlxVideo,
		#end
		#if VIRTUAL_WINDOW
		mobile.VirtualWindow,
		#end
		Main
	];
}

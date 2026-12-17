package objects;

#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideo;
#end
import haxe.extern.EitherType;
import flixel.util.FlxSignal;

#if VIDEOS_ALLOWED
/**
 * Fullscreen video cutscene (hxvlc).
 * Same API the old hxCodec wrapper had, so the rest of the engine did not need changes.
 */
class Video extends FlxVideo
{
	public var playbackRate(get, set):EitherType<Single, Float>;
	public var paused(default, set):Bool = false;
	public var onVideoEnd:FlxSignal;
	public var onVideoStart:FlxSignal;

	var autoDispose:Bool = true;
	var disposed:Bool = false;

	public function new(?autoDispose:Bool = true)
	{
		super(ClientPrefs.data.antialiasing);
		this.autoDispose = autoDispose;
		onVideoEnd = new FlxSignal();
		onVideoStart = new FlxSignal();

		onOpening.add(function() onVideoStart.dispatch());
		onEndReached.add(function()
		{
			onVideoEnd.dispatch();
			if (this.autoDispose)
				FlxG.signals.postUpdate.addOnce(kill);
		});
	}

	public function startVideo(path:String, loop:Bool = false):Video
	{
		if (!FlxG.game.contains(this))
			FlxG.game.addChild(this);

		if (load(Paths.absoluteVideoPath(path), loop ? ['input-repeat=65535'] : null))
			play();
		else
			onVideoEnd.dispatch();

		return this;
	}

	public function kill()
	{
		if (disposed)
			return;
		disposed = true;
		try
		{
			if (FlxG.game.contains(this))
				FlxG.game.removeChild(this);
		}
		catch (e:Dynamic) {}
		dispose();
	}

	@:noCompletion
	private function set_paused(shouldPause:Bool)
	{
		if (shouldPause)
			pause();
		else
			resume();
		return paused = shouldPause;
	}

	@:noCompletion
	private function set_playbackRate(multi:EitherType<Single, Float>)
	{
		rate = multi;
		return multi;
	}

	@:noCompletion
	private function get_playbackRate():Float
	{
		return rate;
	}
}
#end

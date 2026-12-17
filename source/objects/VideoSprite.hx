package objects;

#if VIDEOS_ALLOWED
import hxvlc.flixel.FlxVideoSprite;
#end
import haxe.extern.EitherType;
import flixel.util.FlxSignal;

#if VIDEOS_ALLOWED
/**
 * Video sprite (hxvlc). Keeps the API of the old hxCodec based wrapper.
 */
class VideoSprite extends FlxVideoSprite
{
	public var playbackRate(get, set):EitherType<Single, Float>;
	public var paused(default, set):Bool = false;
	public var onVideoEnd:FlxSignal;
	public var onVideoStart:FlxSignal;

	public function new(x:Float = 0, y:Float = 0)
	{
		super(x, y);
		antialiasing = ClientPrefs.data.antialiasing;

		onVideoEnd = new FlxSignal();
		onVideoStart = new FlxSignal();

		if (bitmap != null)
		{
			bitmap.onOpening.add(function() onVideoStart.dispatch());
			bitmap.onEndReached.add(function() onVideoEnd.dispatch());
		}
		// destroy on the next frame, never inside libVLC's own callback
		onVideoEnd.add(function() FlxG.signals.postUpdate.addOnce(destroy));
	}

	public function startVideo(path:String, loop:Bool = false):VideoSprite
	{
		if (load(Paths.absoluteVideoPath(path), loop ? ['input-repeat=65535'] : null))
			play();
		else
			onVideoEnd.dispatch();
		return this;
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
		if (bitmap != null)
			bitmap.rate = multi;
		return multi;
	}

	@:noCompletion
	private function get_playbackRate():Float
	{
		return bitmap != null ? bitmap.rate : 1;
	}
}
#end

package flixel.system.scaleModes;

import flixel.FlxG;

/**
 * VS Sonic mobile port: same as flixel's RatioScaleMode, but on mobile the "device" is the
 * simulated Windows window (mobile.VirtualWindow) instead of the whole phone screen.
 *
 * `RatioScaleMode` keeps the game at its initial size (1280x720) and letterboxes it.
 */
class RatioScaleMode extends BaseScaleMode
{
	var fillScreen:Bool;

	public function new(fillScreen:Bool = false)
	{
		super();
		this.fillScreen = fillScreen;
	}

	#if VIRTUAL_WINDOW
	static var _rect:openfl.geom.Rectangle = new openfl.geom.Rectangle();

	override public function onMeasure(Width:Int, Height:Int):Void
	{
		if (!mobile.VirtualWindow.enabled)
		{
			super.onMeasure(Width, Height);
			return;
		}

		FlxG.width = FlxG.initialWidth;
		FlxG.height = FlxG.initialHeight;

		var r = mobile.VirtualWindow.clientStageRect(_rect);
		updateGameSize(Std.int(Math.max(1, r.width)), Std.int(Math.max(1, r.height)));
		deviceSize.set(r.width, r.height);
		scale.x = gameSize.x / FlxG.width;
		scale.y = gameSize.y / FlxG.height;
		offset.x = r.x + Math.ceil((r.width - gameSize.x) * 0.5);
		offset.y = r.y + Math.ceil((r.height - gameSize.y) * 0.5);
		updateGamePosition();
	}
	#end

	override function updateGameSize(Width:Int, Height:Int):Void
	{
		var ratio:Float = FlxG.width / FlxG.height;
		var realRatio:Float = Width / Height;

		var scaleY:Bool = realRatio < ratio;
		if (fillScreen)
		{
			scaleY = !scaleY;
		}

		if (scaleY)
		{
			gameSize.x = Width;
			gameSize.y = Math.floor(gameSize.x / ratio);
		}
		else
		{
			gameSize.y = Height;
			gameSize.x = Math.floor(gameSize.y * ratio);
		}
	}
}

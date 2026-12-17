package flixel.system.scaleModes;

import flixel.FlxG;

/**
 * VS Sonic mobile port: same as flixel's StageSizeScaleMode, but on mobile the "stage" is the
 * simulated Windows window (mobile.VirtualWindow). The game becomes exactly as big as the window
 * (820x720 in the menus, 1280x720 in songs...) and is then scaled to the phone screen.
 */
class StageSizeScaleMode extends BaseScaleMode
{
	#if VIRTUAL_WINDOW
	static var _rect:openfl.geom.Rectangle = new openfl.geom.Rectangle();
	#end

	override public function onMeasure(Width:Int, Height:Int):Void
	{
		#if VIRTUAL_WINDOW
		if (mobile.VirtualWindow.enabled)
		{
			Width = mobile.VirtualWindow.clientWidth;
			Height = mobile.VirtualWindow.clientHeight;
			var r = mobile.VirtualWindow.clientStageRect(_rect);
			var s:Float = Math.min(r.width / Width, r.height / Height);
			if (s <= 0 || Math.isNaN(s)) s = 1;

			FlxG.width = Width;
			FlxG.height = Height;

			scale.set(s, s);
			gameSize.set(Width * s, Height * s);
			deviceSize.set(r.width, r.height);
			offset.set(r.x + (r.width - Width * s) / 2, r.y + (r.height - Height * s) / 2);
			if (FlxG.game != null)
			{
				FlxG.game.x = offset.x;
				FlxG.game.y = offset.y;
			}

			resizeDefaultCamera(Width, Height);
			return;
		}
		#end

		FlxG.width = Width;
		FlxG.height = Height;

		scale.set(1, 1);
		FlxG.game.x = FlxG.game.y = 0;

		resizeDefaultCamera(Width, Height);
	}

	function resizeDefaultCamera(Width:Int, Height:Int)
	{
		if (FlxG.camera != null)
		{
			var oldW = FlxG.camera.width;
			var oldH = FlxG.camera.height;

			var newW = Math.ceil(Width / FlxG.camera.zoom);
			var newH = Math.ceil(Height / FlxG.camera.zoom);

			FlxG.camera.setSize(newW, newH);
			FlxG.camera.flashSprite.x += (newW - oldW) / 2;
			FlxG.camera.flashSprite.y += (newH - oldH) / 2;
		}
	}
}

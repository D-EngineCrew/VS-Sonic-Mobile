package mobile;

import flixel.FlxG;
import openfl.Lib;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.MouseEvent;
import openfl.events.TouchEvent;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import openfl.ui.Multitouch;
import openfl.ui.MultitouchInputMode;

/**
 * VS Sonic mobile port - on-screen controls.
 *
 * They are drawn ABOVE everything (outside the game) so they never move with the simulated window:
 * in songs the 4 hitbox lanes always cover the whole phone screen, even when the window is small or
 * jumping around the desktop (Thriller Gen, Maigo, Trinity...).
 *
 * Anything can ask for buttons every frame with `request("A")`, `requestMenuPad()`, `requestLanes()`.
 * Buttons that nobody asked for during the last frames disappear by themselves.
 *
 * Keys: UP DOWN LEFT RIGHT (+ UP2...), A B C X Y Z E S D F G..., P (pause), LANE0..LANE3
 *
 * Menus have NO buttons on screen: the whole screen is the controller.
 *    tap = A (accept)          swipe up / down / left / right = arrows
 *    phone "back" button or back gesture = B (and pause during songs)
 * Menus whose script uses the mouse (gallery, credits...) get taps as clicks, and a double tap = A.
 * Only unusual keys that a menu asks for (C, X, Y...) still get a small button.
 */
class TouchOverlay extends Sprite
{
	public static var instance(default, null):TouchOverlay;
	public static var enabled(default, null):Bool = false;

	// key -> state (0 released, 1 pressed, 2 just pressed, -1 just released)
	static var keyStates:Map<String, Int> = new Map();
	// key -> last frame it was requested
	static var requested:Map<String, Int> = new Map();
	// keys pressed then released before the game saw them
	static var pendingRelease:Map<String, Bool> = new Map();
	// touch id -> key ('' = touch used by the window chrome, '#' = passed to the game)
	static var touchOwner:Map<Int, String> = new Map();
	static var frame:Int = 0;
	static var mouseBlocked:Bool = false;

	// gestures (menus): touch id -> where/when it started
	static var gestureStart:Map<Int, Array<Float>> = new Map();
	static var lastTapTime:Float = 0;
	/** set every frame by the state: taps are mouse clicks there (double tap = A) */
	public static var tapsAreClicks:Bool = false;
	static var tapsAreClicksFrame:Int = -10;
	/** these keys are never drawn: they come from gestures / the back button */
	static final GESTURE_KEYS:Array<String> = ['UP', 'DOWN', 'LEFT', 'RIGHT', 'A', 'B', 'P'];

	static final DPAD:Array<String> = ['UP', 'DOWN', 'LEFT', 'RIGHT'];
	static final DPAD2:Array<String> = ['UP2', 'DOWN2', 'LEFT2', 'RIGHT2'];
	static final LANES:Array<String> = ['LANE0', 'LANE1', 'LANE2', 'LANE3'];
	static final LANE_COLORS:Array<Int> = [0xC24B99, 0x00FFFF, 0x12FA05, 0xF9393F];

	// what the overlay shows right now
	var visibleKeys:Array<String> = [];
	var layout:Map<String, ButtonRect> = new Map();
	var lanesMode:Bool = false;
	var gfx:Shape;
	var labels:Map<String, TextField> = new Map();
	var lastSignature:String = '';
	var flash:Array<Float> = [0, 0, 0, 0];

	public static function init()
	{
		if (instance != null) return;
		instance = new TouchOverlay();
		enabled = true;
		Multitouch.inputMode = MultitouchInputMode.TOUCH_POINT;
		VirtualWindow.addTopLayer(instance);

		var stage = Lib.current.stage;
		// capture phase + high priority: we see the touches before flixel does
		for (capture in [true, false])
		{
			stage.addEventListener(TouchEvent.TOUCH_BEGIN, onTouchBegin, capture, 10000);
			stage.addEventListener(TouchEvent.TOUCH_MOVE, onTouchMove, capture, 10000);
			stage.addEventListener(TouchEvent.TOUCH_END, onTouchEnd, capture, 10000);
			stage.addEventListener(MouseEvent.MOUSE_DOWN, onMouse, capture, 10000);
			stage.addEventListener(MouseEvent.MOUSE_MOVE, onMouse, capture, 10000);
			stage.addEventListener(MouseEvent.MOUSE_UP, onMouse, capture, 10000);
		}
		stage.addEventListener(Event.ENTER_FRAME, instance.onFrame, false, -10000);
		FlxG.signals.postUpdate.add(advanceStates);
	}

	function new()
	{
		super();
		mouseEnabled = false;
		mouseChildren = false;
		gfx = new Shape();
		addChild(gfx);
	}

	// =====================================================================
	// Requests
	// =====================================================================

	public static inline function request(key:String)
		requested.set(key, frame);

	/** Arrows + A + B (menus) */
	public static function requestMenuPad(?withC:Bool = false)
	{
		for (k in DPAD) request(k);
		request('A');
		request('B');
		if (withC) request('C');
	}

	/** The 4 note lanes + pause button (songs) */
	public static function requestLanes()
	{
		for (k in LANES) request(k);
		request('P');
	}

	public static function isShown(key:String):Bool
		return instance != null && instance.visibleKeys.contains(key);

	/** The current menu reads the mouse (taps go to it as clicks, double tap = A). Call every frame. */
	public static function useTapsAsClicks()
	{
		tapsAreClicks = true;
		tapsAreClicksFrame = frame;
	}

	/** menus: true while gestures replace the arrows / A / B */
	static function gesturesOn():Bool
	{
		var o = instance;
		return o != null && !o.lanesMode && (o.visibleKeys.contains('A') || o.visibleKeys.contains('UP'));
	}

	/** A key pressed and released at once (it is "just pressed" for one frame). */
	static function pulse(key:String)
	{
		press(key);
		pendingRelease.set(key, true);
	}

	// =====================================================================
	// State reading
	// =====================================================================

	public static inline function pressed(key:String):Bool
	{
		var s = keyStates.get(key);
		return s != null && s > 0;
	}

	public static inline function justPressed(key:String):Bool
		return keyStates.get(key) == 2;

	public static inline function justReleased(key:String):Bool
		return keyStates.get(key) == -1;

	/**
	 * Used by backend.Controls. Note lanes are only reported as "held" here:
	 * the hits themselves go straight to PlayState (better timing, no double hits).
	 * @param mode 0 = pressed, 1 = just pressed, 2 = just released
	 */
	public static function checkAction(action:String, mode:Int):Bool
	{
		if (!enabled) return false;
		var key:String = switch (action)
		{
			case 'ui_up': 'UP';
			case 'ui_down': 'DOWN';
			case 'ui_left': 'LEFT';
			case 'ui_right': 'RIGHT';
			case 'accept': 'A';
			case 'back': 'B';
			case 'pause': 'P';
			case 'reset': 'C';
			case 'note_left': 'LANE0';
			case 'note_down': 'LANE1';
			case 'note_up': 'LANE2';
			case 'note_right': 'LANE3';
			default: null;
		}
		if (key == null) return false;
		#if android
		// the phone's back button / back gesture
		if (key == 'B' && mode == 1 && FlxG.android.justReleased.BACK) return true;
		#end
		if (key.startsWith('LANE') && mode != 0) return false;
		return switch (mode)
		{
			case 0: pressed(key);
			case 1: justPressed(key);
			default: justReleased(key);
		}
	}

	/** Called after every flixel update: JUST_PRESSED -> PRESSED, JUST_RELEASED -> RELEASED */
	static function advanceStates()
	{
		for (key => s in keyStates)
		{
			if (s == 2)
			{
				if (pendingRelease.exists(key))
				{
					pendingRelease.remove(key);
					keyStates.set(key, -1);
				}
				else
					keyStates.set(key, 1);
			}
			else if (s == -1)
				keyStates.set(key, 0);
		}
		frame++;
	}

	static function press(key:String)
	{
		var s = keyStates.get(key);
		if (s == null || s <= 0)
			keyStates.set(key, 2);
		pendingRelease.remove(key);

		if (key.startsWith('LANE'))
		{
			var lane = Std.parseInt(key.substr(4));
			instance.flash[lane] = 1;
			laneHit(lane, true);
		}
	}

	static function release(key:String)
	{
		// still held by another finger?
		for (id => k in touchOwner)
			if (k == key) return;

		var s = keyStates.get(key);
		if (s == 2)
			pendingRelease.set(key, true);
		else if (s != null && s > 0)
			keyStates.set(key, -1);

		if (key.startsWith('LANE'))
			laneHit(Std.parseInt(key.substr(4)), false);
	}

	@:access(states.PlayState)
	static function laneHit(lane:Int, down:Bool)
	{
		var game = states.PlayState.instance;
		if (game == null || FlxG.state != game || game.subState != null || game.paused) return;
		try
		{
			if (down)
			{
				if (game.strumsBlocked[lane] != true) game.keyPressed(lane);
			}
			else
				game.keyReleased(lane);
		}
		catch (e:Dynamic) {}
	}

	public static function releaseAll()
	{
		for (key => s in keyStates)
			if (s > 0) keyStates.set(key, -1);
		touchOwner.clear();
	}

	// =====================================================================
	// Touch input
	// =====================================================================

	static function keyAt(x:Float, y:Float):String
	{
		var o = instance;
		if (o == null) return null;
		// small buttons first (pause etc. sit on top of the lanes)
		for (key in o.visibleKeys)
		{
			if (key.startsWith('LANE') || GESTURE_KEYS.contains(key)) continue;
			var r = o.layout.get(key);
			if (r != null && r.contains(x, y)) return key;
		}
		if (o.lanesMode)
		{
			var w:Float = Lib.current.stage.stageWidth / 4;
			var lane:Int = Std.int(Math.max(0, Math.min(3, Math.floor(x / w))));
			return LANES[lane];
		}
		return null;
	}

	static function onTouchBegin(e:TouchEvent)
	{
		if (!enabled || touchOwner.exists(e.touchPointID))
		{
			if (touchOwner.get(e.touchPointID) != '#') e.stopImmediatePropagation();
			return;
		}

		if (VirtualWindow.handleTap(e.stageX, e.stageY) || VirtualWindow.isModal())
		{
			touchOwner.set(e.touchPointID, '');
			e.stopImmediatePropagation();
			return;
		}

		var key = keyAt(e.stageX, e.stageY);
		if (key != null)
		{
			touchOwner.set(e.touchPointID, key);
			press(key);
			e.stopImmediatePropagation();
			return;
		}
		touchOwner.set(e.touchPointID, '#');
		if (gesturesOn())
			gestureStart.set(e.touchPointID, [e.stageX, e.stageY, haxe.Timer.stamp()]);
	}

	static function onTouchMove(e:TouchEvent)
	{
		var owner = touchOwner.get(e.touchPointID);
		if (owner == null || owner == '#') return;
		e.stopImmediatePropagation();
		if (owner == '')
		{
			// finger on the window chrome: drags the window by its title bar
			VirtualWindow.handleTouchMove(e.stageX, e.stageY);
			return;
		}

		// sliding between lanes / buttons
		var key = keyAt(e.stageX, e.stageY);
		if (key != null && key != owner && (owner.startsWith('LANE') || DPAD.contains(owner)) && (key.startsWith('LANE') || DPAD.contains(key)))
		{
			touchOwner.set(e.touchPointID, key);
			release(owner);
			press(key);
		}
	}

	static function onTouchEnd(e:TouchEvent)
	{
		var owner = touchOwner.get(e.touchPointID);
		touchOwner.remove(e.touchPointID);
		if (owner == '#') endGesture(e);
		if (owner == null || owner == '#') return;
		e.stopImmediatePropagation();
		if (owner != '') release(owner);
		else VirtualWindow.handleTouchEnd();
	}

	/** A finger that was not on a button was lifted: tap = A, swipe = arrow. */
	static function endGesture(e:TouchEvent)
	{
		var st = gestureStart.get(e.touchPointID);
		gestureStart.remove(e.touchPointID);
		if (st == null || !gesturesOn()) return;

		var dx:Float = e.stageX - st[0];
		var dy:Float = e.stageY - st[1];
		var dt:Float = haxe.Timer.stamp() - st[2];
		var unit:Float = Lib.current.stage.stageHeight / 720;
		var dist:Float = Math.sqrt(dx * dx + dy * dy);

		if (dist >= 45 * unit && dt < 1.2)
		{
			// swipe
			if (Math.abs(dx) > Math.abs(dy))
				pulse(dx > 0 ? 'RIGHT' : 'LEFT');
			else
				pulse(dy > 0 ? 'DOWN' : 'UP');
			lastTapTime = 0;
			return;
		}
		if (dist < 25 * unit && dt < 0.6)
		{
			// tap
			var clicks:Bool = tapsAreClicks && frame - tapsAreClicksFrame <= 3;
			if (!clicks)
				pulse('A');
			else
			{
				var now:Float = haxe.Timer.stamp();
				if (now - lastTapTime < 0.35)
				{
					lastTapTime = 0;
					pulse('A');
				}
				else
					lastTapTime = now;
			}
		}
	}

	/** Mouse events that SDL makes from the first finger: block them when that finger is on our stuff. */
	static function onMouse(e:MouseEvent)
	{
		if (!enabled) return;
		#if VW_MOUSE_TOUCH
		// test builds on a computer: the mouse plays the first finger
		var fake = new TouchEvent(e.type == MouseEvent.MOUSE_DOWN ? TouchEvent.TOUCH_BEGIN : (e.type == MouseEvent.MOUSE_UP ? TouchEvent.TOUCH_END : TouchEvent.TOUCH_MOVE),
			true, false, 0, true, e.localX, e.localY);
		@:privateAccess { fake.stageX = e.stageX; fake.stageY = e.stageY; }
		if (e.type == MouseEvent.MOUSE_DOWN) onTouchBegin(fake);
		else if (e.type == MouseEvent.MOUSE_UP) onTouchEnd(fake);
		else if (e.buttonDown) onTouchMove(fake);
		#end
		switch (e.type)
		{
			case MouseEvent.MOUSE_DOWN:
				mouseBlocked = VirtualWindow.isModal() || keyAt(e.stageX, e.stageY) != null || chromeAt(e.stageX, e.stageY);
				if (mouseBlocked) e.stopImmediatePropagation();
			case MouseEvent.MOUSE_UP:
				if (mouseBlocked) e.stopImmediatePropagation();
				mouseBlocked = false;
			default:
				if (mouseBlocked) e.stopImmediatePropagation();
		}
	}

	static function chromeAt(x:Float, y:Float):Bool
	{
		// a touch that the chrome already used has an owner == ''
		for (id => k in touchOwner)
			if (k == '') return true;
		return false;
	}

	// =====================================================================
	// Drawing
	// =====================================================================

	function onFrame(_)
	{
		// keys requested in the last 2 frames are shown
		var keys:Array<String> = [];
		for (key => f in requested)
			if (frame - f <= 2) keys.push(key);
		keys.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));

		var stage = Lib.current.stage;
		var sig = keys.join(',') + '|' + stage.stageWidth + 'x' + stage.stageHeight + '|' + ClientPrefs.data.controlsAlpha;
		if (sig != lastSignature)
		{
			lastSignature = sig;
			visibleKeys = keys;
			lanesMode = keys.contains('LANE0');
			buildLayout();
			// release buttons that disappeared (the finger stays "used" until it is lifted)
			for (key => s in keyStates)
			{
				if (s > 0 && !keys.contains(key))
				{
					for (id => k in touchOwner)
						if (k == key) touchOwner.set(id, '');
					release(key);
				}
			}
		}
		for (i in 0...4)
			if (flash[i] > 0) flash[i] = Math.max(0, flash[i] - FlxG.elapsed * 4);
		draw();
	}

	function buildLayout()
	{
		layout.clear();
		var stage = Lib.current.stage;
		var sw:Float = stage.stageWidth;
		var sh:Float = stage.stageHeight;
		var unit:Float = sh / 720;
		var size:Float = 104 * unit;
		var gap:Float = 8 * unit;
		var margin:Float = 26 * unit;

		// D-pad: not drawn any more (swipes), kept here only for the old layout code
		var hasDpad = false;
		if (hasDpad)
		{
			var cx:Float = margin + size * 1.5 + gap;
			var cy:Float = sh - margin - size * 1.5 - gap;
			layout.set('UP', new ButtonRect(cx - size / 2, cy - size * 1.5 - gap, size, size));
			layout.set('DOWN', new ButtonRect(cx - size / 2, cy + size / 2 + gap, size, size));
			layout.set('LEFT', new ButtonRect(cx - size * 1.5 - gap, cy - size / 2, size, size));
			layout.set('RIGHT', new ButtonRect(cx + size / 2 + gap, cy - size / 2, size, size));
		}
		var hasDpad2 = false;
		for (k in DPAD2) if (visibleKeys.contains(k)) hasDpad2 = true;
		if (hasDpad2)
		{
			var small:Float = size * 0.75;
			var cx:Float = margin + small * 1.5 + gap;
			var cy:Float = margin + small * 1.5 + gap;
			layout.set('UP2', new ButtonRect(cx - small / 2, cy - small * 1.5 - gap, small, small));
			layout.set('DOWN2', new ButtonRect(cx - small / 2, cy + small / 2 + gap, small, small));
			layout.set('LEFT2', new ButtonRect(cx - small * 1.5 - gap, cy - small / 2, small, small));
			layout.set('RIGHT2', new ButtonRect(cx + small / 2 + gap, cy - small / 2, small, small));
		}

		// action buttons (bottom right, right to left, two rows)
		var actions:Array<String> = [];
		for (k in visibleKeys)
			if (!DPAD.contains(k) && !DPAD2.contains(k) && !k.startsWith('LANE') && !GESTURE_KEYS.contains(k)) actions.push(k);
		// A rightmost, then B, C...
		actions.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		var perRow:Int = 4;
		for (i in 0...actions.length)
		{
			var row:Int = Std.int(i / perRow);
			var col:Int = i % perRow;
			var bx:Float = sw - margin - size - col * (size + gap) - (row % 2 == 1 ? size * 0.5 : 0);
			var by:Float = sh - margin - size - row * (size + gap);
			layout.set(actions[i], new ButtonRect(bx, by, size, size));
		}

		// pause: the phone's back button (no button on screen)
		if (false)
		{
			var ps:Float = 64 * unit;
			layout.set('P', new ButtonRect(sw - ps - 16 * unit, 16 * unit + (VirtualWindow.enabled && !VirtualWindow.userFullscreen ? 0 : 18 * unit), ps, ps));
		}

		// labels
		for (t in labels) t.visible = false;
		for (key => r in layout)
		{
			var t = labels.get(key);
			if (t == null)
			{
				t = new TextField();
				t.selectable = false;
				t.mouseEnabled = false;
				var fmt = new TextFormat('_sans', 20, 0xFFFFFF, true);
				fmt.align = TextFormatAlign.CENTER;
				t.defaultTextFormat = fmt;
				addChild(t);
				labels.set(key, t);
			}
			var fmt = t.defaultTextFormat;
			fmt.size = Std.int(r.h * 0.34);
			t.defaultTextFormat = fmt;
			t.text = labelFor(key);
			t.setTextFormat(fmt);
			t.width = r.w;
			t.height = r.h;
			t.x = r.x;
			t.y = r.y + (r.h - t.textHeight) / 2 - 3 * unit;
			t.visible = !DPAD.contains(key) && !DPAD2.contains(key) && key != 'P';
		}
	}

	static function labelFor(key:String):String
		return switch (key)
		{
			case 'A': 'A';
			case 'B': 'B';
			case 'P': '';
			default: key.length > 2 ? key.substr(0, 1) : key;
		}

	function draw()
	{
		var g = gfx.graphics;
		g.clear();
		var alpha:Float = ClientPrefs.data.controlsAlpha;
		if (alpha <= 0.01 && !lanesMode) alpha = 0.15; // menus must always be usable
		var stage = Lib.current.stage;
		var sw:Float = stage.stageWidth;
		var sh:Float = stage.stageHeight;

		// hitbox lanes: always half visible (see-through colour + border), brighter while pressed
		if (lanesMode)
		{
			var w:Float = sw / 4;
			var base:Float = Math.max(0.08, Math.min(0.2, alpha * 0.25));
			for (i in 0...4)
			{
				var held = pressed(LANES[i]);
				var a:Float = base + (held ? 0.22 : 0.0) + flash[i] * 0.15;
				g.beginFill(LANE_COLORS[i], Math.min(0.6, a));
				g.drawRect(i * w, 0, w, sh);
				g.endFill();
				// soft border so the 4 zones are easy to see
				g.lineStyle(Math.max(2, sh / 360), LANE_COLORS[i], Math.min(0.7, base * 2.5 + (held ? 0.3 : 0)));
				g.drawRect(i * w + 1, 1, w - 2, sh - 2);
				g.lineStyle();
			}
		}

		for (key in visibleKeys)
		{
			if (GESTURE_KEYS.contains(key)) continue;
			var r = layout.get(key);
			if (r == null) continue;
			var held = pressed(key);
			var a:Float = held ? Math.min(1, alpha + 0.25) : alpha;
			var radius:Float = r.w * 0.5;
			g.lineStyle(Math.max(2, r.w * 0.035), 0xFFFFFF, a);
			g.beginFill(held ? 0x6A6A6A : 0x1A1A1A, a * 0.75);
			if (key == 'P')
				g.drawRoundRect(r.x, r.y, r.w, r.h, r.w * 0.35, r.w * 0.35);
			else
				g.drawCircle(r.x + radius, r.y + radius, radius);
			g.endFill();
			g.lineStyle();

			var cx:Float = r.x + r.w / 2;
			var cy:Float = r.y + r.h / 2;
			var k:Float = r.w * 0.2;
			g.beginFill(0xFFFFFF, a);
			switch (key)
			{
				case 'UP' | 'UP2':
					g.moveTo(cx, cy - k);
					g.lineTo(cx + k, cy + k * 0.7);
					g.lineTo(cx - k, cy + k * 0.7);
				case 'DOWN' | 'DOWN2':
					g.moveTo(cx, cy + k);
					g.lineTo(cx + k, cy - k * 0.7);
					g.lineTo(cx - k, cy - k * 0.7);
				case 'LEFT' | 'LEFT2':
					g.moveTo(cx - k, cy);
					g.lineTo(cx + k * 0.7, cy - k);
					g.lineTo(cx + k * 0.7, cy + k);
				case 'RIGHT' | 'RIGHT2':
					g.moveTo(cx + k, cy);
					g.lineTo(cx - k * 0.7, cy - k);
					g.lineTo(cx - k * 0.7, cy + k);
				case 'P':
					g.drawRect(cx - k * 0.75, cy - k, k * 0.5, k * 2);
					g.drawRect(cx + k * 0.25, cy - k, k * 0.5, k * 2);
				default:
			}
			g.endFill();
		}

		for (key => t in labels)
			if (t.visible) t.alpha = Math.min(1, alpha + 0.3);
	}
}

private class ButtonRect
{
	public var x:Float;
	public var y:Float;
	public var w:Float;
	public var h:Float;

	public function new(x:Float, y:Float, w:Float, h:Float)
	{
		this.x = x;
		this.y = y;
		this.w = w;
		this.h = h;
	}

	public inline function contains(px:Float, py:Float):Bool
	{
		// a bit bigger than what is drawn: easier to hit with a thumb
		var pad:Float = w * 0.12;
		return px >= x - pad && px <= x + w + pad && py >= y - pad && py <= y + h + pad;
	}
}

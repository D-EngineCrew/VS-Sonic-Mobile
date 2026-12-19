package mobile;

import flixel.FlxG;
import lime.app.Event;
import openfl.Assets;
import openfl.Lib;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.DisplayObject;
import openfl.display.GradientType;
import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.Event as OflEvent;
import openfl.filters.ShaderFilter;
import openfl.geom.Matrix;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import mobile.backend.PhoneWallpaper;

/**
 * VS Sonic mobile port - simulated Windows desktop + window.
 *
 * The PC version of the mod moves, resizes, hides and makes the REAL game window transparent,
 * hides the taskbar, closes other windows... none of that exists on a phone.
 * So the phone screen becomes a small Windows desktop (wallpaper, icons, taskbar) and the game
 * runs inside a fake window with a title bar and the 3 classic buttons:
 *    -  minimize (the game pauses, tap the taskbar icon to come back)
 *    [] fullscreen (the game fills the whole phone screen, tap the tab at the top to leave it)
 *    X  close (asks before closing the game)
 *
 * Every script that touches `Lib.application.window`, `FlxG.stage.window`, `FlxG.resizeWindow`...
 * gets THIS object instead (see ScriptPatcher), so all the window effects of the mod keep working.
 *
 * Coordinates used by the scripts are "desktop pixels" (like a PC monitor that is DESKTOP_HEIGHT tall).
 */
@:access(flixel.FlxGame)
class VirtualWindow
{
	public static var instance(default, null):VirtualWindow;
	public static var enabled(default, null):Bool = false;

	// virtual monitor size (desktop pixels). Width follows the phone aspect ratio.
	// The monitor is exactly as tall as a 720p game window + its title bar + the taskbar, so the
	// window fills the phone screen from top to bottom (and scripts that centre it still do that).
	public static inline var TITLE_HEIGHT:Int = 26;
	public static inline var TASKBAR_HEIGHT:Int = 26;
	public static inline var DESKTOP_HEIGHT:Int = 720 + TITLE_HEIGHT + TASKBAR_HEIGHT;
	public static var desktopWidth(default, null):Int = 1600;
	public static var desktopHeight(default, null):Int = DESKTOP_HEIGHT;

	/** phone pixels per desktop pixel */
	public static var deskScale(default, null):Float = 1;

	// layers (children of Main)
	static var root:Sprite;
	static var desktopLayer:Sprite;
	public static var windowContainer(default, null):Sprite;
	static var frameLayer:Sprite;
	static var taskbarLayer:Sprite;
	static var dialogLayer:Sprite;
	static var fullscreenBG:Shape;

	// desktop parts
	static var wallpaper:Bitmap;
	static var wallpaperShape:Shape;
	static var customWallpaper:BitmapData;
	static var iconsLayer:Sprite;
	static var fakeWindowsLayer:Sprite;

	// frame parts
	static var frameShape:Shape;
	static var titleText:TextField;
	static var titleIcon:Bitmap;
	static var appIcon:BitmapData;

	// taskbar parts
	static var taskbarShape:Shape;
	static var clockText:TextField;
	static var dateText:TextField;
	static var taskbarAppIconBmp:Bitmap;
	static var taskbarExplorerShape:Shape;
	static var restoreTab:Sprite;

	// state ---------------------------------------------------------------
	public static var userFullscreen(default, null):Bool = false;
	static var taskbarHidden:Bool = false;
	static var windowsClosed:Bool = false;
	static var transparentKey:Null<Int> = null;
	static var keyShader:ColorKeyShader;
	static var keyFilter:ShaderFilter;
	static var closeDialogOpen:Bool = false;
	static var alertQueue:Array<Array<String>> = [];
	static var restoreTabTimer:Float = 0;
	static var lastClock:String = '';
	/** wallpaper / icons / taskbar need to be drawn again (the window frame is redrawn on its own) */
	static var desktopDirty:Bool = true;
	static var lastStageW:Int = -1;
	static var lastStageH:Int = -1;
	static var lastTitleSize:Float = -1;

	// window geometry, in desktop pixels (x/y = top-left corner of the CLIENT area like on Windows)
	var _x:Float = 160;
	var _y:Float = 90;
	var _w:Int = 1280;
	var _h:Int = 720;
	var _title:String = 'VS Sonic';
	var _opacity:Float = 1;
	var _visible:Bool = true;
	var _borderless:Bool = false;
	var _minimized:Bool = false;
	var _maximized:Bool = false;
	var _lastLayoutW:Int = -1;
	var _lastLayoutH:Int = -1;
	var _layoutDirty:Bool = true;

	// script facing helpers
	public var display(default, null):VirtualDisplay;
	public var stage(default, null):VirtualStage;
	public var onResize(default, null):Event<Int->Int->Void> = new Event<Int->Int->Void>();
	public var onMove(default, null):Event<Float->Float->Void> = new Event<Float->Float->Void>();
	public var onClose(default, null):Event<Void->Void> = new Event<Void->Void>();
	public var onFocusIn(default, null):Event<Void->Void> = new Event<Void->Void>();
	public var onFocusOut(default, null):Event<Void->Void> = new Event<Void->Void>();
	public var onMinimize(default, null):Event<Void->Void> = new Event<Void->Void>();
	public var onRestore(default, null):Event<Void->Void> = new Event<Void->Void>();
	public var onFullscreen(default, null):Event<Void->Void> = new Event<Void->Void>();
	public var scale(default, null):Float = 1;
	public var id(default, null):Int = 1;
	public var context(get, never):Dynamic;
	public var application(get, never):Dynamic;

	public var x(get, set):Float;
	public var y(get, set):Float;
	public var width(get, set):Int;
	public var height(get, set):Int;
	public var title(get, set):String;
	public var opacity(get, set):Float;
	public var visible(get, set):Bool;
	public var borderless(get, set):Bool;
	public var minimized(get, set):Bool;
	public var maximized(get, set):Bool;
	public var fullscreen(get, set):Bool;
	public var resizable(default, set):Bool = true;
	public var alwaysOnTop:Bool = false;
	public var focused(get, never):Bool;
	public var mouseLock:Bool = false;
	public var textInputEnabled:Bool = false;
	public var frameRate(get, set):Float;

	function new()
	{
		display = new VirtualDisplay();
		stage = new VirtualStage(this);
		onResize.add(function(w, h) relayout());
	}

	// =====================================================================
	// Setup
	// =====================================================================

	/**
	 * Called by Main before the FlxGame is created.
	 * @param main  the Main sprite (everything is added inside it)
	 */
	public static function init(main:Sprite)
	{
		if (instance != null) return;
		instance = new VirtualWindow();
		enabled = true;
		root = main;

		userFullscreen = ClientPrefs.data.vwFullscreen == true;

		desktopLayer = new Sprite();
		windowContainer = new Sprite();
		frameLayer = new Sprite();
		taskbarLayer = new Sprite();
		dialogLayer = new Sprite();
		fullscreenBG = new Shape();

		main.addChild(fullscreenBG);
		main.addChild(desktopLayer);
		main.addChild(windowContainer);
		windowContainer.addChild(frameLayer);
		main.addChild(taskbarLayer);

		buildDesktop();
		buildFrame();
		buildTaskbar();

		Lib.current.stage.addEventListener(OflEvent.RESIZE, function(_) instance.relayout(true));
		Lib.current.stage.addEventListener(OflEvent.ENTER_FRAME, onEnterFrame);

		updateStageMetrics();
		instance.centerWindow();

		// the phone's wallpaper is read before the game starts
		loadPhoneWallpaper();
	}

	/** Called by ClientPrefs.loadPrefs(): applies the saved fullscreen choice. */
	public static function applyPrefs()
	{
		if (instance == null) return;
		applyWallpaperChoice();
		var want:Bool = ClientPrefs.data.vwFullscreen == true;
		if (want != userFullscreen)
		{
			userFullscreen = want;
			desktopDirty = true;
			instance.relayout(true);
		}
	}

	/** The game must be added through this so it lives inside the window. */
	public static function addGame(game:DisplayObject)
	{
		if (windowContainer != null)
			windowContainer.addChild(game);
		instance.relayout(true);
	}

	/** Things that must stay above the game and the taskbar (touch controls, dialogs). */
	public static function addTopLayer(obj:DisplayObject)
	{
		if (root == null) return;
		root.addChild(obj);
		root.addChild(dialogLayer); // dialogs always on top
	}

	static function updateStageMetrics()
	{
		var sw:Int = Lib.current.stage.stageWidth;
		var sh:Int = Lib.current.stage.stageHeight;
		if (sw <= 0 || sh <= 0) return;
		desktopHeight = DESKTOP_HEIGHT;
		deskScale = sh / desktopHeight;
		desktopWidth = Math.ceil(sw / deskScale);
		instance.display.update(desktopWidth, desktopHeight);
	}

	public function centerWindow()
	{
		_x = Math.round((desktopWidth - _w) / 2);
		_y = Math.round((desktopHeight - TASKBAR_HEIGHT - _h) / 2) + Std.int(TITLE_HEIGHT / 2);
		relayout();
	}

	// =====================================================================
	// Geometry used by the scale modes
	// =====================================================================

	/**
	 * Where the game (client area) is drawn, in REAL stage pixels.
	 */
	public static function clientStageRect(?out:Rectangle):Rectangle
	{
		if (out == null) out = new Rectangle();
		var stage = Lib.current.stage;
		if (instance == null)
		{
			out.setTo(0, 0, stage.stageWidth, stage.stageHeight);
			return out;
		}

		if (userFullscreen)
		{
			// letterbox the window content inside the whole phone screen
			var cw:Float = Math.max(1, instance._w);
			var ch:Float = Math.max(1, instance._h);
			var s:Float = Math.min(stage.stageWidth / cw, stage.stageHeight / ch);
			out.setTo((stage.stageWidth - cw * s) / 2, (stage.stageHeight - ch * s) / 2, cw * s, ch * s);
		}
		else
			out.setTo(instance._x * deskScale, instance._y * deskScale, Math.max(1, instance._w) * deskScale, Math.max(1, instance._h) * deskScale);
		return out;
	}

	/** Size of the client area in desktop pixels (what FlxG.width becomes with StageSizeScaleMode). */
	public static var clientWidth(get, never):Int;
	public static var clientHeight(get, never):Int;

	static function get_clientWidth():Int
		return instance == null ? FlxG.initialWidth : Std.int(Math.max(1, instance._w));

	static function get_clientHeight():Int
		return instance == null ? FlxG.initialHeight : Std.int(Math.max(1, instance._h));

	// =====================================================================
	// Layout
	// =====================================================================

	/**
	 * Recomputes everything. When the size did not change only the position of the game is updated
	 * (scripts move the window every frame during some songs, this keeps it cheap).
	 */
	public function relayout(?force:Bool = false)
	{
		if (!enabled) return;
		if (force) updateStageMetrics();

		var sizeChanged:Bool = force || _w != _lastLayoutW || _h != _lastLayoutH;
		_lastLayoutW = _w;
		_lastLayoutH = _h;

		if (FlxG.game != null && FlxG.scaleMode != null)
		{
			if (sizeChanged)
			{
				var stage = Lib.current.stage;
				FlxG.game.resizeGame(stage.stageWidth, stage.stageHeight);
			}
			else
			{
				// position only
				var r = clientStageRect(_tmpRect);
				var sm = FlxG.scaleMode;
				var offX:Float = r.x + (r.width - sm.gameSize.x) / 2;
				var offY:Float = r.y + (r.height - sm.gameSize.y) / 2;
				if (Std.isOfType(sm, flixel.system.scaleModes.StageSizeScaleMode))
				{
					offX = r.x;
					offY = r.y;
				}
				@:privateAccess {
					sm.offset.set(offX, offY);
				}
				FlxG.game.x = offX;
				FlxG.game.y = offY;
			}
		}
		_layoutDirty = true;
	}

	static var _tmpRect:Rectangle = new Rectangle();

	static function onEnterFrame(_)
	{
		if (instance == null) return;
		var elapsed:Float = FlxG.elapsed;

		// clock
		var now = Date.now();
		var clock = StringTools.lpad(Std.string(now.getHours()), '0', 2) + ':' + StringTools.lpad(Std.string(now.getMinutes()), '0', 2);
		if (clock != lastClock && clockText != null)
		{
			lastClock = clock;
			clockText.text = clock;
			dateText.text = StringTools.lpad(Std.string(now.getDate()), '0', 2) + '/' + StringTools.lpad(Std.string(now.getMonth() + 1), '0', 2) + '/' + now.getFullYear();
		}

		if (waitingForPicker || waitingForPermission) updateWallpaperRequests(elapsed);

		if (restoreTab != null && restoreTab.visible)
		{
			restoreTabTimer -= elapsed;
			restoreTab.alpha = restoreTabTimer > 0 ? 0.85 : 0.22;
		}

		if (instance._layoutDirty)
		{
			instance._layoutDirty = false;
			redraw();
		}
	}

	// =====================================================================
	// Drawing
	// =====================================================================

	static function buildDesktop()
	{
		wallpaperShape = new Shape();
		desktopLayer.addChild(wallpaperShape);
		wallpaper = new Bitmap(null, null, true);
		desktopLayer.addChild(wallpaper);

		fakeWindowsLayer = new Sprite();
		desktopLayer.addChild(fakeWindowsLayer);

		iconsLayer = new Sprite();
		desktopLayer.addChild(iconsLayer);

		appIcon = loadBitmap('assets/vwindow/icon32.png');
	}

	static function loadBitmap(path:String):BitmapData
	{
		try
		{
			if (Assets.exists(path, IMAGE)) return Assets.getBitmapData(path);
		}
		catch (e:Dynamic) {}
		return null;
	}

	static function buildFrame()
	{
		frameShape = new Shape();
		frameLayer.addChild(frameShape);

		titleIcon = new Bitmap(appIcon, null, false);
		frameLayer.addChild(titleIcon);

		titleText = makeText(0xFFFFFF, 14, false);
		frameLayer.addChild(titleText);
	}

	static function buildTaskbar()
	{
		taskbarShape = new Shape();
		taskbarLayer.addChild(taskbarShape);

		taskbarAppIconBmp = new Bitmap(appIcon, null, false);
		taskbarLayer.addChild(taskbarAppIconBmp);

		taskbarExplorerShape = new Shape();
		taskbarLayer.addChild(taskbarExplorerShape);

		clockText = makeText(0xFFFFFF, 12, true);
		dateText = makeText(0xFFFFFF, 12, true);
		taskbarLayer.addChild(clockText);
		taskbarLayer.addChild(dateText);

		restoreTab = new Sprite();
		restoreTab.visible = false;
		root.addChild(restoreTab);
	}

	static function makeText(color:Int, size:Int, right:Bool):TextField
	{
		var t = new TextField();
		t.selectable = false;
		t.mouseEnabled = false;
		t.embedFonts = false;
		var fmt = new TextFormat('_sans', size, color);
		fmt.align = right ? TextFormatAlign.RIGHT : TextFormatAlign.LEFT;
		t.defaultTextFormat = fmt;
		return t;
	}

	static function setTextSize(t:TextField, size:Float)
	{
		var fmt = t.defaultTextFormat;
		fmt.size = Std.int(Math.max(6, size));
		t.defaultTextFormat = fmt;
		t.setTextFormat(fmt);
	}

	static function redraw()
	{
		var stage = Lib.current.stage;
		var sw:Float = stage.stageWidth;
		var sh:Float = stage.stageHeight;
		var s:Float = deskScale;
		var win = instance;

		// --- fullscreen background (black) ---
		fullscreenBG.graphics.clear();
		fullscreenBG.graphics.beginFill(0x000000);
		fullscreenBG.graphics.drawRect(0, 0, sw, sh);
		fullscreenBG.graphics.endFill();

		desktopLayer.visible = !userFullscreen;
		taskbarLayer.visible = !userFullscreen && !taskbarHidden;

		if (Std.int(sw) != lastStageW || Std.int(sh) != lastStageH)
		{
			lastStageW = Std.int(sw);
			lastStageH = Std.int(sh);
			desktopDirty = true;
		}
		if (desktopDirty && !userFullscreen)
		{
			desktopDirty = false;
			drawDesktop(sw, sh, s);
		}

		drawFrame(sw, sh, s, win);
		if (currentDialog() != null) drawDialogs();

		// the FPS counter stays in the corner of the game when the window moves
		if (Main.fpsVar != null && FlxG.game != null)
		{
			Main.fpsVar.x = FlxG.game.x + 10;
			Main.fpsVar.y = FlxG.game.y + 3;
		}
	}

	static function drawDesktop(sw:Float, sh:Float, s:Float)
	{
		// --- wallpaper (the mod's own one during some songs, else the phone's one) ---
		var wp:BitmapData = customWallpaper != null ? customWallpaper : phoneWallpaper;
		if (wp != null)
		{
			wallpaper.bitmapData = wp;
			wallpaper.smoothing = true;
			wallpaper.visible = true;
			wallpaperShape.visible = false;
			var ws = Math.max(sw / wp.width, sh / wp.height);
			wallpaper.scaleX = wallpaper.scaleY = ws;
			wallpaper.x = (sw - wp.width * ws) / 2;
			wallpaper.y = (sh - wp.height * ws) / 2;
		}
		else
		{
			wallpaper.visible = false;
			wallpaperShape.visible = true;
			drawDefaultWallpaper(sw, sh);
		}

		drawDesktopIcons(s);

		// --- taskbar ---
		drawTaskbar(sw, sh, s);
	}

	static function drawFrame(sw:Float, sh:Float, s:Float, win:VirtualWindow)
	{
		// --- window frame ---
		var r = clientStageRect(_tmpRect);
		var showFrame:Bool = !userFullscreen && !win._borderless;
		windowContainer.alpha = win._opacity;
		windowContainer.visible = win._visible && !win._minimized;

		frameShape.graphics.clear();
		titleText.visible = titleIcon.visible = showFrame;
		if (showFrame)
		{
			var th:Float = TITLE_HEIGHT * s;
			var g = frameShape.graphics;
			// border
			g.beginFill(0x3A3A3A);
			g.drawRect(r.x - Math.max(1, s), r.y - th - Math.max(1, s), r.width + Math.max(1, s) * 2, r.height + th + Math.max(1, s) * 2);
			g.endFill();
			// title bar
			g.beginFill(0x202020);
			g.drawRect(r.x, r.y - th, r.width, th);
			g.endFill();
			// client background (black, like an empty game window)
			g.beginFill(0x000000);
			g.drawRect(r.x, r.y, r.width, r.height);
			g.endFill();

			// buttons: [ - ] [ [] ] [ X ]
			var bw:Float = TITLE_BUTTON_W * s;
			var right:Float = r.x + r.width;
			var cy:Float = r.y - th / 2;
			var lw:Float = Math.max(1, s * 1.1);
			// close (red when the dialog is up)
			if (closeDialogOpen)
			{
				g.beginFill(0xC42B1C);
				g.drawRect(right - bw, r.y - th, bw, th);
				g.endFill();
			}
			g.lineStyle(lw, 0xFFFFFF);
			var cx:Float = right - bw / 2;
			var k:Float = 4 * s;
			g.moveTo(cx - k, cy - k);
			g.lineTo(cx + k, cy + k);
			g.moveTo(cx + k, cy - k);
			g.lineTo(cx - k, cy + k);
			// fullscreen
			cx -= bw;
			g.drawRect(cx - k, cy - k, k * 2, k * 2);
			// minimize
			cx -= bw;
			g.moveTo(cx - k, cy);
			g.lineTo(cx + k, cy);
			g.lineStyle();

			// icon + title
			var iconSize:Float = 14 * s;
			if (titleIcon.bitmapData != null)
			{
				titleIcon.width = titleIcon.height = iconSize;
				titleIcon.x = r.x + 7 * s;
				titleIcon.y = r.y - th + (th - iconSize) / 2;
			}
			if (lastTitleSize != s)
			{
				lastTitleSize = s;
				setTextSize(titleText, 11 * s);
			}
			if (titleText.text != win._title) titleText.text = win._title;
			titleText.x = r.x + (titleIcon.bitmapData != null ? 26 : 8) * s;
			titleText.width = Math.max(10, r.width - bw * 3 - 40 * s);
			titleText.height = th;
			titleText.y = r.y - th + (th - titleText.textHeight) / 2 - 1.5 * s;
		}

		// --- fullscreen restore tab ---
		restoreTab.visible = userFullscreen;
		if (userFullscreen)
		{
			var g = restoreTab.graphics;
			g.clear();
			var tw:Float = 70 * s;
			var thh:Float = 14 * s;
			g.beginFill(0x202020, 1);
			g.drawRoundRect((sw - tw) / 2, -thh * 0.4, tw, thh * 1.4, thh, thh);
			g.endFill();
			g.lineStyle(Math.max(1, s), 0xFFFFFF);
			var mid:Float = sw / 2;
			g.moveTo(mid - 8 * s, thh * 0.25);
			g.lineTo(mid, thh * 0.65);
			g.lineTo(mid + 8 * s, thh * 0.25);
			g.lineStyle();
		}
	}

	static function drawDefaultWallpaper(sw:Float, sh:Float)
	{
		var g = wallpaperShape.graphics;
		g.clear();
		var m = new Matrix();
		m.createGradientBox(sw, sh, Math.PI / 2.6, 0, 0);
		g.beginGradientFill(GradientType.LINEAR, [0x0A1A3F, 0x0F3A7A, 0x07122B], [1, 1, 1], [0, 140, 255], m);
		g.drawRect(0, 0, sw, sh);
		g.endFill();
		// soft "bloom" in the middle (Windows 11 style)
		var m2 = new Matrix();
		var bw:Float = sh * 1.3;
		m2.createGradientBox(bw, bw, 0, (sw - bw) / 2, (sh - bw) / 2 - sh * 0.05);
		g.beginGradientFill(GradientType.RADIAL, [0x3D7BFF, 0x1D4FBF, 0x0F3A7A], [0.55, 0.25, 0], [0, 110, 255], m2);
		g.drawRect(0, 0, sw, sh);
		g.endFill();
	}

	static var iconLabels:Array<TextField> = [];

	static function drawDesktopIcons(s:Float)
	{
		var g = iconsLayer.graphics;
		g.clear();
		iconsLayer.visible = !windowsClosed;
		fakeWindowsLayer.visible = !windowsClosed;

		var names = ['Recycle Bin', 'This PC', 'VS Sonic', 'do NOT readme.txt'];
		while (iconLabels.length < names.length)
		{
			var t = makeText(0xFFFFFF, 11, false);
			var fmt = t.defaultTextFormat;
			fmt.align = TextFormatAlign.CENTER;
			t.defaultTextFormat = fmt;
			t.wordWrap = true;
			iconsLayer.addChild(t);
			iconLabels.push(t);
		}

		var cell:Float = 86 * s;
		var ic:Float = 34 * s;
		for (i in 0...names.length)
		{
			var cx:Float = 14 * s + cell / 2;
			var top:Float = 12 * s + i * (cell + 4 * s);
			var ix:Float = cx - ic / 2;
			switch (i)
			{
				case 0: // bin
					g.beginFill(0xD7E3F4);
					g.drawRect(ix + ic * 0.2, top + ic * 0.25, ic * 0.6, ic * 0.72);
					g.endFill();
					g.beginFill(0x9FB4D3);
					g.drawRect(ix + ic * 0.12, top + ic * 0.12, ic * 0.76, ic * 0.12);
					g.endFill();
				case 1: // monitor
					g.beginFill(0x2D8CFF);
					g.drawRect(ix, top + ic * 0.1, ic, ic * 0.62);
					g.endFill();
					g.beginFill(0xC8C8C8);
					g.drawRect(ix + ic * 0.38, top + ic * 0.72, ic * 0.24, ic * 0.14);
					g.drawRect(ix + ic * 0.2, top + ic * 0.86, ic * 0.6, ic * 0.08);
					g.endFill();
				case 2: // game icon
					if (appIcon != null)
					{
						var m = new Matrix();
						m.scale(ic / appIcon.width, ic / appIcon.height);
						m.translate(ix, top);
						g.beginBitmapFill(appIcon, m, false, false);
						g.drawRect(ix, top, ic, ic);
						g.endFill();
					}
				case 3: // txt file
					g.beginFill(0xFFFFFF);
					g.drawRect(ix + ic * 0.18, top, ic * 0.64, ic);
					g.endFill();
					g.lineStyle(Math.max(1, s), 0x7A7A7A);
					for (l in 0...4)
					{
						g.moveTo(ix + ic * 0.28, top + ic * (0.25 + l * 0.17));
						g.lineTo(ix + ic * 0.72, top + ic * (0.25 + l * 0.17));
					}
					g.lineStyle();
			}
			var t = iconLabels[i];
			setTextSize(t, 10.5 * s);
			t.text = names[i];
			t.width = cell;
			t.height = 34 * s;
			t.x = cx - cell / 2;
			t.y = top + ic + 3 * s;
		}
	}

	static function drawTaskbar(sw:Float, sh:Float, s:Float)
	{
		var tbH:Float = TASKBAR_HEIGHT * s;
		var tbY:Float = sh - tbH;
		var g = taskbarShape.graphics;
		g.clear();
		g.beginFill(0x1C1C1C, 0.96);
		g.drawRect(0, tbY, sw, tbH);
		g.endFill();
		g.beginFill(0x2E2E2E);
		g.drawRect(0, tbY, sw, Math.max(1, s));
		g.endFill();

		var iconSize:Float = 18 * s;
		var slot:Float = 34 * s;
		var count:Int = windowsClosed ? 3 : 4;
		var startX:Float = (sw - slot * count) / 2;
		var cy:Float = tbY + tbH / 2;

		// start button (4 squares)
		var sx:Float = startX + slot / 2;
		startButtonCenterX = sx;
		var q:Float = iconSize * 0.46;
		g.beginFill(0x3BA6F6);
		g.drawRect(sx - q - s, cy - q - s, q, q);
		g.drawRect(sx + s, cy - q - s, q, q);
		g.drawRect(sx - q - s, cy + s, q, q);
		g.drawRect(sx + s, cy + s, q, q);
		g.endFill();

		// search
		var srx:Float = startX + slot * 1.5;
		g.lineStyle(Math.max(1, s * 1.6), 0xFFFFFF);
		g.drawCircle(srx - 1.5 * s, cy - 1.5 * s, 4.5 * s);
		g.moveTo(srx + 2 * s, cy + 2 * s);
		g.lineTo(srx + 5.5 * s, cy + 5.5 * s);
		g.lineStyle();

		// file explorer (hidden by "Close Windows")
		var appSlot:Int = 2;
		taskbarExplorerShape.graphics.clear();
		if (!windowsClosed)
		{
			var ex:Float = startX + slot * 2.5;
			var eg = taskbarExplorerShape.graphics;
			eg.beginFill(0xF8C33A);
			eg.drawRect(ex - iconSize / 2, cy - iconSize * 0.32, iconSize, iconSize * 0.7);
			eg.endFill();
			eg.beginFill(0xE0A526);
			eg.drawRect(ex - iconSize / 2, cy - iconSize * 0.42, iconSize * 0.45, iconSize * 0.14);
			eg.endFill();
			appSlot = 3;
		}

		// our game
		var ax:Float = startX + slot * (appSlot + 0.5);
		appTaskbarCenterX = ax;
		if (appIcon != null)
		{
			taskbarAppIconBmp.bitmapData = appIcon;
			taskbarAppIconBmp.width = taskbarAppIconBmp.height = iconSize;
			taskbarAppIconBmp.x = ax - iconSize / 2;
			taskbarAppIconBmp.y = cy - iconSize / 2 - 1.5 * s;
		}
		g.beginFill(instance._minimized ? 0x9A9A9A : 0x60CDFF);
		var lineW:Float = instance._minimized ? 5 * s : 12 * s;
		g.drawRoundRect(ax - lineW / 2, tbY + tbH - 4 * s, lineW, 2 * s, 2 * s, 2 * s);
		g.endFill();

		// clock
		setTextSize(clockText, 9 * s);
		setTextSize(dateText, 9 * s);
		clockText.width = dateText.width = 90 * s;
		clockText.height = dateText.height = 14 * s;
		clockText.x = dateText.x = sw - 98 * s;
		clockText.y = tbY + 0.5 * s;
		dateText.y = tbY + 12 * s;
	}

	static var appTaskbarCenterX:Float = 0;
	static var startButtonCenterX:Float = -1000;

	// =====================================================================
	// Touch handling for the window chrome (called by TouchOverlay first)
	// =====================================================================

	/**
	 * @return true if the touch was used by the fake window/taskbar/dialog.
	 */
	public static function handleTap(px:Float, py:Float):Bool
	{
		if (!enabled || instance == null) return false;
		var s:Float = deskScale;
		var stage = Lib.current.stage;

		var dlg = currentDialog();
		if (dlg != null)
		{
			var d = dialogRect(dlg);
			for (i in 0...dlg.buttons.length)
			{
				var b = dialogButtonRect(dlg, d, i);
				// buttons are a bit bigger to the touch than they look
				if (px >= b.x - 6 * s && px <= b.right + 6 * s && py >= b.y - 8 * s && py <= b.bottom + 8 * s)
				{
					playClick();
					dialogButtonPressed(i);
					return true;
				}
			}
			return true; // modal: nothing else can be touched
		}

		if (userFullscreen)
		{
			// tab at the top centre: leave fullscreen
			var tw:Float = 130 * s;
			if (py <= 34 * s && px >= (stage.stageWidth - tw) / 2 && px <= (stage.stageWidth + tw) / 2)
			{
				if (restoreTabTimer > 0)
					setUserFullscreen(false);
				else
					restoreTabTimer = 2.5; // first tap shows it, second tap uses it
				return true;
			}
			return false;
		}

		// title bar: buttons, drag to move the window, double tap = fullscreen
		if (!instance._borderless && instance._visible && !instance._minimized)
		{
			var r = clientStageRect(_tmpRect);
			var th:Float = TITLE_HEIGHT * s;
			var bw:Float = TITLE_BUTTON_W * s;
			var right:Float = r.x + r.width;
			// a finger is bigger than a mouse pointer: the touch area goes a bit above and below the bar
			// (not during songs: there every touch near the bar should still hit the notes)
			var inSong:Bool = TouchOverlay.isShown('LANE0');
			var extra:Float = inSong ? 0 : 1;
			if (py >= r.y - th - 14 * s * extra && py <= r.y + 8 * s * extra && px >= r.x - 6 * s * extra && px <= right + 10 * s * extra)
			{
				if (px >= right - bw)
				{
					showCloseDialog();
					return true;
				}
				if (px >= right - bw * 2)
				{
					playClick();
					setUserFullscreen(true);
					return true;
				}
				if (px >= right - bw * 3)
				{
					playClick();
					instance.minimized = true;
					return true;
				}
				// rest of the title bar
				if (inSong) return false;
				var now:Float = haxe.Timer.stamp();
				if (now - lastTitleTap < 0.35)
				{
					lastTitleTap = 0;
					setUserFullscreen(true);
					return true;
				}
				lastTitleTap = now;
				dragging = true;
				dragStartX = px;
				dragStartY = py;
				dragWinX = instance._x;
				dragWinY = instance._y;
				return true;
			}
		}

		// taskbar
		if (!taskbarHidden && py >= stage.stageHeight - TASKBAR_HEIGHT * s - 8 * s)
		{
			// Start button: choose the desktop wallpaper (not during songs)
			if (PhoneWallpaper.supported && !TouchOverlay.isShown('LANE0') && Math.abs(px - startButtonCenterX) <= 22 * s)
			{
				playClick();
				showWallpaperDialog();
				return true;
			}
			if (Math.abs(px - appTaskbarCenterX) <= 22 * s)
			{
				instance.minimized = !instance._minimized;
				playClick();
				return true;
			}
			return instance._minimized; // eat taskbar taps only while the game is hidden
		}

		// desktop "VS Sonic" icon restores the window
		if (instance._minimized)
		{
			var cell:Float = 86 * s;
			var top:Float = 12 * s + 2 * (cell + 4 * s);
			if (px <= 14 * s + cell && py >= top && py <= top + cell)
				instance.minimized = false;
			return true; // nothing else to touch while minimized
		}

		return false;
	}


	/** true if the point (phone pixels) is on the window or its title bar */
	static function onWindow(px:Float, py:Float):Bool
	{
		if (userFullscreen) return true;
		if (instance._minimized || !instance._visible) return false;
		var r = clientStageRect(_tmpRect);
		var th:Float = instance._borderless ? 0 : TITLE_HEIGHT * deskScale;
		return px >= r.x && px <= r.right && py >= r.y - th && py <= r.bottom;
	}

	// dragging the window by its title bar
	static inline var TITLE_BUTTON_W:Float = 40;
	static var dragging:Bool = false;
	static var dragStartX:Float = 0;
	static var dragStartY:Float = 0;
	static var dragWinX:Float = 0;
	static var dragWinY:Float = 0;
	static var lastTitleTap:Float = 0;

	/** A finger that started on the chrome moved (TouchOverlay calls this). */
	public static function handleTouchMove(px:Float, py:Float)
	{
		if (!dragging || instance == null || userFullscreen) return;
		var s:Float = deskScale;
		var nx:Float = dragWinX + (px - dragStartX) / s;
		var ny:Float = dragWinY + (py - dragStartY) / s;
		// keep the title bar reachable
		nx = Math.max(-instance._w + 80, Math.min(desktopWidth - 80, nx));
		ny = Math.max(TITLE_HEIGHT, Math.min(desktopHeight - TASKBAR_HEIGHT, ny));
		if (Math.abs(nx - instance._x) >= 0.5 || Math.abs(ny - instance._y) >= 0.5)
		{
			lastTitleTap = 0; // a drag is not half of a double tap
			instance.move(Math.round(nx), Math.round(ny));
		}
	}

	/** The finger that started on the chrome was lifted. */
	public static function handleTouchEnd()
	{
		dragging = false;
	}

	/** True if a touch at this point lands on chrome that eats it (used to keep it away from the game). */
	public static function isModal():Bool
		return currentDialog() != null || (instance != null && instance._minimized);

	static function playClick()
	{
		try
		{
			var snd = Paths.sound('windowsClick');
			if (snd != null) FlxG.sound.play(snd, 0.6);
		}
		catch (e:Dynamic) {}
	}

	public static function setUserFullscreen(value:Bool)
	{
		if (userFullscreen == value) return;
		userFullscreen = value;
		desktopDirty = true;
		restoreTabTimer = value ? 2.5 : 0;
		ClientPrefs.data.vwFullscreen = value;
		ClientPrefs.saveSettings();
		instance.relayout(true);
		instance.onFullscreen.dispatch();
		if (Std.isOfType(FlxG.state, states.CustomState))
			cast(FlxG.state, states.CustomState).callOnHScript('onFullscreen', [value]);
	}

	// ---------------- close dialog -----------------

	static var dialogShape:Shape;
	static var dialogTexts:Array<TextField> = [];

	// ---------------- dialogs (close question, alerts, wallpaper) -----------------

	static var wallpaperDialogOpen:Bool = false;

	/** what is on screen right now: [title, message], buttons. null = no dialog */
	static function currentDialog():{title:String, text:String, buttons:Array<String>}
	{
		if (closeDialogOpen)
			return {title: 'VS Sonic', text: '¿Quieres cerrar VS Sonic?', buttons: ['Cerrar', 'Cancelar']};
		if (wallpaperDialogOpen)
		{
			var perm = PhoneWallpaper.canRead() ? '' : PhoneWallpaper.permissionName();
			var text = 'El escritorio puede usar el fondo de pantalla de tu teléfono.';
			if (perm != '')
				text += ' Para leerlo, Android pide el permiso ' + perm + ' (solo una vez). Si prefieres no darlo, elige una imagen de tu galería (no pide permisos).';
			text += ' Puedes cambiarlo cuando quieras con el botón de Inicio de la barra de tareas.';
			return {title: 'Fondo de pantalla', text: text, buttons: [perm != '' ? 'Dar permiso' : 'Usar mi fondo', 'Elegir imagen', 'Usar el de Windows']};
		}
		if (alertQueue.length > 0)
			return {title: alertQueue[0][0], text: alertQueue[0][1], buttons: ['OK']};
		return null;
	}

	static function dialogButtonPressed(i:Int)
	{
		if (closeDialogOpen)
		{
			if (i == 0) closeGame();
			else hideCloseDialog();
			return;
		}
		if (wallpaperDialogOpen)
		{
			wallpaperDialogOpen = false;
			drawDialogs();
			switch (i)
			{
				case 0:
					if (PhoneWallpaper.canRead())
					{
						setWallpaperChoice('real');
						if (!useRealWallpaper(true)) wallpaperReadFailed();
					}
					else
					{
						// the permission page opens; when the player comes back the wallpaper is read
						waitingForPermission = true;
						permissionCheckTimer = 0;
						PhoneWallpaper.requestAccess();
					}
				case 1:
					waitingForPicker = true;
					PhoneWallpaper.pickPicture();
				default:
					setWallpaperChoice('windows');
					clearPhoneWallpaper();
			}
			return;
		}
		if (alertQueue.length > 0)
		{
			alertQueue.shift();
			drawDialogs();
		}
	}

	static function dialogRect(dlg:{title:String, text:String, buttons:Array<String>}):Rectangle
	{
		var s = deskScale;
		var stage = Lib.current.stage;
		var w:Float = (dlg.buttons.length > 2 ? 560 : 400) * s;
		var lines:Float = Math.max(1, Math.ceil(dlg.text.length / (dlg.buttons.length > 2 ? 62 : 44)));
		var h:Float = (96 + lines * 20) * s;
		return new Rectangle((stage.stageWidth - w) / 2, (stage.stageHeight - h) / 2, w, h);
	}

	static function dialogButtonRect(dlg:{title:String, text:String, buttons:Array<String>}, d:Rectangle, i:Int):Rectangle
	{
		var s = deskScale;
		var n:Int = dlg.buttons.length;
		var gap:Float = 10 * s;
		var bh:Float = 32 * s;
		var by:Float = d.y + d.height - 46 * s;
		if (n == 1)
		{
			var bw1:Float = 110 * s;
			return new Rectangle(d.x + d.width - 12 * s - bw1, by, bw1, bh);
		}
		var bw:Float = (d.width - 24 * s - gap * (n - 1)) / n;
		return new Rectangle(d.x + 12 * s + i * (bw + gap), by, bw, bh);
	}

	public static function showCloseDialog()
	{
		if (closeDialogOpen) return;
		closeDialogOpen = true;
		playClick();
		drawDialogs();
		instance._layoutDirty = true;
		// pause the game while the question is up
		if (FlxG.game != null) FlxG.game.onFocusLost(null);
	}

	static function hideCloseDialog()
	{
		closeDialogOpen = false;
		drawDialogs();
		instance._layoutDirty = true;
		if (FlxG.game != null && !instance._minimized) FlxG.game.onFocus(null);
	}

	static function closeGame()
	{
		instance.onClose.dispatch();
		try
		{
			var snd = Paths.sound('windowsShutdown');
			if (snd != null) FlxG.sound.play(snd, 1);
		}
		catch (e:Dynamic) {}
		haxe.Timer.delay(function() lime.system.System.exit(0), 900);
	}

	/** Windows style message box (scripts can call `window.alert`). */
	public function alert(?message:String, ?title:String)
	{
		alertQueue.push([title == null ? _title : title, message == null ? '' : message]);
		drawDialogs();
		try
		{
			var snd = Paths.sound('warning');
			if (snd != null) FlxG.sound.play(snd, 0.8);
		}
		catch (e:Dynamic) {}
	}

	static function drawDialogs()
	{
		if (dialogShape == null)
		{
			dialogShape = new Shape();
			dialogLayer.addChild(dialogShape);
		}
		var g = dialogShape.graphics;
		g.clear();
		for (t in dialogTexts) t.visible = false;

		var dlg = currentDialog();
		if (dlg == null) return;
		// make sure the dialogs are above the touch controls
		if (root != null) root.addChild(dialogLayer);

		while (dialogTexts.length < 2 + dlg.buttons.length)
		{
			var t = makeText(0xFFFFFF, 14, false);
			t.wordWrap = true;
			dialogTexts.push(t);
			dialogLayer.addChild(t);
		}

		var s = deskScale;
		var stage = Lib.current.stage;
		g.beginFill(0x000000, 0.35);
		g.drawRect(0, 0, stage.stageWidth, stage.stageHeight);
		g.endFill();

		var d = dialogRect(dlg);
		g.beginFill(0x2B2B2B);
		g.lineStyle(Math.max(1, s), 0x454545);
		g.drawRoundRect(d.x, d.y, d.width, d.height, 14 * s, 14 * s);
		g.lineStyle();
		g.endFill();
		g.beginFill(0x202020);
		g.drawRect(d.x + Math.max(1, s), d.y + d.height - 60 * s, d.width - Math.max(1, s) * 2, 60 * s - Math.max(1, s));
		g.endFill();

		var t0 = dialogTexts[0];
		t0.visible = true;
		setTextSize(t0, 12 * s);
		t0.text = dlg.title;
		t0.x = d.x + 14 * s;
		t0.y = d.y + 8 * s;
		t0.width = d.width - 28 * s;
		t0.height = 22 * s;

		var t1 = dialogTexts[1];
		t1.visible = true;
		setTextSize(t1, 13 * s);
		t1.text = dlg.text;
		t1.x = d.x + 14 * s;
		t1.y = d.y + 34 * s;
		t1.width = d.width - 28 * s;
		t1.height = d.height - 100 * s;

		for (i in 0...dlg.buttons.length)
		{
			var b = dialogButtonRect(dlg, d, i);
			var main:Bool = i == 0;
			g.beginFill(main ? 0x4CC2FF : 0x3A3A3A);
			g.drawRoundRect(b.x, b.y, b.width, b.height, 8 * s, 8 * s);
			g.endFill();
			var bt = dialogTexts[2 + i];
			bt.visible = true;
			var fmt = bt.defaultTextFormat;
			fmt.align = TextFormatAlign.CENTER;
			fmt.color = main ? 0x000000 : 0xFFFFFF;
			bt.defaultTextFormat = fmt;
			setTextSize(bt, 13 * s);
			bt.text = dlg.buttons[i];
			bt.x = b.x;
			bt.width = b.width;
			bt.height = b.height;
			bt.y = b.y + (b.height - bt.textHeight) / 2 - 2 * s;
		}
	}

	// =====================================================================
	// The phone's wallpaper on the desktop
	// =====================================================================

	static var phoneWallpaper:BitmapData;
	static var waitingForPermission:Bool = false;
	static var waitingForPicker:Bool = false;
	static var permissionCheckTimer:Float = 0;

	/**
	 * Called once when the desktop is built, before the game starts (the settings are not loaded yet):
	 * shows the phone wallpaper right away if the game can read it, or the last copy it made.
	 */
	static function loadPhoneWallpaper()
	{
		if (!PhoneWallpaper.supported) return;
		// read it again every launch (the player may have changed it)
		if (PhoneWallpaper.canRead() && useRealWallpaper(false)) return;
		if (loadWallpaperFile(PhoneWallpaper.PICKED_FILE)) return;
		loadWallpaperFile(PhoneWallpaper.REAL_FILE);
	}

	static var wallpaperChoiceApplied:Bool = false;

	/** Once the settings are loaded: follows the player's choice, or asks the first time. */
	static function applyWallpaperChoice()
	{
		if (!PhoneWallpaper.supported || wallpaperChoiceApplied) return;
		wallpaperChoiceApplied = true;
		var choice:String = ClientPrefs.data.phoneWallpaper;
		switch (choice)
		{
			case 'windows':
				clearPhoneWallpaper();
			case 'picture':
				if (!loadWallpaperFile(PhoneWallpaper.PICKED_FILE)) showWallpaperDialog();
			case 'real':
				// the permission was given before: never ask again (the Start button opens the choice)
				if (phoneWallpaper == null && PhoneWallpaper.canRead()) useRealWallpaper(false);
				if (phoneWallpaper == null) loadWallpaperFile(PhoneWallpaper.REAL_FILE);
			default: // 'ask'
				if (PhoneWallpaper.canRead())
				{
					// already allowed (for example in the phone settings): nothing to ask
					setWallpaperChoice('real');
					if (phoneWallpaper == null) useRealWallpaper(false);
					return;
				}
				showWallpaperDialog();
		}
	}

	/** The permission is there but Android gave no picture (a live wallpaper, for example). */
	static function wallpaperReadFailed()
	{
		var err:String = PhoneWallpaper.lastError();
		#if sys
		try
		{
			if (!sys.FileSystem.exists('logs')) sys.FileSystem.createDirectory('logs');
			sys.io.File.saveContent('logs/fondo_error.txt', err);
		}
		catch (e:Dynamic) {}
		#end
		instance.alert('No pude leer tu fondo de pantalla (si es un fondo animado, Android no lo da). '
			+ 'Toca el botón de Inicio de la barra de tareas y elige "Elegir imagen" para usar una foto.', 'Fondo de pantalla');
	}

	static function clearPhoneWallpaper()
	{
		phoneWallpaper = null;
		desktopDirty = true;
		if (instance != null) instance._layoutDirty = true;
	}

	static function useRealWallpaper(save:Bool):Bool
	{
		if (!PhoneWallpaper.saveReal()) return false;
		if (!loadWallpaperFile(PhoneWallpaper.REAL_FILE)) return false;
		if (save) setWallpaperChoice('real');
		return true;
	}

	static function loadWallpaperFile(file:String):Bool
	{
		#if sys
		try
		{
			var p = PhoneWallpaper.path(file);
			if (!sys.FileSystem.exists(p)) return false;
			var bmp = BitmapData.fromFile(p);
			if (bmp == null) return false;
			if (phoneWallpaper != null && phoneWallpaper != bmp) phoneWallpaper.dispose();
			phoneWallpaper = bmp;
			desktopDirty = true;
			if (instance != null) instance._layoutDirty = true;
			return true;
		}
		catch (e:Dynamic)
		{
			trace('wallpaper: $e');
		}
		#end
		return false;
	}

	static function setWallpaperChoice(choice:String)
	{
		ClientPrefs.data.phoneWallpaper = choice;
		try ClientPrefs.saveSettings() catch (e:Dynamic) {}
	}

	public static function showWallpaperDialog()
	{
		if (!PhoneWallpaper.supported || wallpaperDialogOpen) return;
		wallpaperDialogOpen = true;
		drawDialogs();
		if (instance != null) instance._layoutDirty = true;
	}

	/** every frame: comes back from the permission page / the gallery */
	static function updateWallpaperRequests(elapsed:Float)
	{
		if (waitingForPicker)
		{
			var st = PhoneWallpaper.pickStatus();
			if (st == 2)
			{
				waitingForPicker = false;
				if (loadWallpaperFile(PhoneWallpaper.PICKED_FILE)) setWallpaperChoice('picture');
			}
			else if (st != 1)
				waitingForPicker = false; // cancelled: everything stays as it was
		}
		if (waitingForPermission)
		{
			permissionCheckTimer += elapsed;
			if (permissionCheckTimer >= 1)
			{
				permissionCheckTimer = 0;
				if (PhoneWallpaper.canRead())
				{
					// the permission is given: remember it, it is not asked again
					waitingForPermission = false;
					setWallpaperChoice('real');
					if (!useRealWallpaper(true)) wallpaperReadFailed();
				}
			}
		}
	}

	// =====================================================================
	// "Hacker" effects (the PC version does these to your real Windows)
	// =====================================================================

	/** "Hide Taskbar" event (only if the Taskbar Hiding option is on). */
	public static function hideTaskbar()
	{
		desktopDirty = true;
		if (ClientPrefs.data.windowClosing == false) return;
		taskbarHidden = true;
		if (instance != null) instance._layoutDirty = true;
	}

	public static function restoreTaskbar()
	{
		desktopDirty = true;
		taskbarHidden = false;
		if (instance != null) instance._layoutDirty = true;
	}

	/** "Close Windows" event: everything on the desktop disappears except the game. */
	public static function hideWindows()
	{
		desktopDirty = true;
		windowsClosed = true;
		if (instance != null) instance._layoutDirty = true;
	}

	public static function restoreWindows()
	{
		desktopDirty = true;
		windowsClosed = false;
		if (instance != null) instance._layoutDirty = true;
	}

	/**
	 * Makes one colour of the game see-through (Trinity uses 0x131313), so the desktop shows behind it.
	 * Same idea as `SetLayeredWindowAttributes(LWA_COLORKEY)` on Windows.
	 */
	public static function setTransparentColor(color:Int)
	{
		if (windowContainer == null) return;
		if (keyShader == null)
		{
			keyShader = new ColorKeyShader();
			keyFilter = new ShaderFilter(keyShader);
		}
		transparentKey = color;
		keyShader.data.keyColor.value = [((color >> 16) & 0xFF) / 255, ((color >> 8) & 0xFF) / 255, (color & 0xFF) / 255];
		keyShader.data.threshold.value = [0.02];
		windowContainer.filters = [keyFilter];
	}

	public static function clearTransparency()
	{
		transparentKey = null;
		if (windowContainer != null) windowContainer.filters = null;
	}

	public static function setWallpaper(path:String)
	{
		desktopDirty = true;
		var bmp:BitmapData = null;
		try
		{
			#if sys
			if (sys.FileSystem.exists(path)) bmp = BitmapData.fromFile(path);
			#end
			if (bmp == null)
			{
				var g = Paths.image(path);
				if (g != null) bmp = g.bitmap;
			}
		}
		catch (e:Dynamic) {}
		customWallpaper = bmp;
		if (instance != null) instance._layoutDirty = true;
	}

	public static function resetWallpaper()
	{
		desktopDirty = true;
		customWallpaper = null;
		if (instance != null) instance._layoutDirty = true;
	}

	/** Puts everything back (called when leaving a song). */
	public static function resetEffects()
	{
		restoreTaskbar();
		restoreWindows();
		clearTransparency();
		if (instance != null)
		{
			instance._opacity = 1;
			instance._visible = true;
			instance._layoutDirty = true;
		}
	}

	// =====================================================================
	// Script facing API (same names as lime.ui.Window)
	// =====================================================================

	public function move(x:Float, y:Float)
	{
		_x = x;
		_y = y;
		relayout();
		onMove.dispatch(x, y);
	}

	public function resize(width:Int, height:Int)
	{
		if (width < 1) width = 1;
		if (height < 1) height = 1;
		if (width == _w && height == _h) return;
		_w = width;
		_h = height;
		_maximized = false;
		relayout();
		onResize.dispatch(width, height);
	}

	/** `FlxG.resizeGame` from scripts: the game always follows the window here. */
	public function resizeGame(?width:Int, ?height:Int)
	{
		relayout(true);
	}

	public function focus() {}

	public function close()
	{
		showCloseDialog();
	}

	public function setIcon(?image:Dynamic) {}

	public function warpMouse(x:Int, y:Int) {}

	public function readPixels(?rect:Dynamic):Dynamic
		return null;

	// --- getters / setters ---
	function get_x():Float
		return _x;

	function set_x(v:Float):Float
	{
		if (Math.isNaN(v)) return _x;
		_x = v;
		relayout();
		return v;
	}

	function get_y():Float
		return _y;

	function set_y(v:Float):Float
	{
		if (Math.isNaN(v)) return _y;
		_y = v;
		relayout();
		return v;
	}

	function get_width():Int
		return _w;

	function set_width(v:Int):Int
	{
		resize(v, _h);
		return _w;
	}

	function get_height():Int
		return _h;

	function set_height(v:Int):Int
	{
		resize(_w, v);
		return _h;
	}

	function get_title():String
		return _title;

	function set_title(v:String):String
	{
		_title = v == null ? '' : v;
		_layoutDirty = true;
		return _title;
	}

	function get_opacity():Float
		return _opacity;

	function set_opacity(v:Float):Float
	{
		_opacity = Math.max(0, Math.min(1, v));
		if (windowContainer != null) windowContainer.alpha = _opacity;
		return _opacity;
	}

	function get_visible():Bool
		return _visible;

	function set_visible(v:Bool):Bool
	{
		_visible = v;
		if (windowContainer != null) windowContainer.visible = _visible && !_minimized;
		_layoutDirty = true;
		return v;
	}

	function get_borderless():Bool
		return _borderless;

	function set_borderless(v:Bool):Bool
	{
		_borderless = v;
		_layoutDirty = true;
		return v;
	}

	function get_minimized():Bool
		return _minimized;

	function set_minimized(v:Bool):Bool
	{
		if (_minimized == v) return v;
		_minimized = v;
		desktopDirty = true;
		_layoutDirty = true;
		if (windowContainer != null) windowContainer.visible = _visible && !_minimized;
		if (FlxG.game != null)
		{
			if (v)
			{
				FlxG.game.onFocusLost(null);
				onMinimize.dispatch();
				onFocusOut.dispatch();
			}
			else
			{
				FlxG.game.onFocus(null);
				onRestore.dispatch();
				onFocusIn.dispatch();
			}
		}
		return v;
	}

	function get_maximized():Bool
		return _maximized;

	function set_maximized(v:Bool):Bool
	{
		if (v && !_maximized)
		{
			_maximized = true;
			_x = 0;
			_y = TITLE_HEIGHT;
			_w = desktopWidth;
			_h = desktopHeight - TITLE_HEIGHT - TASKBAR_HEIGHT;
			relayout();
		}
		else
			_maximized = v;
		return v;
	}

	function get_fullscreen():Bool
		return userFullscreen;

	// scripts can't take the player out of (or into) fullscreen: that is the player's choice on a phone
	function set_fullscreen(v:Bool):Bool
		return userFullscreen;

	function set_resizable(v:Bool):Bool
		return resizable = v;

	function get_focused():Bool
		return !_minimized;

	function get_frameRate():Float
		return Lib.current.stage.frameRate;

	function set_frameRate(v:Float):Float
		return Lib.current.stage.frameRate = v;

	function get_context():Dynamic
		return Lib.application.window.context;

	function get_application():Dynamic
		return Lib.application;

	public function toString():String
		return '[VirtualWindow $_title ${_w}x${_h} @ ${_x},${_y}]';
}

/**
 * `window.display` for the scripts: a fake monitor.
 */
class VirtualDisplay
{
	public var bounds(default, null):Rectangle = new Rectangle(0, 0, 1600, 900);
	public var safeArea(default, null):Rectangle = new Rectangle(0, 0, 1600, 900);
	public var currentMode(default, null):VirtualDisplayMode = new VirtualDisplayMode();
	public var supportedModes(get, never):Array<VirtualDisplayMode>;
	public var dpi:Float = 96;
	public var id:Int = 0;
	public var name:String = 'VS Sonic Virtual Display';

	public function new() {}

	public function update(w:Int, h:Int)
	{
		bounds.setTo(0, 0, w, h);
		safeArea.setTo(0, 0, w, h);
		currentMode.width = w;
		currentMode.height = h;
	}

	function get_supportedModes():Array<VirtualDisplayMode>
		return [currentMode];
}

class VirtualDisplayMode
{
	public var width:Int = 1600;
	public var height:Int = 900;
	public var refreshRate:Int = 60;
	public var pixelFormat:Int = 0;

	public function new() {}
}

/**
 * `Lib.current.stage` for the scripts. Only the things the mod reads/tweens.
 */
class VirtualStage
{
	public var window(default, null):VirtualWindow;
	public var stageWidth(get, set):Int;
	public var stageHeight(get, set):Int;
	public var fullScreenWidth(get, never):Int;
	public var fullScreenHeight(get, never):Int;
	public var frameRate(get, set):Float;
	public var color(get, set):Int;

	public function new(win:VirtualWindow)
	{
		window = win;
	}

	function get_stageWidth():Int
		return window.width;

	// on PC tweening stageWidth only "helps" the window resize, the window itself does the job here
	function set_stageWidth(v:Int):Int
		return window.width;

	function get_stageHeight():Int
		return window.height;

	function set_stageHeight(v:Int):Int
		return window.height;

	function get_fullScreenWidth():Int
		return VirtualWindow.desktopWidth;

	function get_fullScreenHeight():Int
		return VirtualWindow.desktopHeight;

	function get_frameRate():Float
		return Lib.current.stage.frameRate;

	function set_frameRate(v:Float):Float
		return Lib.current.stage.frameRate = v;

	function get_color():Int
		return Lib.current.stage.color;

	function set_color(v:Int):Int
		return Lib.current.stage.color = v;

	public function addEventListener(type:String, listener:Dynamic->Void, useCapture:Bool = false, priority:Int = 0, useWeakReference:Bool = false)
		Lib.current.stage.addEventListener(type, listener, useCapture, priority, useWeakReference);

	public function removeEventListener(type:String, listener:Dynamic->Void, useCapture:Bool = false)
		Lib.current.stage.removeEventListener(type, listener, useCapture);
}

/**
 * Color key: pixels close to `keyColor` become fully transparent.
 */
class ColorKeyShader extends openfl.display.GraphicsShader
{
	@:glFragmentSource('
		#pragma header

		uniform vec3 keyColor;
		uniform float threshold;

		void main(void)
		{
			#pragma body

			vec4 c = gl_FragColor;
			vec3 rgb = c.a > 0.0 ? c.rgb / c.a : c.rgb;
			vec3 d = abs(rgb - keyColor);
			if (max(d.r, max(d.g, d.b)) <= threshold)
				gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
		}
	')
	public function new()
	{
		super();
	}
}

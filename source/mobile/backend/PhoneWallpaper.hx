package mobile.backend;

import haxe.io.Path;
#if android
import lime.system.JNI;
#end

/**
 * VS Sonic mobile port: the phone's own wallpaper for the simulated Windows desktop.
 *
 * The Java side is project/vswallpaper (org.haxe.extension.VSWallpaper).
 * Reading the real wallpaper needs a permission that depends on the Android version:
 *    Android 8.0 and older:  nothing
 *    Android 8.1 - 12:       "Photos and media" (a normal permission prompt)
 *    Android 13 and newer:   "All files access" (a switch in the phone settings)
 * The player can also just pick a picture from the gallery instead, which needs no permission.
 *
 * ClientPrefs.data.phoneWallpaper: 'ask' (not decided yet), 'real', 'picture' or 'windows'.
 */
class PhoneWallpaper
{
	public static inline var REAL_FILE:String = 'wallpaper.jpg';
	public static inline var PICKED_FILE:String = 'wallpaper_picked.jpg';
	static inline var MAX_SIZE:Int = 1920;
	static inline var JAVA_CLASS:String = 'org/haxe/extension/VSWallpaper';

	#if android
	static var _canRead:Dynamic;
	static var _save:Dynamic;
	static var _request:Dynamic;
	static var _pick:Dynamic;
	static var _status:Dynamic;
	static var _sdk:Dynamic;
	static var _err:Dynamic;

	static function jni(name:String, sig:String):Dynamic
	{
		try
		{
			return JNI.createStaticMethod(JAVA_CLASS, name, sig);
		}
		catch (e:Dynamic)
		{
			trace('PhoneWallpaper: no $name ($e)');
			return null;
		}
	}
	#end

	public static var supported(get, never):Bool;

	static function get_supported():Bool
	{
		#if (android || VW_MOUSE_TOUCH)
		return true;
		#else
		return false;
		#end
	}

	public static function path(file:String):String
	{
		#if sys
		return Path.join([SUtil.getStorageDirectory(), file]);
		#else
		return file;
		#end
	}

	public static function sdkVersion():Int
	{
		#if VW_MOUSE_TOUCH return 35; #end
		#if android
		if (_sdk == null) _sdk = jni('sdkVersion', '()I');
		try
		{
			if (_sdk != null) return _sdk();
		}
		catch (e:Dynamic) {}
		#end
		return 0;
	}

	/** true when the game is allowed to read the real wallpaper right now */
	public static function canRead():Bool
	{
		#if android
		if (_canRead == null) _canRead = jni('canReadWallpaper', '()Z');
		try
		{
			if (_canRead != null) return _canRead() == true;
		}
		catch (e:Dynamic) {}
		#end
		return false;
	}

	/** Saves the real wallpaper to REAL_FILE. */
	public static function saveReal():Bool
	{
		#if android
		if (_save == null) _save = jni('saveWallpaper', '(Ljava/lang/String;I)Z');
		try
		{
			if (_save != null) return _save(path(REAL_FILE), MAX_SIZE) == true;
		}
		catch (e:Dynamic) {}
		#end
		return false;
	}

	/** Opens the permission prompt / settings page that lets the game read the wallpaper. */
	public static function requestAccess()
	{
		#if android
		if (_request == null) _request = jni('requestAccess', '()V');
		try
		{
			if (_request != null) _request();
		}
		catch (e:Dynamic) {}
		#end
	}

	/** Opens the gallery picker. Check pickStatus() every frame afterwards. */
	public static function pickPicture()
	{
		#if android
		if (_pick == null) _pick = jni('pickImage', '(Ljava/lang/String;I)V');
		try
		{
			if (_pick != null) _pick(path(PICKED_FILE), MAX_SIZE);
		}
		catch (e:Dynamic) {}
		#end
	}

	/** 0 = nothing, 1 = picker open, 2 = picture saved, 3 = cancelled / failed */
	public static function pickStatus():Int
	{
		#if android
		if (_status == null) _status = jni('pickStatus', '()I');
		try
		{
			if (_status != null) return _status();
		}
		catch (e:Dynamic) {}
		#end
		return 3;
	}

	/** Why the last read failed (for logs/fondo_error.txt). */
	public static function lastError():String
	{
		#if android
		if (_err == null) _err = jni('lastError', '()Ljava/lang/String;');
		try
		{
			if (_err != null) return Std.string(_err());
		}
		catch (e:Dynamic) {}
		#end
		return '';
	}

	/** Name of the setting the player has to turn on, for the message on screen. */
	public static function permissionName():String
	{
		var sdk = sdkVersion();
		if (sdk >= 33) return '"Acceso a todos los archivos"';
		if (sdk >= 27) return '"Fotos y multimedia"';
		return '';
	}
}

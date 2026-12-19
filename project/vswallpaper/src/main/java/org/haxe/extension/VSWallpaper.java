package org.haxe.extension;

import android.Manifest;
import android.app.WallpaperManager;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.drawable.BitmapDrawable;
import android.graphics.drawable.Drawable;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.MediaStore;
import android.provider.Settings;
import android.util.Log;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;

/**
 * VS Sonic mobile port: the simulated Windows desktop uses the phone's own wallpaper.
 *
 *  - Android 8.0 and older: the wallpaper can be read freely.
 *  - Android 8.1 - 12: it needs the normal "Photos and media" (storage) permission.
 *  - Android 13 and newer: only apps with "All files access" get the real wallpaper
 *    (everyone else gets the stock one), so the player can also just pick a picture instead,
 *    which needs no permission at all.
 *
 * Everything is saved as a JPEG file that the game loads with BitmapData.fromFile().
 */
public class VSWallpaper extends Extension
{
	static final String TAG = "VSWallpaper";
	static final int PICK_REQUEST = 0x5157;
	static final int PERMISSION_REQUEST = 0x5158;

	static String pickTarget = null;
	static int pickMax = 1920;
	/** 0 = nothing, 1 = picker open, 2 = picture saved, 3 = cancelled / failed */
	static volatile int pickState = 0;
	static String lastError = "";

	public static String lastError()
	{
		return lastError == null ? "" : lastError;
	}

	public static int sdkVersion()
	{
		return Build.VERSION.SDK_INT;
	}

	/** true when reading the wallpaper gives the REAL one (not an error / the stock picture) */
	public static boolean canReadWallpaper()
	{
		try
		{
			int sdk = Build.VERSION.SDK_INT;
			if (sdk >= 30 && Environment.isExternalStorageManager())
				return true;
			if (sdk >= 33)
				return false;
			if (sdk >= 27)
				return mainContext.checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED;
			return true;
		}
		catch (Throwable e)
		{
			Log.e(TAG, "canReadWallpaper: " + e);
			return false;
		}
	}

	/** Saves the current home screen wallpaper to `path` (JPEG). */
	public static boolean saveWallpaper(String path, int maxSize)
	{
		lastError = "";
		if (!canReadWallpaper())
		{
			lastError = "no permission (sdk " + Build.VERSION.SDK_INT + ")";
			return false;
		}
		WallpaperManager wm = WallpaperManager.getInstance(mainContext);
		// 1) the wallpaper file itself (best quality)
		try
		{
			if (Build.VERSION.SDK_INT >= 24)
			{
				android.os.ParcelFileDescriptor pfd = wm.getWallpaperFile(WallpaperManager.FLAG_SYSTEM);
				if (pfd != null)
				{
					Bitmap bmp = BitmapFactory.decodeFileDescriptor(pfd.getFileDescriptor());
					pfd.close();
					if (bmp != null && writeScaled(bmp, path, maxSize))
						return true;
				}
			}
		}
		catch (Throwable e)
		{
			lastError += "file: " + e + "\n";
		}
		// 2) the picture Android draws (also works for some live wallpapers' preview)
		try
		{
			Drawable d = wm.getDrawable();
			if (d == null)
				d = wm.peekDrawable();
			if (d != null)
			{
				Bitmap bmp = drawableToBitmap(d);
				if (bmp != null && writeScaled(bmp, path, maxSize))
					return true;
			}
			lastError += "drawable: none\n";
		}
		catch (Throwable e)
		{
			lastError += "drawable: " + e + "\n";
		}
		Log.e(TAG, "saveWallpaper failed: " + lastError);
		return false;
	}

	/** Asks for the smallest permission that lets the game read the wallpaper on this Android version. */
	public static void requestAccess()
	{
		mainActivity.runOnUiThread(new Runnable() {
			public void run()
			{
				try
				{
					int sdk = Build.VERSION.SDK_INT;
					if (sdk >= 33)
					{
						Intent i = new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION);
						i.setData(Uri.parse("package:" + mainContext.getPackageName()));
						try
						{
							mainActivity.startActivity(i);
						}
						catch (Throwable e)
						{
							mainActivity.startActivity(new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION));
						}
					}
					else if (sdk >= 27)
						mainActivity.requestPermissions(new String[] {Manifest.permission.READ_EXTERNAL_STORAGE}, PERMISSION_REQUEST);
				}
				catch (Throwable e)
				{
					Log.e(TAG, "requestAccess: " + e);
				}
			}
		});
	}

	/** Opens the system picture picker (no permission needed). Poll pickStatus() afterwards. */
	public static void pickImage(String path, int maxSize)
	{
		pickTarget = path;
		pickMax = maxSize;
		pickState = 1;
		mainActivity.runOnUiThread(new Runnable() {
			public void run()
			{
				try
				{
					Intent i;
					if (Build.VERSION.SDK_INT >= 33)
						i = new Intent(MediaStore.ACTION_PICK_IMAGES);
					else
					{
						i = new Intent(Intent.ACTION_GET_CONTENT);
						i.addCategory(Intent.CATEGORY_OPENABLE);
					}
					i.setType("image/*");
					mainActivity.startActivityForResult(i, PICK_REQUEST);
				}
				catch (Throwable e)
				{
					Log.e(TAG, "pickImage: " + e);
					pickState = 3;
				}
			}
		});
	}

	public static int pickStatus()
	{
		return pickState;
	}

	@Override
	public boolean onActivityResult(int requestCode, int resultCode, Intent data)
	{
		if (requestCode != PICK_REQUEST)
			return true;
		if (resultCode != android.app.Activity.RESULT_OK || data == null || data.getData() == null || pickTarget == null)
		{
			pickState = 3;
			return false;
		}
		try
		{
			InputStream in = mainContext.getContentResolver().openInputStream(data.getData());
			BitmapFactory.Options o = new BitmapFactory.Options();
			o.inPreferredConfig = Bitmap.Config.ARGB_8888;
			Bitmap bmp = BitmapFactory.decodeStream(in, null, o);
			in.close();
			pickState = (bmp != null && writeScaled(bmp, pickTarget, pickMax)) ? 2 : 3;
		}
		catch (Throwable e)
		{
			Log.e(TAG, "pick result: " + e);
			pickState = 3;
		}
		return false;
	}

	static Bitmap drawableToBitmap(Drawable d)
	{
		if (d instanceof BitmapDrawable && ((BitmapDrawable) d).getBitmap() != null)
			return ((BitmapDrawable) d).getBitmap();
		int w = Math.max(1, d.getIntrinsicWidth());
		int h = Math.max(1, d.getIntrinsicHeight());
		if (w <= 1 || h <= 1)
		{
			w = 1080;
			h = 1920;
		}
		Bitmap bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
		Canvas c = new Canvas(bmp);
		d.setBounds(0, 0, w, h);
		d.draw(c);
		return bmp;
	}

	/** Scales the picture down so its longest side is at most maxSize, then saves it as JPEG. */
	static boolean writeScaled(Bitmap bmp, String path, int maxSize)
	{
		try
		{
			int w = bmp.getWidth();
			int h = bmp.getHeight();
			float s = Math.min(1f, (float) maxSize / Math.max(w, h));
			Bitmap out = bmp;
			if (s < 1f)
				out = Bitmap.createScaledBitmap(bmp, Math.max(1, Math.round(w * s)), Math.max(1, Math.round(h * s)), true);
			File f = new File(path);
			File dir = f.getParentFile();
			if (dir != null && !dir.exists())
				dir.mkdirs();
			FileOutputStream fos = new FileOutputStream(f);
			out.compress(Bitmap.CompressFormat.JPEG, 90, fos);
			fos.flush();
			fos.close();
			return true;
		}
		catch (Throwable e)
		{
			Log.e(TAG, "writeScaled: " + e);
			return false;
		}
	}
}

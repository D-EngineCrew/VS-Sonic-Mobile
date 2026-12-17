package objects;

import flixel.FlxBasic;
import flixel.addons.text.FlxTypeText;
import flixel.group.FlxGroup;
import flixel.text.FlxText.FlxTextBorderStyle;

/**
 * VS Sonic: Maigo's talking box (gallery, music player and computer menus).
 *
 * Dialogue lines: [text, emote animation, voice line (sounds/maigo/...), seconds per letter, seconds to wait at the end, ?font size]
 *     maigo.startDialogue([
 *         ["Hello!", "talk", "hello/0", 0.05, 0.8],
 *         ["Have fun!", "hype", "musicPlayer/6", 0.05, 1.3, 36]
 *     ]);
 */
class MaigoSpeaker extends FlxTypedGroup<FlxBasic>
{
	public static inline var DEFAULT_SIZE:Int = 40;
	public static inline var TEXT_X:Float = 258;
	public static inline var ICON_X:Float = 70;

	public var backing:FlxSprite;
	public var icon:FlxSprite;
	public var text:FlxTypeText;
	public var voiceline:FlxSound;

	public var currentlySpeaking:Bool = false;
	public var currentDialogueArray:Array<Dynamic> = [];
	public var resetTimer:FlxTimer;

	/** sprite that plays the emote animations (the small icon unless the script gives another one) */
	public var emoteOutput:FlxSprite;

	public var onEndReached:Void->Void = null;
	public var onStartDialogue:Array<Dynamic>->Void = null;

	var showingIcon:Bool = true;

	public function new()
	{
		super();

		var h:Float = FlxG.height;

		backing = new FlxSprite(0, h - 190).makeGraphic(1, 1, 0xFF000000);
		backing.scale.set(FlxG.width * 2, 190);
		backing.updateHitbox();
		backing.x = 0;
		backing.y = h - 190;
		backing.alpha = 0.001;
		backing.scrollFactor.set();
		add(backing);

		icon = new FlxSprite(ICON_X, h - 182);
		icon.frames = Paths.getSparrowAtlas('menus/gallery/maigo/talk');
		if (icon.frames != null)
		{
			for (anim in ['talk', 'hype', 'embarrassed', 'eyesClosed'])
				icon.animation.addByPrefix(anim, anim, 15, true);
			icon.animation.play('talk');
		}
		icon.scale.set(2.3, 2.3);
		icon.updateHitbox();
		icon.antialiasing = false;
		icon.alpha = 0.001;
		icon.scrollFactor.set();
		add(icon);

		text = new FlxTypeText(TEXT_X, h - 165, 580, '', DEFAULT_SIZE);
		text.setFormat(Paths.font('sonic-1-hud-font.ttf'), DEFAULT_SIZE, 0xFFFFFFFF, LEFT, FlxTextBorderStyle.SHADOW, 0xFF000000);
		text.shadowOffset.set(2, 3);
		text.scrollFactor.set();
		add(text);

		emoteOutput = icon;
	}

	/** true: small Maigo icon next to the text, false: no icon (the scene shows Maigo herself) */
	public function swapSpeaker(showIcon:Bool)
	{
		showingIcon = showIcon;
		if (!showIcon)
			icon.alpha = 0.001;
		else if (currentlySpeaking)
			icon.alpha = 1;
	}

	public function startDialogue(dialogue:Array<Dynamic>)
	{
		if (dialogue == null || dialogue.length == 0) return;
		currentDialogueArray = dialogue.copy();
		currentlySpeaking = true;
		backing.alpha = 0.5;
		if (showingIcon) icon.alpha = 1;
		nextDialogue();
	}

	public function nextDialogue()
	{
		if (resetTimer != null)
		{
			resetTimer.cancel();
			resetTimer = null;
		}
		stopVoice();

		if (currentDialogueArray == null || currentDialogueArray.length == 0)
		{
			finish();
			return;
		}

		var d:Array<Dynamic> = currentDialogueArray.shift();
		if (onStartDialogue != null)
			onStartDialogue(d);

		var line:String = d.length > 0 && d[0] != null ? Std.string(d[0]) : '';
		var emote:String = d.length > 1 ? d[1] : null;
		var voice:String = d.length > 2 ? d[2] : null;
		var speed:Float = d.length > 3 && d[3] != null ? d[3] : 0.05;
		var wait:Float = d.length > 4 && d[4] != null ? d[4] : 1;
		var size:Int = d.length > 5 && d[5] != null ? Std.int(d[5]) : DEFAULT_SIZE;

		text.size = size;
		text.resetText(line);

		if (emote != null && emoteOutput != null && emoteOutput.animation != null && emoteOutput.animation.exists(emote))
			emoteOutput.animation.play(emote, true);

		var hasVoice:Bool = false;
		if (voice != null && voice.length > 0)
		{
			var snd = Paths.sound('maigo/' + voice);
			if (snd != null)
			{
				voiceline = FlxG.sound.play(snd, 1);
				hasVoice = true;
			}
		}
		text.sounds = hasVoice ? null : [FlxG.sound.load(Paths.sound('dialogueSound'), 0.6)];

		text.start(speed, true, false, null, function()
		{
			resetTimer = new FlxTimer().start(wait, function(_) nextDialogue());
		});
	}

	function finish()
	{
		currentlySpeaking = false;
		backing.alpha = 0.001;
		icon.alpha = 0.001;
		text.resetText('');
		if (onEndReached != null)
		{
			var cb = onEndReached;
			cb();
		}
	}

	function stopVoice()
	{
		if (voiceline != null)
		{
			voiceline.stop();
			voiceline = null;
		}
	}

	override function destroy()
	{
		if (resetTimer != null) resetTimer.cancel();
		stopVoice();
		onEndReached = null;
		onStartDialogue = null;
		super.destroy();
	}
}

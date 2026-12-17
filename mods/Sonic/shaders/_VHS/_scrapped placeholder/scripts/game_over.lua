dead = false

directory = ''
directorySound = ''
function onUpdate()

	if getProperty('health') < 0.01 and not practice and not dead then

		setTextString('playTxt', 'STOP')
		setProperty('health', 2)
		setProperty('boyfriend.stunned', true)
		setProperty('camGame.visible', false)
		setProperty('camHUD.visible', false)

		makeAnimatedLuaSprite('static',directory..'vintage', 160, 0)
		addAnimationByPrefix('static','static','loop',24,true)
		scaleObject('static', 3, 3)
		setObjectCamera('static', 'other')
		addLuaSprite('static', true)
		luaSpritePlayAnimation('static', 'static', true)

		playSound(directorySound..'tape', 1)
		playSound(directorySound..'tape_loop', 1, 'tapeLoop', true)
		dead = true
	end

	if dead then

		setPropertyFromClass('flixel.FlxG', 'sound.music.time', 1)
		setProperty('vocals.time', 1)
		setProperty('opponentVocals.time', 1)
		setPropertyFromClass('flixel.FlxG', 'sound.music.volume', 0)
		setProperty('vocals.volume', 0)
		setProperty('opponentVocals.volume', 0)

		if keyJustPressed('back') then

			setPropertyFromClass('states.PlayState', 'chartingMode', true)
			exitSong(true)
		end

		if keyJustPressed('pause') then

			restartSong(true)
		end
	end
end
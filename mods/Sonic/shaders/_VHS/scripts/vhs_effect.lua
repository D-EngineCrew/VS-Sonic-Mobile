songMin = 0
songSec = 0
songMilSec = 0
fakeTimerEnabled = false

--feel free to edit these vars

realTime = true --shows your pc's time and date at the bottom right
time = '21:56' --if realTime is off, will show this time at the bottom right
date = '22 Dec. 2025' ----if realTime is off, will show this date at the bottom right
directory = '' --if you put the play/pause icons in a different folder, put the new directory here and end it with a '/'

function onCreatePost()

	if playbackRate > 1 then

		playerMessage = 'FF'
		makeLuaSprite('PLAY', directory..'vhs-fast-forward', 250, 35)
	else
		playerMessage = 'PLAY'
		makeLuaSprite('PLAY', directory..'vhs-play', 315, 35)
	end
	scaleObject('PLAY', 1.2, 1.2)
	setObjectCamera('PLAY', 'other')
	addLuaSprite('PLAY', true)
	--setProperty('PLAY.antialiasing', false)
	setProperty('PLAY.alpha', 1)

	makeLuaSprite('PAUSE', directory..'vhs-pause', 350, 35)
	scaleObject('PAUSE', 1.2, 1.2)
	setObjectCamera('PAUSE', 'other')
	addLuaSprite('PAUSE', true)
	--setProperty('PAUSE.antialiasing', false)
	setProperty('PAUSE.alpha', 0)

	makeLuaText('playTxt', playerMessage, screenWidth, 175, 25)
	setTextSize('playTxt', 55)
	setTextAlignment('playTxt', 'left')
	setTextBorder('playTxt', 0, 'FFFFFF')
	setObjectCamera('playTxt', 'other')
	addLuaText('playTxt')

	makeLuaText('fakeTimeTxt', '0:00:00', screenWidth, -175, 25)
	setTextSize('fakeTimeTxt', 55)
	setTextAlignment('fakeTimeTxt', 'right')
	setTextBorder('fakeTimeTxt', 0, 'FFFFFF')
	setObjectCamera('fakeTimeTxt', 'other')
	addLuaText('fakeTimeTxt')

	makeLuaText('clockTxt', time, screenWidth, -175, 590)
	setTextSize('clockTxt', 55)
	setTextAlignment('clockTxt', 'right')
	setTextBorder('clockTxt', 0, 'FFFFFF')
	setObjectCamera('clockTxt', 'other')
	addLuaText('clockTxt')

	makeLuaText('dateTxt', date, screenWidth, -175, 645)
	setTextSize('dateTxt', 55)
	setTextAlignment('dateTxt', 'right')
	setTextBorder('dateTxt', 0, 'FFFFFF')
	setObjectCamera('dateTxt', 'other')
	addLuaText('dateTxt')

	makeLuaText('fakeScoreTxt', 'Score: 0\nMisses: 0', 800, 100, 675)
	setTextSize('fakeScoreTxt', 40)
	setTextAlignment('fakeScoreTxt', 'left')
	setTextBorder('fakeScoreTxt', 0, 'FFFFFF')
	setObjectCamera('fakeScoreTxt', 'hud')
	addLuaText('fakeScoreTxt')

	makeLuaSprite('border', nil, 0, 0)
	makeGraphic('border',160, screenHeight, '000000')
	setObjectCamera('border', 'other')
	addLuaSprite('border', true)

	makeLuaSprite('border2', nil, screenWidth - 160, 0)
	makeGraphic('border2', 160, screenHeight, '000000')
	setObjectCamera('border2', 'other')
	addLuaSprite('border2', true)

	if not getPropertyFromClass('backend.ClientPrefs', 'data.downScroll') then

		for i = 0,3 do

			setPropertyFromGroup('playerStrums', i, 'y', 30)
			setPropertyFromGroup('opponentStrums', i, 'y', 30)
		end
		setProperty('healthBar.y', 650)
		setProperty('iconP2.y', 570)
		setProperty('iconP1.y', 570)

	elseif getPropertyFromClass('backend.ClientPrefs', 'data.downScroll') then

		for i = 0,3 do

			setPropertyFromGroup('playerStrums', i, 'y', 600)
			setPropertyFromGroup('opponentStrums', i, 'y', 600)
		end
		setProperty('healthBar.y', 60)
		setProperty('iconP2.y', -20)
		setProperty('iconP1.y', -20)
		setProperty('fakeScoreTxt.y', 50)
		setProperty('fakeTimeTxt.y', 645)
		setProperty('clockTxt.y', 80)
		setProperty('dateTxt.y', 25)
	end

	setProperty('timeBar.visible', false)
	setProperty('timeTxt.visible', false)
	setProperty('scoreTxt.visible', false)
end

function onUpdatePost(elapsed)

	setProperty('camHUD.zoom',0.86)

	accuracy = getProperty('ratingPercent') * 10000
	accuracy = (math.floor(accuracy)) / 100
	if getProperty('totalPlayed') < 1 then

		setProperty('fakeScoreTxt.text', 'Score: 0\nMisses: 0')
	else
		setProperty('fakeScoreTxt.text', 'Score: '..score..'\nMisses: '..misses..' ('..accuracy..'%)')
	end
end

function onUpdate()

	if realTime then

		setTextString('clockTxt', os.date('%H:%M'))
		setTextString('dateTxt', os.date('%d %b. %Y'))
	end

	if fakeTimerEnabled then

		songMin = math.floor(math.floor(getPropertyFromClass('flixel.FlxG', 'sound.music.time') / 1000) / 60)
		songSec = math.floor(getPropertyFromClass('flixel.FlxG', 'sound.music.time') / 1000) - (songMin * 60)
		songMilSec = math.floor(getPropertyFromClass('flixel.FlxG', 'sound.music.time') / 10) - ((songSec + songMin * 60) * 100)

		if songSec < 10 then songSec = '0'..songSec end
		if songMilSec < 10 then songMilSec = '0'..songMilSec end
		setTextString('fakeTimeTxt', songMin..':'..songSec..':'..songMilSec)
	end
end

function onPause()

	setTextString('playTxt', 'PAUSE')
	setProperty('PAUSE.alpha', 1)
	setProperty('PLAY.alpha', 0)
end

function onResume()

	setTextString('playTxt', playerMessage)
	setProperty('PLAY.alpha', 1)
	setProperty('PAUSE.alpha', 0)
end

function onStepHit()

	if curStep == 1 then fakeTimerEnabled = true end
end

function onGameOver()

end
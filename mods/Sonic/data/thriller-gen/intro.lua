local allowCountdown = false

function onStartCountdown()
	if not allowCountdown then
	allowCountdown = true
	runTimer('show card', 0.5)
	return Function_Stop;
	end
end

function onCreate()
makeLuaSprite('songNameBG','', 0, 0)
makeGraphic('songNameBG', 1, 1, '100410')
setScrollFactor('songNameBG', 0, 0)
setObjectCamera('songNameBG', 'other')
scaleObject('songNameBG', screenWidth, screenHeight)
setProperty('songNameBG.antialiasing', false)
setProperty('songNameBG.alpha', 0.001)
addLuaSprite('songNameBG', false)


makeLuaText("songNameShow", ""..songName.."", 0, -36, 600)
--[[
	if not downscroll then
		setProperty("songName.y", 600)
	else
		setProperty("songName.y", 80)
	end
]]
	setProperty("songNameShow.size", 50)
	setTextFont('songNameShow', '3dBlast.ttf')
	setObjectCamera('songNameShow', 'other')
	screenCenter('songNameShow')
	setProperty("songNameShow.alpha", 0)
	addLuaText("songNameShow")
	
	setProperty('skipCountdown', true)
	setProperty('camHUD.alpha', 0.0001)
	setProperty('camGame.alpha', 0.0001)
end

function onUpdate()
--[[
	if keyboardJustPressed('P') then
		restartSong()
	end
]]
end

function onTimerCompleted(tag) -- I forgot to put the "tag" oops (- Herox/Arie Temps)
	if tag == 'show card' then
	doTweenAlpha('holy shitBG', 'songNameBG', 1, 0.25, 'quadInOut')
	doTweenAlpha('holy shit', 'songNameShow', 1, 0.25, 'quadInOut')
	playSound('begin', 1)
	runTimer('end card', 2)
	end
	
	if tag == 'end card' then
	doTweenAlpha('holy shitBG', 'songNameBG', 0, 0.25, 'quadInOut')
	doTweenAlpha('holy shit', 'songNameShow', 0, 0.25, 'quadInOut')
	runTimer('start the song for rewrite', 0.5)
	end
	
	if tag == 'start the song for rewrite' then
	startCountdown()
	setProperty('camGame.alpha', 1)
	doTweenAlpha('holy shit2', 'camHUD', 1, 0.25, 'quadInOut')
	end
end
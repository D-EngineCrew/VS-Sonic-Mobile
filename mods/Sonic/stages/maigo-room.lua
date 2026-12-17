local MAIGO_SPOT_X = 99
local MAIGO_SPOT_Y = 173

local ROOM_SIZE = 1.77

local MAIGO_FOOT_X = 111
local MAIGO_FOOT_Y = 304

local CAMERA_SHIFT_X = -230
local CAMERA_SHIFT_Y = 0

local ROOM_W = 256
local ROOM_H = 224

local props = {
	{tag = 'maigoPainting', image = 'menus/gallery/painting', x = 169, y = 71},
	{tag = 'maigoMonitor',  image = 'menus/gallery/monitor',  x = 130, y = 110, anim = 'monitor'},
	{tag = 'maigoDiscman',  image = 'menus/gallery/discman',  x = 162, y = 129},
}

local function setupPixelSprite(tag)
	setProperty(tag..'.antialiasing', false)
	addLuaSprite(tag, false)
end

function onCreate()
	makeAnimatedLuaSprite('maigoRoom', 'menus/gallery/room', 0, 0)
	addAnimationByPrefix('maigoRoom', 'room', 'room', 15, true)
	playAnim('maigoRoom', 'room', true)
	setupPixelSprite('maigoRoom')

	for _, p in ipairs(props) do
		if p.anim then
			makeAnimatedLuaSprite(p.tag, p.image, 0, 0)
			addAnimationByPrefix(p.tag, 'main', p.anim, 15, false)
			playAnim(p.tag, 'main', true)
		else
			makeLuaSprite(p.tag, p.image, 0, 0)
		end
		setupPixelSprite(p.tag)
	end

	runTimer('maigoRoomRefit', 0.6)
end

local roomPlaced = false
local firstPlaceDone = false
local function placeRoom()
	roomPlaced = true

	runHaxeCode([[
		var d = game.dad;
		setVar('maigoFootX', d.x - d.offset.x + d.origin.x * (1 - d.scale.x) + ]] .. MAIGO_FOOT_X .. [[ * d.scale.x);
		setVar('maigoFootY', d.y - d.offset.y + d.origin.y * (1 - d.scale.y) + ]] .. MAIGO_FOOT_Y .. [[ * d.scale.y);
		setVar('maigoScale', d.scale.x);
	]])
	local scale = ROOM_SIZE * getVar('maigoScale')
	local roomX = getVar('maigoFootX') - MAIGO_SPOT_X * scale
	local roomY = getVar('maigoFootY') - MAIGO_SPOT_Y * scale

	local function place(tag, x, y)
		scaleObject(tag, scale, scale)
		setProperty(tag..'.x', roomX + x * scale)
		setProperty(tag..'.y', roomY + y * scale)
	end
	place('maigoRoom', 0, 0)
	for _, p in ipairs(props) do place(p.tag, p.x, p.y) end

	runHaxeCode([[
		game.camGame.setScrollBoundsRect(]] .. roomX .. [[, ]] .. roomY .. [[, ]] .. (ROOM_W * scale) .. [[, ]] .. (ROOM_H * scale) .. [[);
	]])

	if not firstPlaceDone then
		firstPlaceDone = true
		runHaxeCode([[
			game.camGame.targetOffset.set(]] .. CAMERA_SHIFT_X .. [[, ]] .. CAMERA_SHIFT_Y .. [[);
			game.moveCamera(true);
			game.camGame.snapToTarget();
		]])
	end
end

function onCreatePost()
	setProperty('gf.scrollFactor.x', 1)
	setProperty('gf.scrollFactor.y', 1)
end

function onUpdatePost(elapsed)
	if not roomPlaced then placeRoom() end

	setProperty('camGame.targetOffset.x', CAMERA_SHIFT_X)
	setProperty('camGame.targetOffset.y', CAMERA_SHIFT_Y)
end

function onTimerCompleted(tag)
	if tag == 'maigoRoomRefit' then placeRoom() end
end

function onGameOver()
	runHaxeCode('game.camGame.setScrollBounds(null, null, null, null);')
end

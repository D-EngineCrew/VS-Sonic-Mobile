local SKIN = 'noteSkins/NOTEPICO_assets'

function onSpawnNote(id, noteData, noteType, isSustainNote)
    if noteType == nil or noteType == '' then
        setPropertyFromGroup('notes', id, 'texture', SKIN)
        setPropertyFromGroup('notes', id, 'rgbShader.enabled', false)
    end
end

function onUpdatePost(elapsed)
    for i = 0, getProperty('strumLineNotes.length') - 1 do
        if getPropertyFromGroup('strumLineNotes', i, 'texture') ~= SKIN then
            setPropertyFromGroup('strumLineNotes', i, 'texture', SKIN)
            setPropertyFromGroup('strumLineNotes', i, 'useRGBShader', false)
        end
        setPropertyFromGroup('strumLineNotes', i, 'rgbShader.enabled', false)
    end
end

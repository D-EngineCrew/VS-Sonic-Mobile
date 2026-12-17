local singAnims = {'singLEFT', 'singDOWN', 'singUP', 'singRIGHT'}

function onCreatePost()
    runHaxeCode([[
        var song = PlayState.SONG;
        var bpm:Float = song.bpm;
        var time:Float = 0;
        var ranges = [];
        for (sec in song.notes) {
            if (sec.changeBPM) bpm = sec.bpm;
            var beats:Float = (sec.sectionBeats != null) ? sec.sectionBeats : 4;
            var length:Float = beats * 60000 / bpm;
            if (sec.gfSection) ranges.push([time, time + length]);
            time += length;
        }

        for (note in game.unspawnNotes) {
            if (note.mustPress) continue;
            for (r in ranges) {
                if (note.strumTime >= r[0] - 1 && note.strumTime < r[1] - 1) {
                    note.gfNote = true;
                    note.noAnimation = true; // Maigo doesn't animate; gf is animated below
                    break;
                }
            }
        }
    ]])
end

function opponentNoteHit(id, direction, noteType, isSustainNote)
    if getPropertyFromGroup('notes', id, 'gfNote') then
        playAnim('gf', singAnims[direction + 1], true)
        setProperty('gf.holdTimer', 0)
    end
end

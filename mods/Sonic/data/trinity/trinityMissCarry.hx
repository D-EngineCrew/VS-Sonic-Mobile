// TRINITY ENCORE: no resetting your misses by retrying from a checkpoint.
//
// Normally a retry from a checkpoint (dying, or RESTART in the pause menu) brings back only the misses you had
// when you REACHED the checkpoint, so missing a lot and then dying on purpose wiped those misses out and made
// the good ending (5 misses or fewer) easy. Now the retry keeps every miss you had when you left.
//
// custom_events/setCheckpointTime.hx puts PlayState.campaignMisses back into songMisses when the song reloads,
// so this just makes sure campaignMisses holds your latest miss count whenever you leave mid-song from a checkpoint.
// A retry from the very start (no checkpoint reached yet) still starts at 0, and leaving to the menu resets
// everything like before (pause EXIT and the main menu set campaignMisses back to 0).

// Runs when the song reloads (retry after dying, or RESTART in the pause menu), which destroys this script first.
// NOTE: no onGameOver here on purpose. An HScript function hands back the value of its last line, and the game
// treats any value coming back from onGameOver as "cancel the death" - that's what made you unable to die.
// Every function here ends with a bare `return;` for the same reason (like setCheckpointTime.hx does).
function onDestroy() {
    if (PlayState.checkpointTime > 0)
        PlayState.campaignMisses = game.songMisses;
    return;
}

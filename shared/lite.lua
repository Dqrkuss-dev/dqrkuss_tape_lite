-- Tape Lite is the free cut of Tape (dqrkuss_tape). When the full version runs on the same server, Lite
-- stays off: at start it registers nothing (no command, key, usable item, target option or thread), and when the full
-- version starts later it goes quiet (its tape is taken down, every handler and loop stops). The server prints one line.
Lite = {
    FULL = 'dqrkuss_tape',
    MESSAGE = 'dqrkuss_tape (the full version) is running: Tape Lite stays off; remove dqrkuss_tape_lite',
}

-- True when the full version is started (never when this folder itself was renamed to dqrkuss_tape).
function Lite.fullRunning()
    return GetCurrentResourceName() ~= Lite.FULL and GetResourceState(Lite.FULL) == 'started'
end

Lite.off = Lite.fullRunning()

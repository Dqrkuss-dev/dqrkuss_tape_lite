-- Fine tuning. The defaults suit most servers.
Config.Advanced = {
    aimDistance = 12,   -- how far the placing aim reaches from the camera, in metres; 3 to 30, default 12
    reach = 12,         -- a player must stand this close to a piece to place or take it down; 3 to 30, default 12
    width = 0.08,       -- tape width in metres; 0.03 to 0.2, default 0.08
    sag = 0.015,        -- sag in the middle per metre of length; 0 to 0.05, default 0.015 (never more than 0.3 m)
    removeReach = 3,    -- metres from a tape you can take it down with E; 1 to 6, default 3
    snapFactor = 1.5,   -- tape tied to a car snaps when the car stretches it past maxLength x this; 1 to 3, default 1.5
}

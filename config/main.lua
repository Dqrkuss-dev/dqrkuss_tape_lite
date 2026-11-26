-- Tape Lite settings. Edit the values, then restart the resource.
Config = {
    Locale = 'en', -- language of all texts: en, bg, de, es, fr, it, nl, pl, pt, ru, tr; default 'en'
    Notify = 'auto', -- popups: 'auto' = the server's notifications (first started of NotifyOrder), else this script's own; 'own'; default 'auto'
    NotifyOrder = { 'dqrkuss_lib', 'ox_lib', 'qb-core', 'es_extended' }, -- notification resources tried in this order with 'auto'; default { 'dqrkuss_lib', 'ox_lib', 'qb-core', 'es_extended' }

    -- Who may place tape: players with the ace, players in one of the jobs, and admins.
    Access = {
        ace = 'tape.use',                                                    -- ace that lets a player place tape, default 'tape.use'
        jobs = { 'police', 'sheriff', 'bcso', 'sasp', 'ambulance', 'fire' }, -- framework jobs that may place tape (Qbox, QBCore, ESX); bcso / sasp = Qbox sheriff / state police
        onDuty = true,                                                       -- true: a job counts only on duty (Qbox, QBCore, ESX with job duty), default true
        removeAnyJobs = { 'police', 'sheriff', 'bcso', 'sasp' },             -- jobs that may take down anyone's tape, default { 'police', 'sheriff', 'bcso', 'sasp' }
    },

    -- Admins take down any tape and clear an area with /tapeclear <radius>.
    Admin = {
        ace = 'tape.admin',                             -- ace that grants the admin rights, default 'tape.admin'
        framework = true,                               -- true: framework admins count too (Qbox, QBCore, ESX), default true
        groups = { 'admin', 'god' },                    -- Qbox / QBCore permission groups that count as admin, default { 'admin', 'god' }
        esxGroups = { 'owner', 'admin', 'superadmin' }, -- ESX groups that count as admin, default { 'owner', 'admin', 'superadmin' }
    },

    -- Two ways to run it. With the item (default): players start placing by using a tape roll from the inventory, and
    -- every piece uses its length from the roll (admins may also use /tape, which needs no roll; an admin who uses a roll uses its tape). Without it (enabled = false):
    -- every allowed player places tape with the command, up to Config.Limits. Config.Limits apply in both ways.
    Item = {
        enabled = true,       -- true: placing tape needs the item below in the inventory (admins may use /tape without one); false: no item, only Config.Limits; default true
        name = 'police_tape', -- item name, default 'police_tape' (the same item as the full version, so rolls carry over)
        rollLength = 100,     -- metres of tape on one roll: each piece uses its length, an empty roll is used up; 0 = rolls never run out; 0 or 10 to 1000, default 100
    },

    Place = {
        command = 'tape',      -- chat command that starts and stops placing, default 'tape'
        commandFor = 'admins', -- who may start placing with the command: 'admins' (everyone else uses a tape roll from the inventory) or 'everyone' (everyone who may place tape); without the item (Item.enabled = false) everyone who may place tape can, default 'admins'
        key = '',              -- default key, e.g. 'F7'; '' = none, players bind it in Settings > Key Bindings > FiveM; default ''
        maxLength = 25,        -- longest piece in metres; 2 to 50, default 25
        style = 'police',      -- style a player starts with: 'police', 'crime' or 'caution' (config/styles.lua); default 'police'
    },

    Limits = {
        perPlayer = 30, -- pieces one player may have out; 1 to 100, default 30
        total = 300,    -- pieces on the whole server; 10 to 1000, default 300
    },

    Draw = {
        distance = 60, -- tape is drawn within this many metres; 20 to 150, default 60
        max = 60,      -- at most this many pieces are drawn at once, the nearest first; 10 to 300, default 60
    },

    Remove = {
        command = 'tapeclear', -- chat command: takes down your own tape, admins everything within a radius; default 'tapeclear'
        mode = 'auto',         -- how players take tape down: 'auto' = ox_target or qb-target when one runs, else hold E; 'target' = only the target script; 'prompt' = only hold E; default 'auto'
        holdSeconds = 1,       -- seconds to hold E while aiming at a tape to take it down; 0.3 to 5, default 1
    },

    Expire = {
        minutes = 60, -- tape goes away on its own after this many minutes (a restart always clears all tape); 0 = only on a restart; 0 to 10080, default 60
    },
}

-- Tape styles, in picker order. Every player who may place tape may use each of them. Each is a PNG in textures/
-- (1024 x 64 pixels, repeated along the tape every 1.28 m) with a worn look in textures/<texture>_worn.png (H while
-- placing). Remove a line to leave a style out; the names shown come from the language files.
Config.Styles = {
    { name = 'police', texture = 'police_line' }, -- POLICE LINE DO NOT CROSS (English print)
    { name = 'crime', texture = 'crime_scene' },  -- CRIME SCENE DO NOT CROSS
    { name = 'caution', texture = 'caution' },    -- CAUTION
}

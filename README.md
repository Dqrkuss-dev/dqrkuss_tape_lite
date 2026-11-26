# Tape Lite

Free police and crime scene tape for FiveM. Aim at a pole, a tree, a wall, a fence or a parked car, click, walk,
click again: a hanging tape ribbon tied between the two, seen by every player. Three styles (police line, crime
scene, caution) with a worn look, tape rolls that run out, take it down through ox_target / qb-target or by holding
E, and it goes away on its own after an hour.

This is the free cut of **Tape** (`dqrkuss_tape`). See "Lite vs full Tape" below for what the full
version adds.

## Requirements

None. Works with Qbox, QBCore and ESX (jobs and duty), or standalone with an ace. OneSync must be on.
dqrkuss_lib is not needed; when it runs, popups go to its notifications and the style picker takes its theme colour.

## Install

1. Put the `dqrkuss_tape_lite` folder in your `resources` folder.
2. Add `ensure dqrkuss_tape_lite` to `server.cfg` (after your framework, if you use one).
3. Add the tape roll item (on by default, see "Tape rolls" below), or set `Config.Item.enabled = false`.

Police, sheriff (Qbox: `bcso`, `sasp`), ambulance and fire on duty can place tape right away. Without a framework,
give the aces:

```cfg
add_ace group.admin tape.admin allow
add_ace group.police tape.use allow
```

**Running the full version?** Tape Lite stays off while `dqrkuss_tape` is started: it registers no command, no
key, no item and no target option, and the server console says
`dqrkuss_tape (the full version) is running: Tape Lite stays off; remove dqrkuss_tape_lite`. When the full
version is started after Lite, Lite takes its tape down and goes quiet. Remove the `dqrkuss_tape_lite` folder (and
its `ensure` line) when you move to the full version.

## How to use

| Key / command | What |
| --- | --- |
| Use a tape roll from the inventory | Start or stop placing (players) |
| `/tape` (or your key, Settings > Key Bindings > FiveM) | Start or stop placing (admins; everyone with `Config.Place.commandFor = 'everyone'` or without the item) |
| Left click | Set the first point, then tie a piece at the next one; the next piece starts there |
| Backspace | Take the last piece back |
| G | Pick the tape style: police line, crime scene or caution |
| H | Worn look on or off (faded, dirty tape) |
| Right click / Esc | Stop placing |
| The hint while placing (bottom of the screen) | Shows the style, the piece's length and the metres left on your rolls; red when the piece is longer than what is left (no metres for an admin with `/tape` or without the item) |
| Target (ox_target / qb-target) on a tape: "Take down tape" | Take it down (your own; police and admins: any) |
| Aim at a tape + hold E | The same, on servers without a target script (or with `Config.Remove.mode = 'prompt'`) |
| `/tapeclear` | Take down all your tape (in the instance you are in) |
| `/tapeclear 30` | Admins: take down all tape within 30 m (in the instance you are in) |
| `/tapeclear 30 all` | Admins: the same in every instance |
| `tapeclear` (server console) | Take down all tape |

Tape is always tied to something: a pole, a tree, a wall, a fence, an object or a car. The open ground, a floor, a
person or a moving car gives nothing to tie to (the server checks it too), so no end hangs in the air. Each end sits
exactly where you aim, at any height, just inside the surface it is tied to. While placing, the mouse wheel never
changes your weapon.

**Cars.** Tie tape to a parked car: the end moves with the car, and when the car is driven off far enough (1.5 x the
longest piece) or is gone, the tape snaps.

**Instances.** Tape stays in the instance (routing bucket) of the player who put it up: players in an apartment, a
job instance or any other bucket see only the tape put up there, and tape outside stays outside. When a player is
moved to another bucket they see that bucket's tape within a second. Taking down and `/tapeclear` work only on the
tape of your own bucket; admins clear every bucket with `/tapeclear <radius> all`, the server console clears all tape.

**Styles.** Police line (English print), crime scene and caution, each with a worn look. Every player who may place
tape may use all three.

**Tape rolls** (`Config.Item.enabled`, on by default; off: no item, only `Config.Limits` count). Players start placing
by using a roll from the inventory; admins also with `/tape`, which needs no roll (an admin who uses a roll uses its tape like anyone). A roll holds 100 m
(`Config.Item.rollLength`); every piece uses its length, measured by the server. When a roll runs out it is gone and
you are told; with too little left the piece is refused. With ox_inventory (any framework) or qb-inventory each roll
shows the metres left on it. ESX's own inventory keeps no data on items: there the script remembers the metres left on
the roll you are using and every other roll you carry counts as full.

Add the item to your inventory:

- ox_inventory (Qbox, or QBCore / ESX with ox_inventory): paste the entry from `items/ox_inventory.lua` into
  `ox_inventory/data/items.lua` (keep `stack = false`: each roll keeps its own metres).
- QBCore with qb-inventory: paste the line from `items/qb-core.lua` into `qb-core/shared/items.lua` (keep
  `unique = true`).
- ESX's own inventory: run `items/esx.sql` once.

Copy the picture `items/police_tape.png` into your inventory's images folder (`ox_inventory/web/images/`,
`qb-inventory/html/images/`). The item is `police_tape`, the same as in the full version, so players keep their rolls
when you move to it; the ox_inventory entry is the same for both, nothing to change.

Tape goes away after `Config.Expire.minutes` (60) and on every restart of the resource or the server.

Popups go to your server's notifications (dqrkuss_lib, ox_lib, QBCore or ESX, whichever runs first in
`Config.NotifyOrder`); with none running the script shows its own. With ox_target or qb-target running, tape is taken
down through it and no prompt shows near tape. Otherwise the hold-E prompt shows; while it does, E does nothing else
(no horn, no pick up).

## Configuration

| I want to change | File | Setting |
| --- | --- | --- |
| Language | `config/main.lua` | `Config.Locale` |
| Popups in the server's notifications or the script's own | `config/main.lua` | `Config.Notify`, `Config.NotifyOrder` |
| Jobs that may place tape, duty (Qbox, QBCore, ESX job duty) | `config/main.lua` | `Config.Access.jobs`, `onDuty` |
| Jobs that may take down any tape | `config/main.lua` | `Config.Access.removeAnyJobs` |
| Who counts as admin | `config/main.lua` | `Config.Admin` |
| Need an item to place tape, metres on one roll | `config/main.lua` | `Config.Item.enabled`, `rollLength` |
| Who may use the `/tape` command | `config/main.lua` | `Config.Place.commandFor` |
| Command, default key, longest piece (default 25 m), the style to start with | `config/main.lua` | `Config.Place` |
| Pieces per player and in all | `config/main.lua` | `Config.Limits` |
| Draw distance, most pieces drawn at once | `config/main.lua` | `Config.Draw.distance`, `Config.Draw.max` |
| Take down with ox_target / qb-target or hold E | `config/main.lua` | `Config.Remove.mode` |
| Hold time for E | `config/main.lua` | `Config.Remove.holdSeconds` |
| Minutes until tape goes | `config/main.lua` | `Config.Expire.minutes` |
| Leave a style out of the picker | `config/styles.lua` | `Config.Styles` |
| Width, sag, reach, when car tape snaps | `config/advanced.lua` | `Config.Advanced` |
| Texts | `locales/<language>.json` | |

Languages: English, Bulgarian, German, Spanish, French, Italian, Dutch, Polish, Portuguese, Russian, Turkish.

## Lite vs full Tape

| Tape (full version) adds | Lite |
| --- | --- |
| Twelve styles: do not cross, blue police, sheriff, evidence, fire line, medical, danger, road closed, stripes and the three of Lite | Police line, crime scene, caution |
| The words on every print in your server's language (11 languages) | English print |
| Styles kept to jobs (police, fire, EMS) | Every style for everyone who may place tape |
| Door seals: an X of tape over a door that tears when someone goes in | - |
| Road closures: NPC traffic stops and queues at tape across a road | - |
| Cars driven through a tape break it | - |
| Tape kept over a restart | Cleared on a restart |
| Server exports and events for other scripts | - |

## Troubleshooting

- **Nothing happens, the console says the full version is running:** `dqrkuss_tape` is started; Lite stays off.
  Remove one of the two.
- **"You may not place tape":** you are not in one of `Config.Access.jobs`, not on duty, and have no `tape.use` ace.
- **"Not enough tape left on your rolls":** pick up another roll, or set `Config.Item.rollLength = 0` (never runs
  out).
- **The tape is not drawn:** you are further than `Config.Draw.distance` away, or the folder lacks `textures/`.
- **Someone else does not see my tape, or `/tapeclear` leaves some:** you are in different instances (routing buckets);
  tape shows and is taken down only in the bucket it was put up in.
- **The style picker or hints do not show:** the folder must contain `web/dist/`. Restart the resource.
- **No "Take down tape" in the target menu:** aim at the tape (or the ground right under it) within 3 m; with
  `Config.Remove.mode = 'target'` ox_target or qb-target must be started.

## License

GPL-3.0, see `LICENSE`.

# tbk_npcmechanic

NPC mechanic for ESX servers. Drive to a workshop, talk to the mechanic and pick what you want fixed. The mechanic walks over to your car and repairs it, then goes back to his spot.

![preview](.github/preview.png)

## Features

- 4 services: full repair, engine, body & tyres, wash
- Price depends on how damaged the car is
- The mechanic walks to the car and works on it with animations (hood, wheel, welding, cleaning)
- If he can't reach the car he tries another side, and tells you if there is no way
- More cars nearby? You choose which one, and the cars get numbered and outlined
- Every workshop can have its own NPC model
- Pays with cash or bank
- Part of the money can go to the mechanic society account
- Disabled while enough real mechanics are online
- Cooldown per player
- Discord webhook log
- English and Czech

## Requirements

- [es_extended](https://github.com/esx-framework/esx_core)
- [ox_lib](https://github.com/overextended/ox_lib)
- [ox_target](https://github.com/overextended/ox_target)
- OneSync

Optional: `esx_addonaccount` for the society cut. Without ESX it takes the `money` item from ox_inventory.

## Installation

1. Download the repo, put the folder in your `resources` folder and rename it to `tbk_npcmechanic` (GitHub adds `-main` to the name).
2. Add this to your `server.cfg` after ox_lib, es_extended and ox_target:

```
ensure tbk_npcmechanic
```

3. Restart the server.

## Config

Everything is in `config.lua`.

| Option | What it does |
| --- | --- |
| `Config.Locale` | `'en'` or `'cz'` |
| `Config.Ped` | Default NPC model |
| `Config.Hold` | What the NPC holds while standing (prop, animation, position) |
| `Config.SpawnRadius` | How close you need to be for the NPC to spawn |
| `Config.VehicleRadius` | How far from the NPC the car can be |
| `Config.StayDistance` | How far you can walk away before the repair is cancelled |
| `Config.Cooldown` | Seconds between repairs for one player |
| `Config.Payment` | `'cash'`, `'bank'` or `'both'` |
| `Config.Society` | Society account and how much of the price it gets (`0.5` = 50%) |
| `Config.MechanicJobs` | Jobs that count as mechanics |
| `Config.MaxMechanicsOnline` | NPC stops working when this many mechanics are online. `0` = always works |
| `Config.Services` | Price, minimum price, time and animations for each service |
| `Config.Shops` | Workshops |

### Adding a workshop

```lua
{ label = 'My Garage', ped = `s_m_m_autoshop_01`, coords = vec4(x, y, z, heading) },
```

`ped` is optional. Without it the workshop uses `Config.Ped`.

### Discord log

Put your webhook into `sv_config.lua`. This file is only loaded on the server, so players can't read it.

```lua
SvConfig = {
    Webhook = 'https://discord.com/api/webhooks/...'
}
```

## Languages

Texts are in `locales.lua`. To add a language, copy the `en` block, rename it (for example `de`) and set `Config.Locale = 'de'`.

## Security

The client never gives money or repairs a car by itself. Everything goes through ox_lib callbacks and the server checks:

- the player is at the workshop
- the car is there
- the price
- the player has enough money
- the repair took the full time

Only then does it take the money.

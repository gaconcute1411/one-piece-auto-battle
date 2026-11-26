# Kaido skill animation integration

This project uses the supplied Kaido actor clips in `spriteframes.tres` and draws the gameplay effects as separate world-space or character-attached VFX lanes in `battle.gd`. Mechanics in the character guide take precedence where an earlier keyframe sketch depicts a different action. The Ultimate therefore lands as a giant Azure Dragon dive, using the keyframe's blue, purple, and gold palette.

## Skill beats and gameplay sync

| Action | Actor lane | Separate effects | Gameplay cue |
| --- | --- | --- | --- |
| Basic · Kanabo Smash | Kaido's heavy approach and strike motion | Kanabo silhouette and impact arc on the chosen target | One hit; applies ATK -10% for one turn |
| S1 · Bolo Breath | Existing `s1` clip; its hit is synchronized near frames 4–5 | Brief blue-dragon coil transformation, then a single blue/gold breath sweep across the enemy formation | One 110% ATK hit per enemy; successful 60% Burn checks show a persistent flame loop for two turns |
| S2 · Dragon Scales | Existing six-frame `s2` clip | Scale plates wrap Kaido while the 10% Max HP shield remains; scales shatter when that shield breaks | Shield break triggers one normal-strength Kanabo counter, including its basic hit effect, then a separate 20% Silence check |
| Ultimate · Flame Dragon Torch | Existing 12-frame `ult` clip plays over 3.35 seconds; hit syncs to frames 11–12 | Large Azure Dragon descends into the enemy formation, followed by a wide blue/gold ground shock ring | One 200% ATK hit plus 10% Max HP bonus to each enemy; grants Kaido a 15% Max HP shield that expires after two of his turns |
| Passive · Indestructible Dragon Scales | Normal battle/skill actor clips remain visible | Low-opacity scale shimmer while alive; one pulse per Drunken Dragon stack; a large blue/gold recovery burst at the low-HP trigger | 12% damage reduction and 30% effect resistance remain hidden stat effects; stacks cap at four (+3% ATK/DEF each); once below 30% HP, heal 22%, cleanse debuffs, and gain 40 Rage |

Burn, S2 shield, and Ultimate shield visuals are separate from the one-shot attack effect so they can persist or expire with their status. The Ultimate deliberately has no Burn because its approved gameplay description does not grant Burn.

## Source clips

- `idle_loop/f01.png`–`f07.png`: idle loop.
- `battle_loop/f01.png`–`f06.png`: battle loop.
- `s1/f01.png`–`f06.png`: Bolo Breath actor clip.
- `s2/f01.png`–`f06.png`: Dragon Scales actor clip.
- `ult/f01.png`–`f12.png`: Flame Dragon Torch actor clip.

Frame timing is set by the `SpriteFrames` resource and the Kaido-specific hit-frame schedule in `battle.gd`; no source frame files are overwritten by these runtime VFX.

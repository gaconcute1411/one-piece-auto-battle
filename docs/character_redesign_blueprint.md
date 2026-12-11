# Character redesign blueprint (draft)

This document is the proposed common baseline for rebuilding the 24 playable characters. It combines a readable combat role system with one consistent animation and asset pipeline. It is a design draft; it does not replace the current character data until the roster and skill kits are reviewed.

## Goals

- Make each character's job obvious before a player invests resources in them.
- Make characters from the same role still play differently through one signature mechanic.
- Keep role, targeting rules, combat stats, skill text, and animation clips in sync.
- Use the uploaded `ingame_animation.zip` as the art reference/source collection, after cleaning and normalizing it.

## Shared role model

Each character has one primary role and one specialty. The primary role defines target selection and expected team function. The specialty describes a mechanic and does not create a second full class.

| Primary role | Battle behavior | Main strengths | Natural weakness |
|---|---|---|---|
| Tank | Protects self/allies, intercepts or redirects attacks | Durability, shields, taunt | Low threat without a damage partner |
| Fighter | Sustained close-range damage; survives longer than a carry | Consistent damage, duel pressure | Limited reach or team utility |
| Assassin | Prioritizes vulnerable backline targets | Fast pickoffs, burst | Fragile; vulnerable to protection/control |
| Marksman | Ranged, sustained single-target damage | Reliable damage against bosses/tanks | Needs time and protection |
| Controller | Applies area damage and/or disables, weakens, or damages over time | Team-wide pressure and setup | Lower direct burst or requires setup |
| Support | Heals, buffs, shields, cleanses, or revives | Raises team survival and efficiency | Lower personal damage |

Healer and buffer are specialties within Support. Area damage, burn, poison, and freeze are specialties within Controller or Marksman; they should not replace the primary role label.

## Initial role and identity pass

These assignments are a first draft based on the current roster and current skill descriptions. A character can have a secondary specialty, but one primary role should drive AI behavior and roster filters.

| Character | Primary role | Specialty | Identity to preserve |
|---|---|---|---|
| Kaido | Tank | Area bruiser | Durable frontline that builds pressure and threatens a large area |
| Shanks | Fighter | Haki duelist | Strong single-target exchanges with team pressure from Haki |
| Zoro | Fighter | Execute / bleed | Builds into decisive sword hits against weakened targets |
| Ace | Marksman | Fire burst / burn | Ranged fire pressure with a clear burst window |
| Sabo | Controller | Fire area burst | Sweeps multiple enemies with flame and creates openings |
| Chopper | Support | Healer / emergency shield | Protects the lowest-health ally and stabilizes the team |
| Jinbei | Tank | Counter / team guard | Sturdy protector who turns enemy pressure into a response |
| Reiju | Controller | Poison / anti-heal | Sustained poison pressure and healing reduction |
| Marco | Support | Healer / revive | Team recovery, protection, and one signature comeback |
| Aokiji | Controller | Freeze / slow | Delays dangerous enemy turns and controls space |
| Enel | Marksman | Chain lightning / speed | Fast ranged pressure that can spread between enemies |
| Akainu | Controller | Burn / area damage | Punishes groups and maintains magma damage over time |
| Doflamingo | Controller | Bind / bleed | Disrupts a priority target and applies pressure over time |
| Garp | Fighter | Armor break / boss hunter | Heavy single-target hits that expose durable enemies |
| Jozu | Tank | Crystal guard / counter | Protects allies with exceptional physical mitigation |
| Rayleigh | Fighter | Haki / parry | Flexible duelist with a defensive timing mechanic |
| Kizaru | Assassin | Speed / backline pick | Rapidly reaches and eliminates fragile priority targets |
| Law | Support | Tactical shield / reposition | Uses Room to protect or reposition allies and set up a target |
| Sengoku | Tank | Team buff / area control | Frontline commander who strengthens allies while disrupting enemies |
| Whitebeard | Fighter | Area impact / anti-frontline | Converts heavy attacks into broad pressure and frontline breaks |
| Shirahoshi | Support | Healer / summon | Large team recovery with a slower, high-impact support rhythm |
| Magellan | Controller | Poison / area denial | Makes enemy groups pay for remaining in the fight |
| Kuma | Tank | Displacement / control | Soaks pressure and removes or displaces a threatening target |
| Teach | Controller | Darkness / buff removal | Suppresses enemy advantages and punishes empowered targets |

## Common kit and targeting contract

Every character should use the same named kit slots: passive, basic attack, skill 1, skill 2, and ultimate. Each slot should declare its target rule and battle effect as structured data rather than encoding behavior only in display text.

Target rules to support consistently:

- frontmost enemy, backmost enemy, lowest HP, highest ATK/MAG, most debuffed, random enemy;
- self, lowest-HP ally, highest-ATK ally, all allies, row/area, and all enemies.

Role rules should guide basic targeting and skill defaults, while an individual skill may override them. AI behavior should not be determined only by the tier label or raw stats.

## Animation contract

The uploaded sheets suggest `idle`, `normal attack`, `skill 1`, `skill 2`, and `ultimate`. Before converting any sheet, verify its actual grid, frame count, frame bounds, and background; do not trust text printed inside a generated sheet as metadata.

Production clips should be normalized to transparent PNG frames with consistent character scale, a stable foot pivot, and no labels or sheet background. Keep an original source sheet untouched. Generate Godot `SpriteFrames` from a manifest, never hand-edit frame lists per character.

## Uploaded ZIP audit

- The archive contains 25 labeled animation sheets and 23 separate `keyframe_ultimate` sheets for the 24-character roster. The ultimate folder has no Zoro sheet.
- Only Ace has a clearly usable transparent background in its animation sheet. Other sheets are flattened against colored backdrops; some carry varying alpha values, but the background remains visible after extraction. All 23 ultimate sheets are fully opaque, so their alpha channels cannot be used as cutouts.
- The two purple “Dark King” swordsman sheets have the same character, attack rows, titles, and ultimate sequence. They are duplicate Rayleigh source variants; use the clearer one and retain the other only as a fallback.
- The Ace source's alpha channel is usable. Its first idle cell has a title banner over the upper-left, and the printed idle frame count conflicts with the eight visible cells. The staging extractor now removes the banner region for that cell and preserves eight frames.
- Color-key trials on the red, blue, and gold backdrops either leave a rectangular field or damage dark aura pixels, so this automated method is not acceptable for production. The non-Ace sheets need hand-authored masks, an image editor capable of preserving these effects, or transparent source exports. The extraction tool keeps the source unchanged and supports per-cell cleanup, but generated frames remain staged until visual review.
- Every sheet still needs its own cell bounds, label cleanup, scale, and foot-pivot calibration. Do not infer clip counts from the printed headings alone.

The initial source map is tracked in `docs/source_sheet_manifest.json`. It identifies the likely Garp and Law files as manual-background-cleanup cases and keeps the second Rayleigh sheet as an alternate.

## Recommended rollout

1. Lock the 24-character role/specialty table and the skill-kit schema.
2. Build one vertical slice using Ace: cleaned idle, normal attack, both skills, ultimate, targeting behavior, and display text.
3. Check that slice in battle, formation, character detail, and summon/collection views.
4. Once its proportions, effects, and role behavior are approved, process the remaining roster in batches by role and clip type.
5. Retire old animation variants only after each replacement is confirmed in all screens that use it.


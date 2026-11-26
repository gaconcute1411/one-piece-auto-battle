# Animation Library and Practice Mode

The project uses idle animations for all 24 roster characters. The latest approved idle sheets are integrated for Marco, Kaido, Aokiji, Ace, Akainu, Chopper, Enel, Doflamingo, Garp, Jinbei, and Jozu.

## Idle animations

- The eleven refreshed characters have `idle_loop/f01.png` through `f08.png`; the other 13 retain their current 7-frame loops (179 idle frames total).
- Every SpriteFrames resource exposes both `idle_loop` and `battle_loop`, looping at 6 frames per second. The refreshed characters use the new 8-frame idle in both clips so existing battle, lobby, formation, and profile views all show the same approved art.
- The refreshed frames use a shared transparent 448×576 canvas with a clear top margin. Per-character and per-frame ground alignment keeps their feet steady as the aura changes; nearest-neighbor filtering preserves the pixel-art edges.
- Refreshed characters: Marco (blue phoenix), Kaido (violet Haki), Aokiji (ice), Ace (fire), Akainu (magma), Chopper (blue aura with pink particles), Enel (blue lightning), Doflamingo (pink aura), Garp (red magma), Jinbei (water aura), and Jozu (crystal ice). Existing skill and ultimate clips remain unchanged.
- The eight original character libraries retain their `s1`, `s2`, and `ult` animation clips.
- Marco's 26-frame phoenix ultimate is aligned on one 1280×1536 canvas with a shared ground pivot and plays over 5.8 seconds. Its release pauses on frame 18 for the team heal, then returns through the human landing frames to battle idle. A subtle dark battle overlay frames the move while Marco and his effects render above it. The team flash, healing field, ally pulse, and pulse fade live under `animations/marco/ult_fx/`. Marco's S1 has its own blue-gold team healing field in `animations/marco/skill_fx/`; S1 and S2 send the new blue-gold feather sprite (`marco_healing_feather.png`) to each recipient with a short stagger and wait for the travel beat before the heal resolves. S2 then plays a blue-gold activation pulse and reveals an open-centered ward around each selected ally. Both support skills use a brief rising cast motion over the existing idle loop before applying the game effects.

## Practice mode

Open **Huấn luyện** from the lobby, select 1–6 different characters, then enter the arena. Six high-health wooden dummies do not attack. Their health bars visibly decrease and refill when depleted so attacks and damage effects can be observed continuously. Use the speed control or end the session from the top-right controls.

## Importing

Open `project.godot` in Godot 4.7 or newer and let the editor finish importing the PNG assets before running the project.

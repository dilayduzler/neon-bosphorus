# Neon Bosphorus — Minigame Design Philosophy & Reevaluated Catalog

- **Status:** `APPROVED` *(Dilay signed off 2026-12-25 — includes anti-spam cooldown/stamina + skill progression rules)*
- **Related Issues:** `#12` (Extra Bedroom Mini-Games), `#9` (Photography Physics), `#10` (15-Min Day / Health / Hunger / Economy), `#13` (Istanbul Districts & Concerts), `#14` (Networking), `#15` (International Travel)
- **Authors:** Murat + Agent (reviewed by Dilay)
- **Last Updated:** 2026-12-25

---

## 1. Core Design Philosophy — "Fun Struggle, Real Stakes"

*Neon Bosphorus* is a **rags-to-riches story (\$250 → \$1,000,000)**. The grind should feel earned (matching [`MASTER_PLAN.md`](MASTER_PLAN.md)), **without** turning into the tedious chore loops that ruin most life-sim RPGs.

Our minigames sit on a strict balance between **zero tedium** and **meaningful consequences**:

1. **Remove Tedium, Never Stakes.**
   - Keep mechanics snappy, tactile, and comedic—a caricature of real hustle (e.g., `Any Key` hacker-typing over absurd code instead of punishing syntax typing).
   - **Never remove failure consequences.** If sloppy play or zoning out still gives full rewards, players tune out and the minigame becomes pointless busywork.
2. **Attention Must Pay Off (and Autopilot Must Cost Something).**
   - Every minigame needs an **active attention check**—a timing window, a visual tell, a trap to avoid, or a risk-reward judgment call.
   - Mashing blindly or ignoring cues must result in a **felt setback** tied to `GameState` (wasted energy/in-game minutes, rejected payout or reduced kill-fee, ruined ingredients/cash, lost networking/reputation, blown discount, or health loss).
3. **Clear 3-Tier Outcomes (`FAIL` / `PASS` / `CRISP`).**
   - **`FAIL` (Sloppy / Distracted):** Energy & clock time are still spent, plus a real penalty (no/reduced payout, ruined item, rep/networking dip, or health hit on risky gigs). Still delivered with dry Neo-Istanbul humor so it stings *mechanically* without feeling miserable.
   - **`PASS` (Attentive):** Full base reward, steady progression.
   - **`CRISP` / Mastery (Sharp Attention or Risk Taken):** Meaningful multiplier, bonus cash, rare buff (e.g., wider push window, discount, extra Networking), or exclusive unlock.
4. **Compact, 15–45 Seconds, `640×360` Native.**
   - Max 2–3 keys (keyboard-first, mouse optional). Fast entry, crisp feedback, back into the room/city before it ever wears out its welcome.
5. **Every Minigame Feeds Two `GameState` Loops.**
   - Never an isolated toy—every minigame connects at least two core systems (`money`, `energy`, `hunger`, `health`, `reputation`, `networking`, `owned_cameras`, or the 15-min day clock).

### Reevaluating `Any Key` Under This Philosophy
- Why `Any Key` works in **Coding Sprint v2**: it strips out the *tedium* of wrestling punctuation/typos on a fake snippet, keeping the playful rhythm of coding.
- **How we keep it from becoming mindless:**
  - `Any Key` mode only covers the *build-up* phase—and pays a smaller typing bonus than `Exact` mode (or requires dodging a brief red `"MERGE CONFLICT / PROD ALERT"` flash where hitting a key causes a bug).
  - The **final `git push` timing bar** carries **real stakes**: missing the push zone fails the PR (**Build Rejected / Prod Rolled Back**) → energy + clock time are spent, you only get a tiny kill-fee (or `$0` on higher-tier Startup MVPs), and no reputation. Hitting Cyan pays full + bonus; hitting Gold (`10x DEV`) pays big.
  - **Review question for Dilay:** Should we update `docs/design/minigames/coding_sprint_v2.md` with this stricter fail state (rejected PR = 30% kill-fee or `$0` instead of always paying 100% base) before porting?

---

## 2. Reevaluated Minigame Catalog (With Real Stakes & Rewards)

Each concept below has been reevaluated so **paying attention genuinely matters** and **failing has teeth** without becoming tedious.

---

### Track A — Bedroom Hub (`#12`, `#10`, `#9`)

#### 1. Çay Brewing — *"Tavşan Kanı"* (`bedroom` · `#12` + `#10`)
- **Fantasy:** Brew proper late-night Turkish tea on the double-kettle (*çaydanlık*) to refuel and sharpen focus before a coding sprint or night shoot.
- **Core Loop (12–15 sec, 1–2 keys):**
  - **Step 1 (Steep):** Hold `[SPACE]` to heat the demlik as steam & aroma cues rise; release in the amber sweet spot (progress bar fades near the end so you watch the steam/color, not just numbers).
  - **Step 2 (Pour Ratio):** Quick tap to stop the tea-to-water ratio (*açık* vs *tavşan kanı* vs *kaçak/tar*).
- **Stakes & Outcomes:**
  - **`FAIL` (Boiled over / Burnt):** Wastes the çay packet (`-$10` or 1 tea charge) + 15 in-game minutes; scalded/bitter cup gives **only `+10` energy**, **`-5` health** (burnt hand / stomach acid), and **no focus buff**.
  - **`PASS` (Decent Brew):** `+35` energy, `+10` hunger warmth.
  - **`CRISP` (*Tavşan Kanı*):** `+50` energy + **Hot Çay Buff** for 2 in-game hours (wider timing zones in Coding Sprint + steadier camera sway in `#9`).
- **Why it isn't tedious:** Short 12-second tactile ritual; optional whenever you want to stretch your energy budget instead of buying pricey street food/drinks.

#### 2. Photo "Vibe Edit" Desk (`bedroom` · `#12` + `#9`)
- **Fantasy:** Sit at your bedroom PC after a night shoot to rescue a noisy starter-camera shot and match an eccentric client brief before delivering it.
- **Core Loop (20–30 sec, Arrows + `[SPACE]`):**
  - Pick an album photo + an active client brief (e.g., *"Neo-Tokyo magazine: high neon glow, low blur, crop out the scaffolding"*).
  - Adjust **2–3 quick tactile sliders** (`Exposure/Glow`, `Grain/Contrast`, `Framing`) while a **subtle quality/artifact warning** flickers if you push sliders too far ("deep-fried JPEG").
- **Stakes & Outcomes:**
  - **`FAIL` (Missed brief / Deep-fried edit):** Client **rejects the submission** — you waste 30 in-game minutes + `10` energy, photo is marked `"Rejected"` for that gig (must reshoot or sell for scrap `$15` stock photo), and `-3` reputation on picky clients.
  - **`PASS` (Matches brief):** Full client payout + base rep.
  - **`CRISP` (Editorial Cover Quality):** **`1.5×–2×` payout**, `+10` networking/rep, and unlocks higher-tier magazine clients.
- **Why it isn't tedious:** Directly rewards Dilay's manual camera physics (`#9`)—a cleaner raw shot gives much wider, easier editing tolerances; a messy shot from the potato camera demands careful rescue!

#### 3. Late-Night Lofi Vinyl / Beat Loop (`bedroom` · `#12` + `#10`)
- **Fantasy:** Flip through records at `obj_vinyl_cabinet.png` to lay down a 3-track lofi tape (drums / synth / Bosphorus rain) for a micro-label or your own focus session.
- **Core Loop (20–25 sec, `A / S / D` or `1 / 2 / 3` + `[SPACE]`):**
  - A 4-beat visual pulse ticks across 3 tiny tracks; drop each layer **on the downbeat** and catch 1 sudden **vinyl skip/glitch** before the tape finishes recording.
- **Stakes & Outcomes:**
  - **`FAIL` (Off-beat / Missed vinyl skip):** Tape is ruined (`"unlistenable trainwreck"`) → `15` energy and 30 in-game minutes spent, **`$0` payout**, and room mood stays neutral (no buff).
  - **`PASS` (Clean Loop):** Modest payout (`$60–$90`) + cozy bedroom buff (`-20%` hunger/energy drain while working in the room that night).
  - **`CRISP` (Zero-skip Press):** Higher micro-label payout (`$140+`), `+5` rep, and unlocks a collectible track you can play in your room.
- **Why it isn't tedious:** Purely optional creative break between coding and photography; short 4-bar loop instead of a long rhythm song.

---

### Track B — Istanbul Districts, Gear & Networking (`#9`, `#13`, `#14`)

#### 4. Second-Hand Camera Inspection & Haggle (`thrift/flea market` · `#9`)
- **Fantasy:** Hunt for used cameras & lenses (like `thrift_film_35mm`) from sketchy/charming Istanbul sellers instead of paying full retail online.
- **Core Loop (20–30 sec, 2 steps):**
  - **Step 1 (Inspect):** Sweep a small flashlight cursor across the lens/body to spot hidden defects (mold, cracked prism, sticky shutter) within 10 seconds. Spotting real defects gives you leverage chips!
  - **Step 2 (Haggle):** Slide your counter-offer against the seller's **Patience Meter** (3 rounds max). Leverage from Step 1 lets you push lower safely.
- **Stakes & Outcomes:**
  - **`FAIL` (Missed defects OR blew seller's patience):**
    - *Blew patience:* Seller shuts the stall for the day (**locked out until tomorrow**, wasted travel/time).
    - *Bought without spotting defect:* You overpay **and** get a temporary quirk/repair bill (`-$50` repair at shop before the lens reaches full stats!).
  - **`PASS` (Fair deal):** `15–20%` off retail price, clean working gear.
  - **`CRISP` (Eagle-eye + Smooth Haggle):** **`35–40%` off retail** + `+5` Networking (seller tips you off about rare gear next week).

#### 5. Coffee Shop "Networking Read" (`coffee shops` · `#14` + `#13`)
- **Fantasy:** Sit at a Kadıköy/Karaköy/Beşiktaş coffee shop, read the room, and drop the right line into a founder's or editor's conversation without sounding like a try-hard.
- **Core Loop (20 sec, 3 rapid prompts):**
  - An NPC talks in short, funny Neo-Istanbul tech/creative banter with a **subtle visual cue** (tone tag/mood icon: *Stressed*, *Flexing*, *Looking for a Dev*, *Hates Buzzwords*).
  - Pick 1 of 3 short replies (`1 / 2 / 3`) before the conversation window moves on (~5 sec per beat).
- **Stakes & Outcomes:**
  - **`FAIL` (Cringe / Misread the room):** Awkward silence — you spend energy + coffee money (`-$25`), **lose `-5` Networking** (or gain `0`), and **miss that night's gig lead** (cooldown until next day).
  - **`PASS` (Good vibe):** `+8` Networking + unlocks a standard side quest.
  - **`CRISP` (3/3 Nail the Read):** **`+18` Networking** + unlocks a **high-payout rare gig / VIP invite** (e.g., backstage pass lead for `#13`).
- **Why it isn't tedious:** Rewards *actually reading* 1-line comedic cues instead of clicking through endless dialogue trees.

#### 6. Simitçi Dayı Street Rush (`Beşiktaş` · `#13` + `#10`)
- **Fantasy:** Help a local *simitçi dayı* cover a busy ferry rush in Beşiktaş for quick cash + free hot simit.
- **Core Loop (20 sec, `A / D` + `[SPACE]`):**
  - Balance a tray of simit while walking the crowded pier; tilt shifts with wind/crowd bumps, and a **seagull swoop warning** flashes overhead — tap `[SPACE]` at the right moment to shoo it without tipping the tray.
- **Stakes & Outcomes:**
  - **`FAIL` (Dropped tray / Seagull heist):** Dayı docks the lost simit from your cut (**`$0` pay** or small fine `-$15` for dropped stock), energy & time spent, no free food.
  - **`PASS` (Intact delivery):** Quick cash (`$75–$110`) + free simit (`+30` hunger).
  - **`CRISP` (Zero drops + Shooed seagulls):** Cash + bonus tip (`$160`), **2 hot simit** (`+50` hunger), and `+5` neighborhood reputation.

#### 7. Concert Sneak-In & Camera Smuggle (`Beşiktaş / Venues` · `#13` + `#9` + `#10`)
- **Fantasy:** High-risk, high-reward signature night mission — get past venue security *and* smuggle your camera inside to shoot an underground Neo-Istanbul gig.
- **Core Loop (30–40 sec, 2 phases):**
  - **Phase 1 (Back-Alley Timing):** Move between neon shadows while security flashlight cones sweep; carrying a bulkier upgraded camera makes you slightly slower (real gear trade-off!).
  - **Phase 2 (Bag Check Bluff):** If spotlighted or at the gate, nail a tight timing/bluff prompt (*"It's a vintage powerbank, abi"*).
- **Stakes & Outcomes (Explicitly High-Stakes per `MASTER_PLAN.md`):**
  - **`FAIL` (Caught by security):** Kicked out for the night, **`-20` to `-30` Health** (bouncer rough-up / faint risk if starving!), **`-$50` fine / lost entry**, and **missed concert payout**.
  - **`PASS` (Made it in, rushed shots):** Access to concert floor for standard high-paying shots (`$400–$600`).
  - **`CRISP` (Ghost Entry + Front Row):** Uninterrupted front-row window for **exclusive viral album photos** (`$900–$1,500+`, huge reputation & Networking spike).

#### 8. Carry-On Packing Puzzle (`Paris / Tokyo Travel` · `#15`)
- **Fantasy:** Before flying to Paris or Tokyo, pack your limited carry-on grid (`5×4` tiles) with camera bodies, lenses, outfits, and emergency snacks/çay.
- **Core Loop (25 sec, `WASD` + `R` rotate + `[SPACE]` place):**
  - Fit your chosen gear pieces into the bag before boarding closes.
- **Stakes & Outcomes:**
  - **`FAIL` (Overweight / Won't close at gate):** Forced **checked-bag airline fee (`-$150` to `-$250`)** OR you must leave an item behind (no backup lens / fewer outfits in Paris/Tokyo!).
  - **`PASS` (Fits essentials):** Zero extra fees, smooth trip.
  - **`CRISP` (Packed bonus lens + Turkish çay stash):** Zero fees + brings your full toolkit and cheap energy refill abroad so international gigs pay maximum margin.

---

## 3. Summary Priority & Review Questions for Dilay

### Recommended Build Order (Matches `MASTER_PLAN.md`)
1. **Tighten Coding Sprint v2 fail state** (`#12`) — align our existing `coding_sprint_v2.md` with the stricter philosophy (missed `git push` = rejected PR / reduced kill-fee instead of free full base pay).
2. **Çay Brewing (`Tavşan Kanı`)** (`#12` + `#10`) — small 12-sec bedroom loop that feeds directly into Energy, Health, Coding Sprint, and Camera sway.
3. **Photo "Vibe Edit" Desk** (`#12` + `#9`) — pairs directly with Dilay's new manual camera physics.
4. **Haggle / Networking Read / Concert Sneak** — phase in as outdoor districts (`#13`, `#14`) open up.

### Dilay's Decisions (Approved 2026-12-25)
1. **Stakes calibration:** **Approved** — failing should cost you the big prize, spend stamina/time, and enforce a **cooldown** so minigames (especially coding) can't be spammed like a clicker; plus add a **Skill System** so repeated practice makes the minigame slightly easier and raises rewards.
2. **Coding Sprint v2 (`coding_sprint_v2.md`):** **Option B — `35%` kill-fee** on a missed `git push` (energy, time, and cooldown still apply; no bonus/rep).
3. **Next standalone HTML prototype (for Murat + agent):** **Option A — Çay Brewing (*Tavşan Kanı*)**.

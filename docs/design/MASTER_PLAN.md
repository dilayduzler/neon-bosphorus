# Neon Bosphorus — Master Game Plan & Roadmap

> **Source of truth** capturing **Dilay's** full vision for *Neon Bosphorus* (Tokyo × Istanbul cozy-cyberpunk life-sim RPG, Road to **\$1,000,000**).
> Both contributors (**Dilay** & **Murat**) and both AI agents should read this alongside [`NEXT_STEPS.md`](../../NEXT_STEPS.md) before starting a task.

- **Status:** `ACTIVE_ROADMAP`
- **Last updated:** 2026-12-25
- **Kanban Board:** [Neon Bosphorus Projects Board](https://github.com/users/dilayduzler/projects/1/views/1)

---

## 1. Core Pillars & Feel
- **Vibe:** Deep cyberpunk midnight **Tokyo × Istanbul** — cozy lofi bedroom home base opening out into living city districts.
- **Hard, Rewarding Economy:** Earning **\$1,000,000** should feel *hard* and earned — real progression from a broke freelancer with a terrible camera to a connected, globe-trotting creator.
- **Living Time & Survival Loop:**
  - **15 real minutes = 1 in-game day** (clock advances smoothly; sleep resets the day).
  - **Energy + Health + Hunger bars:**
    - Not eating causes **Health** to drain → hit 0 and you **faint** (hospital/rest penalty, lost time/cash).
    - Risky side quests (like sneaking into concerts) can also damage **Health**.
- **Networking Matters:** Building real connections isn't flavor — higher Networking unlocks **better gigs, rare leads, concert passes, and higher-value random side quests**.

---

## 2. Phase 1 — Finish the Bedroom Hub First *(Current Focus)*

> **Goal:** Make the bedroom feel alive, tactile, bug-free, and genuinely fun to spend time in before expanding outside.

- **Modular Room & Physics** (`Dilay + agent`, `#4`):
  - Every furniture/decor piece is its own Y-sorted object sprite with real `StaticBody2D` collision (no walking over/through objects).
  - 4-direction `AnimatedSprite2D` walk cycle.
- **Character Redesign, Hair & Outfit Wardrobe** (`Dilay art redesign → final sprites`, `#5`):
  - Dilay is redesigning the main character + **hair & clothing options** with another AI first, then we will process/slice them into final game sprites.
  - **Changing Clothes UI/UX:** dedicated wardrobe mirror/closet screen to swap hair & outfits.
  - **Online Shopping / Delivery:** order new clothes/gear online from your phone or PC and receive packages in your bedroom.
- **Bedroom Mini-Games:**
  - Existing: **Coding Sprint** mini-game + **Photography** starter loop.
  - Open for design (`Murat + agent`): additional cozy bedroom mini-games (e.g. vinyl/music mixing, photo editing, late-night freelance bug fixing, cooking/tea brewing).
- **UI/UX Polish Pass:**
  - Clean, tactile interfaces for **Wardrobe**, **Phone**, **Camera viewfinder**, **Shop/Orders**, and **Health/Hunger/Energy/Day** HUD.
- **Apartment Exit Portal** (`#6`):
  - Door/metro exit connecting the bedroom out into the city once ready.

---

## 3. Phase 2 — Photography Physics & Camera Progression *(Signature Mechanic)*

> **Goal:** Photography should feel physical, skill-based, and deeply rewarding — NOT static point-and-click!

- **Manual Camera Feel & Physics:**
  - Hand sway / instability (harder to hold steady while moving or low on energy/health).
  - Real exposure & focus loop: **ISO** (brightness vs. grain/noise), **Focus ring** (blur → sharp), and **Shutter/lighting** conditions (dark night scenes are hard without tuning!).
  - Live visual preview feedback (dark/grainy/blurry/shaky before you dial it in → crisp shot when you nail it).
- **Gear Progression:**
  - Start with a **shitty beat-up starter camera** (dark sensor, heavy noise, unstable shake, narrow focus sweet spot).
  - Save up to **buy better cameras & lenses** online or **hunt for second-hand cameras** (thrift/flea market/sketchy street sellers — maybe even a mini-game to inspect/haggle!).
  - Better gear = cleaner night shots, faster focus, less shake, and higher client payouts.

---

## 4. Phase 3 — Living Istanbul Districts & Random Side Quests

- **Random Side Quest Engine + Networking Multiplier:**
  - Random encounters and gigs scale with your **Networking** level & reputation.
- **Planned Districts & Quests** (`Murat + agent` designing specs in `docs/design/`):
  - **Beşiktaş:** Bustling streets, **UNICEF** volunteer side quest, **simitçi dayı** hustle, street photography, quick street food to restore hunger.
  - **Coffee Shops:** Sit down with your laptop to code, eavesdrop on startup chatter, meet random NPCs for Networking leads.
  - **Concerts & Shows (Stealth / Risk-Reward!):**
    - Try to **sneak into concerts** AND **sneak your camera inside** to shoot the show.
    - Getting caught = kicked out / **Health penalty** / fine; pulling it off = huge payout, killer album photos & clout!
  - **Karaköy Pier & Galata Rooftop:** Already scaffolded — expand with NPC schedules, shops, and photo spots.

---

## 5. Phase 4 — International Travel (Late-Game Motivation)

- **Destination Cities:** **Paris**, **Tokyo**, and more.
- **Plane Tickets & Economy:** Tickets are *expensive* — players need to grind gigs, upgrade gear, and build Networking to afford them.
- **Why Players Really Want to Go:** Each city should have its own **distinct vibe, exclusive photo subjects, rare camera/outfit shops, high-paying international gigs, and story arcs** (to be designed carefully by Murat + Dilay before coding).

---

## 6. Division of Work (Who Does What Next)

| Track | Owner | Status |
| :--- | :--- | :--- |
| Character redesign, hair & outfit concept art (external AI) | **Dilay** | In progress (user-side) |
| Room physics, UI/UX, Camera physics, Day/Health/Economy code | **Dilay (+ agent)** | Parked until specs & art refs are ready |
| Bedroom extra mini-game ideas | **Murat (+ agent)** | Ready for design (`needs-design`) |
| `world_bible.md` + Beşiktaş, coffee shop & concert-sneaking quest specs | **Murat (+ agent)** | Ready for design (`needs-design`) |
| Networking progression rules + Paris/Tokyo city hooks | **Murat (+ agent)** | Ready for design (`needs-design`) |

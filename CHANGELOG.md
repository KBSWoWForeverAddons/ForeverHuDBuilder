# Changelog

## [v1.5.0] - 2026-12-18
### Added
- **Hide if Not Learned (Ability Icons):** Added a **Hide if Not Learned** option on Ability Icons (`load.use_spellknown`) so untalented or unlearned abilities stay hidden until your character knows the spell.
- **Right-Click Preset Deletion:** Right-clicking any saved preset in the **Load Preset** menu now deletes it.

### Changed
- **Clickable Missing Buff Alerts by Default:** All Missing Buff alerts (`clickToCast`) now default to enabled across all class presets and new widgets, matching Paladin.
- **Center Ring Auto-Hide by Default:** Enabled **Hide Icon Until Active** (`onlyWhenActive = true`) on all class preset Center Rings so the center icon stays hidden until a proc or buff is active.
- **WoW Forever Preset Refinements:**
  - **Druid:** Updated all 4 specs to match WoW Forever (removed Berserk, Tiger's Fury, Lifebloom, and Omen of Clarity missing-buff alert; added **Shifting Power** `1322605`, **Challenging Roar**, **Demoralizing Roar**, **Swiftmend**, **Faerie Fire (Feral)**, **Nature's Grace** `16886`, and **Eclipse** `408248`; fixed **Feral Charge - Bear** `16979`; gated **Frenzied Regeneration** to Bear form; added the extra Feral top row).
  - **Warlock, Warrior, Hunter, Rogue:** Replaced passive `Nightfall` with **Shadow Trance** (`17941`) in the Warlock ring, and removed non-self-buff alerts (`Shield Block`, `Disarm`, `Sniper Training`, `Slice and Dice`) from Missing Buff slots.

### Fixed
- **Center Ring Inactive Glow:** Fixed Center Ring icons keeping their border glow while dimmed/inactive (`faAuraActive == 0`).
- **Feral Druid Multi-Spec Loading:** Updated Feral Cat/Bear exports to include `DRUID_FERAL_CAT`, `DRUID_FERAL_BEAR`, and `DRUID_FERAL_COMBAT` so Cat and Bear forms swap cleanly on any Feral Druid.
- **Player Class Load Filter on Export:** Exported HUDs now populate ForeverAuras' `class_and_spec` load table directly (and infer class from spec filters or current character when set to Any Class), ensuring **Player Class** stays checked on export.

## [v1.4.0] - 2026-12-18
### Added
- **Hide Until Usable & Hide Until Ready:** Added **Hide Until Usable** on Ability Icons (stays invisible until off cooldown and usable) and **Hide Until Ready** on Item Cooldowns (stays invisible while on cooldown or at 0 bag/charge count).
- **Dim Until Usable (Ability Icons):** Added a per-icon **Dim Until Usable** option that keeps conditional skills (such as *Hammer of Wrath*, *Execute*, *Overpower*, or *Riposte*) dimmed until they are actually usable.
- **In-Place Updates on Re-Import:** Exported HUDs now generate deterministic ForeverAuras `uid`s from the HUD and element names, so re-importing a HUD with the same **HUD Name** offers **Update** in ForeverAuras instead of creating a duplicate group.
- **8-Slot Proc / Ring Capacity:** Expanded the Proc / Ring control from 6 to **8** tracked buffs/seals (`2×4` layout) and added **Seal of the Crusader** to the built-in Paladin preset alongside brighter **Seal of Justice** (tan-brown) and **Seal of Wisdom** (sky-blue) ring colors.

### Fixed
- **Ability & Item Export Icons (`?` / Non-Form Icons):** Exported Ability Icons now pass numeric Spell IDs to `Cooldown Progress (Spell)` and set `displayIcon` on both Ability and Item exports, fixing `?` placeholders and missing `Any Form` icons in ForeverAuras.

## [v1.3.0] - 2026-12-18
### Added
- **Built-In Class Presets (All 9 Classes):** Added ready-to-export multi-spec presets for **Druid, Hunter, Mage, Paladin, Priest, Rogue, Shaman, Warlock, and Warrior** with class-tailored proc rings, abilities, and missing buff alerts.
- **Spec-Aware Filtering & Auto Preview:** Exported multi-spec ability variants now use native ForeverAuras `forever_spec` load filters, and the builder canvas automatically refreshes when you switch specs or talents in Auto preview mode.
- **Weapon Enchant Missing Buff Mode:** Missing Buff alerts now support tracking missing Main Hand / Off Hand weapon enchants (Imbue or Temporary Oil/Stone/Poison).
- **Glow Preview:** Added live glow previews to the Missing Buff and Active Aura property panels.

### Fixed
- **Click-to-Cast Remembered Icon Sync:** Fixed multi-buff Missing Buff alerts (such as Paladin Blessings) keeping the default icon after casting another buff from the list by removing sandbox-blocked `pcall` inside custom aura code and syncing ForeverAuras's nested `secretAura` missing-buff icon textures.
- **Paladin Preset Default Position:** Updated the Paladin preset's default HUD offset (`hudX = -13, hudY = -146, scale = 0.7`) to match in-game placement.

## [v1.2.1] - 2026-12-17
### Fixed
- **Missing Buff Click-to-Cast Overlay:** Fixed `aura_env` nil error in `OnShow`/`OnHide` hooks by capturing `local env = aura_env`, parented the `SecureActionButtonTemplate` overlay to `UIParent` with deferred coordinate/scale syncing so clicks register reliably out of combat, and added hover highlight/tooltip feedback.
- **Remember Last Cast Spell Tracking:** Updates `btn:SetAttribute("spell", ...)` and tooltip to the last-cast buff from a multi-buff list (such as Paladin Blessings).

## [v1.2.0] - 2026-12-17
### Added
- **Combo Points Tracker (`[CP] Combo Points`):** Drag-and-drop 5-pip Combo Points widget for Rogues and Feral Druids (Cat Form) with Circle, Diamond, or Bar shapes, configurable spacing, active/empty/5-CP finisher colors, optional Cat Form / Energy-only filter, and Hide at 0 Combo Points.
- **Marquee Selection & Layout Tools:** Drag a selection box on the Form canvas (or `Shift+Click`) to select multiple controls, move them as a group, and use **Align Top**, **Align Y (Center)**, **Align X (Column)**, **Center Group (X=0)**, **Space H / V** (with exact pixel gap and 2D row/column clustering), **Balance H / V**, and **Nudge Group (1px / Shift=6px)**.
- **30-Step Undo History:** Added an **Undo** button on the bottom bar covering moves, resizes, adds, clones, deletes, conversions, and alignment/spacing actions.
- **Reverse `!WA:2!` Importer:** Added an **Import `!WA:2!`** button to decode existing ForeverAuras/WeakAuras strings back onto the Form (auto-centered while preserving on-screen placement) for easy tweaking and re-export.
- **Missing Buff Click-to-Cast:** Added **Click icon to cast buff (OOC)** and **Remember last cast (for multi-buff lists)** options to Missing Buff alerts.
- **Class Group Icons & Load Filtering:** Exported HUDs now use each class's default WoW class icon and apply **Player Class** load filtering to both the root group and child auras.
- **Hide in Caster / Humanoid Form:** Added an option on Resource Bars to hide while in Humanoid/Caster form.

### Fixed
- **Druid Auto Resource Bar:** Fixed `powertype` condition checks (`op = "=="`) so the bar switches colors and text formatting when shifting into Bear or Cat form.
- **Multi-Form Spell IDs:** Multi-variant Ability Icons with numeric Spell IDs now automatically enable `use_exact_spellName` across cooldown, usable, and range triggers.
- **Spellbook Compatibility & Unique IDs:** Opening the Spellbook or Blizzard panels no longer closes the HUD Builder, and newly added widgets are guaranteed unique IDs after `!WA:2!` imports.
- **Previous v1.2.0 Foundations:** Multi-Form Ability Slots (`[1]` `[2]` `[3]`), Mouse Resizing (8 grab handles), Right-Click Clone/Center/Delete, Low Resource Tint, Item & Equipment Slot Cooldowns, and Hide Until Usable / Hide Until Ready.

## v1.1.0
- Upgraded **ForeverHuDBuilder** into a VB6-style **Visual HUD Form Designer**:
  - Expanded **User Form** canvas (`880 x 420` HUD pixels) pre-loaded with the default symmetrical layout and generous extra space on all sides.
  - Added left-side **Toolbox** (click or drag-and-drop onto the Form) with 6 movable, resizable control types: **Ability Icon**, **Missing Buff Alert**, **Active Buff / Target DoT**, **Proc / Ring**, **Resource Bar**, and **Text Readout**, plus **Clone**, **Delete**, and **Clear Form** / **Default Layout** actions.
  - Added **VB6 Dot Grid** with **Snap to Grid** toggle (`2px` / `6px` / `10px` / `16px`), free-pixel dragging mode (via checkbox or holding `Alt`), and editable `X` / `Y` / `W` / `H` geometry boxes.
  - Made all Ability Icon visual effects optional and customizable (Ready Glow type & tint, Out-of-Range glow or Solid Border & color, and Static Border styles).
  - Dropping a WoW Spellbook/Action Bar spell onto empty Form space now auto-creates an Ability Icon at the drop position.
  - Automatic migration of v1.0.0 saved presets into movable Form controls.

## v1.0.0
- Initial release of **ForeverHuDBuilder** for WoW: Forever (`16001`) and ForeverAuras `1.4.71`.

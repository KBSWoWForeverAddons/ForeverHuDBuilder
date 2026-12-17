# ForeverHuDBuilder

Visual HUD WeakAura template builder for **World of Warcraft: Forever** (`Interface: 16001`) and **ForeverAuras 1.4.71**.

Build a clean, consistent class HUD for **any class** without wrestling with WeakAura triggers, coordinates, or load conditions — then import it into ForeverAuras in one click or export a native `!WA:2!...` string to share.

## Features

- **Visual Drag-and-Drop HUD Canvas**
  - **12 Core Ability Slots:** Two symmetrical rows of 3 slots on each side of the center ring (blank slots are automatically omitted on export).
  - **Center Buff / Seal / Stance / Proc Ring:** Up to 6 tracked buffs with customizable ring colors + center icon.
  - **3 Right-Side Missing Buff Alerts:** Single-buff or comma-separated multi-buff reminders with optional low-duration warnings and glow.
  - **Resource Bar & Health %:** Configurable for Mana, Rage, Focus, Energy, or Runic Power with custom bar color, `%` vs raw value display, OOC visibility toggle, and optional **Hide While Mounted / Flying** toggle.
- **Mount / Flight Friendly Cooldowns:** Core ability icons stay visible and bright while walking, riding, or flying — dimming **only** when actually on cooldown.
- **Per-Slot Options:** Toggle dim-on-cooldown, golden ready glow, blue out-of-range border, combat-only visibility, and exact Spell ID matching.
- **Native ForeverAuras 1.4.71 Export & Direct Import:** Uses ForeverAuras's `LibSerialize` + `LibDeflate` and `ForeverAurasAPI:ImportAura` for one-click import or copyable `!WA:2!...` import strings with unique UIDs and HUD-name prefixes so multiple class HUDs never overwrite each other.
- **Saved Presets & Minimap Access:** Save/load multiple HUD templates in `ForeverHuDBuilderDB`, open via the custom HUD minimap button, Addon Compartment, or slash commands.

## Usage

- **Open / Close:** Click the minimap button or type `/fhud` (also `/foreverhud`, `/foreverhudbuilder`).
- **Toggle Minimap Button:** `Shift + Right-Click` the minimap icon or type `/fhud minimap`.
- **Reset to Blank:** Click **Reset Blank** or type `/fhud reset`.

### Building a HUD
1. Enter a **HUD Name** (used to name the imported ForeverAuras group and all child auras) and pick a **Class**.
2. Drag spells directly from your **Spellbook or Action Bar** onto any slot, or click a slot to type a Spell Name / ID and customize options.
3. Click **Import Into ForeverAuras** for one-click import, or **Generate Import String** to copy and share.

## Requirements

- World of Warcraft: Forever (`Interface: 16001`)
- **ForeverAuras** (`1.4.71` or compatible)

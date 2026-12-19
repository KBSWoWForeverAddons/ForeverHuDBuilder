# ForeverHuDBuilder

Visual VB6-style HUD Form Designer and WeakAura builder for **World of Warcraft: Forever** (`Interface: 16001`) and **ForeverAuras 1.4.71**.

Design a custom class HUD for **any class** by starting from a built-in **Class Preset** or dragging controls from a **Toolbox** onto a spacious **User Form**, dropping spells straight from your WoW Spellbook/Action Bar, and importing directly into ForeverAuras in one click.

## Features

- **Built-In Class Presets (All 9 Classes):** Ready-to-export multi-spec presets for **Druid, Hunter, Mage, Paladin, Priest, Rogue, Shaman, Warlock, and Warrior** with native ForeverAuras spec load filtering (`forever_spec`), live Auto Spec previewing, and class-appropriate proc rings, abilities, and buff alerts.
- **VB6-Style User Form & Toolbox (`880 × 420` HUD px canvas)**
  - Starts pre-populated with the symmetrical default HUD layout (`3×2` left ability icons, Center Ring, `3×2` right ability icons, Resource Bar + Health %, and 3 Right-Side Missing Buff Alerts), with generous extra room on all four sides to move or add more controls.
  - **Snap-to-Grid + Free Pixel Dragging:** Starts with a VB6 dot grid and Snap-to-Grid enabled (`2px` / `6px` / `10px` / `16px` steps). Uncheck **Snap to Grid** (or hold **`Alt`** while dragging) for 1-pixel free dragging, or type exact **`X`**, **`Y`**, **`W`**, **`H`** values in the Properties panel.
  - **Toolbox Controls (Click or Drag onto Form):**
    1. **Ability Icon (`CD`):** Cooldown tracker with completely optional **Ready Glow** (Button Overlay, Pixel Glow, Autocast Shine, Proc Glow + custom tint), optional **Out-of-Range Indicator** (Button Overlay, Pixel Border, Solid Border, Autocast Shine + custom color), optional **Static Border** (`None`, `1 Pixel`, `Square White`, `Blizzard Tooltip`, `Blizzard Dialog`), optional **Low Resource Tint** (customizable blue tint when lacking Rage/Energy/Mana), **Dim Until Usable** (keep dimmed until usable, e.g. *Hammer of Wrath* / *Execute*), and **Hide Until Usable** (stay hidden until off cooldown and usable).
    2. **Item Cooldown (`ITEM`):** Tracks any item cooldown by Item ID, Item Name, drag-and-drop from Bags, or Equipped Slot (`Trinket 1`, `Trinket 2`, `Gloves`, `Belt`, `Cloak`, `Boots`, `Helm`), with optional Bag/Charge Count, Dim at 0 Count, Ready Glow, **Hide Until Ready** (stay hidden while on cooldown or at 0 count), and 1-click `Spell CD <-> Item CD` conversion.
    3. **Missing Buff Alert (`MISS`):** Single-buff, comma-separated multi-buff (with optional **Click-to-Cast** & **Remember Last Cast**), or **Weapon Enchant** reminder (Main Hand / Off Hand, Imbue or Temporary Oil/Stone/Poison) with optional low-duration threshold, glow, and border.
    4. **Active Buff / Target DoT (`AURA`):** Tracks active buffs/procs on `Player` or debuffs/DoTs on `Target`, with optional minimum stack gating (e.g. `5` stacks), timer, stack count, and glow.
    5. **Proc / Ring (`RING`):** Glowing circular progress ring + optional center icon for stances, seals, or instant-cast procs.
    6. **Resource Bar (`BAR`):** Resizable Mana, Rage, Focus, Energy, Runic Power, or Health bar with custom colors and border styles.
    7. **Text Readout (`TXT`):** Color-coded Health + %, Health %, Power %, Current Power, or Target Health %.
  - **Smart Spellbook & Bag Drops:** Drop a spell from your Spellbook/Action Bar or an item from your Bags onto an existing control to assign it (converting `Spell <-> Item` automatically) — or drop onto **empty form space** to auto-create a new icon right where you dropped it!
- **Mount / Flight Friendly Cooldowns:** Ability icons stay visible and bright while walking, riding, or flying — dimming **only** when actually on cooldown.
- **Native ForeverAuras 1.4.71 Export & Direct Import (with In-Place Updates):** Uses ForeverAuras's `LibSerialize` + `LibDeflate` and `ForeverAurasAPI:ImportAura` for one-click import or shareable `!WA:2!...` strings, with deterministic `uid`s so re-importing the same **HUD Name** updates your existing HUD in-place instead of creating a duplicate.

## Usage

- **Open / Close:** Click the minimap button or type `/fhud` (`/foreverhud`, `/foreverhudbuilder`).
- **Toggle Minimap Button:** `Shift + Right-Click` the minimap icon or type `/fhud minimap`.
- **Restore Default Layout:** Click **Default Layout** or type `/fhud reset`.
- **Start From Empty Form:** Click **Clear Form** and drag controls from the Toolbox.

## Requirements

- World of Warcraft: Forever (`Interface: 16001`)
- **ForeverAuras** (`1.4.71` or compatible)

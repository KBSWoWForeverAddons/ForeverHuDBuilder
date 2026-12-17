# Changelog

## v1.2.0
- **Multi-Form Ability Slots:** One Ability Icon can now hold up to 3 skills (`[1]` `[2]` `[3]`), each tied to a Form/Stance (Druid Bear/Cat/Moonkin/Tree/Travel/Humanoid, Warrior stances, Rogue Stealth, Priest Shadowform, Shaman Ghost Wolf). The icon swaps instantly when you shapeshift, even in combat.
- **Druid Auto Resource Bar:** New `Auto (Form / Druid)` resource that follows the active form's power (Rage in Bear, Energy in Cat, Mana otherwise) with matching color and text.
- **Mouse Resizing:** 8 VB6-style grab handles on the selected control, with smart flush snapping to neighboring controls' edges.
- **Easier Deleting:** Right-click any control on the Form for Clone / Center / Delete, plus Clone/Delete buttons in the Properties panel.
- **Low Resource Tint:** Optional per-icon `Low Resource Tint` toggle + color swatch (defaults to action-bar blue) on Ability Icons using ForeverAuras's `insufficientResources` check.
- **Item & Equipment Slot Cooldowns:** Added `[ITEM] Item Cooldown` control supporting Item ID, Item Name, drag-and-drop directly from Bags/Character Sheet, and Equipment Slot tracking (`Trinket 1`, `Trinket 2`, `Gloves`, `Belt`, `Cloak`, `Boots`, `Helm`), with optional Bag/Charge Count, Dim at 0 Count, Ready Glow, and 1-click `Spell CD <-> Item CD` slot conversion.
- **Hide Until Usable / Hide Until Ready:** Added `Hide Until Usable` on Ability Icons (invisible until off cooldown AND usable — great for reactive/execute skills like *Execute*, *Overpower*, *Riposte*, *Hammer of Wrath*) and `Hide Until Ready` on Item Cooldowns (invisible while on cooldown or at 0 bag/charge count).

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

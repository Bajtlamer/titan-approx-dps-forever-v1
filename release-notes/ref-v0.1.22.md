# Titan Approx DPS 0.1.22

Update from 0.1.21.

## Changed

- Titan Panel is optional. The addon detects Titan Panel at login and registers itself as a Titan plugin only when it is loaded. Without Titan Panel the minimap launcher is always visible (it is the only launcher), and `/tadps minimap` explains why it stays shown.
- The hover summary on the Titan plugin and on the minimap launcher lists only the weapons equipped right now (main hand, off hand, ranged). Unequipped weapons, spells without a weapon, pet and other damage are shown only in the detailed results window. An equipped weapon without recorded fights in the current scope is listed with a note. Shields and other non-weapon off-hand items are not listed.
- Right click > Equipped weapon results lists the equipped weapons with every spell, plus a link to the detailed reports for the rest. The weapon visibility menu is renamed to Weapons in detailed reports: hiding a weapon filters the results window, while an equipped weapon always stays in the summary.
- The summary refreshes when equipment changes.

Existing statistics and SavedVariables are preserved.

Validation: full tools/check.py suite, including a new launcher test (equipped weapons only, placeholder for a weapon without fights, shield skipped, hidden equipped weapon kept, Titan detection, minimap launcher forced visible without Titan).

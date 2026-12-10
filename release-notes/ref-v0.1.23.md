# Titan Approx DPS 0.1.23

Update from 0.1.22.

## Changed

- Dual wield: melee auto-attack swings are now recorded for the weapon pair and shown in the summary as "Both hands: main hand + off hand", with typical DPS, records and damage. The native damage meter reports all swings as one Auto Attack total without the hand, so the swings are not split between the weapons and the off hand is never credited on its own. Before, these swings went to the unassigned melee group, which 0.1.22 no longer shows in the summary, so the off hand looked as if it collected nothing.
- In the summary, the off hand points to the Both hands entry, and the main hand notes that its swings are listed there. Main-hand abilities (for example Sinister Strike) stay on the main hand.
- Swings without player-origin evidence, and swings with an off-hand item that is not proven to be a weapon, stay in the unassigned melee group as before.
- Existing fights are regrouped automatically from the stored history. Protected records are rebuilt once from retained fights for the new pair group; existing records are only ever raised, never lowered.

Existing statistics and SavedVariables are preserved. Damage totals are regrouped from all stored data. Typical DPS statistics from fights already retired from the retained history keep their earlier grouping.

Validation: full tools/check.py suite, including dual-wield attribution (pair group, no single-hand credit, unknown-origin and unproven off-hand guards), the summary pair entry and the one-time record backfill.

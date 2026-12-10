# Titan Approx DPS 0.1.24

Update from 0.1.23.

## Added

- Rogue poisons are credited to weapons. At combat start the addon now records which temporary enchant (poison) each hand carries. Instant Poison and Deadly Poison damage then goes to the hand that carried that poison, or to Both hands when both hands carried it. Different poisons on the two hands are told apart by their spell IDs.
- When the enchant ID is not a known poison, the damage is still assigned if only one hand carried any enchant, or if both hands carried the same one (Both hands). Two different unknown enchants, a hand with a different known poison, missing player-origin evidence, and fights recorded before this version leave the damage in "Your spells: weapon not identified", as before.
- Poison damage counts as ability damage of the weapon, not as auto-attack damage.
- Data tab: "Weapon enchants at latest fight start" shows the raw enchant IDs per hand and the poison they map to. Right click > Ability rules explains the poison rule for rogues.

## Limits

- Poison damage spell IDs come from the Forever simulator plus the classic IDs. The poison enchant IDs are the classic ones and still need confirming on Forever; if the Data tab shows an ID marked "not a known poison" while a poison is applied, report it. Raw IDs are stored, so a corrected list also fixes recorded fights.
- A poison applied during a fight is not seen until the next fight starts.

Existing statistics and SavedVariables are preserved.

Validation: full tools/check.py suite, including a new poison suite (known, unknown and unreadable enchant IDs, per-hand and pair attribution, guards, snapshot format, Data tab text).

# Titan Approx DPS 0.1.21

Update from 0.1.20.

## Fixed

- A recipe tooltip (Pattern, Plans, Schematic, Formula) showed the "effect of this item" comparison and a calibrated damage estimate for the item it teaches, as if the recipe were wearable. Recipe tooltips are now left alone: neither the recipe nor the crafted item shown inside it is compared. Hovering the crafted item itself still shows the comparison.

Existing statistics and SavedVariables are preserved.

Validation: full tools/check.py suite, including a recipe tooltip test (recipe link, crafted item inside the recipe, the item itself).

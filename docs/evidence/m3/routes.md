# M3 route evidence (automated, 2026-12-19)

Source: `test/game/campaign_test.gd`, run headless with Godot 4.7.1 (54/54 tests pass in the full suite).
These are automated results, not a playtest.

| Route | Depot | Fights on the way to the sluice | Test |
|---|---|---|---|
| Signal Loft | Loft on plot 1 | Bell Orchard (slipped through); Maintenance Hall empty | test_signal_loft_route_empties_the_patrol_hall |
| Rain Garden | Garden on plot 1 | none | test_rain_garden_route_reaches_the_sluice_without_a_fight |
| Neither | empty | Bell Orchard and Maintenance Hall, both slipped through; leg wounds persist | test_third_route_slips_through_both_fights |

Other gate checks: off-power structures do nothing (test_a_structure_off_power_does_nothing_in_the_field),
salvage banks once after reload (test_salvage_banks_once_even_after_reload), no saving mid-expedition.

Screenshots (scripted with DevTraces, captured under xvfb): depot_loft.png, map_loft.png,
map_garden.png, patrol_fight.png, lure_home.png. Inspected by the agent for layout only.

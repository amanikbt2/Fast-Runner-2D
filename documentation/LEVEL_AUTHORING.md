# Level authoring

Edit `resources/levels/levels.json`. Each object defines a title, description, world length, auto-run speed and arrays of platforms, coins, hazards, enemies and power-ups. Platform entries are `[left_x, top_y, width, "grass|rock|crumble"]`; coin entries are `[x, y]`; enemies and power-ups include their kind as the last string. Keep the next platform reachable within the player's configurable jump distance (currently about 270 pixels at base speed) and ensure the final safe ground extends past the finish gate.

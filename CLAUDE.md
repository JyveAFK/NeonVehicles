# NeonVehicles: notes for Claude

- Read [CODEMAP.md](CODEMAP.md) first, then the part of [neon_vehicles/CODEMAP.md](neon_vehicles/CODEMAP.md) you need. Open only the scripts it points to. Design: [neon_vehicles/docs/DESIGN.md](neon_vehicles/docs/DESIGN.md).
- This repository is public: nothing from the private NeonPizza comes here.
- [BubbleCity](https://github.com/JyveAFK/BubbleCity) and the games hold fixed copies of `neon_vehicles/`. So everything stays inside that folder, and it never names a city or a game: check
  with `godot --headless --path . -s neon_shared/tools/check_layers.gd`. What it needs from a game it asks for through something of its own (`WreckRules.resNow`, `VehicleEditor.cbIsSold`, `Rider`).
  Which vehicles a game uses, their prices, unlocks and liveries belong to that game.
- Vehicle designs are kept together here (Jyve, 2027-01-02), boats and flying craft for the background too. The exception is the ferries, which are in BubbleCity because their decks and ramps have to fit its docks. In any doubt
  about where a vehicle belongs, ask Jyve.
- `neon_shared/`, `addons/model_override/` and `tools/`: fixed copies from their own repositories (`parts.cfg`). Never change them here. Make the change there, then bring it in with
  `godot --headless --path . -s neon_shared/tools/parts.gd -- --update=<folder>`. Before opening a PR, run the same without the part after `--`: it must end in "ALL GOOD".
- Code style: datatype prefixes (flt, int, bol, vc3...) plus explicit types, e.g. `var intHealth: int = 100`; never `:=`.
- No shadowed names (Jyve): a parameter or local variable never has the same name as a class member, a function or anything else that sets off Godot's `SHADOWED_*` warnings.
- No GDScript warnings of any kind (Jyve, 2026-12-30). Before opening a PR, run `godot --headless --path . -s neon_shared/tools/check_warnings.gd`: it must end in "ALL GOOD".
  Fix the cause; use `@warning_ignore("...")` only on a single line that means it. Never turn a warning off in the project settings.
- Never build a feature or a change until Jyve says to. Then test it in Godot yourself.
- Changes go in as PRs; Jyve approves before merging. Several PRs in different repositories: say the merge order first.
- A PR that adds, moves, renames or repurposes a script must update neon_vehicles/CODEMAP.md in the same PR, and CODEMAP.md if it names that script.
- After changing a hull or a flying part, run `godot --headless --path . -s neon_vehicles/tools/check_flyers.gd`: it must end in "ALL GOOD".

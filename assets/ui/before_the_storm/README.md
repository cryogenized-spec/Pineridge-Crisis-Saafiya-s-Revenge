# Before the Storm — UI overlay

Independent preview scene: `res://scenes/before_the_storm.tscn`. Run the scene directly in Godot 4.4; the project's current main scene remains unchanged. The approved 2048×682 garage artwork is fitted without distortion; narrower windows crop the quiet right side. Each right-hand panel preserves its aspect ratio. PNGs must be installed under this directory using the exact paths below. They are not bundled in this commit because the chat-to-GitHub binary transfer was unavailable.

- `garage_background.png`
- `attributes_panel.png`
- `loadout_panel.png`
- `journal_panel.png`
- `rose_cursor.svg` (committed; horizontal neon crimson rose)

Hover or use Up/Down to select, click or Enter to activate. The rose and subtle highlight are live, not baked into the artwork. The three pages switch immediately. Start, settings and exit emit host signals; mission routing is intentionally not bound to the existing district scene because the cinematic/interlude order has not been implemented. The host supplies character data and journal entries; stat allocation emits a request and must be handled by the profile owner. Loadout artwork is a blank equipment canvas; live slots and drag/drop are a later integration. Missing PNGs use a minimal preview instead of breaking scene import. Godot runtime validation is pending.

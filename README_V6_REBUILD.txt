TeungHeui Roblox Lua GUI — V6 rebuild

Entry point
- Run load.lua from an executor that supports readfile() and loadstring().
- Keep all .lua files in the executor's current working folder.
- Module order: gui.lua, setting.lua, home.lua, fight.lua, aim.lua, esp.lua, farm.lua, customize.lua, op.lua.
- fight1.lua is retained as the legacy overlapping implementation and is not loaded. Its slider drag-blocker behavior is merged into fight.lua.

Settings
- setting.lua owns the centralized JSON persistence file: TeungHeui_Settings_v6.json.
- Save categories: Features, Combo, AimGUI, GUI, Transparency, Loveboard.
- The Settings page has one Auto Save toggle; its arrow expands the individual category toggles.
- Turning Auto Save off turns every category off and removes/invalidates the old snapshot so stale settings are not restored on the next run.
- Disabled categories are excluded from save and restore.
- Changes are saved automatically after registered callbacks and by a throttled scan of registered values; there is no manual Save Now or Reset button.
- Persistence requires executor readfile/writefile support; delfile is used when available, with a disabled marker fallback.

Verification notes
- All supplied Lua source files were retained and read during the rebuild.
- Lexical block/delimiter checks were run; the unchanged Farm source contains a construct that the lightweight checker flags, so this is not represented as a compiler pass.
- Home retains the original V6 profile/status composition; game name, online count, user ID and player status are populated/refreshed safely.
- Every scrolling tab receives a compact 0.90 content scale and tighter padding.
- No Roblox client/executor runtime was available in this environment; Roblox runtime behavior is not claimed as tested.
- The source still depends on the original game remotes, game hierarchy, and executor-specific hook APIs used by the supplied implementation.

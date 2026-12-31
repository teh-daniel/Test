TeungHeui Roblox Lua GUI — V6 rebuild

Entry point
- Run load.lua from an executor that supports readfile() and loadstring().
- Keep all .lua files in the executor's current working folder.
- Module order: gui.lua, setting.lua, home.lua, fight.lua, aim.lua, esp.lua, farm.lua, customize.lua, op.lua.
- fight1.lua is retained as the legacy overlapping implementation and is not loaded. Its slider drag-blocker behavior is merged into fight.lua.

Settings
- setting.lua owns the centralized JSON persistence file: TeungHeui_Settings_v6.json.
- Save categories: Features, Combo, AimGUI, GUI, Transparency, Loveboard.
- Disabled categories are excluded from save and restore.
- Persistence requires executor readfile/writefile support. Reset deletion additionally uses delfile when available.
- Auto-save defaults on to preserve the previous Combo auto-save behavior; it can be disabled in Settings.

Verification notes
- All supplied Lua source files were retained and read during the rebuild.
- A lexical block/delimiter balance check passed for all Lua files.
- No Roblox client/executor runtime was available in this environment; Roblox runtime behavior is not claimed as tested.
- The source still depends on the original game remotes, game hierarchy, and executor-specific hook APIs used by the supplied implementation.

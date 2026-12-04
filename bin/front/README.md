Bitmap Font Generator
===
Frontend interface for the haxe-bmfg.

Use File > Open to select one or more TTF or previously exported JSON files.
The scrollable list on the right keeps the selected files for the current
session; select an entry to display it. Rebake and Export apply to the selected
TTF, and each TTF retains its last rebaked size while switching fonts. JSON
entries are for preview only and require their matching TGA atlas.

`Editor.cs` contains the reusable engine lifecycle, logging, and input
integration. `Editor.Font.cs` supplies the font UI and its keyboard shortcuts
through optional partial-method hooks; `Editor.Designer.cs` defines the UI.
To reuse the engine part, provide a form designer with `view_extern` and
`console` controls and the supporting `ExternView`, `Externs`, `KeyMapper`,
and `MouseButtonMapper` classes. Update the native DLL bindings as needed for
the new application.

The frontend runs the engine on the WinForms UI thread using a 17 ms timer
(approximately 59 FPS at most). Slow frames may run less often, and update
delta time is capped at 0.1 seconds to avoid large simulation jumps.

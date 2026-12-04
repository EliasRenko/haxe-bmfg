haxe-bmfg
===
Simple bitmap font generator from ttf files. 

On Windows, run `haxe build.hxml` from the repository root to build the native
DLL and the C# frontend. This requires the local frontend project at
`bin\front\csharp-bmfg.csproj`, the .NET SDK, hxcpp, and the sibling
`haxe-native` and `haxe-application` libraries. The executable, native DLLs,
and resources are placed in `bin\front\bin\Debug`.

Imported fonts are packed together into an automatically sized rectangular
atlas. Glyph rectangles are measured and placed before rasterization; the
editor status bar shows the current atlas dimensions. The packing is
heuristic, not guaranteed to find the smallest possible rectangle, and is
limited to 8192 pixels per side. Explicit nonzero dimensions remain supported
by the native rebake API.

The font preview uses a world-space checkerboard background. Its shader
uniforms can be configured from Haxe, for example:

```haxe
state.checkerboard.shader.setUniform("uColorA", [0.2, 0.2, 0.2]);
state.checkerboard.shader.setUniform("uColorB", [0.3, 0.3, 0.3]);
state.checkerboard.shader.setUniform("uCellSize", 16.0);
```

Colors are RGB components in the range 0–1, and cell size is a positive
world-space value. The background follows an unrotated orthographic camera.

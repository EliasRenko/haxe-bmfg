package;

import State;
import App;
import Renderer;
import Logger;
import utils.FontBaker;
import utils.BakedFontData;
import display.BitmapFont;
import display.Checkerboard;
import display.Text;
import entity.DisplayEntity;
import loaders.FontLoader;
import KeyCode;

/**
 * FontBakerState - Test state for baking TrueType fonts to bitmap atlases
 * 
 * This state demonstrates using stb_truetype to generate font atlases
 * from .ttf files. The baked fonts can then be used with the existing
 * BitmapFont/Text rendering system.
 */
class FontBakerState extends State {
    
    public var checkerboard(default, null):Checkerboard;
    private var bitmapFont:BitmapFont;
    private var displayText:Text;
    private var fontEntity:DisplayEntity;
    private var currentFontSize:Float = 20.0;
    private var fontPath:String;
    private var outputName:String;
    private var cachedFontBytes:haxe.io.Bytes;
    private var cachedFontName:String;
    private var cachedFontPath:String;
    private var currentBakedData:BakedFontData;
    private var fontSources:Array<{path:String, name:String, bytes:haxe.io.Bytes, size:Float}> = [];
    private var selectedFontIndex:Int = -1;
    private var bakedFirstChar:Int = 32;
    private var bakedNumChars:Int = 96;
    
    public function new(app:App) {
        super("FontBakerState", app);
    }
    
    override public function init():Void {
        super.init();
        
        // Set up orthographic camera for 2D text rendering
        camera.ortho = true;
        checkerboard = new Checkerboard(app.renderer, camera);
        
        // Log camera and window info for debugging
        Logger.logInfo(0, "=== Camera Setup ===");
        Logger.logInfo(0, "Window size: " + app.window.size.x + "x" + app.window.size.y);
        Logger.logInfo(0, "Camera ortho: " + camera.ortho);
        Logger.logInfo(0, "Camera zoom: " + camera.zoom);
        Logger.logInfo(0, "Camera position: (" + camera.x + ", " + camera.y + ", " + camera.z + ")");
        
        trace("");
        trace("Press ESC to exit");
        trace("Press P to increase font size");
        trace("Press O to decrease font size");
    }
    
    /**
     * Import font - Load TTF, bake to RAM texture, display without exporting files
     * @param fontPath Path to the TTF font file
     * @param fontSize Font size in pixels
     */
    public function importFont(fontPath:String, fontSize:Float):Void {
        Logger.logInfo(0, 'importFont called with path: "$fontPath", size: $fontSize');
        
        try {
            // Update current settings
            this.fontPath = fontPath;
            this.currentFontSize = fontSize;
            var fileName = getFontName(fontPath);
            var found = -1;
            for (i in 0...fontSources.length) {
                if (fontSources[i].path == fontPath) {
                    found = i;
                    break;
                }
            }

            var fontBytes = sys.io.File.getBytes(fontPath);
            if (found >= 0) {
                fontSources[found].bytes = fontBytes;
                fontSources[found].size = fontSize;
                selectedFontIndex = found;
            } else {
                fontSources.push({path: fontPath, name: fileName, bytes: fontBytes, size: fontSize});
                selectedFontIndex = fontSources.length - 1;
            }
            
            // Bake to RAM and display (without file export)
            Logger.logInfo(0, 'Baking font to RAM (no file export)...');
            bakeFontToRAM(fontPath, fontSize);
            
        } catch (e:Dynamic) {
            Logger.logError(0, 'Error in importFont: $e');
            throw e;
        }
    }

    public function clearFonts():Void {
        fontSources = [];
        selectedFontIndex = -1;
        cachedFontBytes = null;
        cachedFontName = null;
        cachedFontPath = null;
        currentBakedData = null;
        releaseDisplayedFont(app.renderer);
    }
    
    /**
     * Export the currently imported/baked font to disk
     * Must call importFont() first to have font data to export
     * @param outputPath Full path where to save (e.g., "C:\\fonts\\arial_20" or with .json extension)
     */
    public function exportFont(outputPath:String):Void {
        Logger.logInfo(0, 'exportFont called with path: "$outputPath"');
        
        try {
            // Validate that we have baked data to export
            if (currentBakedData == null) {
                throw "No font data to export. Call importFont() first!";
            }
            
            // Remove any extension if present (.json or .tga)
            var basePath = outputPath;
            var lowerPath = outputPath.toLowerCase();
            if (StringTools.endsWith(lowerPath, ".json")) {
                basePath = outputPath.substring(0, outputPath.length - 5);
            } else if (StringTools.endsWith(lowerPath, ".tga")) {
                basePath = outputPath.substring(0, outputPath.length - 4);
            }
            
            // Extract just the filename for logging
            var lastSlash = Std.int(Math.max(basePath.lastIndexOf("/"), basePath.lastIndexOf("\\")));
            var fileName = basePath.substring(lastSlash + 1);
            var dirPath = basePath.substring(0, lastSlash + 1);
            
            // Store output name
            this.outputName = fileName;
            
            Logger.logInfo(0, 'Exporting current font data as: "$fileName"');
            Logger.logInfo(0, 'To directory: "$dirPath"');
            
            // Export to disk using the base path (without extension)
            repackAllFonts(0, 0, bakedFirstChar, bakedNumChars);
            var sources:Array<{name:String, sourceBase64:String, size:Int}> = [];
            for (source in fontSources) {
                sources.push({
                    name: source.name,
                    sourceBase64: haxe.crypto.Base64.encode(source.bytes),
                    size: Std.int(source.size)
                });
            }
            currentBakedData.exportPackage(basePath, sources);
            Logger.logInfo(0, "Font exported successfully!");
            
        } catch (e:Dynamic) {
            Logger.logError(0, 'Error in exportFont: $e');
            throw e;
        }
    }
    
    /**
     * Load and display a previously exported font
     * @param outputName Output name (without extension) of the baked font files
     */
    public function loadFont(outputName:String):Void {
        Logger.logInfo(0, 'loadFont called with outputName: "$outputName"');
        
        try {
            this.outputName = outputName;
            setupBakedFont(app.renderer, outputName);
        } catch (e:Dynamic) {
            Logger.logError(0, 'Error in loadFont: $e');
            throw e;
        }
    }
    
    /**
     * Bake font to RAM texture and display (no file export)
     */
    private function bakeFontToRAM(fontPath:String, fontSize:Float):Void {
        var separator = "";
        for (i in 0...60) separator += "=";
        
        Logger.logInfo(0, separator);
        Logger.logInfo(0, 'Baking font to RAM at ${fontSize}px (no export)');
        Logger.logInfo(0, '  Input: "$fontPath"');
        Logger.logInfo(0, separator);
        
        try {
            // Extract font name from path
            var lastSlash = Std.int(Math.max(fontPath.lastIndexOf("/"), fontPath.lastIndexOf("\\")));
            var fileName = fontPath.substring(lastSlash + 1);
            if (fileName.indexOf(".") > 0) {
                fileName = fileName.substring(0, fileName.lastIndexOf("."));
            }
            
            // Load font bytes from disk only if not cached or different font
            if (cachedFontBytes == null || cachedFontPath != fontPath) {
                Logger.logInfo(0, "Loading font bytes from disk: " + fontPath);
                cachedFontBytes = sys.io.File.getBytes(fontPath);
                cachedFontName = fileName;
                cachedFontPath = fontPath;
            } else {
                Logger.logInfo(0, "Using cached font bytes for: " + fileName);
            }
            
            var bakedData = repackAllFonts(0, 0, 32, 96);
            bakedFirstChar = 32;
            bakedNumChars = 96;
            
            Logger.logInfo(0, "Font baked to RAM, setting up display...");
            setupBakedFontFromData(app.renderer, bakedData, selectedFontIndex);
        } catch (e:Dynamic) {
            Logger.logError(0, 'Font RAM baking failed: $e');
            throw e;
        }
    }
    
    /**
     * Setup and display font from in-memory data
     */
    private function setupBakedFontFromData(renderer:Renderer, bakedData:BakedFontData, faceIndex:Int = 0):Void {
        Logger.logInfo(0, "");
        Logger.logInfo(0, "Setting up font from in-memory data...");
        
        try {
            var faceIdx = faceIndex >= 0 && faceIndex < bakedData.faces.length ? faceIndex : 0;
            var face = bakedData.faces[faceIdx];
            var atlasFileName = bakedData.fontName + ".tga";
            var fontDataJson = {
                font: {
                    info: {
                        _face: face.fontName,
                        _size: Std.string(face.fontSize),
                        _bold: "0",
                        _italic: "0",
                        _charset: "",
                        _unicode: "1",
                        _stretchH: "100",
                        _smooth: "0",
                        _aa: "1",
                        _padding: "1,1,1,1",
                        _spacing: "1,1",
                        _outline: "0"
                    },
                    common: {
                        _lineHeight: Std.string(face.lineHeight),
                        _base: Std.string(face.base),
                        _scaleW: Std.string(bakedData.atlasWidth),
                        _scaleH: Std.string(bakedData.atlasHeight),
                        _pages: "1",
                        _packed: "0",
                        _alphaChnl: "0",
                        _redChnl: "4",
                        _greenChnl: "4",
                        _blueChnl: "4"
                    },
                    metrics: face.metrics,
                    pages: {
                        page: {
                            _id: "0",
                            _file: atlasFileName
                        }
                    },
                    chars: {
                        char: face.chars
                    }
                }
            };
            
            var fontData = FontLoader.load(haxe.Json.stringify(fontDataJson));
            Logger.logInfo(0, 'Font data created, characters: ${Lambda.count(fontData.chars)}');
            
            // Log font metrics for debugging
            if (fontData.chars.exists(65)) { // 'A' character
                var charA = fontData.chars.get(65);
                Logger.logInfo(0, 'Sample char "A": width=${charA.width}, height=${charA.height}, advance=${charA.xadvance}');
            }
            Logger.logInfo(0, 'Font metrics - base: ${fontData.base}, lineHeight: ${fontData.lineHeight}');
            
            // Use texture data directly from memory
            var fontTexture = renderer.uploadTexture(bakedData.textureData);
            Logger.logInfo(0, 'Font texture uploaded from memory, ID: ${fontTexture.id}');
            
            // BitmapFont uses the TexturedShader Haxe shader class.
            Logger.logInfo(0, "Creating BitmapFont...");
            releaseDisplayedFont(renderer);
            bitmapFont = new BitmapFont(renderer, fontTexture, fontData);
            
            Logger.logInfo(0, "BitmapFont created");
            
            // Create text to display
            var centerX = app.window.size.x / 2 - 150;
            var centerY = app.window.size.y / 2;
            
            // Round positions to whole pixels for pixel-perfect rendering
            centerX = Math.round(centerX);
            centerY = Math.round(centerY);
            
            displayText = new Text(bitmapFont, 
                "Hello, World!\nBaked Font Test\n" + face.fontName + " @ " + Std.int(face.fontSize) + "px\n\nABCDEFGHIJKLMNOPQRSTUVWXYZ\nabcdefghijklmnopqrstuvwxyz\n0123456789\n!@#$%^&*()_+-=[]{}|;':,\",./<>?",
                centerX, 
                centerY - 100
            );
            
            Logger.logInfo(0, "Font displayed successfully from memory!");
            Logger.logInfo(0, "BitmapFont has " + bitmapFont.getTileCount() + " tiles");
        } catch (e:Dynamic) {
            Logger.logError(0, "Failed to setup font from data - " + e);
            throw e;
        }
    }
    
    /**
     * Setup and display the baked font from disk files
            // Display the font
            setupBakedFontFromData(app.renderer, bakedDatat character (space)
                96                          // Number of characters (ASCII printable)
            );
            
            Logger.logInfo(0, "Font baking complete!");
        } catch (e:Dynamic) {
            Logger.logError(0, 'Font baking failed: $e');
            throw e;
        }
    }
    
    /**
     * Setup and display the baked font
     */
    private function setupBakedFont(renderer:Renderer, outputName:String):Void {
        Logger.logInfo(0, "");
        Logger.logInfo(0, "Loading baked font for display...");
        
        try {
            // Build full paths - add .json/.tga extension if not present
            var jsonPath = outputName;
            var lowerJson = jsonPath.toLowerCase();
            if (lowerJson.indexOf(".json") != lowerJson.length - 5) {
                jsonPath += ".json";
            }
            var tgaPath = outputName;
            var lowerTga = tgaPath.toLowerCase();
            if (lowerTga.indexOf(".json") == lowerTga.length - 5) {
                tgaPath = tgaPath.substring(0, tgaPath.length - 5);
                lowerTga = tgaPath.toLowerCase();
            }
            if (lowerTga.indexOf(".tga") != lowerTga.length - 4) {
                tgaPath += ".tga";
            }
            
            Logger.logInfo(0, '  JSON path: "$jsonPath"');
            Logger.logInfo(0, '  Texture path: "$tgaPath"');
            
            // Load font JSON using app.loadBytes for runtime files
            var jsonBytes = app.loadBytes(jsonPath);
            var jsonText = jsonBytes.toString();
            Logger.logInfo(0, 'Font JSON loaded successfully, length: ${jsonText.length}');
            var fontData = FontLoader.load(jsonText);
            Logger.logInfo(0, 'Font data parsed, characters: ${Lambda.count(fontData.chars)}');
            
            // Log font metrics for debugging
            if (fontData.chars.exists(65)) { // 'A' character
                var charA = fontData.chars.get(65);
                Logger.logInfo(0, 'Sample char "A": width=${charA.width}, height=${charA.height}, advance=${charA.xadvance}');
            }
            Logger.logInfo(0, 'Font metrics - base: ${fontData.base}, lineHeight: ${fontData.lineHeight}');
            
            // Load font texture using app.loadBytes for runtime files
            var tgaBytes = app.loadBytes(tgaPath);
            var fontTextureData = loaders.TGALoader.loadFromBytes(tgaBytes);
            Logger.logInfo(0, 'Font texture loaded: ${fontTextureData.width}x${fontTextureData.height}');
            
            var fontTexture = renderer.uploadTexture(fontTextureData);
            Logger.logInfo(0, 'Font texture uploaded, ID: ${fontTexture.id}');
            
            // BitmapFont uses the TexturedShader Haxe shader class.
            Logger.logInfo(0, "Font texture ID: " + fontTexture.id);
            Logger.logInfo(0, "Font texture size: " + fontTextureData.width + "x" + fontTextureData.height);
            
            // Create bitmap font
            Logger.logInfo(0, "Creating BitmapFont...");
            releaseDisplayedFont(renderer);
            bitmapFont = new BitmapFont(renderer, fontTexture, fontData);
            
            Logger.logInfo(0, "BitmapFont created");
            
            // Create text to display
            var centerX = app.window.size.x / 2 - 150;
            var centerY = app.window.size.y / 2;
            
            // Round positions to whole pixels for pixel-perfect rendering
            centerX = Math.round(centerX);
            centerY = Math.round(centerY);
            
            Logger.logInfo(0, "Window size: " + app.window.size.x + "x" + app.window.size.y);
            Logger.logInfo(0, "Text position: (" + centerX + ", " + (centerY - 100) + ")");
            Logger.logInfo(0, "Camera zoom: " + camera.zoom);
            
            displayText = new Text(bitmapFont, 
                "Hello, World!\nBaked Font Test\nNokia FC22 @ " + Std.int(currentFontSize) + "px\n\nABCDEFGHIJKLMNOPQRSTUVWXYZ\nabcdefghijklmnopqrstuvwxyz\n0123456789\n!@#$%^&*()_+-=[]{}|;':,\",./<>?",
                centerX, 
                centerY - 100
            );
            
            Logger.logInfo(0, "Text created");
            Logger.logInfo(0, "Text size: " + displayText.width + "x" + displayText.height);
            Logger.logInfo(0, "Tiles before buffer update: " + bitmapFont.getTileCount());
            Logger.logInfo(0, "Atlas regions defined: " + Lambda.count(bitmapFont.atlasRegions));
            
            Logger.logInfo(0, "Bitmap font text tiles created");
            Logger.logInfo(0, "Total entities in state: " + entities.length);
            
            Logger.logInfo(0, "Baked font displayed successfully!");
            Logger.logInfo(0, "BitmapFont has " + bitmapFont.getTileCount() + " tiles");
        } catch (e:Dynamic) {
            Logger.logError(0, "Failed to load or display font - " + e);
            throw e;
        }
    }

    private function releaseDisplayedFont(renderer:Renderer):Void {
        if (displayText != null) {
            displayText.dispose();
            displayText = null;
        }
        if (bitmapFont != null) {
            renderer.disposeTexture(bitmapFont.tileBatch.texture);
            bitmapFont.tileBatch.release(renderer);
            bitmapFont = null;
        }
    }
    
    override public function update(elapsed:Float):Void {
        super.update(elapsed);
        
        // Check for ESC to exit
        if (app.input.keyboard.pressed(Keycode.ESCAPE)) { // ESC key
            trace("FontBakerState: Exiting...");
            #if sys
            Sys.exit(0);
            #end
        }
        
        // Check for P key to increase font size (scancode 19 = 'P')
        if (app.input.keyboard.pressed(Keycode.P)) {
            currentFontSize += 1.0;
            if (currentFontSize > 64.0) currentFontSize = 64.0; // Max size
            trace("FontBakerState: Increasing font size to " + currentFontSize + "px");
            if (cachedFontBytes != null) {
                rebakeFont(currentFontSize);
            }
        }
        
        // Check for O key to decrease font size (scancode 18 = 'O')
        if (app.input.keyboard.pressed(Keycode.O)) {
            currentFontSize -= 1.0;
            if (currentFontSize < 4.0) currentFontSize = 4.0; // Min size
            trace("FontBakerState: Decreasing font size to " + currentFontSize + "px");
            if (cachedFontBytes != null) {
                rebakeFont(currentFontSize);
            }
        }
    }
    
    /**
     * Rebake the currently loaded font with new settings
     * Must call importFont() first to have a font path loaded
     * @param fontSize Font size in pixels
     * @param atlasWidth Atlas texture width, or 0 for automatic sizing
     * @param atlasHeight Atlas texture height, or 0 for automatic sizing
     * @param firstChar First character to bake (default 32 = space)
     * @param numChars Number of characters to bake (default 96 = ASCII printable)
     */
    public function rebakeFont(fontSize:Float, atlasWidth:Int = 0, atlasHeight:Int = 0,
                               firstChar:Int = 32, numChars:Int = 96):Void {
        Logger.logInfo(0, 'rebakeFont called with size: $fontSize, atlas: ${atlasWidth}x${atlasHeight}, range: $firstChar-${firstChar + numChars - 1}');
        
        try {
            // Validate that we have a font path and bytes
            if (cachedFontBytes == null || cachedFontName == null) {
                throw "No font loaded. Call importFont() first!";
            }
            
            this.currentFontSize = fontSize;
            for (i in 0...fontSources.length) {
                if (i == selectedFontIndex) {
                    fontSources[i].size = fontSize;
                    break;
                }
            }
            
            var separator = "";
            for (i in 0...60) separator += "=";
            
            Logger.logInfo(0, separator);
            Logger.logInfo(0, 'Rebaking font: $cachedFontName at ${fontSize}px');
            Logger.logInfo(0, '  Atlas: ${atlasWidth}x${atlasHeight}');
            Logger.logInfo(0, '  Character range: $firstChar-${firstChar + numChars - 1} ($numChars chars)');
            Logger.logInfo(0, separator);
            
            var bakedData = repackAllFonts(atlasWidth, atlasHeight, firstChar, numChars);
            bakedFirstChar = firstChar;
            bakedNumChars = numChars;
            
            // Store for later export
            currentBakedData = bakedData;
            
            Logger.logInfo(0, "Font rebaked successfully, updating display...");
            setupBakedFontFromData(app.renderer, bakedData, selectedFontIndex);
            
        } catch (e:Dynamic) {
            Logger.logError(0, 'Font rebaking failed: $e');
            throw e;
        }
    }
    
    override public function release():Void {
        if (checkerboard != null) {
            checkerboard.release(app.renderer);
            checkerboard = null;
        }
        super.release();
    }

    private var renderFrameCount:Int = 0;

    private function getFontName(fontPath:String):String {
        var lastSlash = Std.int(Math.max(fontPath.lastIndexOf("/"), fontPath.lastIndexOf("\\")));
        var fileName = fontPath.substring(lastSlash + 1);
        if (fileName.indexOf(".") > 0) {
            fileName = fileName.substring(0, fileName.lastIndexOf("."));
        }
        return fileName;
    }

    private function repackAllFonts(atlasWidth:Int, atlasHeight:Int, firstChar:Int, numChars:Int):BakedFontData {
        if (fontSources.length == 0) {
            throw "No fonts loaded";
        }
        if ((atlasWidth == 0) != (atlasHeight == 0) || atlasWidth < 0 || atlasHeight < 0) {
            throw "Atlas dimensions must both be positive or both be zero for automatic sizing";
        }
        var entries:Array<{ bytes:haxe.io.Bytes, name:String, size:Float,
                            ?firstChar:Null<Int>, ?numChars:Null<Int> }> = [];
        for (source in fontSources) {
            entries.push({
                bytes: source.bytes,
                name: source.name,
                size: source.size,
                firstChar: firstChar,
                numChars: numChars
            });
        }
        currentBakedData = atlasWidth == 0
            ? AutoFontBaker.bake(entries)
            : FontBaker.bakeMultiple(entries, atlasWidth, atlasHeight);
        Logger.logInfo(0, 'Packed atlas: ${currentBakedData.atlasWidth}x${currentBakedData.atlasHeight}');
        return currentBakedData;
    }

    public function getAtlasWidth():Int {
        return bitmapFont != null ? bitmapFont.tileBatch.texture.width : 0;
    }

    public function getAtlasHeight():Int {
        return bitmapFont != null ? bitmapFont.tileBatch.texture.height : 0;
    }
    
    override public function render(renderer:Renderer):Void {
        checkerboard.render(renderer);

        // Enable alpha blending for text transparency
        renderer.setBlendMode(true);

        if (bitmapFont != null) {
            bitmapFont.render(renderer);
        }
        
        // Only log first 3 frames to reduce spam
        if (renderFrameCount < 3) {
            if (bitmapFont != null) {
                trace("FontBakerState: DEBUG RENDER - Font tiles: " + bitmapFont.getTileCount());
            }
            
            var renderCount = 0;
            for (entity in entities) {
                if (entity != null && entity.active && entity.visible) {
                    renderCount++;
                }
            }
            trace("FontBakerState: DEBUG RENDER - Rendering " + renderCount + "/" + entities.length + " entities");
            renderFrameCount++;
        }
        
        super.render(renderer);
    }
}

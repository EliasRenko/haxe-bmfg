package;

import SDL;
import Logger;

@:headerCode('#include "BMFG_Native.h"')
@:cppFileCode('
#include <SDL3/SDL_log.h>

// Alias for cleaner code
using BMFGApp = ::BMFG_Export_obj;

// Global state
bool hxcpp_initialized = false;

// Callbacks
AppCallback g_callback = nullptr;

// SDL log output function that forwards to C# callback
void SDLCALL CustomLogOutput(void* userdata, int category, SDL_LogPriority priority, const char* message) {
    if (g_callback != nullptr) {
        // Format: [PRIORITY] message
        const char* priorityStr = "INFO";
        switch (priority) {
            case SDL_LOG_PRIORITY_VERBOSE: priorityStr = "VERBOSE"; break;
            case SDL_LOG_PRIORITY_DEBUG: priorityStr = "DEBUG"; break;
            case SDL_LOG_PRIORITY_INFO: priorityStr = "INFO"; break;
            case SDL_LOG_PRIORITY_WARN: priorityStr = "WARN"; break;
            case SDL_LOG_PRIORITY_ERROR: priorityStr = "ERROR"; break;
            case SDL_LOG_PRIORITY_CRITICAL: priorityStr = "CRITICAL"; break;
        }
        
        char buffer[1024];
        snprintf(buffer, sizeof(buffer), "[%s] %s", priorityStr, message);
        g_callback(buffer);
    }
}

extern "C" {
    // Set callback function for C# to receive messages
    __declspec(dllexport) void setCallback(AppCallback callback) {
        g_callback = callback;
        if (callback != nullptr) {
            // Hook SDL log output to forward to C# callback
            SDL_SetLogOutputFunction(CustomLogOutput, nullptr);
        }
    }
    
    // Haxe runtime initialization
    __declspec(dllexport) const char* HxcppInit() {
        if (hxcpp_initialized) {
            return NULL;  // Already initialized
        }
        
        const char* err = hx::Init();
        if (err == NULL) {
            hxcpp_initialized = true;
        }
        return err;  // Returns NULL on success, error message on failure
    }
    
    // App API
    __declspec(dllexport) int init() {
        // Ensure runtime is initialized first
        if (!hxcpp_initialized) {
            const char* err = hx::Init();
            if (err != NULL) return 0;
            hxcpp_initialized = true;
        }
        
        // Use NativeAttach to properly set up the thread
        hx::NativeAttach attach;
        return BMFGApp::init();
    }
    
    __declspec(dllexport) int initWithCallback(AppCallback callback) {
        // Set callback first
        setCallback(callback);
        
        // Then initialize
        return init();
    }
    
    __declspec(dllexport) void updateFrame(float deltaTime) {
        BMFGApp::updateFrame(deltaTime);
    }
    
    __declspec(dllexport) void render() {
        BMFGApp::render();
    }
    
    __declspec(dllexport) void swapBuffers() {
        BMFGApp::swapBuffers();
    }
    
    __declspec(dllexport) void release() {
        BMFGApp::release();
    }
    
    __declspec(dllexport) void loadState(int stateIndex) {
        BMFGApp::loadState(stateIndex);
    }
    
    __declspec(dllexport) int active() {
        return BMFGApp::active();
    }
    
    __declspec(dllexport) int getWindowWidth() {
        return BMFGApp::getWindowWidth();
    }
    
    __declspec(dllexport) int getWindowHeight() {
        return BMFGApp::getWindowHeight();
    }
    
    __declspec(dllexport) void setWindowSize(int width, int height) {
        BMFGApp::setWindowSize(width, height);
    }
    
    __declspec(dllexport) void* getWindowHandle() {
        return BMFGApp::getWindowHandle();
    }
    
    __declspec(dllexport) void setWindowPosition(int x, int y) {
        BMFGApp::setWindowPosition(x, y);
    }
    
    __declspec(dllexport) void onMouseButtonDown(int x, int y, int button) {
        BMFGApp::onMouseButtonDown(x, y, button);
    }

    __declspec(dllexport) void onMouseButtonUp(int x, int y, int button) {
        BMFGApp::onMouseButtonUp(x, y, button);
    }

    __declspec(dllexport) void onKeyboardDown(int keyCode) {
        BMFGApp::onKeyboardDown(keyCode);
    }

    __declspec(dllexport) void onKeyboardUp(int keyCode) {
        BMFGApp::onKeyboardUp(keyCode);
    }
    
    __declspec(dllexport) int getAtlasWidth() {
        return BMFGApp::getAtlasWidth();
    }

    __declspec(dllexport) int getAtlasHeight() {
        return BMFGApp::getAtlasHeight();
    }

    __declspec(dllexport) int importFont(const char* fontPath, float fontSize) {
        return BMFGApp::importFont(fontPath, fontSize);
    }

    __declspec(dllexport) int clearFonts() {
        return BMFGApp::clearFonts();
    }
    
    __declspec(dllexport) int rebakeFont(float fontSize, int atlasWidth, int atlasHeight, int firstChar, int numChars) {
        return BMFGApp::rebakeFont(fontSize, atlasWidth, atlasHeight, firstChar, numChars);
    }
    
    __declspec(dllexport) int exportFont(const char* outputPath) {
        return BMFGApp::exportFont(outputPath);
    }
    
    __declspec(dllexport) int loadFont(const char* outputName) {
        return BMFGApp::loadFont(outputName);
    }
}')

class BMFG_Export {
    
    // Store app instance
    public static var app:App = null;
    
    /**
     * DLL Main - called when DLL mode is active
     */
    public static function main():Void {
        trace("Haxe BMFG DLL loaded - ready for API calls");
    }
    
    // Custom log function that uses SDL logging (forwarded to C# via CustomLogOutput)
    private static function log(msg:String):Void {
        untyped __cpp__("SDL_LogInfo(SDL_LOG_CATEGORY_APPLICATION, \"%s\", {0})", msg);
    }
    
    /**
     * Initialize the engine
     * @return 1 on success, 0 on failure
     */
    @:keep
    public static function init():Int {
        if (app != null && app.active) {
            log("App is already initialized");
            return 1;
        }
        
        try {
            log("Editor: Initializing app...");
            app = new App();
            app.init();

            if (app.window == null) {
                log("Editor: App.init() failed");
                return 0;
            }
            
            // Load the font baker state
            app.addState(new FontBakerState(app));
            Logger.logInfo(1, "FontBakerState loaded");
            
            log("App initialized successfully");

            return 1;

        } catch (e:Dynamic) {
            log("App init error: " + e);
            return 0;
        }
    }
    
    /**
     * Run one frame update
     * @param deltaTime Time since last frame in seconds
     */
	@:keep
	public static function updateFrame(deltaTime:Float):Void {
		if (app.active) {
			try {
				// Process events and update frame
				app.processEvents();
				app.updateFrame(deltaTime);
			} catch (e:Dynamic) {
				log("Editor: Update error: " + e);
			}
		}
	}
    
    /**
     * Render one frame
     */
    @:keep
    public static function render():Void {
        if (!app.active) {
            log("Editor: Cannot render - engine not initialized");
            return;
        }
        
        try {
            app.render();
        } catch (e:Dynamic) {
            log("Editor: Render error: " + e);
            #if cpp
            var stack = haxe.CallStack.exceptionStack();
            log("Stack trace:");
            for (item in stack) {
                log("  " + haxe.CallStack.toString([item]));
            }
            #end
        }
    }
    
    /**
     * Swap window buffers (present frame)
     */
    @:keep
    public static function swapBuffers():Void {
        if (app.active) {
            SDL.swapWindow(app.window.ptr);
        }
    }
    
    /**
     * Release/cleanup engine resources
     */
    @:keep
    public static function release():Void {
        log("Editor: Releasing engine resources...");
        if (app.active) {
            app.release();
            log("Editor: Engine resources released");
            app = null;
        }
    }
    
    /**
     * Load a game state by ID
     * @param stateId State identifier (0 = FontBakerState)
     * @return 1 on success, 0 on failure
     */
    @:keep
    public static function loadState(stateId:Int):Int {
        if (!app.active) {
            log("Editor: Engine not initialized");
            return 0;
        }
        
        try {
            log("Editor: Loading state " + stateId);
            switch (stateId) {
                case 0: 
                    app.addState(new FontBakerState(app));
                    log("Editor: FontBakerState loaded");
                default: 
                    log("Editor: Unknown state ID: " + stateId);
                    return 0;
            }
            return 1;
        } catch (e:Dynamic) {
            log("Editor: LoadState error: " + e);
            return 0;
        }
    }
    
    /**
     * Check if engine is running
     * @return 1 if running, 0 if stopped
     */
    @:keep
    public static function active():Int {
        if (app != null) {
            return app.active ? 1 : 0;
        }
        return 0;
    }
    
    /**
     * Get window width
     */
    @:keep
    public static function getWindowWidth():Int {
        if (app.active) {
            return app.window != null ? app.window.size.x : 0;
        }
        return 0;
    }
    
    /**
     * Get window height
     */
    @:keep
    public static function getWindowHeight():Int {
        if (app.active) {
            return app.window != null ? app.window.size.y : 0;
        }
        return 0;
    }
    
    /**
     * Set window size
     */
    @:keep
    public static function setWindowSize(width:Int, height:Int):Void {
        if (app.active) {
            app.window.size = {x: width, y: height};
        }
    }
    
    /**
     * Get native window handle (HWND on Windows)
     * Returns void* which can be cast to IntPtr in C#
     */
    @:keep
    public static function getWindowHandle():cpp.RawPointer<cpp.Void> {
        if (app.active && app.window != null) {
            return app.getWindowHandle();
            //return untyped __cpp__("SDL_GetPointerProperty(SDL_GetWindowProperties({0}), SDL_PROP_WINDOW_WIN32_HWND_POINTER, NULL)", app.window.ptr);
        }
        return null;
    }
    
    /**
     * Set window position (screen coordinates)
     */
    @:keep
    public static function setWindowPosition(x:Int, y:Int):Void {
        if (app.active && app.window != null) {
            app.window.setPosition(x, y);
        }
    }
    
    @:keep
    public static function onMouseButtonDown(x:Int, y:Int, button:Int):Void {
        if (app.active) {
            @:privateAccess app.onMouseButtonDown(x, y, button, 1);
        }
    }

    @:keep
    public static function onMouseButtonUp(x:Int, y:Int, button:Int):Void {
        if (app.active) {
            @:privateAccess app.onMouseButtonUp(x, y, button, 1);
        }
    }

    /**
     * Handle keyboard down event from C# host
     * @param scancode SDL scancode of the pressed key (from KeyMapper.ToSDLScancode)
     */
    @:keep
    public static function onKeyboardDown(scancode:Int):Void {
        if (app.active) {
            // Pass scancode as keycode since use_scancodes is not defined
            // and Keycode constants are actually scancode values
            @:privateAccess app.onKeyDown(scancode, scancode, false, 0, 1);
        }
    }

    /**
     * Handle keyboard up event from C# host
     * @param scancode SDL scancode of the released key (from KeyMapper.ToSDLScancode)
     */
    @:keep
    public static function onKeyboardUp(scancode:Int):Void {
        if (app.active) {
            // Pass scancode as keycode since use_scancodes is not defined
            // and Keycode constants are actually scancode values
            @:privateAccess app.onKeyUp(scancode, scancode, false, 0, 1);
        }
    }
    
    @:keep
    public static function getAtlasWidth():Int {
        if (app == null || !app.active || !Std.isOfType(app.currentState, FontBakerState)) return 0;
        var state:FontBakerState = cast app.currentState;
        return state.getAtlasWidth();
    }

    @:keep
    public static function getAtlasHeight():Int {
        if (app == null || !app.active || !Std.isOfType(app.currentState, FontBakerState)) return 0;
        var state:FontBakerState = cast app.currentState;
        return state.getAtlasHeight();
    }

    /**
     * Import a TTF font - loads, bakes to RAM texture, and displays without exporting to disk
     * @param fontPath Path to the TTF font file
     * @param fontSize Font size in pixels
     */
    @:keep
    public static function importFont(fontPath:String, fontSize:Float):Int {
        if (!app.active) {
            log("Editor: Cannot import font - engine not initialized");
            return 0;
        }
        
        try {
            log('Importing font: $fontPath at ${fontSize}px (RAM only, no export)');
            
            // Get the FontBakerState
            var state = app.currentState;
            if (state != null && Std.isOfType(state, FontBakerState)) {
                var fontState:FontBakerState = cast state;
                fontState.importFont(fontPath, fontSize);
                return 1;
            } else {
                log("Editor: Current state is not FontBakerState");
                return 0;
            }
        } catch (e:Dynamic) {
            log("Editor: Import font error: " + e);
            return 0;
        }
    }

    @:keep
    public static function clearFonts():Int {
        if (!app.active) return 0;
        var state = app.currentState;
        if (state != null && Std.isOfType(state, FontBakerState)) {
            var fontState:FontBakerState = cast state;
            fontState.clearFonts();
            return 1;
        }
        return 0;
    }
    
    /**
     * Export a font - bakes TTF to texture atlas and saves JSON + TGA files to disk
     * @param fontPath Path to the TTF font file
     * @param fontSize Font size in pixels
     */
    @:keep
    public static function exportFont(outputPath:String):Int {
        if (!app.active) {
            log("Editor: Cannot export font - engine not initialized");
            return 0;
        }
        
        try {
            log('Exporting currently imported font to: $outputPath');
            
            // Get the FontBakerState
            var state = app.currentState;
            if (state != null && Std.isOfType(state, FontBakerState)) {
                var fontState:FontBakerState = cast state;
                fontState.exportFont(outputPath);
                return 1;
            } else {
                log("Editor: Current state is not FontBakerState");
                return 0;
            }
        } catch (e:Dynamic) {
            log("Editor: Export font error: " + e);
            return 0;
        }
    }
    
    /**
     * Rebake the currently loaded font with new settings
     * @param fontSize Font size in pixels
     * @param atlasWidth Atlas texture width, or 0 for automatic sizing
     * @param atlasHeight Atlas texture height, or 0 for automatic sizing
     * @param firstChar First character to bake
     * @param numChars Number of characters to bake
     */
    @:keep
    public static function rebakeFont(fontSize:Float, atlasWidth:Int, atlasHeight:Int, firstChar:Int, numChars:Int):Int {
        if (!app.active) {
            log("Editor: Cannot rebake font - engine not initialized");
            return 0;
        }
        
        try {
            log('Rebaking font: size=$fontSize, atlas=${atlasWidth}x${atlasHeight}, chars=$firstChar-${firstChar + numChars - 1}');
            
            // Get the FontBakerState
            var state = app.currentState;
            if (state != null && Std.isOfType(state, FontBakerState)) {
                var fontState:FontBakerState = cast state;
                fontState.rebakeFont(fontSize, atlasWidth, atlasHeight, firstChar, numChars);
                return 1;
            } else {
                log("Editor: Current state is not FontBakerState");
                return 0;
            }
        } catch (e:Dynamic) {
            log("Editor: Rebake font error: " + e);
            return 0;
        }
    }
    
    /**
     * Load a previously exported font and display it
     * @param outputName Output name (without extension) of the baked font files
     */
    @:keep
    public static function loadFont(outputName:String):Int {
        if (!app.active) {
            log("Editor: Cannot load font - engine not initialized");
            return 0;
        }
        
        try {
            log('Loading font: $outputName');
            
            // Get the FontBakerState
            var state = app.currentState;
            if (state != null && Std.isOfType(state, FontBakerState)) {
                var fontState:FontBakerState = cast state;
                fontState.loadFont(outputName);
                return 1;
            } else {
                log("Editor: Current state is not FontBakerState");
                return 0;
            }
        } catch (e:Dynamic) {
            log("Editor: Load font error: " + e);
            return 0;
        }
    }
}

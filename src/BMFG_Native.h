#ifndef BMFG_NATIVE_H
#define BMFG_NATIVE_H

#include <hx/Thread.h>
#include <windows.h>
#include <io.h>
#include <fcntl.h>
#include <stdio.h>

// Callback typedefs for C# to receive messages and events
typedef void (__cdecl *AppCallback)(const char* message);
typedef void (__cdecl *MouseDownButtonCallback)(double x, double y, int button);

// Global state
extern bool hxcpp_initialized;
extern AppCallback g_callback;

// C exports
extern "C" {
    __declspec(dllexport) const char* HxcppInit();

    __declspec(dllexport) void setCallback(AppCallback callback);
    
    // Engine lifecycle functions
    __declspec(dllexport) int init();
    __declspec(dllexport) int initWithCallback(AppCallback callback);
    __declspec(dllexport) void updateFrame(float deltaTime);
    __declspec(dllexport) void render();
    __declspec(dllexport) void swapBuffers();
    __declspec(dllexport) void release();
    __declspec(dllexport) void loadState(int stateIndex);
    __declspec(dllexport) int active();
    __declspec(dllexport) int getWindowWidth();
    __declspec(dllexport) int getWindowHeight();
    __declspec(dllexport) void setWindowSize(int width, int height);
    __declspec(dllexport) void* getWindowHandle();
    __declspec(dllexport) void setWindowPosition(int x, int y);

    // Input handling
    __declspec(dllexport) void onMouseButtonDown(int x, int y, int button);
    __declspec(dllexport) void onMouseButtonUp(int x, int y, int button);
    __declspec(dllexport) void onKeyboardDown(int keyCode);
    __declspec(dllexport) void onKeyboardUp(int keyCode);

    // Font operations
    __declspec(dllexport) int getAtlasWidth();
    __declspec(dllexport) int getAtlasHeight();
    __declspec(dllexport) int importFont(const char* fontPath, float fontSize);
    __declspec(dllexport) int clearFonts();
    __declspec(dllexport) int rebakeFont(float fontSize, int atlasWidth, int atlasHeight, int firstChar, int numChars);
    __declspec(dllexport) int exportFont(const char* outputPath);
    __declspec(dllexport) int loadFont(const char* outputName);
}

#endif

using System.Runtime.InteropServices;

namespace csharp_bmfg {
    public class Externs
    {
        public const string DLL = "BMFG_Export-debug.dll";

        [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
        public delegate void CallbackDelegate([MarshalAs(UnmanagedType.LPUTF8Str)] string message);

        [DllImport(DLL, EntryPoint = "HxcppInit", CallingConvention = CallingConvention.Cdecl)]
        public static extern IntPtr HxcppInit();

        [DllImport(DLL, EntryPoint = "setCallback", CallingConvention = CallingConvention.Cdecl)]
        public static extern void SetCallback(CallbackDelegate callback);

        [DllImport(DLL, EntryPoint = "init", CallingConvention = CallingConvention.Cdecl)]
        public static extern int Init();

        [DllImport(DLL, EntryPoint = "active", CallingConvention = CallingConvention.Cdecl)]
        public static extern int Active();

        [DllImport(DLL, EntryPoint = "release", CallingConvention = CallingConvention.Cdecl)]
        public static extern void Release();

        [DllImport(DLL, EntryPoint = "initWithCallback", CallingConvention = CallingConvention.Cdecl)]
        public static extern int InitWithCallback(CallbackDelegate callback);

        [DllImport(DLL, EntryPoint = "updateFrame", CallingConvention = CallingConvention.Cdecl)]
        public static extern void UpdateFrame(float deltaTime);

        [DllImport(DLL, EntryPoint = "render", CallingConvention = CallingConvention.Cdecl)]
        public static extern void Render();

        [DllImport(DLL, EntryPoint = "swapBuffers", CallingConvention = CallingConvention.Cdecl)]
        public static extern void SwapBuffers();

        // --- States

        [DllImport(DLL, EntryPoint = "loadState", CallingConvention = CallingConvention.Cdecl)]
        public static extern int LoadState(int stateIndex);


        // Window
        [DllImport(DLL, EntryPoint = "getWindowWidth", CallingConvention = CallingConvention.Cdecl)]
        public static extern int GetWindowWidth();

        [DllImport(DLL, EntryPoint = "getWindowHeight", CallingConvention = CallingConvention.Cdecl)]
        public static extern int GetWindowHeight();

        [DllImport(DLL, EntryPoint = "setWindowSize", CallingConvention = CallingConvention.Cdecl)]
        public static extern void SetWindowSize(int width, int height);

        [DllImport(DLL, EntryPoint = "getWindowHandle", CallingConvention = CallingConvention.Cdecl)]
        public static extern IntPtr GetWindowHandle();

        [DllImport(DLL, EntryPoint = "setWindowPosition", CallingConvention = CallingConvention.Cdecl)]
        public static extern void SetWindowPosition(int x, int y);

        #region Input

        [DllImport(DLL, EntryPoint = "onMouseButtonDown", CallingConvention = CallingConvention.Cdecl)]
        public static extern void OnMouseButtonDown(int x, int y, int button);

        [DllImport(DLL, EntryPoint = "onMouseButtonUp", CallingConvention = CallingConvention.Cdecl)]
        public static extern void OnMouseButtonUp(int x, int y, int button);

        [DllImport(DLL, EntryPoint = "onKeyboardDown", CallingConvention = CallingConvention.Cdecl)]
        public static extern void OnKeyboardDown(int scancode);

        [DllImport(DLL, EntryPoint = "onKeyboardUp", CallingConvention = CallingConvention.Cdecl)]
        public static extern void OnKeyboardUp(int scancode);

        #endregion

        // BMFG

        [DllImport(DLL, EntryPoint = "getAtlasWidth", CallingConvention = CallingConvention.Cdecl)]
        public static extern int GetAtlasWidth();

        [DllImport(DLL, EntryPoint = "getAtlasHeight", CallingConvention = CallingConvention.Cdecl)]
        public static extern int GetAtlasHeight();

        [DllImport(DLL, EntryPoint = "importFont", CallingConvention = CallingConvention.Cdecl)]
        public static extern int ImportFont([MarshalAs(UnmanagedType.LPUTF8Str)] string fontPath, float fontSize);

        [DllImport(DLL, EntryPoint = "clearFonts", CallingConvention = CallingConvention.Cdecl)]
        public static extern int ClearFonts();

        [DllImport(DLL, EntryPoint = "exportFont", CallingConvention = CallingConvention.Cdecl)]
        public static extern int ExportFont([MarshalAs(UnmanagedType.LPUTF8Str)] string outputPath);

        [DllImport(DLL, EntryPoint = "loadFont", CallingConvention = CallingConvention.Cdecl)]
        public static extern int LoadFont([MarshalAs(UnmanagedType.LPUTF8Str)] string outputName);

        [DllImport(DLL, EntryPoint = "rebakeFont", CallingConvention = CallingConvention.Cdecl)]
        public static extern int RebakeFont(float fontSize, int atlasWidth, int atlasHeight, int firstChar, int numChars);

        #region WinAPI Entry Points

        [DllImport("user32.dll") ]
        public static extern IntPtr SetWindowPos(
            IntPtr handle,
            IntPtr handleAfter,
            int x,
            int y,
            int cx,
            int cy,
            uint flags
        );

        [DllImport("user32.dll")]
        public static extern IntPtr SetParent(IntPtr child, IntPtr newParent);

        [DllImport("user32.dll")]
        public static extern IntPtr ShowWindow(IntPtr handle, int command);

        [DllImport("user32.dll")]
        public static extern bool MoveWindow(IntPtr hWnd, int x, int y, int nWidth, int nHeight, bool bRepaint);

        [DllImport("user32.dll")]
        public static extern bool EnableWindow(IntPtr hWnd, bool bEnable);

        [DllImport("user32.dll")]
        public static extern IntPtr SetFocus(IntPtr hWnd);

        [DllImport("user32.dll")]
        public static extern bool BringWindowToTop(IntPtr hWnd);

        [DllImport("user32.dll", EntryPoint = "GetWindowLongA")]
        public static extern long GetWindowLong(IntPtr hWnd, int nIndex);

        [DllImport("user32.dll", EntryPoint = "SetWindowLongA")]
        public static extern long SetWindowLong(IntPtr hWnd, int nIndex, long dwNewLong);

        [DllImport("user32.dll")]
        public static extern long SetWindowLongA(IntPtr hWnd, int nIndex, long dwNewLong);

        [DllImport("dwmapi.dll")]
        public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int attrValue, int attrSize);

        // DWM constants
        public const int DWMWA_WINDOW_CORNER_PREFERENCE = 33;
        public const int DWMWCP_DONOTROUND = 1;

        // Window style constants
        public const int GWL_STYLE = -16;
        public const int GWL_EXSTYLE = -20;
        public const long WS_CAPTION = 0x00C00000L;
        public const long WS_THICKFRAME = 0x00040000L;
        public const long WS_MINIMIZE = 0x20000000L;
        public const long WS_MAXIMIZE = 0x01000000L;
        public const long WS_SYSMENU = 0x00080000L;
        public const long WS_BORDER = 0x00800000L;
        public const long WS_DLGFRAME = 0x00400000L;
        public const long WS_CHILD = 0x40000000L;
        public const long WS_VISIBLE = 0x10000000L;
        
        // Extended window styles
        public const long WS_EX_CLIENTEDGE = 0x00000200L;
        public const long WS_EX_WINDOWEDGE = 0x00000100L;
        public const long WS_EX_STATICEDGE = 0x00020000L;
        public const long WS_EX_DLGMODALFRAME = 0x00000001L;
        
        // SetWindowPos flags
        public const uint SWP_FRAMECHANGED = 0x0020;
        public const uint SWP_NOMOVE = 0x0002;
        public const uint SWP_NOSIZE = 0x0001;
        public const uint SWP_NOZORDER = 0x0004;
        public const uint SWP_NOACTIVATE = 0x0010;

        #endregion
    }
}

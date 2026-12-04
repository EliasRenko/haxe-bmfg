using static csharp_bmfg.Externs;

namespace csharp_bmfg {
    public partial class ExternView : UserControl {

        public CallbackDelegate? logCallback;

        public IntPtr ExternWindowHandle = IntPtr.Zero;
        private Panel panel_extern;

        public ExternView() {
            InitializeComponent();

            // ** Events
            Resize += ExternView_Resize;
        }

        // CallbackDelegate callback
        public bool Init(CallbackDelegate callback) {

            logCallback = callback;

            if (Externs.InitWithCallback(callback) != 1) {
                MessageBox.Show("Failed to initialize engine", "Error",
                    MessageBoxButtons.OK, MessageBoxIcon.Error);
                return false;
            }

            // Get the SDL window handle
            ExternWindowHandle = Externs.GetWindowHandle();
            if (ExternWindowHandle == IntPtr.Zero) {
                MessageBox.Show("Failed to get SDL window handle", "Error",
                    MessageBoxButtons.OK, MessageBoxIcon.Error);
                Externs.Release();
                return false;
            }

            // Remove window border styles to prevent Vista-style frame
            long style = Externs.GetWindowLong(ExternWindowHandle, Externs.GWL_STYLE);
            style &= ~(Externs.WS_CAPTION | Externs.WS_THICKFRAME | Externs.WS_MINIMIZE |
                       Externs.WS_MAXIMIZE | Externs.WS_SYSMENU | Externs.WS_BORDER | Externs.WS_DLGFRAME);
            style |= Externs.WS_CHILD | Externs.WS_VISIBLE;
            Externs.SetWindowLong(ExternWindowHandle, Externs.GWL_STYLE, style);

            // Force window frame refresh to apply style changes
            Externs.SetWindowPos(ExternWindowHandle, IntPtr.Zero, 0, 0, 0, 0,
                Externs.SWP_FRAMECHANGED | Externs.SWP_NOMOVE | Externs.SWP_NOSIZE |
                Externs.SWP_NOZORDER | Externs.SWP_NOACTIVATE);

            // Disable rounded corners (Windows 11) - must be done before SetParent
            int preference = Externs.DWMWCP_DONOTROUND;
            Externs.DwmSetWindowAttribute(ExternWindowHandle, Externs.DWMWA_WINDOW_CORNER_PREFERENCE, ref preference, sizeof(int));

            // Set SDL window as child of panel
            SetParent(ExternWindowHandle, panel_extern.Handle);
            Externs.SetWindowPosition(0, 0);

            // Size the SDL window to match the panel
            Externs.MoveWindow(ExternWindowHandle, 0, 0, panel_extern.Width, panel_extern.Height, true);

            return true;
        }

        private void ExternView_Resize(object sender, EventArgs e) {
            if (ExternWindowHandle != IntPtr.Zero && panel_extern != null) {
                Externs.MoveWindow(ExternWindowHandle, 0, 0, panel_extern.Width, panel_extern.Height, true);
            }
        }

        private void InitializeComponent() {
            panel_extern = new Panel();
            SuspendLayout();
            // 
            // panel_extern
            // 
            panel_extern.Dock = DockStyle.Fill;
            panel_extern.Enabled = true;
            panel_extern.Location = new Point(0, 0);
            panel_extern.Name = "panel_extern";
            panel_extern.Size = new Size(150, 150);
            panel_extern.TabIndex = 0;
            // 
            // ExternView
            // 
            Controls.Add(panel_extern);
            Name = "ExternView";
            ResumeLayout(false);
        }
    }
}

namespace csharp_bmfg {
    public partial class Editor : Form {
        public bool Active {
            get => active;
        }

        protected bool active = false;
        private bool frameInProgress;
        private bool closeRequested;

        public Editor() {
            InitializeComponent();
            active = true;

            Externs.CallbackDelegate callback = (value) => {
                Log(value);
            };

            if (!view_extern.Init(callback)) {
                active = false;
            }

            KeyPreview = true;
            KeyDown += Editor_KeyDown;
            KeyUp += Editor_KeyUp;
            view_extern.MouseDown += view_extern_MouseDown;
            view_extern.MouseUp += view_extern_MouseUp;

            InitializeEditorActions();
        }

        partial void InitializeEditorActions();
        partial void HandleEditorKeyDown(KeyEventArgs e, ref bool handled);
        partial void HandleEditorKeyUp(KeyEventArgs e, ref bool handled);

        public void UpdateFrame(float deltaTime) {
            Externs.UpdateFrame(deltaTime);
        }

        public void Render() {
            Externs.Render();
        }

        public void SwapBuffers() {
            Externs.SwapBuffers();
        }

        public void RunFrame(float deltaTime) {
            if (!active || frameInProgress) {
                return;
            }

            frameInProgress = true;
            try {
                UpdateFrame(deltaTime);
                if (active && !closeRequested) {
                    Render();
                }
                if (active && !closeRequested) {
                    SwapBuffers();
                }
            } finally {
                frameInProgress = false;
                if (closeRequested) {
                    closeRequested = false;
                    Close();
                }
            }
        }

        public void Log(string text) {
            if (!IsDisposed && console != null && !console.IsDisposed) {
                console.Log(text);
            }
        }

        protected override void OnFormClosing(FormClosingEventArgs e) {
            base.OnFormClosing(e);
            if (e.Cancel || !active) {
                return;
            }
            if (frameInProgress) {
                closeRequested = true;
                e.Cancel = true;
                return;
            }

            active = false;
            Externs.Release();
            view_extern.ExternWindowHandle = IntPtr.Zero;
        }

        private void Editor_KeyDown(object sender, KeyEventArgs e) {
            if (e.KeyCode == Keys.Oemtilde || e.KeyCode == Keys.F1) {
                console.Visible = !console.Visible;
                e.Handled = true;
                return;
            }

            if (console.ContainsFocus) {
                return;
            }

            bool handled = false;
            HandleEditorKeyDown(e, ref handled);
            if (!handled) {
                int sdlScancode = KeyMapper.ToSDLScancode(e.KeyCode);
                Externs.OnKeyboardDown(sdlScancode);
            }
        }

        private void Editor_KeyUp(object sender, KeyEventArgs e) {
            if (console.ContainsFocus) {
                return;
            }

            bool handled = false;
            HandleEditorKeyUp(e, ref handled);
            if (!handled) {
                int sdlScancode = KeyMapper.ToSDLScancode(e.KeyCode);
                Externs.OnKeyboardUp(sdlScancode);
            }
        }

        private void view_extern_MouseDown(object sender, MouseEventArgs e) {
            int button = MouseButtonMapper.ToSDLMouseButton(e.Button);
            Externs.OnMouseButtonDown(e.X, e.Y, button);
        }

        private void view_extern_MouseUp(object sender, MouseEventArgs e) {
            int button = MouseButtonMapper.ToSDLMouseButton(e.Button);
            Externs.OnMouseButtonUp(e.X, e.Y, button);
        }
    }
}

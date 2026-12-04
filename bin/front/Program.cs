using System.Diagnostics;

namespace csharp_bmfg {
    static class Program {
        const int frameIntervalMilliseconds = 17;
        const float maxDeltaTime = 0.1f;
        public static Editor? editor;

        [STAThread]
        static void Main() {
            Application.SetHighDpiMode(HighDpiMode.SystemAware);
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);

            using var mainEditor = new Editor();
            editor = mainEditor;
            if (!mainEditor.Active) {
                return;
            }

            using var frameTimer = new System.Windows.Forms.Timer();
            frameTimer.Interval = frameIntervalMilliseconds;

            Stopwatch stopwatch = new Stopwatch();
            double lastTime = 0.0;
            bool frameInProgress = false;

            frameTimer.Tick += (sender, e) => {
                if (!mainEditor.Active || frameInProgress) {
                    return;
                }

                double currentTime = stopwatch.Elapsed.TotalSeconds;
                if (currentTime - lastTime < frameIntervalMilliseconds / 1000.0) {
                    return;
                }

                float deltaTime = (float)Math.Min(currentTime - lastTime, maxDeltaTime);
                lastTime = currentTime;
                frameInProgress = true;
                try {
                    mainEditor.RunFrame(deltaTime);
                } finally {
                    frameInProgress = false;
                }
            };

            mainEditor.Shown += (sender, e) => {
                stopwatch.Start();
                frameTimer.Start();
            };
            
            mainEditor.FormClosed += (sender, e) => frameTimer.Stop();
            Application.Run(mainEditor);
        }
    }
}
namespace csharp_bmfg {
    public static class KeyMapper {
        public static int ToSDLScancode(Keys key) {
            switch (key) {
                // Letters A-Z (SDL3 scancodes)
                case Keys.A: return 4;
                case Keys.B: return 5;
                case Keys.C: return 6;
                case Keys.D: return 7;
                case Keys.E: return 8;
                case Keys.F: return 9;
                case Keys.G: return 10;
                case Keys.H: return 11;
                case Keys.I: return 12;
                case Keys.J: return 13;
                case Keys.K: return 14;
                case Keys.L: return 15;
                case Keys.M: return 16;
                case Keys.N: return 17;
                case Keys.O: return 18;
                case Keys.P: return 19;
                case Keys.Q: return 20;
                case Keys.R: return 21;
                case Keys.S: return 22;
                case Keys.T: return 23;
                case Keys.U: return 24;
                case Keys.V: return 25;
                case Keys.W: return 26;
                case Keys.X: return 27;
                case Keys.Y: return 28;
                case Keys.Z: return 29;

                // Numbers 0-9 (SDL: 48-57, ASCII)
                case Keys.D0: return 39;
                case Keys.D1: return 30;
                case Keys.D2: return 31;
                case Keys.D3: return 32;
                case Keys.D4: return 33;
                case Keys.D5: return 34;
                case Keys.D6: return 35;
                case Keys.D7: return 36;
                case Keys.D8: return 37;
                case Keys.D9: return 38;

                // Special keys
                case Keys.Return: return 40;
                case Keys.Escape: return 41;
                case Keys.Back: return 42;
                case Keys.Tab: return 43;
                case Keys.Space: return 44;
                case Keys.OemMinus: return 45;
                case Keys.Oemplus: return 46;
                case Keys.OemOpenBrackets: return 47;
                case Keys.OemCloseBrackets: return 48;
                case Keys.OemPipe: return 49;
                case Keys.OemSemicolon: return 51;
                case Keys.OemQuotes: return 52;
                case Keys.Oemtilde: return 53;
                case Keys.Oemcomma: return 54;
                case Keys.OemPeriod: return 55;
                case Keys.OemQuestion: return 56;
                case Keys.Delete: return 76;

                // Function keys F1-F12
                case Keys.F1: return 58;
                case Keys.F2: return 59;
                case Keys.F3: return 60;
                case Keys.F4: return 61;
                case Keys.F5: return 62;
                case Keys.F6: return 63;
                case Keys.F7: return 64;
                case Keys.F8: return 65;
                case Keys.F9: return 66;
                case Keys.F10: return 67;
                case Keys.F11: return 68;
                case Keys.F12: return 69;

                // System keys
                case Keys.PrintScreen: return 70;
                case Keys.Scroll: return 71;
                case Keys.Pause: return 72;
                case Keys.Insert: return 73;
                case Keys.Home: return 74;
                case Keys.PageUp: return 75;
                case Keys.End: return 77;
                case Keys.PageDown: return 78;
                
                // Arrow keys
                case Keys.Right: return 79;
                case Keys.Left: return 80;
                case Keys.Down: return 81;
                case Keys.Up: return 82;

                // Numpad
                case Keys.NumLock: return 83;
                case Keys.Divide: return 84;
                case Keys.Multiply: return 85;
                case Keys.Subtract: return 86;
                case Keys.Add: return 87;
                case Keys.NumPad0: return 98;
                case Keys.NumPad1: return 89;
                case Keys.NumPad2: return 90;
                case Keys.NumPad3: return 91;
                case Keys.NumPad4: return 92;
                case Keys.NumPad5: return 93;
                case Keys.NumPad6: return 94;
                case Keys.NumPad7: return 95;
                case Keys.NumPad8: return 96;
                case Keys.NumPad9: return 97;
                case Keys.Decimal: return 99;

                // Modifiers
                case Keys.LControlKey: return 224;
                case Keys.LShiftKey: return 225;
                case Keys.LMenu: return 226;
                case Keys.RControlKey: return 228;
                case Keys.RShiftKey: return 229;
                case Keys.RMenu: return 230;
                case Keys.CapsLock: return 57;

                // Default fallback
                default: return 0; // UNKNOWN
            }
        }
    }
}

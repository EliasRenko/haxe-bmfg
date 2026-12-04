namespace csharp_bmfg {
    public partial class Editor {

        private readonly ToolStripStatusLabel atlasSizeLabel = new ToolStripStatusLabel();

        private sealed class FontEntry {
            public string Path { get; }
            public string DisplayName { get; }
            public int Size { get; set; }
            public bool IsTrueType => System.IO.Path.GetExtension(Path).Equals(".ttf", StringComparison.OrdinalIgnoreCase);

            public FontEntry(string path, int size) {
                Path = path;
                DisplayName = System.IO.Path.GetFileName(path);
                Size = size;
            }

            public FontEntry(string path, string displayName, int size) {
                Path = path;
                DisplayName = displayName;
                Size = size;
            }

            public override string ToString() {
                return $"{DisplayName} @ {Size}px";
            }
        }

        partial void InitializeEditorActions() {
            atlasSizeLabel.Text = "Atlas: -";
            statusStrip1.Items.Add(atlasSizeLabel);
            toolStripMenuItem_open.MouseUp += toolStripButton_openFile;
            toolStripMenuItem_export.MouseUp += toolStripButton_export;

            button_rebake.MouseUp += Button_rebake_MouseUp;
            listBox_fonts.SelectedIndexChanged += ListBox_fonts_SelectedIndexChanged;
            SetFontActions(null);
        }

        private void Button_rebake_MouseUp(object? sender, MouseEventArgs e) {
            if (button_rebake.Enabled && listBox_fonts.SelectedItem is FontEntry entry && entry.IsTrueType) {
                Rebake(entry, (int)numericUpDown_size.Value);
            }
        }

        private void Rebake(FontEntry entry, int size) {
            if (Externs.RebakeFont(size, 0, 0, 32, 96) == 1) {
                entry.Size = size;
                RefreshAtlasSize();
            } else {
                SetFontActions(null);
                MessageBox.Show("Could not rebake the selected font. See the console for details.",
                    "Rebake Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void RefreshAtlasSize() {
            int width = Externs.GetAtlasWidth();
            int height = Externs.GetAtlasHeight();
            atlasSizeLabel.Text = width > 0 && height > 0 ? $"Atlas: {width} x {height}" : "Atlas: -";
        }

        private void SetFontActions(FontEntry? entry) {
            bool canBake = entry != null && entry.IsTrueType;
            numericUpDown_size.Enabled = canBake;
            button_rebake.Enabled = canBake;
            toolStripMenuItem_export.Enabled = canBake;
        }

        private void ListBox_fonts_SelectedIndexChanged(object? sender, EventArgs e) {
            if (listBox_fonts.SelectedItem is not FontEntry entry) {
                SetFontActions(null);
                return;
            }

            if (!File.Exists(entry.Path) || (!entry.IsTrueType && !File.Exists(Path.ChangeExtension(entry.Path, ".tga")))) {
                SetFontActions(null);
                MessageBox.Show($"Font file or its matching TGA atlas could not be found:\n{entry.Path}",
                    "Font Not Found", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            int result;
            if (entry.IsTrueType) {
                numericUpDown_size.Value = entry.Size;
                result = Externs.ImportFont(entry.Path, entry.Size);
            } else {
                result = Externs.LoadFont(entry.Path);
            }
            if (result != 1) {
                SetFontActions(null);
                MessageBox.Show($"Could not load font:\n{entry.Path}\nSee the console for details.",
                    "Font Load Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }
            RefreshAtlasSize();
            SetFontActions(entry);
        }

        partial void HandleEditorKeyDown(KeyEventArgs e, ref bool handled) {
            if (listBox_fonts.Focused) {
                handled = true;
                return;
            }

            if (e.KeyCode == Keys.P || e.KeyCode == Keys.O) {
                if (button_rebake.Enabled && listBox_fonts.SelectedItem is FontEntry entry) {
                    int size = e.KeyCode == Keys.P
                        ? Math.Min(entry.Size + 1, 64)
                        : Math.Max(entry.Size - 1, 4);
                    numericUpDown_size.Value = size;
                    Rebake(entry, size);
                }
                e.SuppressKeyPress = true;
                handled = true;
            }
        }

        partial void HandleEditorKeyUp(KeyEventArgs e, ref bool handled) {
            if (listBox_fonts.Focused || e.KeyCode == Keys.P || e.KeyCode == Keys.O) {
                handled = true;
            }
        }

        private void toolStripButton_openFile(object sender, MouseEventArgs e) {
            using (var dialog = new OpenFileDialog()) {
                dialog.Filter = "Font files (*.ttf;*.json)|*.ttf;*.json|All files (*.*)|*.*";
                dialog.Multiselect = true;
                if (dialog.ShowDialog(this) != DialogResult.OK) {
                    return;
                }

                FontEntry? firstEntry = null;
                foreach (string path in dialog.FileNames) {
                    string ext = Path.GetExtension(path);
                    if (!ext.Equals(".ttf", StringComparison.OrdinalIgnoreCase) &&
                        !ext.Equals(".json", StringComparison.OrdinalIgnoreCase)) {
                        MessageBox.Show($"Unsupported file type: {ext}\nSupported types: .json, .ttf",
                            "Invalid File Type", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                        continue;
                    }

                    if (ext.Equals(".json", StringComparison.OrdinalIgnoreCase) &&
                        TryLoadFontPackage(path)) {
                        continue;
                    }

                    FontEntry? entry = listBox_fonts.Items.Cast<FontEntry>()
                        .FirstOrDefault(item => item.Path.Equals(path, StringComparison.OrdinalIgnoreCase));
                    if (entry == null) {
                        entry = new FontEntry(path, (int)numericUpDown_size.Value);
                        listBox_fonts.Items.Add(entry);
                    }
                    firstEntry ??= entry;
                    if (ext.Equals(".ttf", StringComparison.OrdinalIgnoreCase)) {
                        if (Externs.ImportFont(path, entry.Size) != 1) {
                            throw new InvalidDataException($"Could not load TTF: {path}");
                        }
                    }
                }

                if (firstEntry != null) {
                    if (listBox_fonts.SelectedItem == firstEntry) {
                        ListBox_fonts_SelectedIndexChanged(listBox_fonts, EventArgs.Empty);
                    } else {
                        listBox_fonts.SelectedItem = firstEntry;
                    }
                }
            }
        }

        private void toolStripButton_export(object sender, MouseEventArgs e) {
            string startingPath = AppContext.BaseDirectory;
            string name = "default";
            string exten = "json";

            try {
                using (var dialog = new SaveFileDialog()) {
                    dialog.Filter = $"{exten.ToUpper()} Files (*.{exten})|*.{exten}|All Files (*.*)|*.*";
                    dialog.FilterIndex = 1;
                    dialog.InitialDirectory = startingPath;
                    dialog.FileName = name;
                    dialog.DefaultExt = exten;
                    dialog.AddExtension = true;

                    if (dialog.ShowDialog() == DialogResult.OK) {
                        if (listBox_fonts.Items.Count == 0) {
                            MessageBox.Show("Import at least one TTF font before exporting.",
                                "Nothing to Export", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                            return;
                        }
                        if (Externs.ExportFont(dialog.FileName) != 1) {
                            MessageBox.Show("Could not export the multi-font package. See the console for details.",
                                "Export Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
                        }
                    }
                }
            }
            catch (Exception ex) {
                MessageBox.Show($"Error saving file: {ex.Message}", "Save Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private bool TryLoadFontPackage(string jsonPath) {
            try {
                using var document = System.Text.Json.JsonDocument.Parse(File.ReadAllText(jsonPath));
                var root = document.RootElement;
                if (!root.TryGetProperty("bmfg", out var bmfg) ||
                    !root.TryGetProperty("fonts", out var fonts) ||
                    fonts.ValueKind != System.Text.Json.JsonValueKind.Array ||
                    fonts.GetArrayLength() == 0) {
                    return false;
                }

                string tempDirectory = Path.Combine(
                    Path.GetTempPath(),
                    "haxe-bmfg",
                    Guid.NewGuid().ToString("N"));
                Directory.CreateDirectory(tempDirectory);
                listBox_fonts.Items.Clear();
                if (Externs.ClearFonts() != 1) {
                    throw new InvalidDataException("Could not reset the native font list.");
                }
                RefreshAtlasSize();

                FontEntry? firstEntry = null;
                foreach (var font in fonts.EnumerateArray()) {
                    string sourceName = font.TryGetProperty("sourceName", out var sourceNameProperty)
                        ? sourceNameProperty.GetString() ?? "font.ttf"
                        : "font.ttf";
                    int size = font.TryGetProperty("size", out var sizeProperty)
                        ? sizeProperty.GetInt32()
                        : 20;
                    if (!font.TryGetProperty("sourceBase64", out var sourceBase64Property)) {
                        continue;
                    }

                    string sourceBase64 = sourceBase64Property.GetString() ?? "";
                    if (string.IsNullOrEmpty(sourceBase64)) {
                        continue;
                    }

                    string tempFontPath = Path.Combine(tempDirectory, sourceName);
                    if (Path.GetExtension(tempFontPath).Length == 0) {
                        tempFontPath += ".ttf";
                    }
                    File.WriteAllBytes(tempFontPath, Convert.FromBase64String(sourceBase64));

                    FontEntry? entry = listBox_fonts.Items.Cast<FontEntry>()
                        .FirstOrDefault(item => item.Path.Equals(tempFontPath, StringComparison.OrdinalIgnoreCase));
                    if (entry == null) {
                        entry = new FontEntry(tempFontPath, sourceName, size);
                        listBox_fonts.Items.Add(entry);
                    } else {
                        entry.Size = size;
                    }

                    if (Externs.ImportFont(tempFontPath, size) != 1) {
                        throw new InvalidDataException($"Could not load package font: {sourceName}");
                    }
                    firstEntry ??= entry;
                }

                if (firstEntry == null) {
                    throw new InvalidDataException("The package contains no embedded TTF sources.");
                }

                listBox_fonts.SelectedItem = firstEntry;
                Log($"Loaded multi-font package: {fonts.GetArrayLength()} font(s)");
                return true;
            } catch (FormatException) {
                throw;
            } catch (System.Text.Json.JsonException) {
                return false;
            } catch (Exception ex) {
                MessageBox.Show($"Could not load font package:\n{ex.Message}",
                    "Font Package Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return true;
            }
        }
    }
}
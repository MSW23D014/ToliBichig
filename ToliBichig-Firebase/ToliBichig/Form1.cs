namespace ToliBichig;

public partial class Form1 : Form
{
    private readonly FirebaseService firebase = new();
    private Dictionary<string, WordEntry> words = new();
    private Dictionary<string, bool> favorites = new();
    private bool busy, rendering, connected;
    private string? selectedId;
    // Өөрийн мэдээллээ энд оруулна.
    private const string StudentName = "Э.Нарангэрэл";
    private const string StudentCode = "M.SW23D014";

    public Form1()
    {
        InitializeComponent();
        cboLanguage.SelectedIndex = 0;
        txtSearch.TextChanged += (_, _) => Render();
        cboLanguage.SelectedIndexChanged += (_, _) => Render();
        gridWords.SelectionChanged += (_, _) => SelectWord(gridWords);
        gridFavorites.SelectionChanged += (_, _) => SelectWord(gridFavorites);
        btnAdd.Click += async (_, _) => await RunAsync(AddAsync);
        btnEdit.Click += async (_, _) => await RunAsync(EditAsync);
        btnDelete.Click += async (_, _) => await RunAsync(DeleteAsync);
        btnFavorite.Click += async (_, _) => await RunAsync(FavoriteAsync);
        btnClear.Click += (_, _) => ClearInputs();
        btnAbout.Click += (_, _) => MessageBox.Show(this,
            $"Оюутны нэр: {StudentName}\nОюутны код: {StudentCode}\nХичээл: Толь бичиг програм",
            "Тухай", MessageBoxButtons.OK, MessageBoxIcon.Information);
        Shown += async (_, _) => await ConnectAsync();
        SetControls();
    }
    private async Task ConnectAsync()
    {
        using var login = new LoginDialog();
        if (login.ShowDialog(this) != DialogResult.OK) { Close(); return; }
        await RunAsync(async () =>
        {
            await firebase.SignInAsync(login.Email, login.Password);
            await LoadAsync();
            connected = true;
        });
        if (!connected && !IsDisposed)
        {
            if (MessageBox.Show(this, "Дахин нэвтрэх үү?", "Firebase", MessageBoxButtons.YesNo) == DialogResult.Yes)
                await ConnectAsync();
            else Close();
        }
    }
    private void SetControls()
    {
        btnAdd.Enabled = btnEdit.Enabled = btnDelete.Enabled = btnFavorite.Enabled = connected && !busy;
        btnClear.Enabled = txtEnglish.Enabled = txtMongolian.Enabled = txtRussian.Enabled = connected && !busy;
        gridWords.Enabled = gridFavorites.Enabled = connected && !busy;
        txtSearch.Enabled = cboLanguage.Enabled = connected && !busy;
        UseWaitCursor = busy;
    }
    private async Task RunAsync(Func<Task> action)
    {
        if (busy) return;
        busy = true; SetControls();
        try { await action(); }
        catch (Exception ex) { MessageBox.Show(this, ex.Message, "Алдаа", MessageBoxButtons.OK, MessageBoxIcon.Error); }
        finally { busy = false; SetControls(); }
    }
    private async Task LoadAsync()
    {
        var data = await firebase.LoadAsync();
        words = data.Words ?? new();
        favorites = data.Favorites ?? new();
        Render();
    }
    private bool Matches(WordEntry word)
    {
        string q = txtSearch.Text.Trim();
        bool Has(string value) => value.Contains(q, StringComparison.OrdinalIgnoreCase);
        return cboLanguage.SelectedIndex switch
        {
            1 => Has(word.English), 2 => Has(word.Mongolian), 3 => Has(word.Russian),
            _ => Has(word.English) || Has(word.Mongolian) || Has(word.Russian)
        };
    }
    private void Render()
    {
        if (rendering) return;
        rendering = true;
        try
        {
            gridWords.Rows.Clear(); gridFavorites.Rows.Clear();
            int n = 1;
            foreach (var pair in words.OrderBy(x => x.Value.English, StringComparer.CurrentCultureIgnoreCase))
            {
                var w = pair.Value;
                if (Matches(w))
                {
                    int i = gridWords.Rows.Add(n++, w.English, w.Mongolian, w.Russian);
                    gridWords.Rows[i].Tag = pair.Key;
                }
                if (favorites.TryGetValue(pair.Key, out bool saved) && saved)
                {
                    int i = gridFavorites.Rows.Add($"{w.English} - {w.Mongolian} - {w.Russian}");
                    gridFavorites.Rows[i].Tag = pair.Key;
                }
            }
            gridWords.ClearSelection(); gridFavorites.ClearSelection();
            selectedId = null;
            txtEnglish.Clear(); txtMongolian.Clear(); txtRussian.Clear();
            btnFavorite.Text = "Санах";
            lblCount.Text = $"Нийт: {words.Count} үг · Санасан: {gridFavorites.Rows.Count} · Хайлтаар: {gridWords.Rows.Count}";
        }
        finally { rendering = false; }
    }
    private void SelectWord(DataGridView grid)
    {
        if (rendering || grid.SelectedRows.Count == 0) return;
        if (grid.SelectedRows[0].Tag is not string id || !words.TryGetValue(id, out var word)) return;
        rendering = true;
        try
        {
            (grid == gridWords ? gridFavorites : gridWords).ClearSelection();
            selectedId = id;
            txtEnglish.Text = word.English; txtMongolian.Text = word.Mongolian; txtRussian.Text = word.Russian;
            btnFavorite.Text = favorites.TryGetValue(id, out bool saved) && saved ? "Санахаа болих" : "Санах";
        }
        finally { rendering = false; }
    }
    private void ClearInputs()
    {
        rendering = true;
        gridWords.ClearSelection(); gridFavorites.ClearSelection(); selectedId = null;
        txtEnglish.Clear(); txtMongolian.Clear(); txtRussian.Clear(); btnFavorite.Text = "Санах";
        rendering = false; txtEnglish.Focus();
    }
    private WordEntry? ReadWord(string? exceptId = null)
    {
        var w = new WordEntry { English = txtEnglish.Text.Trim(), Mongolian = txtMongolian.Text.Trim(), Russian = txtRussian.Text.Trim() };
        if (w.English.Length == 0 || w.Mongolian.Length == 0 || w.Russian.Length == 0)
        { MessageBox.Show(this, "Гурван хэлний үгийг бүрэн оруулна уу."); return null; }
        bool Same(string a, string b) => string.Equals(a, b, StringComparison.OrdinalIgnoreCase);
        if (words.Any(x => x.Key != exceptId && Same(x.Value.English, w.English) && Same(x.Value.Mongolian, w.Mongolian) && Same(x.Value.Russian, w.Russian)))
        { MessageBox.Show(this, "Энэ үг аль хэдийн бүртгэгдсэн байна."); return null; }
        return w;
    }
    private string? RequireSelection()
    {
        if (selectedId == null) MessageBox.Show(this, "Жагсаалтаас үгээ сонгоно уу.");
        return selectedId;
    }
    private async Task AddAsync()
    {
        var w = ReadWord(); if (w == null) return;
        await firebase.SaveWordAsync(Guid.NewGuid().ToString("N"), w); await LoadAsync();
    }
    private async Task EditAsync()
    {
        string? id = RequireSelection(); if (id == null) return;
        var w = ReadWord(id); if (w == null) return;
        await firebase.SaveWordAsync(id, w); await LoadAsync();
    }
    private async Task DeleteAsync()
    {
        string? id = RequireSelection(); if (id == null) return;
        if (MessageBox.Show(this, "Сонгосон үгийг устгах уу?", "Баталгаажуулах", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
        await firebase.DeleteWordAsync(id); await LoadAsync();
    }
    private async Task FavoriteAsync()
    {
        string? id = RequireSelection(); if (id == null) return;
        bool saved = favorites.TryGetValue(id, out bool value) && value;
        await firebase.SetFavoriteAsync(id, !saved); await LoadAsync();
    }
}

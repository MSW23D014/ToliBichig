namespace ToliBichig;
internal sealed class LoginDialog : Form
{
    private readonly TextBox email = new() { Left = 18, Top = 42, Width = 320 };
    private readonly TextBox password = new() { Left = 18, Top = 103, Width = 320, UseSystemPasswordChar = true };
    public string Email => email.Text.Trim();
    public string Password => password.Text;
    public LoginDialog()
    {
        Text = "Firebase - Нэвтрэх"; ClientSize = new Size(356, 190);
        StartPosition = FormStartPosition.CenterParent; FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = MinimizeBox = false;
        var ok = new Button { Text = "Нэвтрэх", Left = 155, Top = 146, Width = 88 };
        var cancel = new Button { Text = "Болих", Left = 250, Top = 146, Width = 88, DialogResult = DialogResult.Cancel };
        ok.Click += (_, _) =>
        {
            if (Email.Length == 0 || Password.Length == 0) { MessageBox.Show(this, "Имэйл, нууц үгээ оруулна уу."); return; }
            DialogResult = DialogResult.OK;
        };
        Controls.AddRange(new Control[] { new Label { Text = "Имэйл", Left = 18, Top = 20, AutoSize = true }, email,
            new Label { Text = "Нууц үг", Left = 18, Top = 81, AutoSize = true }, password, ok, cancel });
        AcceptButton = ok; CancelButton = cancel;
    }
}

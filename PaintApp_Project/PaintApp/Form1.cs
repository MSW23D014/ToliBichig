using System;
using System.Collections.Generic;
using System.Drawing;
using System.Windows.Forms;

namespace PaintApp;

public class Form1 : Form
{
    private readonly PictureBox canvasBox;
    private readonly NumericUpDown penWidth;
    private readonly ComboBox colorBox;
    private readonly Label coordinateLabel;
    private Bitmap? canvas;
    private Graphics? graphics;
    private bool isDrawing;
    private Point lastPoint;
    private readonly Stack<Bitmap> history = new();
    private readonly Pen pen = new(Color.Black, 2);

    public Form1()
    {
        Text = "Paint";
        Width = 1000;
        Height = 650;
        StartPosition = FormStartPosition.CenterScreen;
        MinimumSize = new Size(600, 400);

        var toolbar = new Panel
        {
            Dock = DockStyle.Top,
            Height = 58,
            BackColor = Color.WhiteSmoke
        };
        Controls.Add(toolbar);

        var widthLabel = new Label
        {
            Text = "Зураасны өргөн:",
            AutoSize = true,
            Location = new Point(12, 19)
        };
        toolbar.Controls.Add(widthLabel);

        penWidth = new NumericUpDown
        {
            Location = new Point(120, 15),
            Width = 55,
            Minimum = 1,
            Maximum = 30,
            Value = 2
        };
        penWidth.ValueChanged += (_, _) => pen.Width = (float)penWidth.Value;
        toolbar.Controls.Add(penWidth);

        colorBox = new ComboBox
        {
            Location = new Point(195, 15),
            Width = 105,
            DropDownStyle = ComboBoxStyle.DropDownList
        };
        colorBox.Items.AddRange(new object[]
        {
            "Black", "Red", "Blue", "Green", "Yellow", "Purple", "Orange"
        });
        colorBox.SelectedIndex = 0;
        colorBox.SelectedIndexChanged += (_, _) =>
        {
            if (colorBox.SelectedItem is string colorName)
                pen.Color = Color.FromName(colorName);
        };
        toolbar.Controls.Add(colorBox);

        var undoButton = new Button
        {
            Text = "Буцаах",
            Location = new Point(320, 13),
            Width = 75
        };
        undoButton.Click += (_, _) => UndoDrawing();
        toolbar.Controls.Add(undoButton);

        var clearButton = new Button
        {
            Text = "Арилгах",
            Location = new Point(405, 13),
            Width = 75
        };
        clearButton.Click += (_, _) => ClearDrawing();
        toolbar.Controls.Add(clearButton);

        coordinateLabel = new Label
        {
            Text = "Координат: (0, 0)",
            AutoSize = true,
            Location = new Point(505, 19)
        };
        toolbar.Controls.Add(coordinateLabel);

        canvasBox = new PictureBox
        {
            Dock = DockStyle.Fill,
            BackColor = Color.White,
            Cursor = Cursors.Cross
        };
        Controls.Add(canvasBox);
        canvasBox.BringToFront();
        toolbar.BringToFront();

        canvasBox.Paint += CanvasBox_Paint;
        canvasBox.MouseDown += CanvasBox_MouseDown;
        canvasBox.MouseMove += CanvasBox_MouseMove;
        canvasBox.MouseUp += CanvasBox_MouseUp;

        Shown += (_, _) => CreateCanvas();
        FormClosing += (_, _) =>
        {
            graphics?.Dispose();
            canvas?.Dispose();
            pen.Dispose();
            foreach (var image in history)
                image.Dispose();
        };
    }

    private void CreateCanvas()
    {
        if (canvasBox.ClientSize.Width <= 0 || canvasBox.ClientSize.Height <= 0)
            return;

        graphics?.Dispose();
        canvas?.Dispose();

        canvas = new Bitmap(canvasBox.ClientSize.Width, canvasBox.ClientSize.Height);
        graphics = Graphics.FromImage(canvas);
        graphics.Clear(Color.White);
        canvasBox.Invalidate();
    }

    private void CanvasBox_Paint(object? sender, PaintEventArgs e)
    {
        if (canvas != null)
            e.Graphics.DrawImageUnscaled(canvas, 0, 0);
    }

    private void CanvasBox_MouseDown(object? sender, MouseEventArgs e)
    {
        if (e.Button != MouseButtons.Left || canvas == null || graphics == null)
            return;

        history.Push((Bitmap)canvas.Clone());
        isDrawing = true;
        lastPoint = e.Location;
    }

    private void CanvasBox_MouseMove(object? sender, MouseEventArgs e)
    {
        coordinateLabel.Text = $"Координат: ({e.X}, {e.Y})";

        if (!isDrawing || graphics == null)
            return;

        graphics.DrawLine(pen, lastPoint, e.Location);
        lastPoint = e.Location;
        canvasBox.Invalidate();
    }

    private void CanvasBox_MouseUp(object? sender, MouseEventArgs e)
    {
        isDrawing = false;
    }

    private void UndoDrawing()
    {
        if (history.Count == 0)
            return;

        graphics?.Dispose();
        canvas?.Dispose();

        canvas = history.Pop();
        graphics = Graphics.FromImage(canvas);
        canvasBox.Invalidate();
    }

    private void ClearDrawing()
    {
        if (canvas == null || graphics == null)
            return;

        history.Push((Bitmap)canvas.Clone());
        graphics.Clear(Color.White);
        canvasBox.Invalidate();
    }
}

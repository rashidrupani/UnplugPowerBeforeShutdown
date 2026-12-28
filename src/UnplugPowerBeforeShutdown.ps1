$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

if (-not ('UnplugPowerBeforeShutdown.NativePower' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Windows.Forms;
using System.Drawing;

namespace UnplugPowerBeforeShutdown {
    [StructLayout(LayoutKind.Sequential)]
    public struct SYSTEM_POWER_STATUS {
        public byte ACLineStatus;
        public byte BatteryFlag;
        public byte BatteryLifePercent;
        public byte SystemStatusFlag;
        public uint BatteryLifeTime;
        public uint BatteryFullLifeTime;
    }

    public static class NativePower {
        [DllImport("kernel32.dll", SetLastError=true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static extern bool GetSystemPowerStatus(out SYSTEM_POWER_STATUS status);
    }

    public class PowerAlertForm : Form {
        public PowerAlertForm(string windowTitle, string heading, string message, string detail) {
            Text = windowTitle;
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            MinimizeBox = false;
            ShowInTaskbar = true;
            ShowIcon = false;
            TopMost = true;
            ClientSize = new Size(610, 300);
            BackColor = Color.White;
            Font = new Font("Segoe UI", 10F, FontStyle.Regular);
            AutoScaleMode = AutoScaleMode.Dpi;

            Panel accent = new Panel();
            accent.Dock = DockStyle.Top;
            accent.Height = 7;
            accent.BackColor = Color.FromArgb(217, 145, 35);
            Controls.Add(accent);

            PictureBox icon = new PictureBox();
            icon.Image = SystemIcons.Warning.ToBitmap();
            icon.SizeMode = PictureBoxSizeMode.CenterImage;
            icon.Location = new Point(30, 38);
            icon.Size = new Size(54, 54);
            Controls.Add(icon);

            Label title = new Label();
            title.Text = heading;
            title.Font = new Font("Segoe UI Semibold", 20F, FontStyle.Bold);
            title.ForeColor = Color.FromArgb(35, 43, 52);
            title.Location = new Point(102, 35);
            title.Size = new Size(475, 42);
            Controls.Add(title);

            Label body = new Label();
            body.Text = message;
            body.Font = new Font("Segoe UI", 12F, FontStyle.Regular);
            body.ForeColor = Color.FromArgb(48, 55, 64);
            body.Location = new Point(104, 91);
            body.Size = new Size(465, 64);
            Controls.Add(body);

            Panel detailPanel = new Panel();
            detailPanel.Location = new Point(102, 166);
            detailPanel.Size = new Size(465, 48);
            detailPanel.BackColor = Color.FromArgb(255, 247, 230);
            Controls.Add(detailPanel);

            Label detailText = new Label();
            detailText.Text = detail;
            detailText.Font = new Font("Segoe UI", 10.5F, FontStyle.Regular);
            detailText.ForeColor = Color.FromArgb(91, 67, 29);
            detailText.Location = new Point(12, 7);
            detailText.Size = new Size(440, 36);
            detailPanel.Controls.Add(detailText);

            Button ok = new Button();
            ok.Text = "OK";
            ok.Font = new Font("Segoe UI Semibold", 10F, FontStyle.Bold);
            ok.Size = new Size(112, 38);
            ok.Location = new Point(455, 238);
            ok.FlatStyle = FlatStyle.Flat;
            ok.FlatAppearance.BorderColor = Color.FromArgb(185, 120, 28);
            ok.BackColor = Color.FromArgb(194, 125, 28);
            ok.ForeColor = Color.White;
            ok.DialogResult = DialogResult.OK;
            Controls.Add(ok);

            AcceptButton = ok;
            CancelButton = ok;
        }
    }

    public class GuardForm : Form {
        private const int WM_QUERYENDSESSION = 0x0011;

        public GuardForm() {
            Text = "UnplugPowerBeforeShutdown";
            ShowInTaskbar = false;
            FormBorderStyle = FormBorderStyle.FixedToolWindow;
            StartPosition = FormStartPosition.Manual;
            Location = new Point(-32000, -32000);
            Size = new Size(1, 1);
        }

        private void ShowPowerAlert(string windowTitle, string heading, string message, string detail) {
            using (PowerAlertForm alert = new PowerAlertForm(windowTitle, heading, message, detail)) {
                alert.ShowDialog();
            }
        }

        protected override void WndProc(ref Message m) {
            if (m.Msg == WM_QUERYENDSESSION) {
                SYSTEM_POWER_STATUS s;
                bool ok = NativePower.GetSystemPowerStatus(out s);

                if (!ok || (s.ACLineStatus != 0 && s.ACLineStatus != 1)) {
                    ShowPowerAlert(
                        "Power status unavailable",
                        "Power status couldn't be confirmed",
                        "Windows couldn't verify whether your laptop is connected to its power adapter.",
                        "Shutdown was cancelled as a precaution. Check the charger connection and try again."
                    );
                    m.Result = IntPtr.Zero;
                    return;
                }

                if (s.ACLineStatus == 1) {
                    ShowPowerAlert(
                        "Unplug the charger before shutdown",
                        "Your charger is still connected",
                        "Please disconnect the power adapter before shutting down your laptop.",
                        "After unplugging the charger, select Shut down again."
                    );
                    m.Result = IntPtr.Zero;
                    return;
                }

                m.Result = new IntPtr(1);
                return;
            }

            base.WndProc(ref m);
        }
    }
}
'@ -ReferencedAssemblies @('System.Windows.Forms','System.Drawing')
}

$form = New-Object UnplugPowerBeforeShutdown.GuardForm
$null = $form.Handle
[System.Windows.Forms.Application]::Run($form)

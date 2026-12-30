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
            ClientSize = new Size(780, 430);
            BackColor = Color.FromArgb(8, 10, 9);
            ForeColor = Color.FromArgb(80, 255, 120);
            Font = new Font("Segoe UI", 12F, FontStyle.Regular);
            AutoScaleMode = AutoScaleMode.Dpi;

            Panel accent = new Panel();
            accent.Dock = DockStyle.Top;
            accent.Height = 10;
            accent.BackColor = Color.FromArgb(0, 230, 90);
            Controls.Add(accent);

            Label status = new Label();
            status.Text = "SHUTDOWN PROTECTION";
            status.Font = new Font("Segoe UI", 12F, FontStyle.Bold);
            status.ForeColor = Color.FromArgb(0, 230, 90);
            status.Location = new Point(42, 34);
            status.Size = new Size(690, 28);
            Controls.Add(status);

            Label title = new Label();
            title.Text = heading;
            title.Font = new Font("Segoe UI", 25F, FontStyle.Bold);
            title.ForeColor = Color.FromArgb(80, 255, 120);
            title.Location = new Point(40, 78);
            title.Size = new Size(700, 105);
            Controls.Add(title);

            Label body = new Label();
            body.Text = message;
            body.Font = new Font("Segoe UI", 15F, FontStyle.Regular);
            body.ForeColor = Color.FromArgb(225, 255, 232);
            body.Location = new Point(43, 195);
            body.Size = new Size(690, 78);
            Controls.Add(body);

            Panel detailPanel = new Panel();
            detailPanel.Location = new Point(42, 290);
            detailPanel.Size = new Size(690, 65);
            detailPanel.BackColor = Color.FromArgb(20, 38, 25);
            Controls.Add(detailPanel);

            Label detailText = new Label();
            detailText.Text = detail;
            detailText.Font = new Font("Segoe UI", 12F, FontStyle.Bold);
            detailText.ForeColor = Color.FromArgb(110, 255, 145);
            detailText.Location = new Point(16, 10);
            detailText.Size = new Size(655, 48);
            detailPanel.Controls.Add(detailText);

            Button ok = new Button();
            ok.Text = "OK, I UNDERSTAND";
            ok.Font = new Font("Segoe UI", 12F, FontStyle.Bold);
            ok.Size = new Size(220, 48);
            ok.Location = new Point(512, 365);
            ok.FlatStyle = FlatStyle.Flat;
            ok.FlatAppearance.BorderColor = Color.FromArgb(0, 230, 90);
            ok.BackColor = Color.FromArgb(0, 115, 45);
            ok.ForeColor = Color.White;
            ok.DialogResult = DialogResult.OK;
            Controls.Add(ok);

            AcceptButton = ok;
            CancelButton = ok;
        }
    }

    public class GuardForm : Form {
        private const int WM_QUERYENDSESSION = 0x0011;
        private bool highBatteryAlertShown = false;
        private bool lowBatteryAlertShown = false;
        private readonly Timer batteryTimer;

        public GuardForm() {
            Text = "UnplugPowerBeforeShutdown";
            ShowInTaskbar = false;
            FormBorderStyle = FormBorderStyle.FixedToolWindow;
            StartPosition = FormStartPosition.Manual;
            Location = new Point(-32000, -32000);
            Size = new Size(1, 1);

            batteryTimer = new Timer();
            batteryTimer.Interval = 30000;
            batteryTimer.Tick += (sender, args) => CheckBatteryAlerts();
            batteryTimer.Start();
        }

        private void CheckBatteryAlerts() {
            SYSTEM_POWER_STATUS s;
            if (!NativePower.GetSystemPowerStatus(out s) || s.BatteryLifePercent > 100) return;

            int level = s.BatteryLifePercent;

            // High-battery warning is relevant only while the AC adapter is connected.
            if (s.ACLineStatus == 1 && level > 92) {
                if (!highBatteryAlertShown) {
                    highBatteryAlertShown = true;
                    ShowPowerAlert(
                        "Battery level alert",
                        "Battery level reached: " + level + "%",
                        "Your battery is above 92% while the charger is connected.",
                        "DISCONNECT CHARGER"
                    );
                }
            } else {
                highBatteryAlertShown = false;
            }

            // Warn below 25% whether or not the adapter is already connected.
            if (level < 25) {
                if (!lowBatteryAlertShown) {
                    lowBatteryAlertShown = true;
                    bool adapterConnected = s.ACLineStatus == 1;
                    ShowPowerAlert(
                        "Battery level alert",
                        "Battery level reached: " + level + "%",
                        adapterConnected
                            ? "Your laptop battery is below 25%. Keep the power adapter connected."
                            : "Your laptop battery is below 25%. Connect the power adapter now.",
                        adapterConnected ? "KEEP CHARGER CONNECTED" : "CHARGE NOW"
                    );
                }
            } else {
                lowBatteryAlertShown = false;
            }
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
                        "UNPLUG YOUR CHARGER BEFORE SHUTDOWN",
                        "Your laptop is still connected to its power adapter. Shutdown has been blocked.",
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

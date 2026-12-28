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
public struct SYSTEM_POWER_STATUS { public byte ACLineStatus; public byte BatteryFlag; public byte BatteryLifePercent; public byte SystemStatusFlag; public uint BatteryLifeTime; public uint BatteryFullLifeTime; }
public static class NativePower {
[DllImport("kernel32.dll", SetLastError=true)]
[return: MarshalAs(UnmanagedType.Bool)]
public static extern bool GetSystemPowerStatus(out SYSTEM_POWER_STATUS status);
}
public class GuardForm : Form {
private const int WM_QUERYENDSESSION = 0x0011;
public GuardForm() { Text="UnplugPowerBeforeShutdown"; ShowInTaskbar=false; FormBorderStyle=FormBorderStyle.FixedToolWindow; StartPosition=FormStartPosition.Manual; Location=new Point(-32000,-32000); Size=new Size(1,1); }
protected override void WndProc(ref Message m) {
if (m.Msg == WM_QUERYENDSESSION) {
SYSTEM_POWER_STATUS s;
bool ok=NativePower.GetSystemPowerStatus(out s);
if (!ok || (s.ACLineStatus != 0 && s.ACLineStatus != 1)) {
MessageBox.Show("Windows could not verify the power connection. Shutdown has been cancelled as a precaution.","Power status unavailable",MessageBoxButtons.OK,MessageBoxIcon.Warning);
m.Result=IntPtr.Zero; return;
}
if (s.ACLineStatus == 1) {
MessageBox.Show("Your laptop is connected to the power adapter. Unplug the charger, then choose Shut down again.","Unplug the charger before shutdown",MessageBoxButtons.OK,MessageBoxIcon.Warning);
m.Result=IntPtr.Zero; return;
}
m.Result=new IntPtr(1); return;
}
base.WndProc(ref m);
}
}
}
'@ -ReferencedAssemblies @('System.Windows.Forms','System.Drawing')
}
$form=New-Object UnplugPowerBeforeShutdown.GuardForm
$null=$form.Handle
[System.Windows.Forms.Application]::Run($form)

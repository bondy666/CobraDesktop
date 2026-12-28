param(
    [switch]$Debug
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

& (Join-Path $PSScriptRoot 'build.ps1') -Debug:$Debug -TestLibrary

if (-not ('CobraWindowTest' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;

public static class CobraWindowTest
{
    [StructLayout(LayoutKind.Sequential)]
    public struct Rect { public int Left, Top, Right, Bottom; }
    private delegate bool EnumCallback(IntPtr window, IntPtr parameter);
    [DllImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool EnumWindows(EnumCallback callback, IntPtr parameter);
    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern int GetClassNameW(IntPtr window, StringBuilder name, int capacity);
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern int GetWindowTextW(IntPtr window, StringBuilder title, int capacity);
    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetWindowRect(IntPtr window, out Rect rect);
    [DllImport("user32.dll", SetLastError = true)]
    private static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW")]
    private static extern IntPtr GetWindowLongPtr64(IntPtr window, int index);
    [DllImport("user32.dll", EntryPoint = "GetWindowLongW")]
    private static extern int GetWindowLong32(IntPtr window, int index);
    [DllImport("user32.dll", SetLastError = true)]
    private static extern IntPtr SendMessageTimeoutW(IntPtr window, uint message,
        IntPtr wparam, IntPtr lparam, uint flags, uint timeout, out IntPtr result);
    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool PostMessageW(IntPtr window, uint message, IntPtr wparam, IntPtr lparam);
    [DllImport("user32.dll", SetLastError = true)]
    private static extern uint GetGuiResources(IntPtr process, uint flags);
    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetWindowDisplayAffinity(IntPtr window, out uint affinity);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern IntPtr LoadLibraryW(string path);
    [DllImport("kernel32.dll", CharSet = CharSet.Ansi, ExactSpelling = true, SetLastError = true)]
    private static extern IntPtr GetProcAddress(IntPtr library, string name);
    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool FreeLibrary(IntPtr library);
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void ComposePixels(
        [In, Out, MarshalAs(UnmanagedType.LPArray, SizeParamIndex = 2)] uint[] pixels,
        [In, MarshalAs(UnmanagedType.LPArray, SizeParamIndex = 2)] uint[] background,
        uint count, uint solid);

    public static void CheckCompositing(string path)
    {
        IntPtr library = LoadLibraryW(path);
        if (library == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
        try {
            IntPtr address = GetProcAddress(library, "composePixels");
            if (address == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
            var compose = (ComposePixels)Marshal.GetDelegateForFunctionPointer(address, typeof(ComposePixels));
            uint[] mask = { 0xFF000000, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF };
            uint[] background = { 0xFFFFFF, 0xFFFFFF, 0, 0x88123456, 0xFF00FF, 0xFEFEFE };
            uint[] expected = { 0, 0xFF000000, 0xFFFFFFFF, 0xFFEDCBA9, 0xFF00FF00, 0xFF010101 };
            compose(mask, background, (uint)mask.Length, 0);
            for (int i = 0; i < mask.Length; i++)
                if (mask[i] != expected[i])
                    throw new InvalidOperationException("Incorrect wireframe pixel " + i + ": " + mask[i].ToString("X8"));
            uint[] solid = { 0, 0x123456, 0xFFFFFF };
            uint[] solidBackground = { 0xFFFFFF, 0, 0x123456 };
            compose(solid, solidBackground, (uint)solid.Length, 1);
            if (solid[0] != 0 || solid[1] != 0xFF123456 || solid[2] != 0xFFFFFFFF)
                throw new InvalidOperationException("Solid colours or transparency were changed.");
            uint[] untouched = { 0x12345678 };
            compose(untouched, new uint[] { 0 }, 0, 0);
            if (untouched[0] != 0x12345678)
                throw new InvalidOperationException("Zero-length composition changed a pixel.");
        }
        finally {
            if (!FreeLibrary(library)) throw new Win32Exception(Marshal.GetLastWin32Error());
        }
    }

    public static IntPtr Find(int process)
    {
        IntPtr found = IntPtr.Zero;
        EnumWindows(delegate(IntPtr window, IntPtr parameter) {
            uint owner;
            GetWindowThreadProcessId(window, out owner);
            if (owner == (uint)process) {
                var name = new StringBuilder(128);
                GetClassNameW(window, name, name.Capacity);
                if (name.ToString() == "CobraDesktop") { found = window; return false; }
            }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static Rect Bounds(IntPtr window)
    {
        // Read physical window bounds even from a DPI-unaware PowerShell host.
        IntPtr previous = SetThreadDpiAwarenessContext(new IntPtr(-4));
        if (previous == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
        try {
            Rect rect;
            if (!GetWindowRect(window, out rect)) throw new Win32Exception(Marshal.GetLastWin32Error());
            return rect;
        }
        finally {
            if (SetThreadDpiAwarenessContext(previous) == IntPtr.Zero)
                throw new Win32Exception(Marshal.GetLastWin32Error());
        }
    }

    public static long ExtendedStyle(IntPtr window)
    {
        return IntPtr.Size == 8 ? GetWindowLongPtr64(window, -20).ToInt64()
            : (long)(uint)GetWindowLong32(window, -20);
    }

    public static void CheckResponsive(IntPtr window)
    {
        IntPtr result;
        if (SendMessageTimeoutW(window, 0, IntPtr.Zero, IntPtr.Zero, 2, 2000, out result) == IntPtr.Zero)
            throw new InvalidOperationException("The overlay is not responding.");
    }

    public static uint GraphicsObjects(IntPtr process)
    {
        uint count = GetGuiResources(process, 0);
        if (count == 0) throw new Win32Exception(Marshal.GetLastWin32Error());
        return count;
    }

    public static void CheckCaptureExclusion(IntPtr window)
    {
        uint affinity;
        if (!GetWindowDisplayAffinity(window, out affinity))
            throw new Win32Exception(Marshal.GetLastWin32Error());
        if (affinity != 0x11)
            throw new InvalidOperationException("The overlay could sample its own rendered lines.");
    }

    public static string Title(IntPtr window)
    {
        var title = new StringBuilder(128);
        if (GetWindowTextW(window, title, title.Capacity) == 0)
            throw new Win32Exception(Marshal.GetLastWin32Error());
        return title.ToString();
    }

    public static void Toggle(IntPtr window)
    {
        IntPtr result;
        // The same window message RegisterHotKey delivers, without global key injection.
        if (SendMessageTimeoutW(window, 0x312, new IntPtr(1),
            new IntPtr((0x72 << 16) | 0x4000), 2, 2000, out result) == IntPtr.Zero)
            throw new InvalidOperationException("The render-mode toggle is not responding.");
    }

    public static void Close(IntPtr window)
    {
        if (!PostMessageW(window, 0x10, IntPtr.Zero, IntPtr.Zero))
            throw new Win32Exception(Marshal.GetLastWin32Error());
    }
}
'@
}

[CobraWindowTest]::CheckCompositing((Join-Path $PSScriptRoot 'build\CobraDesktop.RenderingTests.dll'))
Write-Host 'PASS: native pixel inversion on white, black and coloured backgrounds; solid colours and transparency unchanged.'

$process = New-Object System.Diagnostics.Process
$started = $false
try {
    $process.StartInfo.FileName = Join-Path $PSScriptRoot 'build\CobraDesktop.exe'
    $process.StartInfo.UseShellExecute = $false
    if (-not $process.Start()) {
        throw 'Failed to start the Cobra overlay.'
    }
    $started = $true
    $deadline = [DateTime]::UtcNow.AddSeconds(10)
    $window = [IntPtr]::Zero
    while ($window -eq [IntPtr]::Zero -and [DateTime]::UtcNow -lt $deadline) {
        if ($process.HasExited) { throw "Overlay exited early: $($process.ExitCode)." }
        $window = [CobraWindowTest]::Find($process.Id)
        if ($window -eq [IntPtr]::Zero) { Start-Sleep -Milliseconds 50 }
    }
    if ($window -eq [IntPtr]::Zero) { throw 'Overlay window did not appear.' }
    [CobraWindowTest]::CheckResponsive($window)
    # Allow the initial paint and GDI allocations to settle before measuring.
    Start-Sleep -Milliseconds 250
    $style = [CobraWindowTest]::ExtendedStyle($window)
    $requiredStyle = 0x080800A8
    if (($style -band $requiredStyle) -ne $requiredStyle) {
        throw ('Missing overlay styles: 0x{0:X}.' -f $style)
    }
    $first = [CobraWindowTest]::Bounds($window)
    if (($first.Right - $first.Left) -ne 360 -or ($first.Bottom - $first.Top) -ne 300) {
        throw "Unexpected overlay dimensions: $($first.Right - $first.Left) x $($first.Bottom - $first.Top)."
    }
    Write-Host 'PASS: transparent, click-through, topmost, nonactivating tool window.'
    [CobraWindowTest]::CheckCaptureExclusion($window)
    $before = [CobraWindowTest]::GraphicsObjects($process.Handle)
    if ([CobraWindowTest]::Title($window) -cne 'CobraDesktop - wireframe') {
        throw 'The overlay must start in wireframe mode.'
    }
    for ($toggle = 0; $toggle -lt 6; $toggle++) {
        [CobraWindowTest]::Toggle($window)
        $expectedTitle = 'CobraDesktop - solid'
        if (($toggle % 2) -eq 1) { $expectedTitle = 'CobraDesktop - wireframe' }
        if ([CobraWindowTest]::Title($window) -cne $expectedTitle) {
            throw "Incorrect mode after toggle $toggle."
        }
        [CobraWindowTest]::CheckCaptureExclusion($window)
        Start-Sleep -Milliseconds 100
    }
    Write-Host 'PASS: wireframe default, repeatable mode switching and capture exclusion in both modes.'
    Start-Sleep -Milliseconds 1200
    [CobraWindowTest]::CheckResponsive($window)
    $last = [CobraWindowTest]::Bounds($window)
    if ($first.Left -eq $last.Left -and $first.Top -eq $last.Top) {
        throw 'The ship window did not move.'
    }
    $after = [CobraWindowTest]::GraphicsObjects($process.Handle)
    if ($after -gt ($before + 2)) {
        throw "GDI object count grew from $before to $after."
    }
    Write-Host 'PASS: flight motion, responsive message loop, stable GDI object count.'
    [CobraWindowTest]::Close($window)
    if (-not $process.WaitForExit(5000)) { throw 'Overlay did not close cleanly.' }
    if ($process.ExitCode -ne 0) { throw "Overlay exit code: $($process.ExitCode)." }
    Write-Host 'PASS: clean shutdown. All tests passed.'
}
finally {
    if ($started -and -not $process.HasExited) {
        $process.Kill()
        $process.WaitForExit()
    }
    $process.Dispose()
}

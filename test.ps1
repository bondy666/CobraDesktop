param(
    [switch]$Debug
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

& (Join-Path $PSScriptRoot 'build.ps1') -Debug:$Debug -TestLibrary

if (-not ('CobraWindowTest' -as [type])) {
    Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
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
    [DllImport("user32.dll")]
    private static extern int GetSystemMetrics(int index);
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
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);
    [DllImport("user32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool UnregisterHotKey(IntPtr window, int id);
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
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void RenderModel(IntPtr dc, uint ship, uint solid, long elapsed);
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void BeginBattle(long tick);
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void SetSceneSize(int width, int height);
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate int RenderBattle(IntPtr dc, long elapsed, uint solid, long flight);
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void ComposeScreenshot(
        [In, Out, MarshalAs(UnmanagedType.LPArray, SizeParamIndex = 2)] uint[] background,
        [In, MarshalAs(UnmanagedType.LPArray, SizeParamIndex = 2)] uint[] sprite, uint count);
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate int SavePng([MarshalAs(UnmanagedType.LPWStr)] string path,
        [In, MarshalAs(UnmanagedType.LPArray)] uint[] pixels, int width, int height);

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
            uint[] effects = { 0xFF4040, 0x40FF40, 0xFFFFFF };
            compose(effects, new uint[] { 0, 0xFFFFFF, 0 }, 3, 0);
            if (effects[0] != 0xFFFF4040 || effects[1] != 0xFF40FF40 || effects[2] != 0xFFFFFFFF)
                throw new InvalidOperationException("Wireframe composition changed coloured battle effects.");
            uint[] sparse = new uint[33];
            sparse[16] = 0xFFFFFF;
            compose(sparse, new uint[33], 33, 0);
            for (int i = 0; i < sparse.Length; i++)
                if (sparse[i] != (i == 16 ? 0xFFFFFFFF : 0U))
                    throw new InvalidOperationException("Sparse desktop composition skipped or changed a pixel.");
            uint[] untouched = { 0x12345678 };
            compose(untouched, new uint[] { 0 }, 0, 0);
            if (untouched[0] != 0x12345678)
                throw new InvalidOperationException("Zero-length composition changed a pixel.");
            address = GetProcAddress(library, "composeScreenshot");
            if (address == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
            var screenshot = (ComposeScreenshot)Marshal.GetDelegateForFunctionPointer(address, typeof(ComposeScreenshot));
            uint[] captured = { 0x112233, 0x445566, 0x778899, 0xABCDEF };
            uint[] sprite = { 0, 0xFF000000, 0xFF010203, 0xFFFFFFFF };
            uint[] expectedCapture = { 0xFF112233, 0xFF000000, 0xFF010203, 0xFFFFFFFF };
            screenshot(captured, sprite, (uint)captured.Length);
            for (int i = 0; i < captured.Length; i++)
                if (captured[i] != expectedCapture[i])
                    throw new InvalidOperationException("Incorrect screenshot pixel " + i);
            address = GetProcAddress(library, "savePng");
            if (address == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
            var save = (SavePng)Marshal.GetDelegateForFunctionPointer(address, typeof(SavePng));
            string png = System.IO.Path.Combine(System.IO.Path.GetTempPath(),
                "CobraDesktop-\u03A9-" + Guid.NewGuid().ToString("N") + ".png");
            try {
                int status = save(png, captured, 2, 2);
                if (status != 0) throw new InvalidOperationException("Native PNG encoder status " + status);
                using (var image = new System.Drawing.Bitmap(png)) {
                    if (image.Width != 2 || image.Height != 2 ||
                        image.RawFormat.Guid != System.Drawing.Imaging.ImageFormat.Png.Guid)
                        throw new InvalidOperationException("Incorrect PNG format or dimensions.");
                    for (int i = 0; i < expectedCapture.Length; i++)
                        if ((uint)image.GetPixel(i % 2, i / 2).ToArgb() != expectedCapture[i])
                            throw new InvalidOperationException("PNG round-trip changed pixel " + i);
                }
                string invalid = System.IO.Path.Combine(System.IO.Path.GetTempPath(),
                    Guid.NewGuid().ToString("N"), "missing.png");
                if (save(invalid, captured, 2, 2) == 0)
                    throw new InvalidOperationException("PNG save failure was reported as success.");
            }
            finally {
                if (System.IO.File.Exists(png)) System.IO.File.Delete(png);
            }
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

    public static void ToggleShip(IntPtr window)
    {
        IntPtr result;
        if (SendMessageTimeoutW(window, 0x312, new IntPtr(3),
            new IntPtr((0x74 << 16) | 0x4000), 2, 2000, out result) == IntPtr.Zero)
            throw new InvalidOperationException("The ship toggle is not responding.");
    }

    public static void StartBattle(IntPtr window)
    {
        IntPtr result;
        if (SendMessageTimeoutW(window, 0x312, new IntPtr(4),
            new IntPtr((0x75 << 16) | 0x4000), 2, 2000, out result) == IntPtr.Zero)
            throw new InvalidOperationException("The battle hotkey is not responding.");
    }

    public static void CheckBattle(string path)
    {
        IntPtr library = LoadLibraryW(path);
        if (library == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
        try {
            IntPtr beginAddress = GetProcAddress(library, "beginBattle");
            IntPtr renderAddress = GetProcAddress(library, "renderBattle");
            IntPtr state = GetProcAddress(library, "battleState");
            IntPtr health = GetProcAddress(library, "battleHealth");
            IntPtr sizeAddress = GetProcAddress(library, "setSceneSize");
            IntPtr actorX = GetProcAddress(library, "battleActorX");
            IntPtr actorY = GetProcAddress(library, "battleActorY");
            if (beginAddress == IntPtr.Zero || renderAddress == IntPtr.Zero ||
                state == IntPtr.Zero || health == IntPtr.Zero || sizeAddress == IntPtr.Zero ||
                actorX == IntPtr.Zero || actorY == IntPtr.Zero)
                throw new InvalidOperationException("Missing native battle exports.");
            var begin = (BeginBattle)Marshal.GetDelegateForFunctionPointer(beginAddress, typeof(BeginBattle));
            var render = (RenderBattle)Marshal.GetDelegateForFunctionPointer(renderAddress, typeof(RenderBattle));
            var size = (SetSceneSize)Marshal.GetDelegateForFunctionPointer(sizeAddress, typeof(SetSceneSize));
            for (int seed = 0; seed < 2; seed++)
                for (uint solid = 0; solid < 2; solid++) {
                    int width = seed == 0 ? 960 : 1600, height = seed == 0 ? 540 : 900;
                    size(width, height);
                    begin(seed);
                    if (Marshal.ReadInt32(health) != 100 || Marshal.ReadInt32(health, 4) != 100)
                        throw new InvalidOperationException("A rematch did not reset both ships.");
                    int previousCobra = 100, previousTie = 100, winner = 0;
                    long destroyedAt = -1;
                    double minX = width, maxX = 0, minY = height, maxY = 0;
                    double[] xPositions = new double[2], yPositions = new double[2];
                    int[] moon = new int[108 * 108];
                    using (var image = new System.Drawing.Bitmap(width, height,
                        System.Drawing.Imaging.PixelFormat.Format24bppRgb))
                    using (var graphics = System.Drawing.Graphics.FromImage(image)) {
                        for (long elapsed = 0; elapsed <= 90000; elapsed += 100) {
                            IntPtr dc = graphics.GetHdc();
                            try { winner = render(dc, elapsed, solid, elapsed); }
                            finally { graphics.ReleaseHdc(dc); }
                            int cobra = Marshal.ReadInt32(health), tie = Marshal.ReadInt32(health, 4);
                            if (cobra < 0 || tie < 0 || cobra > previousCobra || tie > previousTie)
                                throw new InvalidOperationException("Battle damage is not monotonic or clamped.");
                            int damaged = cobra < previousCobra ? 0 : tie < previousTie ? 1 : -1;
                            previousCobra = cobra;
                            previousTie = tie;
                            Marshal.Copy(actorX, xPositions, 0, 2);
                            Marshal.Copy(actorY, yPositions, 0, 2);
                            if (damaged >= 0 &&
                                (image.GetPixel((int)Math.Round(xPositions[damaged]),
                                    (int)Math.Round(yPositions[damaged])).ToArgb() & 0xFFFFFF) != 0xFF8000)
                                throw new InvalidOperationException("Laser damage missed the moving ship.");
                            minX = Math.Min(minX, xPositions[0]);
                            maxX = Math.Max(maxX, xPositions[0]);
                            minY = Math.Min(minY, yPositions[0]);
                            maxY = Math.Max(maxY, yPositions[0]);
                            for (int actor = 0; actor < 2; actor++)
                                if (xPositions[actor] < 0 || xPositions[actor] >= width ||
                                    yPositions[actor] < 0 || yPositions[actor] >= height)
                                    throw new InvalidOperationException("A roaming ship left the desktop.");
                            if (elapsed == 0) {
                                int left = 0, right = 0, station = 0;
                                for (int y = 150; y < height; y++)
                                    for (int x = 10; x < width - 10; x++)
                                        if ((image.GetPixel(x, y).ToArgb() & 0xFFFFFF) != 0) {
                                            if (x < width / 2) left++; else right++;
                                        }
                                for (int y = 0; y < 145; y++)
                                    for (int x = 0; x < 120; x++)
                                        if ((image.GetPixel(x, y).ToArgb() & 0xFFFFFF) != 0) station++;
                                if (left < 200 || right < 200 || station < 100 ||
                                    (image.GetPixel(width - 50, 45).ToArgb() & 0xFFFFFF) != 0x484848)
                                    throw new InvalidOperationException("Missing full-sized ships or corner landmarks.");
                            }
                            if (elapsed % 8000 == 0 && elapsed <= 32000)
                                for (int y = 0; y < 108; y++)
                                    for (int x = 0; x < 108; x++) {
                                        int pixel = image.GetPixel(width - 126 + x, 18 + y).ToArgb();
                                        if (elapsed == 0) moon[y * 108 + x] = pixel;
                                        else if (moon[y * 108 + x] != pixel)
                                            throw new InvalidOperationException("The corner Death Star moved.");
                                    }
                            if (elapsed == 1200 || elapsed == 2200) {
                                int shooter = elapsed == 1200 ? seed : seed ^ 1;
                                int colour = shooter == 0 ? 0x40FF40 : 0xFF4040;
                                if (CountBattleColour(image, colour, true) < 4)
                                    throw new InvalidOperationException("Missing moving coloured laser bolt.");
                            }
                            if (Marshal.ReadInt32(state) == 2 && destroyedAt < 0) {
                                destroyedAt = elapsed;
                                if ((cobra == 0) == (tie == 0) ||
                                    CountBattleColour(image, 0xFF8000) < 8)
                                    throw new InvalidOperationException("A destroyed ship did not explode alone.");
                            }
                            if (winner != 0) {
                                if (destroyedAt < 40000 || elapsed - destroyedAt < 1400 ||
                                    Marshal.ReadInt32(state) != 0 ||
                                    winner != (cobra > 0 ? 1 : 2))
                                    throw new InvalidOperationException("Incorrect survivor or explosion lifetime.");
                                break;
                            }
                        }
                    }
                    if (winner == 0) throw new InvalidOperationException("The battle never finished.");
                    if (maxX - minX < width * 0.45 || maxY - minY < height * 0.20)
                        throw new InvalidOperationException("The ships did not roam across the desktop.");
                }
        }
        finally {
            if (!FreeLibrary(library)) throw new Win32Exception(Marshal.GetLastWin32Error());
        }
    }

    private static int CountBattleColour(System.Drawing.Bitmap image, int colour, bool central = false)
    {
        int count = 0;
        int left = central ? image.Width * 3 / 10 : 0;
        int right = central ? image.Width * 7 / 10 : image.Width;
        int top = central ? image.Height / 3 : 60;
        int bottom = central ? image.Height * 2 / 3 : image.Height;
        for (int y = top; y < bottom; y++)
            for (int x = left; x < right; x++)
                if ((image.GetPixel(x, y).ToArgb() & 0xFFFFFF) == colour) count++;
        return count;
    }

    public static void CheckModels(string path)
    {
        IntPtr library = LoadLibraryW(path);
        if (library == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
        try {
            IntPtr address = GetProcAddress(library, "renderModel");
            if (address == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
            var render = (RenderModel)Marshal.GetDelegateForFunctionPointer(address, typeof(RenderModel));
            for (uint ship = 0; ship < 2; ship++)
                for (uint solid = 0; solid < 2; solid++)
                    foreach (long elapsed in new long[] { 0, 1300, 3100, 6000, 9800 })
                        CheckModelFrame(render, ship, solid, elapsed);
        }
        finally {
            if (!FreeLibrary(library)) throw new Win32Exception(Marshal.GetLastWin32Error());
        }
    }

    private static void CheckModelFrame(RenderModel render, uint ship, uint solid, long elapsed)
    {
        using (var image = new System.Drawing.Bitmap(360, 300,
            System.Drawing.Imaging.PixelFormat.Format24bppRgb))
        using (var graphics = System.Drawing.Graphics.FromImage(image)) {
            IntPtr dc = graphics.GetHdc();
            try { render(dc, ship, solid, elapsed); }
            finally { graphics.ReleaseHdc(dc); }
            int hull = 0, solar = 0, lines = 0;
            for (int y = 0; y < image.Height; y++)
                for (int x = 0; x < image.Width; x++) {
                    int rgb = image.GetPixel(x, y).ToArgb() & 0xFFFFFF;
                    if (rgb != 0 && (x == 0 || y == 0 || x == 359 || y == 299))
                        throw new InvalidOperationException("The rotating ship is clipped.");
                    if (rgb == 0xFFFFFF) lines++;
                    if (ship == 1) {
                        if (rgb == 0xB0B0B0 || rgb == 0x909090 || rgb == 0x606060) hull++;
                        if (rgb == 0x282828) solar++;
                    }
                    else if (rgb == 0xE8E8E8 || rgb == 0x183060 || rgb == 0x58B8D8 ||
                        rgb == 0x3878A0 || rgb == 0x708090) hull++;
                }
            if (lines < 100 || (solid == 0 && (hull != 0 || solar != 0)) ||
                (solid == 1 && (hull < 200 || (ship == 1 && solar < 200))))
                throw new InvalidOperationException("Incorrect model frame: ship=" + ship +
                    ", solid=" + solid + ", ms=" + elapsed +
                    ", hull/solar/lines=" + hull + "/" + solar + "/" + lines);
        }
    }

    public static void CheckHotkeysReleased()
    {
        foreach (uint key in new uint[] { 0x72, 0x73, 0x74, 0x75 }) {
            if (!RegisterHotKey(IntPtr.Zero, 3, 0x4000, key))
                throw new Win32Exception(Marshal.GetLastWin32Error(),
                    "F" + (key - 0x70 + 1) + " was not released.");
            if (!UnregisterHotKey(IntPtr.Zero, 3))
                throw new Win32Exception(Marshal.GetLastWin32Error());
        }
    }

    public static void Capture(IntPtr window)
    {
        IntPtr result;
        if (SendMessageTimeoutW(window, 0x312, new IntPtr(2),
            new IntPtr((0x73 << 16) | 0x4000), 2, 10000, out result) == IntPtr.Zero)
            throw new InvalidOperationException("The screenshot hotkey is not responding.");
    }

    public static void CheckScreenshotPng(string path, int width, int height)
    {
        using (var image = new System.Drawing.Bitmap(path))
            if (image.Width != width || image.Height != height ||
                image.RawFormat.Guid != System.Drawing.Imaging.ImageFormat.Png.Guid)
                throw new InvalidOperationException("Screenshot has the wrong scene dimensions or format.");
    }

    public static Rect DesktopBounds()
    {
        IntPtr previous = SetThreadDpiAwarenessContext(new IntPtr(-4));
        if (previous == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
        try {
            return new Rect { Left = GetSystemMetrics(76), Top = GetSystemMetrics(77),
                Right = GetSystemMetrics(76) + GetSystemMetrics(78),
                Bottom = GetSystemMetrics(77) + GetSystemMetrics(79) };
        }
        finally {
            if (SetThreadDpiAwarenessContext(previous) == IntPtr.Zero)
                throw new Win32Exception(Marshal.GetLastWin32Error());
        }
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
[CobraWindowTest]::CheckModels((Join-Path $PSScriptRoot 'build\CobraDesktop.RenderingTests.dll'))
Write-Host 'PASS: native Cobra/TIE rendering in both modes at five poses; visible hulls/solar panels and no clipping.'
Write-Host 'PASS: screenshot composition, exact native PNG round-trip, Unicode paths and save-error reporting.'
[CobraWindowTest]::CheckBattle((Join-Path $PSScriptRoot 'build\CobraDesktop.RenderingTests.dll'))
Write-Host 'PASS: desktop-wide roaming, fixed Death Star, Coriolis, coloured lasers, 40+ second combat, destruction and rematches.'

$process = New-Object System.Diagnostics.Process
$started = $false
$testScreenshots = New-Object 'System.Collections.Generic.List[string]'
try {
    $process.StartInfo.FileName = Join-Path $PSScriptRoot 'build\CobraDesktop.exe'
    $process.StartInfo.UseShellExecute = $false
    if (-not $process.Start()) {
        throw 'Failed to start the Cobra overlay.'
    }
    $started = $true
    $pictures = [Environment]::GetFolderPath([Environment+SpecialFolder]::MyPictures, [Environment+SpecialFolderOption]::DoNotVerify)
    if ([string]::IsNullOrWhiteSpace($pictures)) { throw 'Pictures folder is unavailable for screenshot testing.' }
    $screenshotFolder = Join-Path $pictures 'CobraDesktop'
    $screenshotPattern = "CobraDesktop-*-$($process.Id).png"
    $existingScreenshots = @()
    if (Test-Path -LiteralPath $screenshotFolder -PathType Container) {
        $existingScreenshots = @(Get-ChildItem -LiteralPath $screenshotFolder -Filter $screenshotPattern | Select-Object -ExpandProperty FullName)
    }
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
    [CobraWindowTest]::ToggleShip($window)
    if ([CobraWindowTest]::Title($window) -cne 'TIE Advanced x1 - wireframe') {
        throw 'F5 did not switch to the TIE in wireframe mode.'
    }
    [CobraWindowTest]::Toggle($window)
    if ([CobraWindowTest]::Title($window) -cne 'TIE Advanced x1 - solid') {
        throw 'F3 changed the selected ship or failed to change its render mode.'
    }
    [CobraWindowTest]::ToggleShip($window)
    if ([CobraWindowTest]::Title($window) -cne 'CobraDesktop - solid') {
        throw 'F5 did not restore the Cobra while preserving solid mode.'
    }
    [CobraWindowTest]::Toggle($window)
    Write-Host 'PASS: F5 selects the TIE and restores the Cobra; F3 mode is independent.'
    for ($toggle = 0; $toggle -lt 6; $toggle++) {
        $ship = 'CobraDesktop'
        if (($toggle % 4) -lt 2) { $ship = 'TIE Advanced x1' }
        if (($toggle % 2) -eq 0) { [CobraWindowTest]::ToggleShip($window) }
        [CobraWindowTest]::Toggle($window)
        $expectedTitle = "$ship - solid"
        if (($toggle % 2) -eq 1) { $expectedTitle = "$ship - wireframe" }
        if ([CobraWindowTest]::Title($window) -cne $expectedTitle) {
            throw "Incorrect mode after toggle $toggle."
        }
        [CobraWindowTest]::CheckCaptureExclusion($window)
        if ($toggle -lt 4) {
            [CobraWindowTest]::Capture($window)
            $created = @(Get-ChildItem -LiteralPath $screenshotFolder -Filter $screenshotPattern |
                Where-Object { $_.FullName -notin $existingScreenshots -and -not $testScreenshots.Contains($_.FullName) })
            if ($created.Count -ne 1) { throw 'F4 did not create exactly one new screenshot.' }
            $testScreenshots.Add($created[0].FullName)
            [CobraWindowTest]::CheckScreenshotPng($created[0].FullName, 360, 300)
            [CobraWindowTest]::CheckCaptureExclusion($window)
            [CobraWindowTest]::CheckResponsive($window)
        }
        Start-Sleep -Milliseconds 100
    }
    Write-Host 'PASS: wireframe default, repeatable mode switching and capture exclusion in both modes.'
    Write-Host 'PASS: F4 saves PNGs of both ships in both modes and resumes animation.'
    [CobraWindowTest]::StartBattle($window)
    [CobraWindowTest]::StartBattle($window)
    if ([CobraWindowTest]::Title($window) -cne 'Cobra vs TIE - battle - wireframe') {
        throw 'F6 did not start/restart a battle in the current mode.'
    }
    $desktop = [CobraWindowTest]::DesktopBounds()
    $battleBounds = [CobraWindowTest]::Bounds($window)
    if ($battleBounds.Left -ne $desktop.Left -or $battleBounds.Top -ne $desktop.Top -or
        $battleBounds.Right -ne $desktop.Right -or $battleBounds.Bottom -ne $desktop.Bottom) {
        throw "F6 bounds $($battleBounds.Left),$($battleBounds.Top),$($battleBounds.Right),$($battleBounds.Bottom) do not match virtual desktop $($desktop.Left),$($desktop.Top),$($desktop.Right),$($desktop.Bottom)."
    }
    foreach ($battleMode in @('solid', 'wireframe')) {
        [CobraWindowTest]::Toggle($window)
        if ([CobraWindowTest]::Title($window) -cne "Cobra vs TIE - battle - $battleMode") {
            throw 'F3 did not preserve the battle while changing its mode.'
        }
        [CobraWindowTest]::Capture($window)
        $created = @(Get-ChildItem -LiteralPath $screenshotFolder -Filter $screenshotPattern |
            Where-Object { $_.FullName -notin $existingScreenshots -and -not $testScreenshots.Contains($_.FullName) })
        if ($created.Count -ne 1) { throw 'F4 did not save exactly one battle screenshot.' }
        $testScreenshots.Add($created[0].FullName)
        [CobraWindowTest]::CheckScreenshotPng($created[0].FullName,
            $desktop.Right - $desktop.Left, $desktop.Bottom - $desktop.Top)
        [CobraWindowTest]::CheckCaptureExclusion($window)
    }
    $battleBegan = [DateTime]::UtcNow
    $deadline = $battleBegan.AddSeconds(90)
    while ([CobraWindowTest]::Title($window).StartsWith('Cobra vs TIE') -and [DateTime]::UtcNow -lt $deadline) {
        [CobraWindowTest]::CheckResponsive($window)
        Start-Sleep -Milliseconds 100
    }
    if ([CobraWindowTest]::Title($window) -cnotin @('CobraDesktop - wireframe', 'TIE Advanced x1 - wireframe')) {
        throw 'The live battle did not finish with a surviving ship.'
    }
    if (([DateTime]::UtcNow - $battleBegan).TotalSeconds -lt 35) {
        throw 'The live desktop battle ended too soon.'
    }
    $soloBounds = [CobraWindowTest]::Bounds($window)
    if ($soloBounds.Right - $soloBounds.Left -ne 360 -or $soloBounds.Bottom - $soloBounds.Top -ne 300) {
        throw 'The survivor did not return to the compact solo overlay.'
    }
    [CobraWindowTest]::StartBattle($window)
    [CobraWindowTest]::ToggleShip($window)
    if ([CobraWindowTest]::Title($window).StartsWith('Cobra vs TIE')) {
        throw 'F5 did not leave the battle and select a solo ship.'
    }
    Write-Host 'PASS: live F6 rematch, F3/F4 during battle, automatic survivor and F5 cancellation.'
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
    [CobraWindowTest]::CheckHotkeysReleased()
    Write-Host 'PASS: clean shutdown. All tests passed.'
}
finally {
    if ($started -and -not $process.HasExited) {
        $process.Kill()
        $process.WaitForExit()
    }
    $process.Dispose()
    foreach ($screenshot in $testScreenshots) {
        Remove-Item -LiteralPath $screenshot
    }
}

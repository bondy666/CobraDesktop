# CobraDesktop - Windows x64 assembly

CobraDesktop is a native MASM animation of an original BBC Elite-style
Cobra Mk III-inspired ship.
It flies automatically across the desktop while rotating in three dimensions.
There are no downloaded images, C runtime, packages, servers, or cloud services.

The borderless overlay is transparent, stays above ordinary windows, does not
take keyboard focus, and lets mouse clicks pass through. It follows a smooth
path across the virtual desktop, including multiple monitors. Exclusive
fullscreen applications and the Windows secure desktop can obscure it.

- Starts in **inverting wireframe**, with back-facing panels hidden. Lines are
  black over white, white over black, and the inverse of other background colours.
  Each line pixel adapts independently, including across mixed backgrounds.
- Press **F3** to toggle **solid colours**: flat-shaded hull panels, a dark
  cockpit, and two orange rear engines. Press it again to return to wireframe.
- **Hold Escape briefly to quit**, even when another application has focus.

F3 is a system-wide hotkey only while the overlay runs; holding it does not
repeatedly toggle, and other apps will not receive F3 during that time. A second
copy cannot claim the same hotkey and reports a startup error. Escape is polled,
not intercepted. No keyboard hook or startup entry is installed.

## Build and run

Requires Windows 10 version 2004+ or Windows Server 2022+ (x64),
Windows PowerShell 5.1 or later, and Visual Studio Build
Tools with the x64 C++ tools and Windows SDK. The build discovers the toolchain
using `vswhere`; no developer shell is needed.

```powershell
powershell.exe -NoProfile -File .\build.ps1
.\build\CobraDesktop.exe
```

Source: `CobraDesktop.asm`. Generated outputs: `build\CobraDesktop.exe`,
`build\CobraDesktop.obj`, and (for debug builds) `build\CobraDesktop.pdb`.
This is a graphical Windows executable, not a console program.

## Debug in VS Code

Install the recommended Microsoft C/C++ extension (`ms-vscode.cpptools`).
Open `CobraDesktop.code-workspace` to display the project as **CobraDesktop**
in VS Code; the containing directory does not need to be renamed.

- **Ctrl+Shift+B** builds with debug symbols.
- **F5**, then **Debug CobraDesktop**, builds and stops at entry.
  Press **F5** again to start flying.
- Set instruction breakpoints in `CobraDesktop.asm`. Use **F10/F11** to step and the
  Variables/Registers or Disassembly views to inspect native state.
- Stop the program before rebuilding; a running process locks its executable.
- **Tasks: Run Test Task**, then **Test (debug)** runs the smoke tests.

```powershell
powershell.exe -NoProfile -File .\build.ps1 -Debug
powershell.exe -NoProfile -File .\test.ps1 -Debug
```

Debug builds use MASM `/Zi` and linker `/debug /incremental:no`. Objects,
executable, and PDB stay in the ignored `build` directory.

## Implementation

- Win32 layered popup window with per-pixel alpha, so black wireframe lines are
  opaque rather than being mistaken for transparent background.
- Wireframe samples only the desktop rectangle beneath the ship, inverts the
  RGB values at line pixels, and leaves all other pixels transparent. Solid mode
  keeps its original colours and does not sample the desktop. Sampling stays in
  memory; no desktop images are saved or transmitted.
- The overlay is excluded from Windows screen capture to avoid sampling itself.
  As a consequence, it will not appear in supported screenshots or recordings.
- A flattened, swept-wing hull with a low centre ridge, cockpit, and twin rear
  engine openings evokes the BBC/6502-era craft. It is an independently modelled
  approximation, not the original game's vertex data or a 6502 emulation.
- Both modes cull back-facing panels. Solid mode depth-sorts coloured polygons;
  attached cockpit/engine details are drawn only on their visible parent face.
  Nonblack solid palette entries identify the filled areas of the render mask.
- Two small reusable 32-bit bitmaps hold the ship and sampled background without
  allocating graphics objects every frame; a stock DC brush supplies panel colours.
- An approximately 60 Hz timer drives elapsed-time-based flight, yaw, pitch,
  and roll. SSE2 handles the rotations and perspective projection; x87 supplies
  sine and cosine.
- Window setup failures display an error dialog. Closing the overlay releases
  its hotkey, timer, bitmaps, drawing contexts, and pen.

Tests exercise the actual assembly pixel-compositing routine with synthetic
white, black, and coloured backgrounds, including transparent pixels and
unchanged solid colours. A test-only DLL is linked from the same object file;
it has no entry point and does not start the application.

The smoke tests check startup, transparent/click-through/nonactivating window
styles, motion, wireframe/solid switching, responsiveness, graphics-resource
stability, and clean shutdown. Toggle tests address only their own window;
they do not inject keyboard input into other applications.

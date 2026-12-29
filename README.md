# CobraDesktop - Windows x64 assembly

CobraDesktop is a native MASM animation of an original BBC Elite-style
Cobra Mk III-inspired ship.
Press F5 to switch to an independently modelled Darth Vader-style TIE Advanced x1.
It flies automatically across the desktop while rotating in three dimensions.
There are no downloaded images, C runtime, packages, servers, or cloud services.

The borderless overlay is transparent, stays above ordinary windows, does not
take keyboard focus, and lets mouse clicks pass through. It follows a smooth
path across the virtual desktop, including monitors with different DPI settings. Exclusive
fullscreen applications and the Windows secure desktop can obscure it.

- Starts in **inverting wireframe**, with back-facing panels hidden. Lines are
  black over white, white over black, and the inverse of other background colours.
  Each line pixel adapts independently, including across mixed backgrounds.
- Press **F3** to toggle **solid colours**: flat-shaded hull panels, a dark
  cockpit, and two orange rear engines. Press it again to return to wireframe.
- Press **F4** to save a PNG of the current scene and background in
  **Pictures\CobraDesktop**: **360 x 300** in solo mode, or the **entire virtual
  desktop during battle**. Battle screenshots include other visible applications;
  review them before sharing. A short sound confirms success. The
  current pose freezes briefly while saving, then animation resumes automatically.
- Press **F5** to toggle between the **Cobra** and **TIE Advanced x1** without
  changing the render mode. The TIE has a faceted round cockpit with radial
  windows, inward-bent solar wings, an extended rear housing and red engines.
- Press **F6** for a **laser battle to the death**, with **green Cobra lasers**,
  **red TIE lasers**, shrinking health bars, impact flashes and a destruction burst.
  The fight spans the **whole virtual desktop**, with full-size ships roaming
  across it and aiming at each other. A **Death Star stays fixed in the
  upper-right corner** and an **Elite Coriolis-style space station** slowly rotates
  in the upper-left corner. Landmarks do not follow the ships.
  Combat lasts roughly **a minute**, then the winner resumes compact solo flight.
  F6 starts a fresh rematch at any time. The first shooter and hit damage are
  pseudo-random, seeded from the clock for each match; either ship can win.
  F3 changes both ships' rendering; F4 captures the battle and pauses its clock
  while saving. F5 leaves combat and selects the other solo ship.
- **Hold Escape briefly to quit**, even when another application has focus.

F3, F4, F5 and F6 are system-wide hotkeys only while the overlay runs; holding them does
not repeat the action, and other apps will not receive those keys during that
time. A second copy cannot claim the same hotkeys and reports a startup error. Escape is polled,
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
The source targets **x86-64 (AMD64/Intel 64)** processors using Microsoft MASM
(`ml64`), the Windows x64 calling convention, SSE2 and x87 instructions; it is
not 6502 assembly.

## Debug in VS Code

Install the recommended Microsoft C/C++ extension (`ms-vscode.cpptools`).
Open `CobraDesktop.code-workspace` to display the project as **CobraDesktop**
in VS Code; the containing directory does not need to be renamed.

- **Ctrl+Shift+B** builds with debug symbols.
- **F5**, then **Debug CobraDesktop**, builds and stops at entry.
  Press **F5** again to start flying. Once the overlay registers its global F5
  hotkey, use VS Code's **Continue** toolbar button instead of F5 for debugging.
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
  RGB values at ship-line pixels, and leaves untouched pixels transparent.
  Lasers, health bars, explosions and the Death Star retain their colours.
  During battle the sampled rectangle covers the virtual desktop.
  Solid mode
  keeps its original colours and samples the desktop only when F4 is pressed.
  Sampling stays in memory unless you explicitly save a screenshot; images are
  never transmitted.
- The overlay is excluded from Windows screen capture to avoid sampling itself.
  As a consequence, it will not appear in supported screenshots or recordings.
  F4 works without disabling that protection: it composites the frozen ship over
  the sampled background in memory, then uses Windows GDI+ to encode a PNG.
  Filenames include the local date, time, milliseconds, and process ID. Only
  solo ship's rectangle is saved in solo mode; battle saves the entire virtual
  desktop. Review the background before publishing it. Save failures display an error and resume
  animation.
- A flattened, swept-wing hull with a low centre ridge, cockpit, and twin rear
  engine openings evokes the BBC/6502-era craft. It is an independently modelled
  approximation, not the original game's vertex data or a 6502 emulation.
- Both ship meshes, the Coriolis mesh, palettes, F5/F6 controls, battle simulation
  and Death Star live directly in
  `CobraDesktop.asm`; no image/model assets or runtime code generation are used.
  The TIE is a stylized approximation rather than a dimensionally exact replica.
  The [official reference](https://www.starwars.com/databank/darth-vader-s-tie-fighter)
  lists a 5.8 m length; model coordinates are scaled for the existing overlay.
- Both modes cull back-facing panels. Solid mode depth-sorts coloured polygons;
  attached cockpit/engine details are drawn only on their visible parent face.
  Nonblack solid palette entries identify the filled areas of the render mask.
- Two reusable 32-bit bitmaps hold the scene and sampled background. They resize
  only when switching between solo/battle or changing display geometry, without
  allocating graphics objects every frame. Empty desktop blocks are skipped
  during pixel composition; stock GDI brushes supply panel colours.
- An approximately 60 Hz solo / 30 Hz battle timer drives elapsed-time-based flight, yaw, pitch,
  and roll. SSE2 handles the rotations and perspective projection; x87 supplies
  sine and cosine.
- Window setup failures display an error dialog. Closing the overlay releases
  its hotkeys, timer, bitmaps and drawing contexts. Rendering reuses stock pens
  and brushes and restores the destination DC's selected objects.

Tests exercise the actual assembly pixel-compositing routine with synthetic
white, black, and coloured backgrounds, including transparent pixels and
unchanged solid colours, plus screenshot composition and exact PNG round-trips.
They also call the assembly renderer directly at five
fixed poses for each ship in both modes, checking visible hull/solar-panel pixels
and unclipped bounds without disabling capture exclusion. A test-only DLL is
linked from the same object file; it has no entry point and does not start the
application.

Battle tests drive the same assembly simulation with fixed seeds in both modes
at 960 x 540 and 1600 x 900, checking roaming ships, coloured moving lasers,
an immobile Death Star, the Coriolis, 40+ seconds of combat, decreasing health,
a single destroyed ship, its explosion, the survivor and fresh rematches.

The smoke tests check startup, transparent/click-through/nonactivating window
styles, motion, wireframe/solid switching, responsiveness, graphics-resource
stability, F5 switching in both modes, rendered hull/solar-panel pixels, hotkey
release, and clean shutdown. They also save and remove one F4 screenshot of
each ship and the desktop-wide battle in each render mode, and exercise resizing,
F6 rematches, the minute-long live survivor transition and F5 cancellation.
Hotkey tests address only their own window; they do not
inject keyboard input into other applications.

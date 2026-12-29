option casemap:none

EXTERN GetModuleHandleW:PROC, GetTickCount64:PROC, GetLastError:PROC, ExitProcess:PROC
EXTERN SetLastError:PROC
EXTERN RegisterClassExW:PROC, CreateWindowExW:PROC, DefWindowProcW:PROC
EXTERN UpdateLayeredWindow:PROC, SetWindowDisplayAffinity:PROC, ShowWindow:PROC, DestroyWindow:PROC
EXTERN SetWindowLongPtrW:PROC
EXTERN GetMessageW:PROC, PeekMessageW:PROC, TranslateMessage:PROC, DispatchMessageW:PROC
EXTERN SetTimer:PROC, KillTimer:PROC, PostQuitMessage:PROC, GetAsyncKeyState:PROC
EXTERN RegisterHotKey:PROC, UnregisterHotKey:PROC, SetWindowTextW:PROC
EXTERN GetSystemMetrics:PROC, SetProcessDpiAwarenessContext:PROC
EXTERN GetDC:PROC, ReleaseDC:PROC, BeginPaint:PROC, EndPaint:PROC
EXTERN FillRect:PROC, MessageBoxW:PROC, wsprintfW:PROC
EXTERN CreateCompatibleDC:PROC, CreateDIBSection:PROC, GdiFlush:PROC
EXTERN SelectObject:PROC, GetStockObject:PROC, DeleteObject:PROC, DeleteDC:PROC
EXTERN Polygon:PROC, SetDCBrushColor:PROC, BitBlt:PROC
EXTERN MoveToEx:PROC, LineTo:PROC, Ellipse:PROC, SetDCPenColor:PROC
EXTERN SHGetFolderPathW:PROC, CreateDirectoryW:PROC, GetLocalTime:PROC, GetCurrentProcessId:PROC
EXTERN MessageBeep:PROC, MessageBoxA:PROC, wsprintfA:PROC
EXTERN GdiplusStartup:PROC, GdiplusShutdown:PROC, GdipCreateBitmapFromScan0:PROC
EXTERN GdipSaveImageToFile:PROC, GdipDisposeImage:PROC
PUBLIC main, composePixels, renderModel, composeScreenshot, savePng
PUBLIC beginBattle, renderBattle, battleState, battleHealth
PUBLIC setSceneSize, battleActorX, battleActorY

SHIP_WIDTH EQU 360
SHIP_HEIGHT EQU 300
VERTEX_COUNT EQU 24
SHOT_INTERVAL EQU 1000
SHOT_TRAVEL EQU 350
EXPLOSION_TIME EQU 1400

FaceDef STRUCT
    pointCount DWORD ?
    paletteIndex DWORD ?
    indices BYTE 4 DUP (?)
    decalIndex DWORD ?
FaceDef ENDS

MeshDef STRUCT
    vertexData QWORD ?
    faceData QWORD ?
    decalData QWORD ?
    colourData QWORD ?
    vertexCount DWORD ?
    faceCount DWORD ?
    wireName QWORD ?
    solidName QWORD ?
MeshDef ENDS

.const
className WORD 'C','o','b','r','a','D','e','s','k','t','o','p',0
windowTitle WORD 'C','o','b','r','a','D','e','s','k','t','o','p',0
affinityTitle WORD 'D','i','s','p','l','a','y',' ','a','f','f','i','n','i','t','y',0
wireTitle WORD 'C','o','b','r','a','D','e','s','k','t','o','p',' ','-',' ','w','i','r','e','f','r','a','m','e',0
solidTitle WORD 'C','o','b','r','a','D','e','s','k','t','o','p',' ','-',' ','s','o','l','i','d',0
tieWireTitle WORD 'T','I','E',' ','A','d','v','a','n','c','e','d',' ','x','1',' ','-',' ','w','i','r','e','f','r','a','m','e',0
tieSolidTitle WORD 'T','I','E',' ','A','d','v','a','n','c','e','d',' ','x','1',' ','-',' ','s','o','l','i','d',0
battleWireTitle WORD 'C','o','b','r','a',' ','v','s',' ','T','I','E',' ','-',' ','b','a','t','t','l','e',' ','-',' ','w','i','r','e','f','r','a','m','e',0
battleSolidTitle WORD 'C','o','b','r','a',' ','v','s',' ','T','I','E',' ','-',' ','b','a','t','t','l','e',' ','-',' ','s','o','l','i','d',0
errorFormat WORD 'A','n','i','m','a','t','i','o','n',' ','f','a','i','l','e','d'
            WORD ' ','(','W','i','n','3','2',' ','e','r','r','o','r',' ','%','l','u',')','.',0
captureFolderFormat WORD '%','s','\','C','o','b','r','a','D','e','s','k','t','o','p',0
capturePathFormat WORD '%','s','\','C','o','b','r','a','D','e','s','k','t','o','p','-'
                  WORD '%','0','4','u','%','0','2','u','%','0','2','u','-'
                  WORD '%','0','2','u','%','0','2','u','%','0','2','u','-'
                  WORD '%','0','3','u','-','%','l','u','.','p','n','g',0
captureErrorTitle BYTE "CobraDesktop screenshot",0
captureWin32Error BYTE "Screenshot failed (Win32 error %lu).",0
captureFolderError BYTE "Screenshot folder unavailable (HRESULT 0x%08X).",0
capturePngError BYTE "Screenshot failed (GDI+ status %u).",0
secondsPerMs REAL8 0.001
yawRate REAL8 0.83
pitchRate REAL8 0.47
rollRate REAL8 0.31
flightRateX REAL8 0.34
flightRateY REAL8 0.51
half REAL8 0.5
camera REAL8 600.0
centreX REAL8 180.0
centreY REAL8 150.0
battleYaw REAL8 -1.05
battleTurnRate REAL8 1.7
battleYawSway REAL8 0.18
battlePitchSway REAL8 0.22
battleOrbitRate REAL8 0.19
one REAL8 1.0
fullScaleWidth REAL8 720.0
fullScaleHeight REAL8 600.0
shipRadius REAL8 150.0
horizontalMargin REAL8 24.0
verticalMargin REAL8 48.0
healthMargin REAL8 18.0
stationRadius REAL8 80.0
stationYawRate REAL8 0.13
stationRollRate REAL8 0.09
stationPitch REAL8 0.42
shotDuration REAL8 350.0
muzzleDistance REAL8 60.0
laserTail REAL8 0.20
laserColours DWORD 0040FF40h, 004040FFh
sparkDirections SDWORD 1,0, 1,1, 0,1, -1,1, -1,0, -1,-1, 0,-1, 1,-1

; Independently modelled BBC-style hull: broad swept wings and a low centre ridge.
; Coordinates are (x, y, z); negative z is the nose, negative y is the upper deck.
vertices REAL8 -30.0,   0.0, -84.0
         REAL8  30.0,   0.0, -84.0
         REAL8 -132.0,  5.0,  50.0
         REAL8  132.0,  5.0,  50.0
         REAL8 -88.0, -10.0,  62.0
         REAL8  88.0, -10.0,  62.0
         REAL8   0.0, -28.0, -14.0
         REAL8   0.0, -28.0,  62.0
         REAL8 -92.0,  14.0,  62.0
         REAL8  92.0,  14.0,  62.0
         REAL8   0.0,  21.0,  -4.0
         REAL8   0.0,  21.0,  62.0
; Cockpit, followed by two rectangular engine openings on the stern.
         REAL8 -12.0, -12.8, -52.0
         REAL8  12.0, -12.8, -52.0
         REAL8   6.0, -21.6, -30.0
         REAL8  -6.0, -21.6, -30.0
         REAL8 -63.0,  -1.0,  62.0
         REAL8 -25.0,  -1.0,  62.0
         REAL8 -25.0,   7.0,  62.0
         REAL8 -63.0,   7.0,  62.0
         REAL8  25.0,  -1.0,  62.0
         REAL8  63.0,  -1.0,  62.0
         REAL8  63.0,   7.0,  62.0
         REAL8  25.0,   7.0,  62.0

; Outward-wound hull faces: point count, colour, indices, optional attached decal.
faces FaceDef <3, 0, <0,1,6,6>, 1>
      FaceDef <3, 1, <1,0,10,10>, 0>
      FaceDef <3, 2, <0,6,2,2>, 0>
      FaceDef <3, 3, <6,4,2,2>, 0>
      FaceDef <3, 0, <6,7,4,4>, 0>
      FaceDef <3, 0, <1,3,6,6>, 0>
      FaceDef <3, 2, <3,5,6,6>, 0>
      FaceDef <3, 3, <5,7,6,6>, 0>
      FaceDef <3, 4, <0,2,10,10>, 0>
      FaceDef <3, 1, <2,8,10,10>, 0>
      FaceDef <3, 4, <8,11,10,10>, 0>
      FaceDef <3, 4, <1,10,3,3>, 0>
      FaceDef <3, 1, <3,10,9,9>, 0>
      FaceDef <3, 4, <9,10,11,11>, 0>
      FaceDef <3, 1, <2,4,8,8>, 0>
      FaceDef <3, 1, <3,9,5,5>, 0>
      FaceDef <4, 4, <4,7,11,8>, 2>
      FaceDef <4, 4, <7,5,9,11>, 3>
FACE_COUNT EQU ($ - faces) / SIZEOF FaceDef
decals FaceDef <4, 5, <12,13,14,15>, 0>
       FaceDef <4, 6, <16,17,18,19>, 0>
       FaceDef <4, 6, <20,21,22,23>, 0>
; Black marks untouched pixels; the solid palette uses nonblack colours.
palette DWORD 00E8E8E8h, 00603018h, 00D8B858h, 00A07838h
        DWORD 00908070h, 00402008h, 000080FFh

; Original low-poly TIE Advanced x1 approximation, not imported model data.
; Three octagonal cockpit rings, then the window rim and central window hub.
tieVertices REAL8   0.0, -24.0, -68.0
            REAL8  17.0, -17.0, -68.0
            REAL8  24.0,   0.0, -68.0
            REAL8  17.0,  17.0, -68.0
            REAL8   0.0,  24.0, -68.0
            REAL8 -17.0,  17.0, -68.0
            REAL8 -24.0,   0.0, -68.0
            REAL8 -17.0, -17.0, -68.0
            REAL8   0.0, -36.0, -40.0
            REAL8  25.5, -25.5, -40.0
            REAL8  36.0,   0.0, -40.0
            REAL8  25.5,  25.5, -40.0
            REAL8   0.0,  36.0, -40.0
            REAL8 -25.5,  25.5, -40.0
            REAL8 -36.0,   0.0, -40.0
            REAL8 -25.5, -25.5, -40.0
            REAL8   0.0, -28.0,  -8.0
            REAL8  20.0, -20.0,  -8.0
            REAL8  28.0,   0.0,  -8.0
            REAL8  20.0,  20.0,  -8.0
            REAL8   0.0,  28.0,  -8.0
            REAL8 -20.0,  20.0,  -8.0
            REAL8 -28.0,   0.0,  -8.0
            REAL8 -20.0, -20.0,  -8.0
            REAL8   0.0, -19.0, -68.0
            REAL8  13.5, -13.5, -68.0
            REAL8  19.0,   0.0, -68.0
            REAL8  13.5,  13.5, -68.0
            REAL8   0.0,  19.0, -68.0
            REAL8 -13.5,  13.5, -68.0
            REAL8 -19.0,   0.0, -68.0
            REAL8 -13.5, -13.5, -68.0
            REAL8   0.0,  -4.5, -68.0
            REAL8   3.2,  -3.2, -68.0
            REAL8   4.5,   0.0, -68.0
            REAL8   3.2,   3.2, -68.0
            REAL8   0.0,   4.5, -68.0
            REAL8  -3.2,   3.2, -68.0
            REAL8  -4.5,   0.0, -68.0
            REAL8  -3.2,  -3.2, -68.0
; Extended aft housing, split stern, and two engine openings (40..57).
            REAL8 -50.0, -14.0,  -8.0
            REAL8  50.0, -14.0,  -8.0
            REAL8  50.0,  14.0,  -8.0
            REAL8 -50.0,  14.0,  -8.0
            REAL8 -50.0, -14.0,  84.0
            REAL8  50.0, -14.0,  84.0
            REAL8  50.0,  14.0,  84.0
            REAL8 -50.0,  14.0,  84.0
            REAL8   0.0, -14.0,  84.0
            REAL8   0.0,  14.0,  84.0
            REAL8 -34.0,  -7.0,  84.0
            REAL8 -16.0,  -7.0,  84.0
            REAL8 -16.0,   7.0,  84.0
            REAL8 -34.0,   7.0,  84.0
            REAL8  16.0,  -7.0,  84.0
            REAL8  34.0,  -7.0,  84.0
            REAL8  34.0,   7.0,  84.0
            REAL8  16.0,   7.0,  84.0
; Closed left and right wing pylons (58..73).
            REAL8 -104.0, -9.0, -31.0
            REAL8  -28.0, -9.0, -31.0
            REAL8  -28.0,  9.0, -31.0
            REAL8 -104.0,  9.0, -31.0
            REAL8 -104.0, -9.0, -11.0
            REAL8  -28.0, -9.0, -11.0
            REAL8  -28.0,  9.0, -11.0
            REAL8 -104.0,  9.0, -11.0
            REAL8   28.0, -9.0, -31.0
            REAL8  104.0, -9.0, -31.0
            REAL8  104.0,  9.0, -31.0
            REAL8   28.0,  9.0, -31.0
            REAL8   28.0, -9.0, -11.0
            REAL8  104.0, -9.0, -11.0
            REAL8  104.0,  9.0, -11.0
            REAL8   28.0,  9.0, -11.0
; Three sections per solar wing, with the upper/lower tips bent inward (74..89).
            REAL8  -72.0, -72.0, -58.0
            REAL8  -72.0, -72.0,  70.0
            REAL8 -104.0, -30.0, -80.0
            REAL8 -104.0, -30.0,  84.0
            REAL8 -104.0,  30.0, -80.0
            REAL8 -104.0,  30.0,  84.0
            REAL8  -72.0,  72.0, -58.0
            REAL8  -72.0,  72.0,  70.0
            REAL8   72.0, -72.0, -58.0
            REAL8   72.0, -72.0,  70.0
            REAL8  104.0, -30.0, -80.0
            REAL8  104.0, -30.0,  84.0
            REAL8  104.0,  30.0, -80.0
            REAL8  104.0,  30.0,  84.0
            REAL8   72.0,  72.0, -58.0
            REAL8   72.0,  72.0,  70.0
; Inset solar cells leave a pale border on both sides of each wing (90..113).
            REAL8  -76.0, -66.75, -52.0
            REAL8  -76.0, -66.75,  64.0
            REAL8 -100.0, -35.25,  78.0
            REAL8 -100.0, -35.25, -73.0
            REAL8 -104.0, -26.0, -73.0
            REAL8 -104.0, -26.0,  78.0
            REAL8 -104.0,  26.0,  78.0
            REAL8 -104.0,  26.0, -73.0
            REAL8 -100.0,  35.25, -73.0
            REAL8 -100.0,  35.25,  78.0
            REAL8  -76.0,  66.75,  64.0
            REAL8  -76.0,  66.75, -52.0
            REAL8   76.0, -66.75, -52.0
            REAL8   76.0, -66.75,  64.0
            REAL8  100.0, -35.25,  78.0
            REAL8  100.0, -35.25, -73.0
            REAL8  104.0, -26.0, -73.0
            REAL8  104.0, -26.0,  78.0
            REAL8  104.0,  26.0,  78.0
            REAL8  104.0,  26.0, -73.0
            REAL8  100.0,  35.25, -73.0
            REAL8  100.0,  35.25,  78.0
            REAL8   76.0,  66.75,  64.0
            REAL8   76.0,  66.75, -52.0
TIE_VERTEX_COUNT EQU ($ - tieVertices) / 24

tieFaces FaceDef <4, 0, <0,1,9,8>, 0>
         FaceDef <4, 0, <1,2,10,9>, 0>
         FaceDef <4, 1, <2,3,11,10>, 0>
         FaceDef <4, 1, <3,4,12,11>, 0>
         FaceDef <4, 2, <4,5,13,12>, 0>
         FaceDef <4, 2, <5,6,14,13>, 0>
         FaceDef <4, 1, <6,7,15,14>, 0>
         FaceDef <4, 0, <7,0,8,15>, 0>
         FaceDef <4, 0, <8,9,17,16>, 0>
         FaceDef <4, 0, <9,10,18,17>, 0>
         FaceDef <4, 1, <10,11,19,18>, 0>
         FaceDef <4, 1, <11,12,20,19>, 0>
         FaceDef <4, 2, <12,13,21,20>, 0>
         FaceDef <4, 2, <13,14,22,21>, 0>
         FaceDef <4, 1, <14,15,23,22>, 0>
         FaceDef <4, 0, <15,8,16,23>, 0>
; Cockpit bezel, eight dark radial panes and the central hub.
         FaceDef <4, 0, <0,24,25,1>, 0>
         FaceDef <4, 0, <1,25,26,2>, 0>
         FaceDef <4, 0, <2,26,27,3>, 0>
         FaceDef <4, 0, <3,27,28,4>, 0>
         FaceDef <4, 0, <4,28,29,5>, 0>
         FaceDef <4, 0, <5,29,30,6>, 0>
         FaceDef <4, 0, <6,30,31,7>, 0>
         FaceDef <4, 0, <7,31,24,0>, 0>
         FaceDef <4, 4, <24,32,33,25>, 0>
         FaceDef <4, 4, <25,33,34,26>, 0>
         FaceDef <4, 4, <26,34,35,27>, 0>
         FaceDef <4, 4, <27,35,36,28>, 0>
         FaceDef <4, 4, <28,36,37,29>, 0>
         FaceDef <4, 4, <29,37,38,30>, 0>
         FaceDef <4, 4, <30,38,39,31>, 0>
         FaceDef <4, 4, <31,39,32,24>, 0>
         FaceDef <4, 5, <32,35,34,33>, 0>
         FaceDef <4, 5, <32,37,36,35>, 0>
         FaceDef <4, 5, <32,39,38,37>, 0>
; Rear cockpit cap.
         FaceDef <4, 2, <16,17,18,19>, 0>
         FaceDef <4, 2, <16,19,20,21>, 0>
         FaceDef <4, 2, <16,21,22,23>, 0>
; Aft housing and pylons.
         FaceDef <4, 1, <40,43,42,41>, 0>
         FaceDef <4, 0, <40,41,45,44>, 0>
         FaceDef <4, 2, <43,47,46,42>, 0>
         FaceDef <4, 1, <40,44,47,43>, 0>
         FaceDef <4, 1, <41,42,46,45>, 0>
         FaceDef <4, 2, <44,48,49,47>, 1>
         FaceDef <4, 2, <48,45,46,49>, 2>
         FaceDef <4, 1, <58,61,60,59>, 0>
         FaceDef <4, 0, <58,59,63,62>, 0>
         FaceDef <4, 2, <61,65,64,60>, 0>
         FaceDef <4, 1, <58,62,65,61>, 0>
         FaceDef <4, 1, <59,60,64,63>, 0>
         FaceDef <4, 2, <62,63,64,65>, 0>
         FaceDef <4, 1, <66,69,68,67>, 0>
         FaceDef <4, 0, <66,67,71,70>, 0>
         FaceDef <4, 2, <69,73,72,68>, 0>
         FaceDef <4, 1, <66,70,73,69>, 0>
         FaceDef <4, 1, <67,68,72,71>, 0>
         FaceDef <4, 2, <70,71,72,73>, 0>
; Thin solar wings are explicitly two-sided, including their attached cells.
         FaceDef <4, 0, <74,75,77,76>, 3>
         FaceDef <4, 0, <76,77,75,74>, 4>
         FaceDef <4, 1, <76,77,79,78>, 5>
         FaceDef <4, 1, <78,79,77,76>, 6>
         FaceDef <4, 0, <78,79,81,80>, 7>
         FaceDef <4, 0, <80,81,79,78>, 8>
         FaceDef <4, 0, <82,83,85,84>, 9>
         FaceDef <4, 0, <84,85,83,82>, 10>
         FaceDef <4, 1, <84,85,87,86>, 11>
         FaceDef <4, 1, <86,87,85,84>, 12>
         FaceDef <4, 0, <86,87,89,88>, 13>
         FaceDef <4, 0, <88,89,87,86>, 14>
TIE_FACE_COUNT EQU ($ - tieFaces) / SIZEOF FaceDef
tieDecals FaceDef <4, 6, <50,51,52,53>, 0>
          FaceDef <4, 6, <54,55,56,57>, 0>
          FaceDef <4, 3, <90,91,92,93>, 0>
          FaceDef <4, 3, <93,92,91,90>, 0>
          FaceDef <4, 3, <94,95,96,97>, 0>
          FaceDef <4, 3, <97,96,95,94>, 0>
          FaceDef <4, 3, <98,99,100,101>, 0>
          FaceDef <4, 3, <101,100,99,98>, 0>
          FaceDef <4, 3, <102,103,104,105>, 0>
          FaceDef <4, 3, <105,104,103,102>, 0>
          FaceDef <4, 3, <106,107,108,109>, 0>
          FaceDef <4, 3, <109,108,107,106>, 0>
          FaceDef <4, 3, <110,111,112,113>, 0>
          FaceDef <4, 3, <113,112,111,110>, 0>
tiePalette DWORD 00B0B0B0h, 00909090h, 00606060h, 00282828h
           DWORD 00101018h, 00484848h, 004040E0h
; Independently modelled Coriolis-style cuboctahedron and recessed docking slot.
stationVertices REAL8 -55.0,-55.0,  0.0
                REAL8  55.0,-55.0,  0.0
                REAL8  55.0, 55.0,  0.0
                REAL8 -55.0, 55.0,  0.0
                REAL8 -55.0,  0.0,-55.0
                REAL8  55.0,  0.0,-55.0
                REAL8  55.0,  0.0, 55.0
                REAL8 -55.0,  0.0, 55.0
                REAL8   0.0,-55.0,-55.0
                REAL8   0.0, 55.0,-55.0
                REAL8   0.0, 55.0, 55.0
                REAL8   0.0,-55.0, 55.0
                REAL8 -18.0, -7.0,-55.0
                REAL8 -18.0,  7.0,-55.0
                REAL8  18.0,  7.0,-55.0
                REAL8  18.0, -7.0,-55.0
STATION_VERTEX_COUNT EQU ($ - stationVertices) / 24
stationFaces FaceDef <4, 1, <0,7,3,4>, 0>
             FaceDef <4, 0, <1,5,2,6>, 0>
             FaceDef <4, 0, <0,8,1,11>, 0>
             FaceDef <4, 2, <3,10,2,9>, 0>
             FaceDef <4, 0, <4,9,5,8>, 1>
             FaceDef <4, 1, <7,11,6,10>, 0>
             FaceDef <3, 3, <0,4,8,8>, 0>
             FaceDef <3, 4, <1,8,5,5>, 0>
             FaceDef <3, 3, <2,5,9,9>, 0>
             FaceDef <3, 4, <3,9,4,4>, 0>
             FaceDef <3, 4, <0,11,7,7>, 0>
             FaceDef <3, 3, <1,6,11,11>, 0>
             FaceDef <3, 4, <2,10,6,6>, 0>
             FaceDef <3, 3, <3,7,10,10>, 0>
STATION_FACE_COUNT EQU ($ - stationFaces) / SIZEOF FaceDef
stationDecals FaceDef <4, 5, <12,13,14,15>, 0>
stationPalette DWORD 0080B8D0h, 00507890h, 00385870h, 00889098h
               DWORD 00586068h, 00080808h
meshes MeshDef <OFFSET vertices, OFFSET faces, OFFSET decals, OFFSET palette, VERTEX_COUNT, FACE_COUNT, OFFSET wireTitle, OFFSET solidTitle>
       MeshDef <OFFSET tieVertices, OFFSET tieFaces, OFFSET tieDecals, OFFSET tiePalette, TIE_VERTEX_COUNT, TIE_FACE_COUNT, OFFSET tieWireTitle, OFFSET tieSolidTitle>
       MeshDef <OFFSET stationVertices, OFFSET stationFaces, OFFSET stationDecals, OFFSET stationPalette, STATION_VERTEX_COUNT, STATION_FACE_COUNT, OFFSET windowTitle, OFFSET windowTitle>

sourcePoint DWORD 0, 0
alphaBlend BYTE 0, 0, 255, 1        ; AC_SRC_OVER, full opacity, per-pixel alpha.
gdiplusInput DWORD 1, 0
             QWORD 0
             DWORD 0, 0
pngEncoder DWORD 557CF406h
           WORD 1A04h, 11D3h
           BYTE 9Ah, 73h, 0, 0, 0F8h, 1Eh, 0F3h, 2Eh

.data
paintRect DWORD 0, 0, SHIP_WIDTH, SHIP_HEIGHT
bitmapInfo DWORD 40, SHIP_WIDTH, -SHIP_HEIGHT
           WORD 1, 32
           DWORD 0, SHIP_WIDTH * SHIP_HEIGHT * 4, 0, 0, 0, 0
shipSize DWORD SHIP_WIDTH, SHIP_HEIGHT
sceneWidth DWORD SHIP_WIDTH
sceneHeight DWORD SHIP_HEIGHT
scenePixelCount DWORD SHIP_WIDTH * SHIP_HEIGHT
desktopWidth DWORD SHIP_WIDTH
desktopHeight DWORD SHIP_HEIGHT
sceneCentreX REAL8 180.0
sceneCentreY REAL8 150.0
battleScale REAL8 0.5
battleRadiusX REAL8 81.0
battleRadiusY REAL8 27.0
healthOffset DWORD 93
landmarkRadius DWORD 30
moonCentreX DWORD 312
moonCentreY DWORD 48
stationCentreX REAL8 48.0
stationCentreY REAL8 48.0
stationScale REAL8 0.375
; WNDCLASSEXW is 80 bytes on Windows x64.
windowClass DWORD 80, 0
            QWORD OFFSET windowProc
            DWORD 0, 0
classInstance QWORD 0
            QWORD 0, 0, 0, 0, OFFSET className, 0
windowHandle QWORD 0
sourceDC QWORD 0
memoryDC QWORD 0
bitmap QWORD 0
oldBitmap QWORD 0
pixels QWORD 0
backgroundDC QWORD 0
backgroundBitmap QWORD 0
oldBackgroundBitmap QWORD 0
backgroundPixels QWORD 0
destinationPoint DWORD 0, 0
drawDC QWORD 0
blackBrush QWORD 0
wireBrush QWORD 0
colourBrush QWORD 0
solidMode DWORD 0
shipMode DWORD 0
currentMesh QWORD OFFSET meshes
hotkeyRegistered DWORD 0
captureBusy DWORD 0
battleState DWORD 0                 ; 0 = solo, 1 = duel, 2 = destruction burst.
battleHealth DWORD 100, 100
battleStartTick QWORD 0
battleElapsed QWORD 0
battleNextShot QWORD SHOT_INTERVAL
battleShotStart QWORD 0
battleExplosionStart QWORD 0
battleHitUntil QWORD 0
battleRandom DWORD 0
battleShooter DWORD 0
battleShotActive DWORD 0
renderShipIndex DWORD 0
battleActorX REAL8 90.0, 270.0
battleActorY REAL8 130.0, 170.0
battleSeconds REAL8 0.0
shotFrom DWORD 0, 0
shotTo DWORD 0, 0
battleRect DWORD 0, 0, 0, 0
startTick QWORD 0
originX DWORD 0
originY DWORD 0
orbitX REAL8 0.0
orbitY REAL8 0.0
timeSeconds REAL8 0.0
sinYaw REAL8 0.0
cosYaw REAL8 0.0
sinPitch REAL8 0.0
cosPitch REAL8 0.0
sinRoll REAL8 0.0
cosRoll REAL8 0.0
flightX REAL8 0.0
flightY REAL8 0.0
projected DWORD (TIE_VERTEX_COUNT * 2) DUP (0)
vertexDepth REAL8 TIE_VERTEX_COUNT DUP (0.0)
faceDepth REAL8 TIE_FACE_COUNT DUP (0.0)
faceOrder DWORD TIE_FACE_COUNT DUP (0)
facePoints DWORD 8 DUP (0)
messageBuffer BYTE 48 DUP (0)
paintState BYTE 72 DUP (0)
errorText WORD 128 DUP (0)
errorOperation QWORD OFFSET windowTitle
picturesPath WORD 260 DUP (0)
captureFolder WORD 520 DUP (0)
capturePath WORD 520 DUP (0)
captureTime WORD 8 DUP (0)
captureMessage BYTE 128 DUP (0)

.code
main PROC FRAME
    sub rsp, 88h
    .allocstack 88h
    .endprolog
    mov rcx, -4                     ; Per-monitor V2: physical virtual-desktop coordinates.
    call SetProcessDpiAwarenessContext
    test eax, eax
    jz startupFailed
    xor ecx, ecx
    call GetModuleHandleW
    mov classInstance, rax
    lea rcx, windowClass
    call RegisterClassExW
    test ax, ax
    jz startupFailed

    ; Layered + transparent + topmost + tool window + no activation.
    ; Only the ship is visible; mouse clicks pass through to the desktop.
    mov ecx, 080000A8h
    lea rdx, className
    lea r8, wireTitle
    mov r9d, 80000000h               ; WS_POPUP: no border or title bar.
    mov QWORD PTR [rsp+20h], 0
    mov QWORD PTR [rsp+28h], 0
    mov QWORD PTR [rsp+30h], SHIP_WIDTH
    mov QWORD PTR [rsp+38h], SHIP_HEIGHT
    mov QWORD PTR [rsp+40h], 0
    mov QWORD PTR [rsp+48h], 0
    mov rax, classInstance
    mov QWORD PTR [rsp+50h], rax
    mov QWORD PTR [rsp+58h], 0
    call CreateWindowExW
    test rax, rax
    jz startupFailed
    mov windowHandle, rax
    ; Establish capture exclusion before replacing DWM's surface with a layered DIB.
    lea rax, affinityTitle
    mov errorOperation, rax
    mov rcx, windowHandle
    mov edx, 11h
    call SetWindowDisplayAffinity
    test eax, eax
    jz startupFailed
    lea rax, windowTitle
    mov errorOperation, rax
    mov rcx, windowHandle
    mov edx, -20                    ; GWL_EXSTYLE.
    mov r8d, 080800A8h
    call SetWindowLongPtrW
    test rax, rax
    jz startupFailed

    ; Two reusable top-down BGRA bitmaps hold the ship mask and desktop background.
    xor ecx, ecx
    call GetDC
    test rax, rax
    jz startupFailed
    mov sourceDC, rax
    mov rcx, rax
    call CreateCompatibleDC
    test rax, rax
    jz startupFailed
    mov memoryDC, rax
    mov rcx, sourceDC
    lea rdx, bitmapInfo
    xor r8d, r8d
    lea r9, pixels
    mov QWORD PTR [rsp+20h], 0
    mov QWORD PTR [rsp+28h], 0
    call CreateDIBSection
    test rax, rax
    jz startupFailed
    mov bitmap, rax
    mov rdx, rax
    mov rcx, memoryDC
    call SelectObject
    test rax, rax
    jz startupFailed
    mov oldBitmap, rax
    mov rcx, sourceDC
    call CreateCompatibleDC
    test rax, rax
    jz startupFailed
    mov backgroundDC, rax
    mov rcx, sourceDC
    lea rdx, bitmapInfo
    xor r8d, r8d
    lea r9, backgroundPixels
    mov QWORD PTR [rsp+20h], 0
    mov QWORD PTR [rsp+28h], 0
    call CreateDIBSection
    test rax, rax
    jz startupFailed
    mov backgroundBitmap, rax
    mov rdx, rax
    mov rcx, backgroundDC
    call SelectObject
    test rax, rax
    jz startupFailed
    mov oldBackgroundBitmap, rax
    mov rcx, windowHandle
    mov edx, 1
    mov r8d, 4000h                  ; MOD_NOREPEAT: holding F3 toggles only once.
    mov r9d, 72h                    ; VK_F3, works while the overlay is unfocused.
    call RegisterHotKey
    test eax, eax
    jz startupFailed
    mov hotkeyRegistered, 1
    mov rcx, windowHandle
    mov edx, 2
    mov r8d, 4000h
    mov r9d, 73h                    ; VK_F4: save the current ship and background.
    call RegisterHotKey
    test eax, eax
    jz startupFailed
    or hotkeyRegistered, 2
    mov rcx, windowHandle
    mov edx, 3
    mov r8d, 4000h
    mov r9d, 74h                    ; VK_F5: switch between Cobra and TIE Advanced.
    call RegisterHotKey
    test eax, eax
    jz startupFailed
    or hotkeyRegistered, 4
    mov rcx, windowHandle
    mov edx, 4
    mov r8d, 4000h
    mov r9d, 75h                    ; VK_F6: start/restart a Cobra versus TIE duel.
    call RegisterHotKey
    test eax, eax
    jz startupFailed
    or hotkeyRegistered, 8
    call measureDesktop
    call GetTickCount64
    mov startTick, rax
    call drawFrame
    call setAnimationTimer
    mov rcx, windowHandle
    mov edx, 4                      ; SW_SHOWNOACTIVATE.
    call ShowWindow

messageLoop:
    lea rcx, messageBuffer
    xor edx, edx
    xor r8d, r8d
    xor r9d, r9d
    call GetMessageW
    cmp eax, -1
    je startupFailed
    test eax, eax
    jz finished
    lea rcx, messageBuffer
    call TranslateMessage
    lea rcx, messageBuffer
    call DispatchMessageW
    jmp messageLoop
finished:
    call cleanup
    xor ecx, ecx
    call ExitProcess
startupFailed:
    call fatalError
main ENDP

fatalError PROC FRAME
    sub rsp, 28h
    .allocstack 28h
    .endprolog
    call GetLastError
    lea rcx, errorText
    lea rdx, errorFormat
    mov r8d, eax
    call wsprintfW
    call cleanup
    ; DestroyWindow posts WM_QUIT, which would otherwise dismiss the error dialog.
    lea rcx, messageBuffer
    xor edx, edx
    mov r8d, 12h
    mov r9d, 12h
    mov QWORD PTR [rsp+20h], 1
    call PeekMessageW
    xor ecx, ecx
    lea rdx, errorText
    mov r8, errorOperation
    mov r9d, 10h                    ; MB_ICONERROR.
    call MessageBoxW
    mov ecx, 1
    call ExitProcess
fatalError ENDP

; Shared by surface allocation and native renderer tests; dimensions are pixels.
setSceneSize PROC FRAME
    sub rsp, 28h
    .allocstack 28h
    .endprolog
    test ecx, ecx
    jle invalidSceneSize
    test edx, edx
    jle invalidSceneSize
    mov sceneWidth, ecx
    mov sceneHeight, edx
    mov DWORD PTR paintRect+8, ecx
    mov DWORD PTR paintRect+12, edx
    mov DWORD PTR shipSize, ecx
    mov DWORD PTR shipSize+4, edx
    mov DWORD PTR bitmapInfo+4, ecx
    mov eax, edx
    neg eax
    mov DWORD PTR bitmapInfo+8, eax
    mov eax, ecx
    mul edx
    test edx, edx
    jnz invalidSceneSize
    cmp eax, 03FFFFFFFh
    ja invalidSceneSize
    mov scenePixelCount, eax
    shl eax, 2
    mov DWORD PTR bitmapInfo+20, eax
    cvtsi2sd xmm0, sceneWidth
    cvtsi2sd xmm1, sceneHeight
    movapd xmm2, xmm0
    movapd xmm3, xmm1
    mulsd xmm2, half
    mulsd xmm3, half
    movsd sceneCentreX, xmm2
    movsd sceneCentreY, xmm3
    divsd xmm0, fullScaleWidth
    divsd xmm1, fullScaleHeight
    minsd xmm0, xmm1
    minsd xmm0, one
    movsd battleScale, xmm0
    mulsd xmm0, shipRadius
    movapd xmm1, xmm0
    addsd xmm1, horizontalMargin
    subsd xmm2, xmm1
    movsd battleRadiusX, xmm2
    movapd xmm1, xmm0
    addsd xmm1, verticalMargin
    subsd xmm3, xmm1
    movsd battleRadiusY, xmm3
    addsd xmm0, healthMargin
    cvtsd2si eax, xmm0
    mov healthOffset, eax
    mov eax, sceneWidth
    cmp eax, sceneHeight
    jbe shortestSideReady
    mov eax, sceneHeight
shortestSideReady:
    xor edx, edx
    mov ecx, 10
    div ecx
    cmp eax, 54
    jbe landmarkSizeReady
    mov eax, 54
landmarkSizeReady:
    mov landmarkRadius, eax
    cvtsi2sd xmm0, eax
    divsd xmm0, stationRadius
    movsd stationScale, xmm0
    add eax, 18
    mov moonCentreY, eax
    cvtsi2sd xmm0, eax
    movsd stationCentreX, xmm0
    movsd stationCentreY, xmm0
    mov edx, sceneWidth
    sub edx, eax
    mov moonCentreX, edx
    add rsp, 28h
    ret
invalidSceneSize:
    mov ecx, 87
    call SetLastError
    call fatalError
setSceneSize ENDP

resizeScene PROC FRAME
    push rbx
    .pushreg rbx
    sub rsp, 70h
    .allocstack 70h
    .endprolog
    cmp ecx, sceneWidth
    jne changeSceneSize
    cmp edx, sceneHeight
    je sceneResized
changeSceneSize:
    mov QWORD PTR [rsp+30h], 0
    mov QWORD PTR [rsp+40h], 0
    call setSceneSize
    mov rcx, sourceDC
    lea rdx, bitmapInfo
    xor r8d, r8d
    lea r9, [rsp+38h]
    mov QWORD PTR [rsp+20h], 0
    mov QWORD PTR [rsp+28h], 0
    call CreateDIBSection
    test rax, rax
    jz resizeFailed
    mov QWORD PTR [rsp+30h], rax
    mov rcx, sourceDC
    lea rdx, bitmapInfo
    xor r8d, r8d
    lea r9, [rsp+48h]
    mov QWORD PTR [rsp+20h], 0
    mov QWORD PTR [rsp+28h], 0
    call CreateDIBSection
    test rax, rax
    jz resizeFailed
    mov QWORD PTR [rsp+40h], rax
    mov rdx, QWORD PTR [rsp+30h]
    mov rcx, memoryDC
    call SelectObject
    test rax, rax
    jz resizeFailed
    mov rbx, rax
    mov rax, QWORD PTR [rsp+30h]
    mov bitmap, rax
    mov QWORD PTR [rsp+30h], 0
    mov rax, QWORD PTR [rsp+38h]
    mov pixels, rax
    mov rcx, rbx
    call DeleteObject
    test eax, eax
    jz resizeFailed
    mov rdx, QWORD PTR [rsp+40h]
    mov rcx, backgroundDC
    call SelectObject
    test rax, rax
    jz resizeFailed
    mov rbx, rax
    mov rax, QWORD PTR [rsp+40h]
    mov backgroundBitmap, rax
    mov QWORD PTR [rsp+40h], 0
    mov rax, QWORD PTR [rsp+48h]
    mov backgroundPixels, rax
    mov rcx, rbx
    call DeleteObject
    test eax, eax
    jz resizeFailed
    call measureDesktop
    jmp sceneResized
resizeFailed:
    call GetLastError
    mov ebx, eax
    mov rcx, QWORD PTR [rsp+30h]
    test rcx, rcx
    jz discardBackground
    call DeleteObject
discardBackground:
    mov rcx, QWORD PTR [rsp+40h]
    test rcx, rcx
    jz reportResizeError
    call DeleteObject
reportResizeError:
    mov ecx, ebx
    call SetLastError
    call fatalError
sceneResized:
    add rsp, 70h
    pop rbx
    ret
resizeScene ENDP

setAnimationTimer PROC FRAME
    sub rsp, 28h
    .allocstack 28h
    .endprolog
    mov rcx, windowHandle
    mov edx, 1
    mov r8d, 16
    cmp battleState, 0
    je animationRateReady
    mov r8d, 33                     ; Desktop-sized compositing at approximately 30 Hz.
animationRateReady:
    xor r9d, r9d
    call SetTimer
    test rax, rax
    jz animationTimerFailed
    add rsp, 28h
    ret
animationTimerFailed:
    call fatalError
setAnimationTimer ENDP

measureDesktop PROC FRAME
    sub rsp, 28h
    .allocstack 28h
    .endprolog
    ; Virtual-screen coordinates include monitors to the left/above the primary.
    mov ecx, 76
    call GetSystemMetrics
    mov originX, eax
    mov ecx, 77
    call GetSystemMetrics
    mov originY, eax
    mov ecx, 78
    call GetSystemMetrics
    mov desktopWidth, eax
    sub eax, sceneWidth
    jns widthReady
    xor eax, eax
widthReady:
    cvtsi2sd xmm0, eax
    mulsd xmm0, half
    movsd orbitX, xmm0
    mov ecx, 79
    call GetSystemMetrics
    mov desktopHeight, eax
    sub eax, sceneHeight
    jns heightReady
    xor eax, eax
heightReady:
    cvtsi2sd xmm0, eax
    mulsd xmm0, half
    movsd orbitY, xmm0
    add rsp, 28h
    ret
measureDesktop ENDP

drawFrame PROC FRAME
    sub rsp, 28h
    .allocstack 28h
    .endprolog
    call GetTickCount64
    mov rdx, rax
    sub rdx, battleStartTick
    sub rax, startTick
    mov r9, rax
    mov rcx, memoryDC
    mov r8d, solidMode
    cmp battleState, 0
    je drawSolo
    call renderBattle
    test eax, eax
    jz frameReady
    mov ecx, SHIP_WIDTH
    mov edx, SHIP_HEIGHT
    call resizeScene
    call setAnimationTimer
    call refreshTitle
    call drawFrame
    jmp drawFrameDone
drawSolo:
    mov edx, shipMode
    call renderModel
frameReady:
    call presentFrame
drawFrameDone:
    add rsp, 28h
    ret
drawFrame ENDP

; RCX = destination DC, EDX = ship (0/1), R8D = solid (0/1), R9 = elapsed ms.
; Uses stock GDI objects and restores the caller's pen and brush.
renderModel PROC FRAME
    push rbx
    .pushreg rbx
    push rsi
    .pushreg rsi
    push rdi
    .pushreg rdi
    sub rsp, 40h
    .allocstack 40h
    .endprolog
    mov drawDC, rcx
    mov solidMode, r8d
    mov renderShipIndex, edx
    mov eax, edx
    imul eax, SIZEOF MeshDef
    lea rdx, meshes
    add rax, rdx
    mov currentMesh, rax
    ; Elapsed time keeps animation speed independent of timer scheduling.
    cvtsi2sd xmm0, r9
    mulsd xmm0, secondsPerMs
    movsd timeSeconds, xmm0
    fld timeSeconds
    fmul yawRate
    fsincos
    fstp cosYaw
    fstp sinYaw
    fld timeSeconds
    fmul pitchRate
    fsincos
    fstp cosPitch
    fstp sinPitch
    fld timeSeconds
    fmul rollRate
    fsincos
    fstp cosRoll
    fstp sinRoll
    fld timeSeconds
    fmul flightRateX
    fsin
    fstp flightX
    fld timeSeconds
    fmul flightRateY
    fsin
    fstp flightY

    cmp battleState, 0
    je modelAnglesReady
    cmp renderShipIndex, 2
    je stationAngles
    fld battleSeconds
    fmul battleTurnRate
    fsin
    fmul battleYawSway
    fadd battleYaw
    fsincos
    fstp cosYaw
    fstp sinYaw
    fld battleSeconds
    fmul pitchRate
    fsin
    fmul battlePitchSway
    fsincos
    fstp cosPitch
    fstp sinPitch
    mov eax, renderShipIndex
    mov ecx, eax
    xor ecx, 1
    lea rdx, battleActorY
    fld REAL8 PTR [rdx+rcx*8]
    fsub REAL8 PTR [rdx+rax*8]
    lea rdx, battleActorX
    fld REAL8 PTR [rdx+rcx*8]
    fsub REAL8 PTR [rdx+rax*8]
    fpatan
    fsincos
    fstp cosRoll
    fstp sinRoll
    jmp modelAnglesReady
stationAngles:
    fld battleSeconds
    fmul stationYawRate
    fsincos
    fstp cosYaw
    fstp sinYaw
    fld stationPitch
    fsincos
    fstp cosPitch
    fstp sinPitch
    fld battleSeconds
    fmul stationRollRate
    fsincos
    fstp cosRoll
    fstp sinRoll
modelAnglesReady:
    mov rax, currentMesh
    mov rsi, QWORD PTR [rax+MeshDef.vertexData]
    lea rdi, projected
    lea r9, vertexDepth
    mov ebx, DWORD PTR [rax+MeshDef.vertexCount]
projectVertex:
    ; Rotate around Y, then X, then Z, using baseline SSE2 double arithmetic.
    movsd xmm0, REAL8 PTR [rsi]
    movsd xmm1, REAL8 PTR [rsi+8]
    movsd xmm2, REAL8 PTR [rsi+16]
    movapd xmm3, xmm0
    mulsd xmm0, cosYaw
    movapd xmm4, xmm2
    mulsd xmm4, sinYaw
    addsd xmm0, xmm4                 ; x after yaw.
    mulsd xmm2, cosYaw
    mulsd xmm3, sinYaw
    subsd xmm2, xmm3                 ; z after yaw.
    movapd xmm3, xmm1
    mulsd xmm1, cosPitch
    movapd xmm4, xmm2
    mulsd xmm4, sinPitch
    subsd xmm1, xmm4                 ; y after pitch.
    mulsd xmm2, cosPitch
    mulsd xmm3, sinPitch
    addsd xmm2, xmm3                 ; z after pitch.
    movapd xmm3, xmm0
    mulsd xmm0, cosRoll
    movapd xmm4, xmm1
    mulsd xmm4, sinRoll
    subsd xmm0, xmm4                 ; x after roll.
    mulsd xmm1, cosRoll
    mulsd xmm3, sinRoll
    addsd xmm1, xmm3                 ; y after roll.
    movsd REAL8 PTR [r9], xmm2
    add r9, 8
    addsd xmm2, camera
    movsd xmm3, camera
    divsd xmm3, xmm2                 ; Perspective: camera / (camera + z).
    mulsd xmm0, xmm3
    mulsd xmm1, xmm3
    cmp battleState, 0
    je soloProjection
    cmp renderShipIndex, 2
    je stationProjection
    mulsd xmm0, battleScale
    mulsd xmm1, battleScale
    mov eax, renderShipIndex
    lea rdx, battleActorX
    addsd xmm0, REAL8 PTR [rdx+rax*8]
    lea rdx, battleActorY
    addsd xmm1, REAL8 PTR [rdx+rax*8]
    jmp projectedPointReady
stationProjection:
    mulsd xmm0, stationScale
    mulsd xmm1, stationScale
    addsd xmm0, stationCentreX
    addsd xmm1, stationCentreY
    jmp projectedPointReady
soloProjection:
    addsd xmm0, centreX
    addsd xmm1, centreY
projectedPointReady:
    cvtsd2si eax, xmm0
    mov DWORD PTR [rdi], eax
    cvtsd2si eax, xmm1
    mov DWORD PTR [rdi+4], eax
    add rsi, 24
    add rdi, 8
    dec ebx
    jnz projectVertex

    mov ecx, 4                      ; BLACK_BRUSH clears the render mask.
    call GetStockObject
    mov blackBrush, rax
    mov ecx, 5                      ; NULL_BRUSH for wireframe.
    call GetStockObject
    mov wireBrush, rax
    mov ecx, 18                     ; DC_BRUSH for flat-shaded panels.
    call GetStockObject
    mov colourBrush, rax
    mov ecx, 6                      ; WHITE_PEN: reusable one-pixel outlines.
    call GetStockObject
    mov rdx, rax
    mov rcx, drawDC
    call SelectObject
    test rax, rax
    jz renderFailed
    mov QWORD PTR [rsp+20h], rax
    mov rcx, drawDC
    mov rdx, wireBrush
    call SelectObject
    test rax, rax
    jz renderFailed
    mov QWORD PTR [rsp+28h], rax
    cmp battleState, 0
    jne modelMaskReady
    mov rcx, drawDC
    lea rdx, paintRect
    mov r8, blackBrush
    call FillRect
    test eax, eax
    jz renderFailed
modelMaskReady:
    call drawMesh
    mov rcx, drawDC
    mov rdx, QWORD PTR [rsp+28h]
    call SelectObject
    mov rcx, drawDC
    mov rdx, QWORD PTR [rsp+20h]
    call SelectObject
    add rsp, 40h
    pop rdi
    pop rsi
    pop rbx
    ret
renderFailed:
    call fatalError
renderModel ENDP

; RCX = start tick/seed. All duel timing is relative, so screenshots can pause it.
beginBattle PROC
    mov battleStartTick, rcx
    mov battleRandom, ecx
    and ecx, 1
    mov battleShooter, ecx
    mov battleState, 1
    mov battleHealth, 100
    mov DWORD PTR battleHealth+4, 100
    mov battleElapsed, 0
    mov battleNextShot, SHOT_INTERVAL
    mov battleShotStart, 0
    mov battleExplosionStart, 0
    mov battleHitUntil, 0
    mov battleShotActive, 0
    ret
beginBattle ENDP

updateBattle PROC
    cvtsi2sd xmm0, QWORD PTR battleElapsed
    mulsd xmm0, secondsPerMs
    movsd battleSeconds, xmm0
    fld battleSeconds
    fmul battleOrbitRate
    fsincos
    fmul battleRadiusX
    fstp battleActorX
    fmul battleRadiusY
    fstp battleActorY
    movsd xmm0, battleActorX
    movsd xmm1, sceneCentreX
    subsd xmm1, xmm0
    movsd battleActorX, xmm1
    addsd xmm0, sceneCentreX
    movsd REAL8 PTR battleActorX+8, xmm0
    movsd xmm0, battleActorY
    movsd xmm1, sceneCentreY
    addsd xmm1, xmm0
    movsd battleActorY, xmm1
    movsd xmm1, sceneCentreY
    subsd xmm1, xmm0
    movsd REAL8 PTR battleActorY+8, xmm1
    cmp battleState, 2
    jne updateDuel
    mov rax, battleElapsed
    sub rax, battleExplosionStart
    cmp rax, EXPLOSION_TIME
    jb battleUpdated
    mov battleState, 0
    ret
updateDuel:
    cmp battleShotActive, 0
    je maybeFire
    mov eax, battleShooter
    xor eax, 1
    lea r8, battleActorX
    cvtsd2si edx, REAL8 PTR [r8+rax*8]
    mov DWORD PTR shotTo, edx
    lea r8, battleActorY
    cvtsd2si edx, REAL8 PTR [r8+rax*8]
    mov DWORD PTR shotTo+4, edx
    mov rax, battleElapsed
    sub rax, battleShotStart
    cmp rax, SHOT_TRAVEL
    jb battleUpdated
    mov battleShotActive, 0
    mov eax, battleRandom
    imul eax, eax, 1664525
    add eax, 1013904223
    mov battleRandom, eax
    shr eax, 24
    and eax, 1
    add eax, 3
    mov edx, battleShooter
    xor edx, 1
    lea r8, battleHealth
    sub DWORD PTR [r8+rdx*4], eax
    jg shipDamaged
    mov DWORD PTR [r8+rdx*4], 0
    mov battleState, 2
    mov rax, battleElapsed
    mov battleExplosionStart, rax
    mov eax, battleShooter
    mov shipMode, eax
    ret
shipDamaged:
    mov rax, battleElapsed
    add rax, 110
    mov battleHitUntil, rax
    xor battleShooter, 1
maybeFire:
    mov rax, battleElapsed
    cmp rax, battleNextShot
    jb battleUpdated
    mov battleShotStart, rax
    add rax, SHOT_INTERVAL
    mov battleNextShot, rax
    mov battleShotActive, 1
    mov eax, battleShooter
    mov ecx, eax
    xor ecx, 1
    lea r8, battleActorX
    movsd xmm0, REAL8 PTR [r8+rax*8]
    movsd xmm2, REAL8 PTR [r8+rcx*8]
    cvtsd2si edx, xmm2
    mov DWORD PTR shotTo, edx
    subsd xmm2, xmm0
    lea r8, battleActorY
    movsd xmm1, REAL8 PTR [r8+rax*8]
    movsd xmm3, REAL8 PTR [r8+rcx*8]
    cvtsd2si edx, xmm3
    mov DWORD PTR shotTo+4, edx
    subsd xmm3, xmm1
    movapd xmm4, xmm2
    mulsd xmm4, xmm4
    movapd xmm5, xmm3
    mulsd xmm5, xmm5
    addsd xmm4, xmm5
    sqrtsd xmm4, xmm4
    movsd xmm5, muzzleDistance
    mulsd xmm5, battleScale
    divsd xmm5, xmm4
    mulsd xmm2, xmm5
    mulsd xmm3, xmm5
    addsd xmm0, xmm2
    addsd xmm1, xmm3
    cvtsd2si edx, xmm0
    mov DWORD PTR shotFrom, edx
    cvtsd2si edx, xmm1
    mov DWORD PTR shotFrom+4, edx
battleUpdated:
    ret
updateBattle ENDP

; RCX = DC, RDX = duel elapsed ms, R8D = solid, R9 = flight elapsed ms.
; Returns 0 while fighting/exploding, then 1 (Cobra) or 2 (TIE) for the survivor.
renderBattle PROC FRAME
    push rbx
    .pushreg rbx
    push rsi
    .pushreg rsi
    push rdi
    .pushreg rdi
    sub rsp, 30h
    .allocstack 30h
    .endprolog
    mov rbx, rcx
    mov rsi, r9
    mov edi, r8d
    mov battleElapsed, rdx
    call updateBattle
    cmp battleState, 0
    je renderSurvivor
    mov ecx, 4
    call GetStockObject
    mov r8, rax
    mov rcx, rbx
    lea rdx, paintRect
    call FillRect
    test eax, eax
    jz battleRenderFailed
    mov rcx, rbx
    mov edx, 2
    mov r8d, edi
    mov r9, rsi
    call renderModel
    mov DWORD PTR [rsp+20h], 0
renderCombatant:
    mov edx, DWORD PTR [rsp+20h]
    lea rax, battleHealth
    cmp DWORD PTR [rax+rdx*4], 0
    je combatantHidden
    mov rcx, rbx
    mov r8d, edi
    mov r9, rsi
    call renderModel
combatantHidden:
    inc DWORD PTR [rsp+20h]
    cmp DWORD PTR [rsp+20h], 2
    jb renderCombatant
    call drawBattleEffects
    xor eax, eax
    jmp battleRenderDone
renderSurvivor:
    mov rcx, rbx
    mov edx, shipMode
    mov r8d, edi
    mov r9, rsi
    call renderModel
    mov eax, shipMode
    inc eax
battleRenderDone:
    add rsp, 30h
    pop rdi
    pop rsi
    pop rbx
    ret
battleRenderFailed:
    call fatalError
renderBattle ENDP

; Integer endpoints in ECX/EDX/R8D/R9D; use the selected battle pen.
battleLine PROC FRAME
    sub rsp, 38h
    .allocstack 38h
    .endprolog
    mov DWORD PTR [rsp+20h], r8d
    mov DWORD PTR [rsp+24h], r9d
    mov r8d, edx
    mov edx, ecx
    mov rcx, drawDC
    xor r9d, r9d
    call MoveToEx
    test eax, eax
    jz battleLineFailed
    mov rcx, drawDC
    mov edx, DWORD PTR [rsp+20h]
    mov r8d, DWORD PTR [rsp+24h]
    call LineTo
    test eax, eax
    jz battleLineFailed
    add rsp, 38h
    ret
battleLineFailed:
    call fatalError
battleLine ENDP

battleOval PROC FRAME
    sub rsp, 28h
    .allocstack 28h
    .endprolog
    mov DWORD PTR [rsp+20h], r9d
    mov r9d, r8d
    mov r8d, edx
    mov edx, ecx
    mov rcx, drawDC
    call Ellipse
    test eax, eax
    jz battleOvalFailed
    add rsp, 28h
    ret
battleOvalFailed:
    call fatalError
battleOval ENDP

battleFill PROC FRAME
    sub rsp, 28h
    .allocstack 28h
    .endprolog
    mov DWORD PTR battleRect, ecx
    mov DWORD PTR battleRect+4, edx
    mov DWORD PTR battleRect+8, r8d
    mov DWORD PTR battleRect+12, r9d
    mov rcx, drawDC
    lea rdx, battleRect
    mov r8, colourBrush
    call FillRect
    test eax, eax
    jz battleFillFailed
    add rsp, 28h
    ret
battleFillFailed:
    call fatalError
battleFill ENDP

drawDeathStar PROC FRAME
    push rbx
    .pushreg rbx
    push rsi
    .pushreg rsi
    push rdi
    .pushreg rdi
    sub rsp, 20h
    .allocstack 20h
    .endprolog
    mov ebx, landmarkRadius
    mov esi, moonCentreX
    mov edi, moonCentreY
    mov rcx, drawDC
    mov edx, 00909090h
    call SetDCPenColor
    mov rcx, drawDC
    mov edx, 00484848h
    call SetDCBrushColor
    mov ecx, esi
    sub ecx, ebx
    mov edx, edi
    sub edx, ebx
    lea r8d, [rsi+rbx]
    lea r9d, [rdi+rbx]
    call battleOval
    mov rcx, drawDC
    mov edx, 00202020h
    call SetDCBrushColor
    mov ecx, esi
    sub ecx, ebx
    inc ecx
    lea edx, [rdi-3]
    lea r8d, [rsi+rbx-1]
    lea r9d, [rdi+3]
    call battleOval
    mov rcx, drawDC
    mov edx, 00303030h
    call SetDCBrushColor
    mov eax, ebx
    xor edx, edx
    mov ecx, 3
    div ecx
    mov ebx, eax
    mov ecx, esi
    sub ecx, ebx
    sub ecx, ebx
    mov edx, edi
    sub edx, ebx
    sub edx, ebx
    mov r8d, esi
    mov r9d, edi
    call battleOval
    mov ecx, esi
    sub ecx, ebx
    sub ecx, 3
    mov edx, edi
    sub edx, ebx
    sub edx, 3
    lea r8d, [rcx+6]
    lea r9d, [rdx+6]
    call battleOval
    add rsp, 20h
    pop rdi
    pop rsi
    pop rbx
    ret
drawDeathStar ENDP

drawBattleEffects PROC FRAME
    push rbx
    .pushreg rbx
    push rsi
    .pushreg rsi
    push rdi
    .pushreg rdi
    sub rsp, 60h
    .allocstack 60h
    .endprolog
    mov ecx, 19                     ; DC_PEN and DC_BRUSH avoid per-frame allocations.
    call GetStockObject
    mov rcx, drawDC
    mov rdx, rax
    call SelectObject
    test rax, rax
    jz effectsFailed
    mov QWORD PTR [rsp+20h], rax
    mov rcx, drawDC
    mov rdx, colourBrush
    call SelectObject
    test rax, rax
    jz effectsFailed
    mov QWORD PTR [rsp+28h], rax

    call drawDeathStar

    xor ebx, ebx
drawHealth:
    lea rax, battleActorX
    cvtsd2si esi, REAL8 PTR [rax+rbx*8]
    sub esi, 32
    lea rax, battleActorY
    cvtsd2si edi, REAL8 PTR [rax+rbx*8]
    sub edi, healthOffset
    mov rcx, drawDC
    mov edx, 00202020h
    call SetDCBrushColor
    mov ecx, esi
    mov edx, edi
    lea r8d, [rsi+64]
    lea r9d, [rdi+6]
    call battleFill
    lea rax, laserColours
    mov edx, DWORD PTR [rax+rbx*4]
    mov rcx, drawDC
    call SetDCBrushColor
    lea rax, battleHealth
    mov eax, DWORD PTR [rax+rbx*4]
    imul eax, eax, 64
    xor edx, edx
    mov ecx, 100
    div ecx
    test eax, eax
    jz healthDrawn
    lea r8d, [rsi+rax]
    mov ecx, esi
    mov edx, edi
    lea r9d, [rdi+6]
    call battleFill
healthDrawn:
    inc ebx
    cmp ebx, 2
    jb drawHealth
    cmp battleShotActive, 0
    je drawImpact
    mov eax, battleShooter
    lea rdx, laserColours
    mov edx, DWORD PTR [rdx+rax*4]
    mov rcx, drawDC
    call SetDCPenColor
    mov rax, battleElapsed
    sub rax, battleShotStart
    cvtsi2sd xmm0, rax
    divsd xmm0, shotDuration
    movapd xmm1, xmm0
    subsd xmm1, laserTail
    pxor xmm2, xmm2
    maxsd xmm1, xmm2
    mov eax, DWORD PTR shotTo
    sub eax, DWORD PTR shotFrom
    cvtsi2sd xmm2, eax
    movapd xmm3, xmm2
    mulsd xmm2, xmm0
    mulsd xmm3, xmm1
    cvtsi2sd xmm4, DWORD PTR shotFrom
    addsd xmm2, xmm4
    addsd xmm3, xmm4
    cvtsd2si eax, xmm2
    mov DWORD PTR [rsp+40h], eax
    cvtsd2si eax, xmm3
    mov DWORD PTR [rsp+48h], eax
    mov eax, DWORD PTR shotTo+4
    sub eax, DWORD PTR shotFrom+4
    cvtsi2sd xmm2, eax
    movapd xmm3, xmm2
    mulsd xmm2, xmm0
    mulsd xmm3, xmm1
    cvtsi2sd xmm4, DWORD PTR shotFrom+4
    addsd xmm2, xmm4
    addsd xmm3, xmm4
    cvtsd2si eax, xmm2
    mov DWORD PTR [rsp+44h], eax
    cvtsd2si eax, xmm3
    mov DWORD PTR [rsp+4Ch], eax
    mov ecx, DWORD PTR [rsp+48h]
    mov edx, DWORD PTR [rsp+4Ch]
    mov r8d, DWORD PTR [rsp+40h]
    mov r9d, DWORD PTR [rsp+44h]
    call battleLine
    mov ecx, DWORD PTR [rsp+48h]
    mov edx, DWORD PTR [rsp+4Ch]
    inc edx
    mov r8d, DWORD PTR [rsp+40h]
    mov r9d, DWORD PTR [rsp+44h]
    inc r9d
    call battleLine
drawImpact:
    mov edi, 5
    cmp battleState, 2
    jne checkHitFlash
    mov rax, battleElapsed
    sub rax, battleExplosionStart
    xor edx, edx
    mov ecx, 50
    div rcx
    lea edi, [rax+5]
    jmp drawBurst
checkHitFlash:
    mov rax, battleElapsed
    cmp rax, battleHitUntil
    jae effectsDone
drawBurst:
    mov eax, DWORD PTR shotTo
    mov DWORD PTR [rsp+30h], eax
    mov eax, DWORD PTR shotTo+4
    mov DWORD PTR [rsp+34h], eax
    mov DWORD PTR [rsp+38h], edi
    mov rcx, drawDC
    mov edx, 0000C0FFh
    call SetDCPenColor
    mov rcx, drawDC
    mov edx, 000080FFh
    call SetDCBrushColor
    shr edi, 1
    add edi, 3
    mov ecx, DWORD PTR [rsp+30h]
    sub ecx, edi
    mov edx, DWORD PTR [rsp+34h]
    sub edx, edi
    mov r8d, DWORD PTR [rsp+30h]
    add r8d, edi
    mov r9d, DWORD PTR [rsp+34h]
    add r9d, edi
    call battleOval
    lea rsi, sparkDirections
    mov ebx, 8
drawSpark:
    mov eax, DWORD PTR [rsi]
    mov edi, DWORD PTR [rsi+4]
    mov ecx, DWORD PTR [rsp+38h]
    imul ecx, eax
    add ecx, DWORD PTR [rsp+30h]
    mov r8d, DWORD PTR [rsp+38h]
    add r8d, 8
    imul r8d, eax
    add r8d, DWORD PTR [rsp+30h]
    mov edx, DWORD PTR [rsp+38h]
    imul edx, edi
    add edx, DWORD PTR [rsp+34h]
    mov r9d, DWORD PTR [rsp+38h]
    add r9d, 8
    imul r9d, edi
    add r9d, DWORD PTR [rsp+34h]
    call battleLine
    add rsi, 8
    dec ebx
    jnz drawSpark
effectsDone:
    mov rcx, drawDC
    mov rdx, QWORD PTR [rsp+28h]
    call SelectObject
    mov rcx, drawDC
    mov rdx, QWORD PTR [rsp+20h]
    call SelectObject
    add rsp, 60h
    pop rdi
    pop rsi
    pop rbx
    ret
effectsFailed:
    call fatalError
drawBattleEffects ENDP

presentFrame PROC FRAME
    sub rsp, 58h
    .allocstack 58h
    .endprolog
    ; Sample at the new position, not at the previous frame's window coordinates.
    movsd xmm0, flightX
    mulsd xmm0, orbitX
    addsd xmm0, orbitX
    cvtsd2si eax, xmm0
    add eax, originX
    mov DWORD PTR destinationPoint, eax
    movsd xmm0, flightY
    mulsd xmm0, orbitY
    addsd xmm0, orbitY
    cvtsd2si eax, xmm0
    add eax, originY
    mov DWORD PTR destinationPoint+4, eax
    cmp solidMode, 0
    jne backgroundReady
    call sampleBackground
    test eax, eax
    jz presentFailed
backgroundReady:
    ; Finish batched GDI writes before accessing DIB pixels from the CPU.
    call GdiFlush
    test eax, eax
    jz presentFailed
    mov rcx, pixels
    mov rdx, backgroundPixels
    mov r8d, scenePixelCount
    mov r9d, solidMode
    call composePixels
    mov rcx, windowHandle
    mov rdx, sourceDC
    lea r8, destinationPoint
    lea r9, shipSize
    mov rax, memoryDC
    mov QWORD PTR [rsp+20h], rax
    lea rax, sourcePoint
    mov QWORD PTR [rsp+28h], rax
    mov QWORD PTR [rsp+30h], 0
    lea rax, alphaBlend
    mov QWORD PTR [rsp+38h], rax
    mov QWORD PTR [rsp+40h], 2       ; ULW_ALPHA: black lines remain fully opaque.
    call UpdateLayeredWindow
    test eax, eax
    jnz framePresented
presentFailed:
    call fatalError
framePresented:
    add rsp, 58h
    ret
presentFrame ENDP

sampleBackground PROC FRAME
    sub rsp, 58h
    .allocstack 58h
    .endprolog
    mov rcx, backgroundDC
    xor edx, edx
    xor r8d, r8d
    mov r9d, sceneWidth
    mov eax, sceneHeight
    mov QWORD PTR [rsp+20h], rax
    mov rax, sourceDC
    mov QWORD PTR [rsp+28h], rax
    movsxd rax, DWORD PTR destinationPoint
    mov QWORD PTR [rsp+30h], rax
    movsxd rax, DWORD PTR destinationPoint+4
    mov QWORD PTR [rsp+38h], rax
    mov QWORD PTR [rsp+40h], 40CC0020h ; SRCCOPY | CAPTUREBLT, including other overlays.
    call BitBlt
    add rsp, 58h
    ret
sampleBackground ENDP

; RCX = mask/output BGRA pixels, RDX = background BGRA, R8D = count, R9D = mode.
; White ship lines invert the desktop; coloured effects remain opaque.
; Untouched pixels stay alpha-zero.
composePixels PROC
    test r8d, r8d
    jz pixelsDone
composeNextPixel:
    cmp r8d, 16
    jb composeOnePixel
    movdqu xmm0, XMMWORD PTR [rcx]
    movdqu xmm1, XMMWORD PTR [rcx+16]
    por xmm0, xmm1
    movdqu xmm1, XMMWORD PTR [rcx+32]
    por xmm0, xmm1
    movdqu xmm1, XMMWORD PTR [rcx+48]
    por xmm0, xmm1
    pxor xmm1, xmm1
    pcmpeqd xmm0, xmm1
    pmovmskb eax, xmm0
    cmp eax, 0FFFFh
    jne composeOnePixel
    add rcx, 64
    add rdx, 64
    sub r8d, 16
    jnz composeNextPixel
    ret
composeOnePixel:
    mov eax, DWORD PTR [rcx]
    and eax, 00FFFFFFh
    jz storePixel
    test r9d, r9d
    jnz opaquePixel
    cmp eax, 00FFFFFFh              ; Coloured battle effects stay coloured in wireframe.
    jne opaquePixel
    mov eax, DWORD PTR [rdx]
    not eax
    and eax, 00FFFFFFh
opaquePixel:
    or eax, 0FF000000h
storePixel:
    mov DWORD PTR [rcx], eax
    add rcx, 4
    add rdx, 4
    dec r8d
    jnz composeNextPixel
pixelsDone:
    ret
composePixels ENDP

; Composite the frozen opaque/transparent sprite over background pixels in RCX.
; RDX = sprite BGRA, R8D = count. The PNG includes the surrounding desktop.
composeScreenshot PROC
    test r8d, r8d
    jz screenshotPixelsDone
screenshotNextPixel:
    mov eax, DWORD PTR [rdx]
    test eax, 0FF000000h
    jnz screenshotStorePixel
    mov eax, DWORD PTR [rcx]
    or eax, 0FF000000h
screenshotStorePixel:
    mov DWORD PTR [rcx], eax
    add rcx, 4
    add rdx, 4
    dec r8d
    jnz screenshotNextPixel
screenshotPixelsDone:
    ret
composeScreenshot ENDP

; RCX = Unicode filename, RDX = BGRA pixels, R8D/R9D = width/height.
; Return the GDI+ status; keep the caller's pixel buffer alive until disposed.
savePng PROC FRAME
    push rbx
    .pushreg rbx
    push rsi
    .pushreg rsi
    push rdi
    .pushreg rdi
    push r12
    .pushreg r12
    sub rsp, 68h
    .allocstack 68h
    .endprolog
    mov rbx, rcx
    mov rsi, rdx
    mov edi, r8d
    mov r12d, r9d
    lea rcx, [rsp+30h]
    lea rdx, gdiplusInput
    xor r8d, r8d
    call GdiplusStartup
    mov DWORD PTR [rsp+40h], eax
    test eax, eax
    jnz pngDone
    mov ecx, edi
    mov edx, r12d
    mov r8d, edi
    shl r8d, 2
    mov r9d, 26200Ah                ; PixelFormat32bppARGB, BGRA bytes in memory.
    mov QWORD PTR [rsp+20h], rsi
    lea rax, [rsp+38h]
    mov QWORD PTR [rsp+28h], rax
    call GdipCreateBitmapFromScan0
    mov DWORD PTR [rsp+40h], eax
    test eax, eax
    jnz pngShutdown
    mov rcx, QWORD PTR [rsp+38h]
    mov rdx, rbx
    lea r8, pngEncoder
    xor r9d, r9d
    call GdipSaveImageToFile
    mov DWORD PTR [rsp+40h], eax
    mov rcx, QWORD PTR [rsp+38h]
    call GdipDisposeImage
    cmp DWORD PTR [rsp+40h], 0
    jne pngShutdown
    mov DWORD PTR [rsp+40h], eax
pngShutdown:
    mov rcx, QWORD PTR [rsp+30h]
    call GdiplusShutdown
pngDone:
    mov eax, DWORD PTR [rsp+40h]
    add rsp, 68h
    pop r12
    pop rdi
    pop rsi
    pop rbx
    ret
savePng ENDP

captureScreenshot PROC FRAME
    sub rsp, 58h
    .allocstack 58h
    .endprolog
    ; Capture exclusion stays enabled: combine our frozen pixels in memory instead.
    call sampleBackground
    test eax, eax
    jz screenshotWin32Failed
    call GdiFlush
    test eax, eax
    jz screenshotWin32Failed
    mov rcx, backgroundPixels
    mov rdx, pixels
    mov r8d, scenePixelCount
    call composeScreenshot
    xor ecx, ecx
    mov edx, 8027h                  ; CSIDL_MYPICTURES | CSIDL_FLAG_CREATE.
    xor r8d, r8d
    xor r9d, r9d
    lea rax, picturesPath
    mov QWORD PTR [rsp+20h], rax
    call SHGetFolderPathW
    test eax, eax
    jnz screenshotFolderFailed
    lea rcx, captureFolder
    lea rdx, captureFolderFormat
    lea r8, picturesPath
    call wsprintfW
    lea rcx, captureFolder
    xor edx, edx
    call CreateDirectoryW
    test eax, eax
    jnz screenshotFolderReady
    call GetLastError
    cmp eax, 183                    ; ERROR_ALREADY_EXISTS.
    jne screenshotWin32Code
screenshotFolderReady:
    lea rcx, captureTime
    call GetLocalTime
    call GetCurrentProcessId
    mov QWORD PTR [rsp+50h], rax
    movzx eax, WORD PTR captureTime+2
    mov QWORD PTR [rsp+20h], rax
    movzx eax, WORD PTR captureTime+6
    mov QWORD PTR [rsp+28h], rax
    movzx eax, WORD PTR captureTime+8
    mov QWORD PTR [rsp+30h], rax
    movzx eax, WORD PTR captureTime+10
    mov QWORD PTR [rsp+38h], rax
    movzx eax, WORD PTR captureTime+12
    mov QWORD PTR [rsp+40h], rax
    movzx eax, WORD PTR captureTime+14
    mov QWORD PTR [rsp+48h], rax
    lea rcx, capturePath
    lea rdx, capturePathFormat
    lea r8, captureFolder
    movzx r9d, WORD PTR captureTime
    call wsprintfW
    lea rcx, capturePath
    mov rdx, backgroundPixels
    mov r8d, sceneWidth
    mov r9d, sceneHeight
    call savePng
    test eax, eax
    jnz screenshotPngFailed
    mov ecx, 40h
    call MessageBeep
    jmp screenshotDone
screenshotWin32Failed:
    call GetLastError
screenshotWin32Code:
    lea rdx, captureWin32Error
    jmp screenshotReport
screenshotFolderFailed:
    lea rdx, captureFolderError
    jmp screenshotReport
screenshotPngFailed:
    lea rdx, capturePngError
screenshotReport:
    mov r8d, eax
    lea rcx, captureMessage
    call wsprintfA
    xor ecx, ecx
    lea rdx, captureMessage
    lea r8, captureErrorTitle
    mov r9d, 10h
    call MessageBoxA
screenshotDone:
    add rsp, 58h
    ret
captureScreenshot ENDP

drawMesh PROC FRAME
    push rbx
    .pushreg rbx
    push rsi
    .pushreg rsi
    push rdi
    .pushreg rdi
    sub rsp, 20h
    .allocstack 20h
    .endprolog
    mov rcx, drawDC
    mov rdx, wireBrush
    cmp solidMode, 0
    je brushReady
    mov rdx, colourBrush
brushReady:
    call SelectObject
    mov rax, currentMesh
    mov rbx, QWORD PTR [rax+MeshDef.faceData]
    xor esi, esi
calculateFaceDepth:
    mov eax, esi
    shl eax, 4
    lea rdx, [rbx+rax]
    mov ecx, DWORD PTR [rdx+FaceDef.pointCount]
    xor eax, eax
    pxor xmm0, xmm0
    lea r8, vertexDepth
sumFaceDepth:
    movzx r9d, BYTE PTR [rdx+rax+FaceDef.indices]
    addsd xmm0, REAL8 PTR [r8+r9*8]
    inc eax
    cmp eax, ecx
    jb sumFaceDepth
    cvtsi2sd xmm1, ecx
    divsd xmm0, xmm1
    lea rdx, faceDepth
    movsd REAL8 PTR [rdx+rsi*8], xmm0
    lea rdx, faceOrder
    mov DWORD PTR [rdx+rsi*4], esi
    inc esi
    mov rax, currentMesh
    cmp esi, DWORD PTR [rax+MeshDef.faceCount]
    jb calculateFaceDepth

    ; Painter's order: draw distant faces first so nearer panels cover them.
    lea r8, faceDepth
    lea r9, faceOrder
    mov esi, DWORD PTR [rax+MeshDef.faceCount]
    dec esi
sortPass:
    xor edi, edi
sortPair:
    mov eax, DWORD PTR [r9+rdi*4]
    mov edx, DWORD PTR [r9+rdi*4+4]
    movsd xmm0, REAL8 PTR [r8+rax*8]
    comisd xmm0, REAL8 PTR [r8+rdx*8]
    jae sortedPair
    mov DWORD PTR [r9+rdi*4], edx
    mov DWORD PTR [r9+rdi*4+4], eax
sortedPair:
    inc edi
    cmp edi, esi
    jb sortPair
    dec esi
    jnz sortPass
    lea rdi, faceOrder
    mov rax, currentMesh
    mov esi, DWORD PTR [rax+MeshDef.faceCount]
drawNextFace:
    mov eax, DWORD PTR [rdi]
    shl eax, 4
    lea rdx, [rbx+rax]
    call drawSurface
    test eax, eax
    jz nextFace
    ; Details belong to a hull face, so they never show through its reverse side.
    mov eax, DWORD PTR [rdi]
    shl eax, 4
    mov eax, DWORD PTR [rbx+rax+FaceDef.decalIndex]
    test eax, eax
    jz nextFace
    dec eax
    shl eax, 4
    mov rdx, currentMesh
    mov rdx, QWORD PTR [rdx+MeshDef.decalData]
    add rdx, rax
    call drawSurface
nextFace:
    add rdi, 4
    dec esi
    jnz drawNextFace
    add rsp, 20h
    pop rdi
    pop rsi
    pop rbx
    ret
drawMesh ENDP

drawSurface PROC FRAME
    push rbx
    .pushreg rbx
    sub rsp, 20h
    .allocstack 20h
    .endprolog
    mov rbx, rdx
    lea r10, facePoints
    lea r11, projected
    mov ecx, DWORD PTR [rbx+FaceDef.pointCount]
    xor eax, eax
copyFacePoint:
    movzx edx, BYTE PTR [rbx+rax+FaceDef.indices]
    mov r9, QWORD PTR [r11+rdx*8]
    mov QWORD PTR [r10+rax*8], r9
    inc eax
    cmp eax, ecx
    jb copyFacePoint
    ; With screen Y pointing down, negative signed area faces the camera.
    mov ecx, DWORD PTR [r10+8]
    sub ecx, DWORD PTR [r10]
    mov edx, DWORD PTR [r10+20]
    sub edx, DWORD PTR [r10+4]
    imul ecx, edx
    mov eax, DWORD PTR [r10+12]
    sub eax, DWORD PTR [r10+4]
    mov edx, DWORD PTR [r10+16]
    sub edx, DWORD PTR [r10]
    imul eax, edx
    sub ecx, eax
    jns surfaceHidden
    cmp solidMode, 0
    je surfaceColourReady
    mov eax, DWORD PTR [rbx+FaceDef.paletteIndex]
    mov rdx, currentMesh
    mov rdx, QWORD PTR [rdx+MeshDef.colourData]
    mov edx, DWORD PTR [rdx+rax*4]
    mov rcx, drawDC
    call SetDCBrushColor
    cmp eax, -1
    je surfaceFailed
surfaceColourReady:
    mov rcx, drawDC
    lea rdx, facePoints
    mov r8d, DWORD PTR [rbx+FaceDef.pointCount]
    call Polygon
    test eax, eax
    jz surfaceFailed
    mov eax, 1
    jmp surfaceDone
surfaceFailed:
    call fatalError
surfaceHidden:
    xor eax, eax
surfaceDone:
    add rsp, 20h
    pop rbx
    ret
drawSurface ENDP

copyFrame PROC FRAME
    sub rsp, 58h
    .allocstack 58h
    .endprolog
    xor edx, edx
    xor r8d, r8d
    mov r9d, sceneWidth
    mov eax, sceneHeight
    mov QWORD PTR [rsp+20h], rax
    mov rax, memoryDC
    mov QWORD PTR [rsp+28h], rax
    mov QWORD PTR [rsp+30h], 0
    mov QWORD PTR [rsp+38h], 0
    mov QWORD PTR [rsp+40h], 00CC0020h ; SRCCOPY.
    call BitBlt
    add rsp, 58h
    ret
copyFrame ENDP

refreshTitle PROC FRAME
    sub rsp, 28h
    .allocstack 28h
    .endprolog
    mov eax, shipMode
    imul eax, SIZEOF MeshDef
    lea rdx, meshes
    add rax, rdx
    mov currentMesh, rax
    mov rdx, QWORD PTR [rax+MeshDef.wireName]
    cmp solidMode, 0
    je soloTitleReady
    mov rdx, QWORD PTR [rax+MeshDef.solidName]
soloTitleReady:
    cmp battleState, 0
    je titleReady
    lea rdx, battleWireTitle
    cmp solidMode, 0
    je titleReady
    lea rdx, battleSolidTitle
titleReady:
    mov rcx, windowHandle
    call SetWindowTextW
    test eax, eax
    jz titleFailed
    add rsp, 28h
    ret
titleFailed:
    call fatalError
refreshTitle ENDP

windowProc PROC FRAME
    push rbx
    .pushreg rbx
    sub rsp, 60h
    .allocstack 60h
    .endprolog
    mov rbx, rcx
    cmp edx, 113h                   ; WM_TIMER.
    je timerTick
    cmp edx, 312h                   ; WM_HOTKEY.
    je hotkeyPressed
    cmp edx, 0Fh                    ; WM_PAINT.
    je paintWindow
    cmp edx, 318h                   ; WM_PRINTCLIENT: support native window capture.
    je printWindow
    cmp edx, 14h                    ; WM_ERASEBKGND: the bitmap covers everything.
    je backgroundErased
    cmp edx, 7Eh                    ; WM_DISPLAYCHANGE.
    je desktopChanged
    cmp edx, 2                      ; WM_DESTROY.
    je windowDestroyed
    call DefWindowProcW
    jmp windowReturn
hotkeyPressed:
    cmp captureBusy, 0
    jne handled
    cmp r8d, 2
    je takeScreenshot
    cmp r8d, 3
    je toggleShip
    cmp r8d, 4
    je startDuel
    cmp r8d, 1
    jne handled
    xor solidMode, 1
    jmp titleChanged
toggleShip:
    mov battleState, 0
    mov battleShotActive, 0
    xor shipMode, 1
    mov ecx, SHIP_WIDTH
    mov edx, SHIP_HEIGHT
    call resizeScene
    jmp titleChanged
startDuel:
    call measureDesktop
    mov ecx, desktopWidth
    mov edx, desktopHeight
    call resizeScene
    call GetTickCount64
    mov rcx, rax
    call beginBattle
titleChanged:
    call setAnimationTimer
    call refreshTitle
    call drawFrame
    jmp handled
takeScreenshot:
    mov captureBusy, 1
    call GetTickCount64
    mov QWORD PTR [rsp+50h], rax
    mov rcx, rbx
    mov edx, 1
    call KillTimer
    call captureScreenshot
    call GetTickCount64
    sub rax, QWORD PTR [rsp+50h]
    add startTick, rax              ; Resume from the frozen pose, without a time jump.
    add battleStartTick, rax
    mov captureBusy, 0
    mov rcx, windowHandle
    test rcx, rcx
    jz handled
    call setAnimationTimer
    jmp handled
timerTick:
    cmp captureBusy, 0
    jne handled
    mov ecx, 1Bh                    ; Escape works without taking keyboard focus.
    call GetAsyncKeyState
    test ax, 8000h
    jnz closeWindow
    call drawFrame
    jmp handled
closeWindow:
    mov rcx, rbx
    call DestroyWindow
    jmp handled
paintWindow:
    lea rdx, paintState
    call BeginPaint
    mov rcx, rbx
    lea rdx, paintState
    call EndPaint
    jmp handled
printWindow:
    mov rcx, r8
    call copyFrame
    jmp handled
backgroundErased:
    mov eax, 1
    jmp windowReturn
desktopChanged:
    call measureDesktop
    cmp battleState, 0
    je handled
    mov ecx, desktopWidth
    mov edx, desktopHeight
    call resizeScene
    jmp handled
windowDestroyed:
    test hotkeyRegistered, 8
    jz unregisterShip
    mov edx, 4
    call UnregisterHotKey
unregisterShip:
    test hotkeyRegistered, 4
    jz unregisterCapture
    mov rcx, rbx
    mov edx, 3
    call UnregisterHotKey
unregisterCapture:
    test hotkeyRegistered, 2
    jz unregisterToggle
    mov rcx, rbx
    mov edx, 2
    call UnregisterHotKey
unregisterToggle:
    test hotkeyRegistered, 1
    jz timerCleanup
    mov rcx, rbx
    mov edx, 1
    call UnregisterHotKey
    mov hotkeyRegistered, 0
timerCleanup:
    mov rcx, rbx
    mov edx, 1
    call KillTimer
    mov windowHandle, 0
    xor ecx, ecx
    call PostQuitMessage
handled:
    xor eax, eax
windowReturn:
    add rsp, 60h
    pop rbx
    ret
windowProc ENDP

cleanup PROC FRAME
    sub rsp, 28h
    .allocstack 28h
    .endprolog
    mov rcx, windowHandle
    test rcx, rcx
    jz releaseObjects
    call DestroyWindow
releaseObjects:
    mov rdx, oldBitmap
    test rdx, rdx
    jz releaseBitmap
    mov rcx, memoryDC
    call SelectObject
releaseBitmap:
    mov rcx, bitmap
    test rcx, rcx
    jz releaseMemoryDC
    call DeleteObject
releaseMemoryDC:
    mov rcx, memoryDC
    test rcx, rcx
    jz restoreBackgroundBitmap
    call DeleteDC
restoreBackgroundBitmap:
    mov rdx, oldBackgroundBitmap
    test rdx, rdx
    jz releaseBackgroundBitmap
    mov rcx, backgroundDC
    call SelectObject
releaseBackgroundBitmap:
    mov rcx, backgroundBitmap
    test rcx, rcx
    jz releaseBackgroundDC
    call DeleteObject
releaseBackgroundDC:
    mov rcx, backgroundDC
    test rcx, rcx
    jz releaseDesktopDC
    call DeleteDC
releaseDesktopDC:
    mov rdx, sourceDC
    test rdx, rdx
    jz cleanupDone
    xor ecx, ecx
    call ReleaseDC
cleanupDone:
    add rsp, 28h
    ret
cleanup ENDP
END

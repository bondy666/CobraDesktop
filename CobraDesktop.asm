option casemap:none

EXTERN GetModuleHandleW:PROC, GetTickCount64:PROC, GetLastError:PROC, ExitProcess:PROC
EXTERN RegisterClassExW:PROC, CreateWindowExW:PROC, DefWindowProcW:PROC
EXTERN UpdateLayeredWindow:PROC, SetWindowDisplayAffinity:PROC, ShowWindow:PROC, DestroyWindow:PROC
EXTERN SetWindowLongPtrW:PROC
EXTERN GetMessageW:PROC, PeekMessageW:PROC, TranslateMessage:PROC, DispatchMessageW:PROC
EXTERN SetTimer:PROC, KillTimer:PROC, PostQuitMessage:PROC, GetAsyncKeyState:PROC
EXTERN RegisterHotKey:PROC, UnregisterHotKey:PROC, SetWindowTextW:PROC
EXTERN GetSystemMetrics:PROC, SetProcessDPIAware:PROC
EXTERN GetDC:PROC, ReleaseDC:PROC, BeginPaint:PROC, EndPaint:PROC
EXTERN FillRect:PROC, MessageBoxW:PROC, wsprintfW:PROC
EXTERN CreateCompatibleDC:PROC, CreateDIBSection:PROC, CreatePen:PROC, GdiFlush:PROC
EXTERN SelectObject:PROC, GetStockObject:PROC, DeleteObject:PROC, DeleteDC:PROC
EXTERN Polygon:PROC, SetDCBrushColor:PROC, BitBlt:PROC
PUBLIC main, composePixels

SHIP_WIDTH EQU 360
SHIP_HEIGHT EQU 300
VERTEX_COUNT EQU 24

FaceDef STRUCT
    pointCount DWORD ?
    paletteIndex DWORD ?
    indices BYTE 4 DUP (?)
    decalIndex DWORD ?
FaceDef ENDS

.const
className WORD 'C','o','b','r','a','D','e','s','k','t','o','p',0
windowTitle WORD 'C','o','b','r','a','D','e','s','k','t','o','p',0
affinityTitle WORD 'D','i','s','p','l','a','y',' ','a','f','f','i','n','i','t','y',0
wireTitle WORD 'C','o','b','r','a','D','e','s','k','t','o','p',' ','-',' ','w','i','r','e','f','r','a','m','e',0
solidTitle WORD 'C','o','b','r','a','D','e','s','k','t','o','p',' ','-',' ','s','o','l','i','d',0
errorFormat WORD 'A','n','i','m','a','t','i','o','n',' ','f','a','i','l','e','d'
            WORD ' ','(','W','i','n','3','2',' ','e','r','r','o','r',' ','%','l','u',')','.',0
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
paintRect DWORD 0, 0, SHIP_WIDTH, SHIP_HEIGHT
bitmapInfo DWORD 40, SHIP_WIDTH, -SHIP_HEIGHT
           WORD 1, 32
           DWORD 0, SHIP_WIDTH * SHIP_HEIGHT * 4, 0, 0, 0, 0
shipSize DWORD SHIP_WIDTH, SHIP_HEIGHT
sourcePoint DWORD 0, 0
alphaBlend BYTE 0, 0, 255, 1        ; AC_SRC_OVER, full opacity, per-pixel alpha.

.data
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
shipPen QWORD 0
oldPen QWORD 0
blackBrush QWORD 0
wireBrush QWORD 0
colourBrush QWORD 0
oldBrush QWORD 0
solidMode DWORD 0
hotkeyRegistered DWORD 0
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
projected DWORD (VERTEX_COUNT * 2) DUP (0)
vertexDepth REAL8 VERTEX_COUNT DUP (0.0)
faceDepth REAL8 FACE_COUNT DUP (0.0)
faceOrder DWORD FACE_COUNT DUP (0)
facePoints DWORD 8 DUP (0)
messageBuffer BYTE 48 DUP (0)
paintState BYTE 72 DUP (0)
errorText WORD 128 DUP (0)
errorOperation QWORD OFFSET windowTitle

.code
main PROC FRAME
    sub rsp, 88h
    .allocstack 88h
    .endprolog
    call SetProcessDPIAware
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
    xor ecx, ecx
    mov edx, 1
    mov r8d, 00FFFFFFh              ; Thin white lines like the monochrome original.
    call CreatePen
    test rax, rax
    jz startupFailed
    mov shipPen, rax
    mov rdx, rax
    mov rcx, memoryDC
    call SelectObject
    test rax, rax
    jz startupFailed
    mov oldPen, rax
    mov ecx, 4                      ; Stock black brush.
    call GetStockObject
    mov blackBrush, rax
    mov ecx, 5                      ; NULL_BRUSH outlines polygons without filling.
    call GetStockObject
    mov wireBrush, rax
    mov rdx, rax
    mov rcx, memoryDC
    call SelectObject
    test rax, rax
    jz startupFailed
    mov oldBrush, rax
    mov ecx, 18                     ; Reusable DC_BRUSH; its colour changes per face.
    call GetStockObject
    test rax, rax
    jz startupFailed
    mov colourBrush, rax
    mov rcx, windowHandle
    mov edx, 1
    mov r8d, 4000h                  ; MOD_NOREPEAT: holding F3 toggles only once.
    mov r9d, 72h                    ; VK_F3, works while the overlay is unfocused.
    call RegisterHotKey
    test eax, eax
    jz startupFailed
    mov hotkeyRegistered, 1
    call measureDesktop
    call GetTickCount64
    mov startTick, rax
    call drawFrame
    mov rcx, windowHandle
    mov edx, 1
    mov r8d, 16                     ; Approximately 60 frames per second.
    xor r9d, r9d
    call SetTimer
    test rax, rax
    jz startupFailed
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
    sub eax, SHIP_WIDTH
    jns widthReady
    xor eax, eax
widthReady:
    cvtsi2sd xmm0, eax
    mulsd xmm0, half
    movsd orbitX, xmm0
    mov ecx, 79
    call GetSystemMetrics
    sub eax, SHIP_HEIGHT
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
    push rbx
    .pushreg rbx
    push rsi
    .pushreg rsi
    push rdi
    .pushreg rdi
    sub rsp, 40h
    .allocstack 40h
    .endprolog
    ; Elapsed time keeps animation speed independent of timer scheduling.
    call GetTickCount64
    sub rax, startTick
    cvtsi2sd xmm0, rax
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

    lea rsi, vertices
    lea rdi, projected
    lea r9, vertexDepth
    mov ebx, VERTEX_COUNT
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
    addsd xmm0, centreX
    addsd xmm1, centreY
    cvtsd2si eax, xmm0
    mov DWORD PTR [rdi], eax
    cvtsd2si eax, xmm1
    mov DWORD PTR [rdi+4], eax
    add rsi, 24
    add rdi, 8
    dec ebx
    jnz projectVertex

    mov rcx, memoryDC
    lea rdx, paintRect
    mov r8, blackBrush
    call FillRect
    call drawMesh
    call presentFrame
    add rsp, 40h
    pop rdi
    pop rsi
    pop rbx
    ret
drawFrame ENDP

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
    mov rcx, backgroundDC
    xor edx, edx
    xor r8d, r8d
    mov r9d, SHIP_WIDTH
    mov QWORD PTR [rsp+20h], SHIP_HEIGHT
    mov rax, sourceDC
    mov QWORD PTR [rsp+28h], rax
    movsxd rax, DWORD PTR destinationPoint
    mov QWORD PTR [rsp+30h], rax
    movsxd rax, DWORD PTR destinationPoint+4
    mov QWORD PTR [rsp+38h], rax
    mov QWORD PTR [rsp+40h], 40CC0020h ; SRCCOPY | CAPTUREBLT, including other overlays.
    call BitBlt
    test eax, eax
    jz presentFailed
backgroundReady:
    ; Finish batched GDI writes before accessing DIB pixels from the CPU.
    call GdiFlush
    test eax, eax
    jz presentFailed
    mov rcx, pixels
    mov rdx, backgroundPixels
    mov r8d, SHIP_WIDTH * SHIP_HEIGHT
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

; RCX = mask/output BGRA pixels, RDX = background BGRA, R8D = count, R9D = mode.
; Only line pixels invert the desktop; untouched pixels stay alpha-zero.
composePixels PROC
    test r8d, r8d
    jz pixelsDone
composeNextPixel:
    mov eax, DWORD PTR [rcx]
    and eax, 00FFFFFFh
    jz storePixel
    test r9d, r9d
    jnz opaquePixel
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
    mov rcx, memoryDC
    mov rdx, wireBrush
    cmp solidMode, 0
    je brushReady
    mov rdx, colourBrush
brushReady:
    call SelectObject
    lea rbx, faces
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
    cmp esi, FACE_COUNT
    jb calculateFaceDepth

    ; Painter's order: draw distant faces first so nearer panels cover them.
    lea r8, faceDepth
    lea r9, faceOrder
    mov esi, FACE_COUNT - 1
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
    mov esi, FACE_COUNT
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
    lea rdx, decals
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
    lea rdx, palette
    mov edx, DWORD PTR [rdx+rax*4]
    mov rcx, memoryDC
    call SetDCBrushColor
    cmp eax, -1
    je surfaceFailed
surfaceColourReady:
    mov rcx, memoryDC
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
    mov r9d, SHIP_WIDTH
    mov QWORD PTR [rsp+20h], SHIP_HEIGHT
    mov rax, memoryDC
    mov QWORD PTR [rsp+28h], rax
    mov QWORD PTR [rsp+30h], 0
    mov QWORD PTR [rsp+38h], 0
    mov QWORD PTR [rsp+40h], 00CC0020h ; SRCCOPY.
    call BitBlt
    add rsp, 58h
    ret
copyFrame ENDP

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
    je toggleMode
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
toggleMode:
    cmp r8d, 1
    jne handled
    xor solidMode, 1
    lea rdx, wireTitle
    cmp solidMode, 0
    je modeTitleReady
    lea rdx, solidTitle
modeTitleReady:
    mov rcx, rbx
    call SetWindowTextW
    test eax, eax
    jnz modeTitleSet
    call fatalError
modeTitleSet:
    call drawFrame
    jmp handled
timerTick:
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
    jmp handled
windowDestroyed:
    cmp hotkeyRegistered, 0
    je timerCleanup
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
    mov rdx, oldBrush
    test rdx, rdx
    jz restorePen
    mov rcx, memoryDC
    call SelectObject
restorePen:
    mov rdx, oldPen
    test rdx, rdx
    jz releasePen
    mov rcx, memoryDC
    call SelectObject
releasePen:
    mov rcx, shipPen
    test rcx, rcx
    jz restoreBitmap
    call DeleteObject
restoreBitmap:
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

# GPU Progressive Viewport Rendering – Implementation Roadmap

**Branch:** `gpu-viewport-progressive`  
**Goal:** Replace the main viewport render in Apophysis 7X with progressive GPU rendering.  
The image sharpens continuously (like Chaotica). ESC key stops rendering.  
No UI changes in this stage — just replace the CPU render path with GPU.

---

## Context: How the Current CPU Viewport Works

1. User changes a flame → `Main.pas` calls `DrawFlame`
2. `DrawFlame` kills any existing `TRenderThread`, clones `MainCP`, creates a new `TRenderThread`
3. `TRenderThread.Execute` runs the CPU flame renderer in a background thread
4. When done, it posts a Windows message to `MainForm.Handle`
5. `Main.pas` receives the message → calls `Renderer.GetTransparentImage` → stores in `FViewImage` → redraws
6. ESC key (#27) is handled in `FormKeyPress` — currently stops mouse drag modes, not rendering

**Key files:**
- `src/Forms/Main.pas` — `DrawFlame` (line ~2348), `FormKeyPress` (line ~3674), `RedrawTimerTimer` (line ~4096)
- `src/Rendering/RenderThread.pas` — `TRenderThread` class
- `src/GPU/GPUIntegrationHook.pas` — `TGPUIntegrationHook` (bridge class, already compiled)
- `src/GPU/GPUApophysisAdapter.pas` — `TGPUApophysisAdapter` (stub, needs wiring)
- `src/GPU/GPUProgressiveRenderer.pas` — `TGPUProgressiveRenderer` with Pause/Resume/Stop

---

## Step-by-Step Implementation

### STEP 1 — Create GPUFlameConverter.pas
**File:** `src/GPU/GPUFlameConverter.pas` (new file)  
**Purpose:** Convert `TControlPoint` (Apophysis internal flame) into `TFlameParameterSet` (GPU adapter input).

Do:
- Add unit to `src/Apophysis7X.dpr` in the `{-- GPU FRAMEWORK --}` section
- Define `function ConvertControlPointToFlameParams(const CP: TControlPoint): TFlameParameterSet`
- `TFlameParameterSet` is defined in `src/GPU/GPUApophysisAdapter.pas`:
  ```
  TFlameParameterSet = record
    TransformCount: Integer;
    VariationCount: Integer;
    FinalTransformPresent: Boolean;
    PaletteSize: Integer;
  end;
  ```
- Populate from `CP.NrXForms`, `CP.FinalXFormEnabled`, palette size 256
- Uses clause needs: `SysUtils, ControlPoint, GPUApophysisAdapter`

---

### STEP 2 — Add GPU rendering state to Main.pas private section
**File:** `src/Forms/Main.pas`

Do:
- In the `private` section of `TMainForm`, add these fields:
  ```pascal
  FGPUHook: TGPUIntegrationHook;
  FGPUUpdateTimer: TTimer;
  FGPURendering: Boolean;
  ```
- In the `uses` clause (implementation section), add:
  `GPUIntegrationHook, GPUApophysisAdapter, GPUFlameConverter`
- In `FormCreate` (or wherever init happens), add:
  ```pascal
  FGPUHook := TGPUIntegrationHook.Create;
  FGPUHook.Initialize;
  FGPURendering := False;
  FGPUUpdateTimer := TTimer.Create(Self);
  FGPUUpdateTimer.Interval := 250;
  FGPUUpdateTimer.Enabled := False;
  FGPUUpdateTimer.OnTimer := OnGPUUpdateTimer;
  ```
- In `FormDestroy`, add:
  ```pascal
  if Assigned(FGPUUpdateTimer) then FreeAndNil(FGPUUpdateTimer);
  if Assigned(FGPUHook) then FreeAndNil(FGPUHook);
  ```
- Declare the timer handler in the `public` section:
  `procedure OnGPUUpdateTimer(Sender: TObject);`

---

### STEP 3 — Implement OnGPUUpdateTimer
**File:** `src/Forms/Main.pas`

This timer fires every 250ms while GPU is rendering. It reads the partial result and updates the viewport.

Add this procedure in the implementation section:
```pascal
procedure TMainForm.OnGPUUpdateTimer(Sender: TObject);
var
  bm: TBitmap;
begin
  if not FGPURendering then
  begin
    FGPUUpdateTimer.Enabled := False;
    Exit;
  end;

  // Get partial result bitmap from GPU adapter
  // For now: create a placeholder bitmap the size of the viewport
  // Replace this block later with actual GPU histogram→bitmap conversion
  bm := TBitmap.Create;
  try
    bm.Width := Image.Width;
    bm.Height := Image.Height;
    bm.Canvas.Brush.Color := clBlack;
    bm.Canvas.FillRect(Rect(0, 0, bm.Width, bm.Height));
    // TODO Step 7: replace above with actual GPU readback
    Image.Picture.Bitmap.Assign(bm);
  finally
    bm.Free;
  end;
end;
```

---

### STEP 4 — Modify DrawFlame to use GPU path
**File:** `src/Forms/Main.pas`, procedure `DrawFlame` (line ~2348)

Do:
- At the **top** of `DrawFlame`, before the existing `if Assigned(Renderer) then` block, add:
  ```pascal
  // Stop any existing GPU render
  if FGPURendering then
  begin
    FGPUHook.Stop;
    FGPUUpdateTimer.Enabled := False;
    FGPURendering := False;
  end;
  ```
- After `RenderCP` is cloned and `sample_density` / size are set, add a GPU path:
  ```pascal
  // Try GPU path first
  if Assigned(FGPUHook) and FGPUHook.CanUseGPU(ConvertControlPointToFlameParams(RenderCP)) then
  begin
    FGPURendering := True;
    FGPUUpdateTimer.Enabled := True;
    // Start GPU render asynchronously (non-blocking)
    FGPUHook.RenderWithGPU(
      ConvertControlPointToFlameParams(RenderCP),
      round(RenderCP.sample_density * RenderCP.Width * RenderCP.Height),
      RenderCP.Width,
      RenderCP.Height
    );
    RenderCP.Free;
    Exit;  // Skip CPU path
  end;
  // else fall through to existing CPU TRenderThread path below
  ```
- Keep all existing CPU code intact below this new block

---

### STEP 5 — Wire ESC key to stop GPU rendering
**File:** `src/Forms/Main.pas`, procedure `FormKeyPress` (line ~3674)

Find the `if Key = #27 then begin` block.  
At the **very start** of that block (before the `case FMouseMoveState of`), add:
```pascal
// Stop GPU rendering on ESC
if FGPURendering then
begin
  FGPUHook.Stop;
  FGPUUpdateTimer.Enabled := False;
  FGPURendering := False;
  Key := #0; // consume the key
  Exit;
end;
```

---

### STEP 6 — Stop GPU render when thread render starts (avoid conflicts)
**File:** `src/Forms/Main.pas`, procedure `StopThread` (line ~823)

Find `procedure TMainForm.StopThread`. Add at the top:
```pascal
if FGPURendering then
begin
  FGPUHook.Stop;
  FGPUUpdateTimer.Enabled := False;
  FGPURendering := False;
end;
```

---

### STEP 7 — Implement actual GPU histogram readback to TBitmap
**File:** `src/GPU/GPUApophysisAdapter.pas`

This is the core visual output step. After Steps 1–6 compile and run (even showing black), implement this:

Add a new public method to `TGPUApophysisAdapter`:
```pascal
function GetCurrentFrameAsBitmap(Width, Height: Integer): TBitmap;
```

Implementation stub (returns black bitmap — replace with real histogram→tone map later):
```pascal
function TGPUApophysisAdapter.GetCurrentFrameAsBitmap(Width, Height: Integer): TBitmap;
begin
  Result := TBitmap.Create;
  Result.Width := Width;
  Result.Height := Height;
  Result.Canvas.Brush.Color := clBlack;
  Result.Canvas.FillRect(Rect(0, 0, Width, Height));
  // TODO: read FProgressiveRenderer histogram buffer, apply gamma/vibrancy, draw pixels
end;
```

Then update `OnGPUUpdateTimer` in `Main.pas` to call:
```pascal
bm := FGPUHook.Adapter.GetCurrentFrameAsBitmap(Image.Width, Image.Height);
```

---

### STEP 8 — Add GPUFlameConverter to Apophysis7X.dpr
**File:** `src/Apophysis7X.dpr`

In the `{-- GPU FRAMEWORK --}` section, after the existing GPU units, add:
```pascal
GPUFlameConverter in 'GPU\GPUFlameConverter.pas',
```

---

### STEP 9 — Compile and test
**Expected result at this stage:**
- Changing flame in viewport no longer shows CPU render
- Viewport shows black (GPU path taken, readback not yet implemented)
- ESC key stops the GPU render immediately
- No crash, no exception
- CPU fallback activates when GPU is unavailable

**If compile errors occur:** Check that `FGPUHook`, `FGPUUpdateTimer`, `FGPURendering` are all declared in the `private` section of `TMainForm`, and that all new units are in the `uses` clause.

---

### STEP 10 — Implement GPU histogram→bitmap (real output)
**File:** `src/GPU/GPUProgressiveRenderer.pas` and `GPUApophysisAdapter.pas`

This requires:
1. `TGPUProgressiveRenderer` to expose `GetHistogramBuffer` returning the current accumulated `IGPUBuffer`
2. Reading the buffer back (CPU-side): `Buffer.GetHostPtr` → pointer to RGBA histogram data
3. Applying tone mapping (log density + gamma + vibrancy) pixel by pixel
4. Writing to `TBitmap.ScanLine`

This is the most complex step. The tone mapping formula is from `src/Rendering/RenderingImplementation.pas` — look for `gamma`, `vibrancy`, and log-scale histogram normalization.

---

## Files Changed Summary

| File | Action |
|---|---|
| `src/GPU/GPUFlameConverter.pas` | CREATE — TControlPoint → TFlameParameterSet converter |
| `src/GPU/GPUApophysisAdapter.pas` | MODIFY — add `GetCurrentFrameAsBitmap` method |
| `src/Forms/Main.pas` | MODIFY — Steps 2–6 |
| `src/Apophysis7X.dpr` | MODIFY — add GPUFlameConverter to uses |

---

## Notes for the Implementing Model

- **Do not remove or break existing CPU render path.** GPU is additive — if `CanUseGPU` returns false, it falls through to `TRenderThread` exactly as before.
- `FGPUHook.CanUseGPU` returns `False` until a real GPU is initialized — so on dev machines without DirectX 11, the CPU path runs as normal.
- Build config: `Debug, Win64`. Compiler is `dcc64` from RAD Studio 13 CE.
- GPU units are in `src/GPU/`. All compile on the current branch `phase-4-5-gpu-implementation`.
- This roadmap branch is `gpu-viewport-progressive`, branched from `phase-4-5-gpu-implementation`.
- Delphi syntax rules already encountered: boolean expressions need parentheses `(A) and (B)`, no inline `set of` in method signatures (use type alias), `BoolToStr` returns Boolean not string (use `IfThen` from `StrUtils`).

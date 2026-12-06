# Phase 4B: GUI Integration Plan

## Overview
Phase 4B (Days 3-4): Integrate GPU rendering controls into Apophysis GUI.

**Prerequisite:** Phase 4A complete (Framework.dll, 15 tests PASS)  
**Goal:** GPU menu + Pause/Resume/Stop buttons, ready for Phase 5A  
**Expected Duration:** 2 days

## Phase 4B Tasks

### Day 3: Menu & Button Creation

#### Task 1: Add GPU Rendering Menu
- File: Apophysis main form
- Add menu item: "Rendering" → "GPU Acceleration"
- Submenu items:
  - Enable GPU Rendering (checkbox)
  - Rendering Mode (submenu)
    - Progressive (selected by default)
    - Batch Only
  - Quality Settings (submenu)
    - Performance vs Quality slider
    - Max Iterations slider

**Expected Code:**
```delphi
procedure TMainForm.MenuGPURenderingClick(Sender: TObject);
begin
  ShowMessage('GPU Rendering menu clicked');
  // Will integrate with TGPUProgressiveRenderer in Phase 5B
end;
```

#### Task 2: Add Progress Controls
- Create control panel for GPU rendering
- Location: Docked to right side or in new panel
- Controls needed:
  - Progress bar (showing % complete)
  - Timer display (elapsed time)
  - Quality meter (PSNR/SSIM - placeholder until Phase 5C)
  - GPU Status indicator (Ready/Running/Paused/Stopped)

**UI Components:**
```
GPU Rendering Controls
├─ Status: [Ready]
├─ Progress: [████████░░░░░░] 60%
├─ Elapsed: 0:02:15
├─ Quality: (PSNR placeholder)
├─ [Pause] [Resume] [Stop]
└─ Quality Settings
   ├─ Max Iterations: [────────]
   └─ Batch Size: [────────]
```

#### Task 3: Implement Control Buttons
- Pause button
  - Calls TGPUProgressiveRenderer.Pause()
  - Preserves histogram state
  - Shows "Paused" indicator
  - Enables Resume button

- Resume button
  - Calls TGPUProgressiveRenderer.Resume()
  - Continues from checkpoint
  - Shows "Running" indicator
  - Disables Resume, enables Pause

- Stop button
  - Calls TGPUProgressiveRenderer.Stop()
  - Preserves partial image
  - Shows "Stopped" indicator
  - Disables all buttons until new render starts

**Code Pattern:**
```delphi
procedure TMainForm.BtnPauseClick(Sender: TObject);
begin
  if FGPURenderer <> nil then
  begin
    FGPURenderer.Pause();
    StatusLabel.Caption := 'Paused';
    BtnResume.Enabled := True;
    BtnPause.Enabled := False;
  end;
end;
```

### Day 4: Integration & Testing

#### Task 4: Connect to Existing Render Preview
- Modify TImageMaker to support GPU rendering path
- Add GPU check: if (GPUEnabled) then UseGPURenderer else UseCPURenderer
- Preserve existing CPU renderer for fallback
- Display preview updates as GPU renders progressively

#### Task 5: State Machine Connection
- Link GUI controls to TGPURenderingStateMachine
- Verify state transitions:
  - Initial → Running (Start render)
  - Running → Paused (Click Pause)
  - Paused → Running (Click Resume)
  - Running/Paused → Stopped (Click Stop)
  - Running → Complete (Max iterations reached)

#### Task 6: Testing Checklist

```
Pre-Phase 5A Testing:
[ ] GPU menu appears in Rendering menu
[ ] GPU controls panel displays correctly
[ ] Pause button is enabled before render
[ ] Resume button is disabled before pause
[ ] Stop button is always enabled
[ ] Status indicator updates correctly
[ ] No crashes on button clicks
[ ] Form layout adjusts properly
[ ] Existing CPU rendering still works
[ ] Can switch between GPU/CPU modes
```

## Integration Points

### With TGPUProgressiveRenderer
- GPU menu should enable/disable renderer
- Control buttons call renderer methods:
  - Pause() → pauses batch scheduling
  - Resume() → resumes from checkpoint
  - Stop() → stops and releases resources

### With TGPURenderingStateMachine
- State machine manages valid transitions
- GUI updates based on current state
- Prevents invalid button combinations

### With TGPUHistogramAccumulation
- Pause preserves accumulated histogram
- Resume continues accumulation
- Stop allows partial histogram display

### With Image Preview
- Progressive updates show during rendering
- Updates frequency: ~100ms (configurable)
- Quality metric shows during progress
- Final image ready after completion/stop

## Phase 4B Deliverables

After Days 3-4:
- [ ] GPU Rendering menu in Apophysis
- [ ] GPU control panel with buttons
- [ ] Pause/Resume/Stop fully functional (wireframe)
- [ ] State machine properly wired
- [ ] No compilation errors
- [ ] No crashes during testing
- [ ] Ready for Phase 5A: Flame conversion

## Commit Points

**End of Day 3:**
```
git add .
git commit -m "Phase 4B Day 3: GPU menu and control panel UI"
```

**End of Day 4:**
```
git add .
git commit -m "Phase 4B Day 4: GUI integration and state machine wiring complete"
```

## Success Metrics

✓ GPU controls appear in Apophysis GUI  
✓ Pause/Resume/Stop buttons functional  
✓ Status indicator shows correct state  
✓ No GPU-specific logic executed yet (Phase 5)  
✓ All existing CPU rendering works unchanged  
✓ Ready to wire flame data flow in Phase 5A

## Notes

- Phase 4B is GUI-only (no GPU computation yet)
- Phase 5A will handle flame file loading and conversion
- Phase 5B will implement the rendering loop
- Phase 5C will add quality metrics
- Do not implement GPU computation in Phase 4B

## If Blocked

If Phase 4A compilation fails on Windows:
- Check Delphi version (must be XE7+)
- Verify DirectX SDK installed
- Check dcc32.exe in Delphi bin directory
- Try manual compilation in Delphi IDE instead

If GUI won't update:
- Check event handlers connected to buttons
- Verify component properties set correctly
- Review Form Designer for layout issues
- Test on target Windows version

# Phase 5A: Flame Conversion Implementation

## Overview
Phase 5A (Day 5): Load Apophysis flame files and convert to GPU-compatible format.

**Prerequisite:** Phase 4B complete (GUI controls wired)  
**Goal:** Flame files loadable, GPU-compatible format ready  
**Expected Duration:** 1 day

## Phase 5A Tasks

### Task 1: Implement LoadFlameFromFile

**Location:** GPUApophysisAdapter.pas  
**Method:** TGPUApophysisAdapter.LoadFlameFromFile()

**Purpose:**
- Read .flame XML file
- Parse transforms, variations, colors
- Validate flame structure
- Handle errors gracefully

**Input:**
- Filename (string)
- Options: TLoadFlameOptions

**Output:**
- TApophysisFlameData (record with parsed data)

**Implementation Checklist:**
```
[ ] Parse XML file
[ ] Extract flame root element
[ ] Load transforms (affine matrix, weight, color index)
[ ] Load variations (variation index, parameter map)
[ ] Load final transform (optional)
[ ] Load color palette
[ ] Load size, quality, symmetry settings
[ ] Validate all data present
[ ] Handle missing/invalid elements
[ ] Return TApophysisFlameData
```

**Expected Code Pattern:**
```delphi
function TGPUApophysisAdapter.LoadFlameFromFile(
  const AFilename: string;
  Options: TLoadFlameOptions): TApophysisFlameData;
var
  XMLDoc: TXMLDocument;
  FlameNode: IXMLNode;
begin
  Result := Default(TApophysisFlameData);

  if not FileExists(AFilename) then
    raise EFlameLoadError.Create('Flame file not found: ' + AFilename);

  try
    XMLDoc := TXMLDocument.Create(nil);
    XMLDoc.LoadFromFile(AFilename);
    
    FlameNode := XMLDoc.DocumentElement.ChildNodes.FindNode('flame');
    if FlameNode = nil then
      raise EFlameLoadError.Create('Invalid flame file: no flame element');

    // Parse transforms
    Result.TransformCount := ParseTransforms(FlameNode, Result.Transforms);
    
    // Parse variations
    Result.VariationCount := ParseVariations(FlameNode, Result.Variations);
    
    // Parse colors
    ParseColorPalette(FlameNode, Result.ColorPalette);
    
    // Parse rendering parameters
    ParseRenderingParams(FlameNode, Result.RenderingParams);
    
  finally
    XMLDoc.Free;
  end;
end;
```

### Task 2: Implement ConvertToGPUFormat

**Location:** GPUApophysisAdapter.pas  
**Method:** TGPUApophysisAdapter.ConvertToGPUFormat()

**Purpose:**
- Convert Apophysis flame data to GPU-compatible format
- Normalize coordinates
- Prepare GPU buffers
- Validate GPU compatibility

**Input:**
- TApophysisFlameData (from LoadFlameFromFile)
- Target resolution (width × height)

**Output:**
- TGPUFlameData (GPU-compatible structure)

**Implementation Checklist:**
```
[ ] Check variation compatibility
[ ] Create transform buffer (GPU format)
[ ] Create variation parameter buffer
[ ] Create color palette buffer (GPU format)
[ ] Create final transform buffer
[ ] Normalize coordinates to [0, 1]
[ ] Convert weights to probabilities
[ ] Create lookup tables (variation index → shader code)
[ ] Validate no unsupported variations
[ ] Return TGPUFlameData
```

**GPU Buffer Formats:**
```delphi
// Transform buffer: 4x3 matrix + weight + color index
TGPUTransform = packed record
  Matrix: array [0..3, 0..2] of Single;  // 4x3 affine matrix
  Weight: Single;                         // Transform weight
  ColorIndex: Integer;                    // Index into color palette
  Pad1, Pad2: Integer;                    // Padding for alignment
end;

// Variation buffer: Variation ID + 8 parameters
TGPUVariation = packed record
  VariationID: Integer;                   // Variation enum value
  Params: array [0..7] of Single;         // Up to 8 parameters
end;

// GPU Flame Data: Combined structure
TGPUFlameData = record
  TransformCount: Integer;
  Transforms: array of TGPUTransform;
  
  VariationCount: Integer;
  Variations: array of TGPUVariation;
  
  ColorPalette: array of TColorValue;     // 256 colors
  
  FinalTransform: TGPUTransform;          // Optional final transform
  HasFinalTransform: Boolean;
  
  Symmetry: Integer;                      // Symmetry count
  RenderingParams: TRenderingParameters;  // Quality, gamma, vibrancy, etc.
end;
```

**Expected Code Pattern:**
```delphi
function TGPUApophysisAdapter.ConvertToGPUFormat(
  const FlameData: TApophysisFlameData;
  TargetWidth, TargetHeight: Integer): TGPUFlameData;
begin
  Result := Default(TGPUFlameData);

  // Validate compatibility
  if not IsFlameCompatible(FlameData) then
    raise EGPUCompatibilityError.Create('Flame contains unsupported variations');

  // Convert transforms
  Result.TransformCount := FlameData.TransformCount;
  ConvertTransforms(FlameData.Transforms, Result.Transforms);

  // Convert variations
  Result.VariationCount := FlameData.VariationCount;
  ConvertVariations(FlameData.Variations, Result.Variations);

  // Convert color palette
  ConvertColorPalette(FlameData.ColorPalette, Result.ColorPalette);

  // Set rendering params
  Result.RenderingParams := FlameData.RenderingParams;
  Result.Symmetry := FlameData.Symmetry;

  Result.HasFinalTransform := FlameData.HasFinalTransform;
  if Result.HasFinalTransform then
    ConvertTransform(FlameData.FinalTransform, Result.FinalTransform);
end;
```

### Task 3: Implement Compatibility Checker

**Location:** GPUApophysisAdapter.pas  
**Method:** TGPUApophysisAdapter.IsFlameCompatible()

**Purpose:**
- Verify all variations are supported on GPU
- Check for unsupported parameters
- Build compatibility matrix

**Output:**
- Boolean: True if fully GPU-compatible
- TCompatibilityReport: Details on supported/unsupported features

**Compatibility Matrix:**
```
Variation              | GPU Support | Fallback
======================|=============|==========
Linear               | Full        | N/A
Sinusoidal           | Full        | N/A
Spherical            | Full        | N/A
Swirl                | Full        | N/A
Horseshoe            | Full        | N/A
Polar                | Full        | N/A
Handkerchief         | Full        | N/A
Heart                | Full        | N/A
... (standard vars)  | Full        | N/A
Custom (future)      | Partial     | CPU
```

**Expected Code:**
```delphi
function TGPUApophysisAdapter.IsFlameCompatible(
  const FlameData: TApophysisFlameData): Boolean;
var
  i: Integer;
  VariationID: Integer;
begin
  Result := True;

  for i := 0 to FlameData.VariationCount - 1 do
  begin
    VariationID := FlameData.Variations[i].VariationID;
    if not IsVariationSupported(VariationID) then
    begin
      Result := False;
      Exit;
    end;
  end;
end;
```

### Task 4: Create GPU Buffer Management

**Location:** GPUIntegration.pas or new GPUBufferManager.pas  
**Purpose:**
- Allocate GPU memory for flame data
- Upload to GPU
- Manage lifetime

**Methods:**
- AllocateFlameBuffers(FlameData)
- UploadFlameToGPU(GPUFlameData)
- ReleaseFlameBuffers()

## Phase 5A Testing

### Test Cases
```
Test 1: Load Simple Flame
  - Load julia.flame
  - Verify transform count
  - Verify variation count
  - Verify color palette loaded

Test 2: Convert to GPU Format
  - Convert julia.flame data
  - Verify GPU buffer structure
  - Verify coordinate normalization

Test 3: Compatibility Check
  - Load test flames
  - Verify supported variations detected
  - Verify unsupported variations handled

Test 4: Error Handling
  - Load non-existent file
  - Load corrupted XML
  - Load unsupported variations
  - Verify error messages
```

## Phase 5A Deliverables

After Day 5:
- [ ] LoadFlameFromFile() implemented
- [ ] ConvertToGPUFormat() implemented
- [ ] IsFlameCompatible() implemented
- [ ] GPU buffer allocation ready
- [ ] All tests PASS
- [ ] Ready for Phase 5B: Rendering loop

## Commit Point

```
git add .
git commit -m "Phase 5A: Flame conversion - Load, convert, and validate GPU compatibility"
```

## Success Metrics

✓ Flame files load without errors  
✓ Flame data converts to GPU format  
✓ Compatibility checks work  
✓ GPU buffers allocate correctly  
✓ Error handling prevents crashes  
✓ Ready for progressive rendering in Phase 5B

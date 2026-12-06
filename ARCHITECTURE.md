# Apophysis 7X – Progressive GPU Rendering - Architecture

**Version:** 0.1.0  
**Last Updated:** 2026-12-06  
**Status:** Proposal (Subject to Phase 0 Validation)

---

## 1. Architecture Overview

Apophysis 7X GPU rendering introduces a parallel GPU computation backend while preserving the original CPU renderer. The architecture follows a **renderer abstraction** pattern where:

- **TBaseRenderer** (abstract) defines the rendering interface
- **TCPURenderer** (existing) provides CPU-based rendering
- **TGPURenderer** (new) provides DirectCompute-based GPU rendering
- **TImageMaker** converts accumulated histogram to displayable image

The GPU renderer operates on the same mathematical principles as the CPU renderer:

1. **Iteration:** Generate random points, apply weighted transformations, record histogram
2. **Accumulation:** Accumulate color and density in histogram buckets
3. **Filtering:** Apply density estimation and color mapping
4. **Display:** Generate preview image from accumulated histogram

---

## 2. High-Level Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                      Main Application                        │
│  (UI, Flame Loading, Rendering Control)                     │
└───────────────────┬─────────────────────────────────────────┘
                    │
         ┌──────────┴──────────┐
         │                     │
    ┌────▼──────┐      ┌──────▼─────┐
    │  TCPURenderer  │  │TGPURenderer │
    ├────────────┤  ├─────────────┤
    │ Iteration  │  │GPU Dispatch │
    │ Bucket     │  │GPU Buffers  │
    │ Accumulate │  │Direct3D 11  │
    └────┬───────┘  └──────┬──────┘
         │                 │
         └────────┬────────┘
                  │
         ┌────────▼─────────┐
         │  TImageMaker     │
         ├──────────────────┤
         │ Histogram→Image  │
         │ Color Mapping    │
         │ Filtering (DE)   │
         └────────┬─────────┘
                  │
         ┌────────▼─────────┐
         │   Preview/Output │
         │   (Bitmap/PNG)   │
         └──────────────────┘
```

---

## 3. Rendering Pipeline

### 3.1 CPU Rendering Pipeline (Existing)

```
1. Initialize Rendering
   ├─ Load Flame (transformations, variations, colors)
   ├─ Setup camera (bounds, rotation, oversample)
   ├─ Allocate histogram buckets
   └─ Create thread pool

2. Render Iteration (Multi-threaded via BucketFillerThread)
   ├─ Select random transform (by weight)
   ├─ Apply pre-transform (affine matrix)
   ├─ Apply variation (40+ variation types)
   ├─ Apply post-transform (affine matrix)
   ├─ Apply final transform
   ├─ Map (x,y) to bucket coordinates
   ├─ Sample and interpolate color from gradient
   ├─ Atomically accumulate to histogram bucket
   └─ Repeat N million times

3. Finalize Rendering
   ├─ Wait for all threads to complete
   ├─ Normalize histogram (divide by max/density)
   ├─ Apply gamma and vibrancy
   └─ Generate output image

4. Display Preview
   ├─ Create filtered preview from histogram
   ├─ Apply density estimation
   ├─ Map to 24-bit color
   └─ Display in UI
```

### 3.2 GPU Rendering Pipeline (New)

```
1. Initialize GPU Resources
   ├─ Create Direct3D 11 device and context
   ├─ Allocate GPU histogram buffer (histogram texture/UAV)
   ├─ Allocate constant buffer (camera, transform params)
   ├─ Upload transform data to GPU
   ├─ Upload color gradient to GPU texture
   └─ Compile compute shaders

2. Render Batch (Progressive, repeat until done)
   ├─ Set batch size (e.g., 50M iterations)
   ├─ Update random seed in constant buffer
   ├─ Dispatch compute kernel (N threads × M groups)
   │  Each GPU thread:
   │  ├─ Select random transform
   │  ├─ Apply pre-transform (SSE/SIMD on GPU)
   │  ├─ Apply variation (GPU computation)
   │  ├─ Apply post-transform
   │  ├─ Apply final transform
   │  ├─ Map (x,y) to bucket
   │  ├─ Atomic add to histogram
   │  └─ Repeat M times per thread
   ├─ GPU device.Wait() for batch completion
   └─ Barrier: Ensure histogram updated

3. Progressive Update (After each batch)
   ├─ Read histogram from GPU (DMA transfer)
   ├─ Update CPU copy
   ├─ Regenerate preview image
   ├─ Display updated preview
   └─ Check for Pause/Resume/Stop signals

4. Finalize Rendering (After all batches)
   ├─ Final read of histogram from GPU
   ├─ Release GPU resources
   ├─ Normalize and apply gamma/vibrancy
   └─ Generate final output image
```

---

## 4. Data Structures

### 4.1 Histogram Bucket (CPU)

```pascal
TBucket = Record
  Red:   Double;    // Accumulated red component
  Green: Double;    // Accumulated green component
  Blue:  Double;    // Accumulated blue component
  Count: Double;    // Sample count per bucket
end;
```

### 4.2 Histogram Bucket (GPU)

GPU uses fixed-point integer accumulation for atomic operations:

```hlsl
struct Bucket {
  uint red;        // Fixed-point: color * scale
  uint green;      // Fixed-point: color * scale
  uint blue;       // Fixed-point: color * scale
  uint count;      // Sample count
};

// Accumulation scale factor (configurable)
// Example: 65536 = 16-bit color × 16-bit count
// Max accumulation per bucket: 65536 samples
#define ACCUM_SCALE 65536u

// Atomic accumulation in shader:
InterlockedAdd(buckets[idx].red, uint(color.r * ACCUM_SCALE));
```

### 4.3 Flame Structure (Simplified)

```pascal
TXForm = Record           // Transform (CPU side)
  c: array[0..5] of double;     // Pre-affine coefficients
  p: array[0..5] of double;     // Post-affine coefficients
  density: double;              // Opacity
  color: double;                // Primary color index
  color2: double;               // Secondary color index
  variation_weights: TVariationWeights;  // Per-variation weight
end;

TFlame = Record
  transforms: array of TXForm;  // Array of transforms
  final_xform: TXForm;          // Final transform
  xform_weights: array of double; // Transform selection probabilities
  palette: TColorGradient;      // 256-entry color gradient
end;
```

---

## 5. GPU Backend – DirectCompute

### 5.1 Technology Selection

**Chosen:** DirectCompute (Direct3D 11 Compute Shaders)

**Rationale:**
- Requires only DirectX 11 (Windows Vista+, available on 95%+ Windows systems)
- Supported on all consumer/professional GPUs (NVIDIA, AMD, Intel)
- Delphi can invoke DirectX COM interfaces
- No additional runtime dependencies

**Hardware Requirements:**
- GPU supporting DirectX 11 (Compute Capability 5.0+ on NVIDIA, GCN Gen 2+ on AMD)
- VRAM: Minimum 512MB, recommended 2GB+
- Driver: Current (released within 2 years)

**Fallback:** If DirectCompute unavailable, automatically use CPU renderer.

### 5.2 GPU Resource Management

```pascal
type
  TGPUDevice = class
  private
    FDevice: ID3D11Device;              // Direct3D device
    FContext: ID3D11DeviceContext;      // Device context
    FHistogramBuffer: ID3D11Buffer;     // GPU histogram UAV
    FConstantBuffer: ID3D11Buffer;      // Camera/transform params
    FTransformBuffer: ID3D11Buffer;     // Transform data
    FColorMapTexture: ID3D11Texture1D;  // Gradient texture
    FComputeShader: ID3D11ComputeShader; // Iteration kernel
  public
    constructor Create;
    destructor Destroy; override;
    
    function IsAvailable: Boolean;
    procedure Initialize;
    procedure DispatchBatch(iterations: uint64);
    procedure ReadHistogram(var Buckets: TBucketArray);
    procedure Cleanup;
  end;
```

---

## 6. Compute Shader Design (IterationKernel.hlsl)

### 6.1 Shader Structure

```hlsl
// Constant buffer updated per render
cbuffer RenderParams : register(b0)
{
  float camX0, camY0, camW, camH;      // Camera bounds
  float bws, bhs;                       // Bucket scales
  float cosa, sina;                     // Rotation
  uint num_transforms;
  uint num_buckets;
  uint iterations_per_thread;
  uint random_seed;
};

// Transform lookup (read-only)
StructuredBuffer<Transform> transforms : register(t0);

// Color gradient (read-only)
Texture1D<float4> colormap : register(t1);

// Histogram output
RWStructuredBuffer<Bucket> buckets : register(u0);

// Main compute kernel
[numthreads(256, 1, 1)]  // 256 threads per group
void main(uint3 id : SV_DispatchThreadID)
{
  uint thread_id = id.x;
  uint seed = random_seed ^ thread_id;
  
  float x = random_float(&seed);  // Initial point
  float y = random_float(&seed);
  float color = random_float(&seed);
  
  // Warm-up: discard first 20 iterations (remove transient)
  for (uint i = 0; i < 20; i++)
  {
    uint t = select_transform(seed, num_transforms);
    apply_transform(x, y, transforms[t]);
    seed = hash_seed(seed);
  }
  
  // Main iteration
  for (uint i = 0; i < iterations_per_thread; i++)
  {
    uint t = select_transform(seed, num_transforms);
    color = mix_color(color, transforms[t].color);
    apply_transform(x, y, transforms[t]);
    apply_variations(x, y, transforms[t]);  // All 60+ variations
    seed = hash_seed(seed);
    
    // Map to bucket and accumulate
    uint bx = (uint)((x - camX0) / bws * cosa - (y - camY0) / bhs * sina);
    uint by = (uint)((x - camX0) / bws * sina + (y - camY0) / bhs * cosa);
    
    if (bx < buckets_width && by < buckets_height)
    {
      uint idx = by * buckets_width + bx;
      float4 color_val = sample_color(colormap, color);
      
      InterlockedAdd(buckets[idx].red,   (uint)(color_val.r * ACCUM_SCALE));
      InterlockedAdd(buckets[idx].green, (uint)(color_val.g * ACCUM_SCALE));
      InterlockedAdd(buckets[idx].blue,  (uint)(color_val.b * ACCUM_SCALE));
      InterlockedAdd(buckets[idx].count, 1u);
    }
  }
}
```

---

## 7. Rendering Controls Architecture

### 7.1 Control State Machine

```
┌─────────┐
│  IDLE   │
└────┬────┘
     │ StartRender()
     ▼
┌──────────┐
│ RUNNING  │ ◄─────┐
└────┬─────┘       │
     │ Pause()     │ Resume()
     ▼             │
┌──────────┐       │
│ PAUSED   ├───────┘
└────┬─────┘
     │ Stop() or RenderComplete()
     ▼
┌──────────┐
│ STOPPED  │
└──────────┘
```

### 7.2 State Preservation

When **PAUSED**:
- GPU histogram buffer preserved on GPU
- Random state (seed) saved
- Iteration count saved
- Current accumulation NOT transferred to CPU (expensive)

When **RESUME**:
- Continue from saved random seed
- GPU histogram buffer remains in GPU memory
- No data loss

When **STOP**:
- Current histogram transferred to CPU
- GPU resources released
- Partial image available for export

---

## 8. Progressive Rendering Implementation

### 8.1 Batch Strategy

```pascal
procedure TGPURenderer.RenderProgressive;
var
  batch_size: uint64 = 50_000_000;  // 50M iterations per batch
  total_iterations: uint64 = 1_000_000_000; // Target
  completed: uint64 = 0;
  batch_count: integer = 0;
begin
  while (completed < total_iterations) and (not FPaused) and (not FStopped) do
  begin
    // Dispatch batch
    FGPUDevice.DispatchBatch(batch_size);
    completed += batch_size;
    Inc(batch_count);
    
    // Transfer preview (every 500M iterations or every 5 batches)
    if (completed mod 500_000_000 = 0) or (batch_count >= 5) then
    begin
      TransferAndUpdatePreview;
      batch_count := 0;
    end;
    
    // Check control signals
    if FPaused then
      WaitForResume;
    
    if FStopped then
      Break;
    
    // Report progress
    if Assigned(FOnProgress) then
      FOnProgress(completed / total_iterations);
  end;
  
  // Final transfer and cleanup
  FinalizeRender;
end;
```

### 8.2 Preview Update Frequency

- **Minimum:** Update every 500M iterations (keeps UI responsive)
- **Maximum:** Update every 5 batches (balances GPU/CPU overhead)
- **Target:** 1-2 FPS preview updates during rendering

---

## 9. Quality Assurance

### 9.1 Validation Strategy

1. **Numerical Validation:**
   - CPU vs. GPU bucket values compared
   - Relative error tracked (<1% acceptable)
   - Statistical distribution analysis

2. **Visual Validation:**
   - Side-by-side comparison of CPU/GPU output
   - Regression test suite (15+ flame files)
   - Artifact detection (streaks, missing regions, color shifts)

3. **Performance Validation:**
   - Throughput: iterations/second
   - Memory: GPU VRAM, transfer bandwidth
   - Responsiveness: UI frame rate during render

### 9.2 Compatibility Matrix

For each of 60+ variations:
- [x] Supported on GPU with accurate computation
- [◐] Partially supported (acceptable approximation)
- [ ] Not supported (use CPU fallback)

---

## 10. Error Handling

### 10.1 GPU Initialization Failures

```pascal
try
  FGPUDevice.Initialize;
  FGPUAvailable := True;
except
  on E: EDirectXException do
  begin
    Log('GPU unavailable: ' + E.Message);
    FGPUAvailable := False;
    // Fallback to CPU renderer
    UseCPURenderer;
  end;
end;
```

### 10.2 GPU Memory Allocation Failures

```pascal
try
  FGPUDevice.AllocateHistogramBuffer(histogram_size);
except
  on E: EOutOfGPUMemory do
  begin
    Log('GPU out of memory, reducing batch size');
    FBatchSize := FBatchSize div 2;
    Retry;
  end;
end;
```

### 10.3 Shader Compilation Failures

```pascal
procedure CompileShader(const ShaderSource: string);
begin
  try
    FCompiledShader := FDevice.CompileShader(ShaderSource, 'main', 'cs_5_0');
  except
    on E: EShaderCompileError do
    begin
      Log('Shader compilation failed: ' + E.Message);
      Log('Source: ' + ShaderSource);
      raise EGPURenderingFailed.Create('GPU rendering unavailable');
    end;
  end;
end;
```

---

## 11. File Structure

### New Files to Create

```
src/
├── Rendering/
│   ├── RenderingCommon.pas      (modified: add GPU abstractions)
│   ├── RenderingInterface.pas    (modified: add control methods)
│   ├── RenderingImplementation.pas (unchanged)
│   ├── BucketFillerThread.pas    (unchanged, CPU fallback)
│   ├── RenderThread.pas          (unchanged)
│   ├── ImageMaker.pas            (unchanged)
│   │
│   ├── GPURenderer.pas           (NEW: GPU rendering implementation)
│   ├── GPUDevice.pas             (NEW: DirectX device management)
│   ├── GPUShaders.pas            (NEW: shader compilation/caching)
│   ├── GPUBuffers.pas            (NEW: GPU memory management)
│   │
│   └── GPU/
│       ├── IterationKernel.hlsl  (NEW: main compute shader)
│       └── Variations.hlsl       (NEW: variation implementations)
│
├── Global.pas                    (modified: add GPU config options)
└── ...
```

---

## 12. Configuration & Toggles

### 12.1 GPU Enable/Disable

```pascal
// Global configuration
GPURenderingEnabled: Boolean = True;  // User can disable
FallbackOnGPUError: Boolean = True;   // Auto-fallback to CPU
MaxGPUMemory: Int64 = 2_000_000_000;  // 2GB default
BatchSize: Int64 = 50_000_000;        // 50M iterations
PreviewUpdateInterval: Int64 = 500_000_000; // Every 500M
```

### 12.2 Runtime Selection

```pascal
procedure InitializeRenderer(var Renderer: TBaseRenderer);
begin
  if GPURenderingEnabled and FGPUDevice.IsAvailable then
    Renderer := TGPURenderer.Create(FGPUDevice)
  else
    Renderer := TCPURenderer.Create;
end;
```

---

## 13. Known Limitations

1. **Precision:** GPU uses fixed-point integer atomics (acceptable for most uses)
2. **Variations:** Initial release supports ~40-50 of 60+ variations
3. **Resolution:** Maximum texture resolution limited by GPU (typically 16K×16K)
4. **Memory:** GPU memory constraints may limit histogram size
5. **Driver:** Requires up-to-date GPU drivers

---

## 14. Future Enhancements

- **Phase 2 (v0.6):** Extended variation support (all 60+ variations)
- **Phase 3 (v0.7):** GPU-accelerated image filtering and preview generation
- **Phase 4 (v1.0):** Multi-GPU support, real-time parameter adjustment
- **Phase 5 (v1.1):** WebGPU backend for cross-platform support

---

## 15. References

- **Apophysis 7X:** Original source code and architecture
- **DirectX 11 Compute Shaders:** Microsoft documentation
- **Fractal Flame Algorithm:** Original papers by Draves/Reckase
- **GPU Atomic Operations:** DirectX optimization guides

---

**Document Owner:** @saurabhgayali  
**Last Modified:** 2026-12-06  
**Next Review:** After Phase 0 Completion

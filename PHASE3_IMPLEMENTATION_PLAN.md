# Apophysis 7X GPU Rendering – Phase 3 Implementation Plan

## Phase Overview

**Phase 3: DirectX Integration**  
**Status:** IN PROGRESS  
**Objective:** Implement DirectX 11 GPU compute initialization and histogram accumulation  
**Estimated Duration:** 4-6 days  
**Deliverable:** Working GPU iteration with DirectX 11 backend

---

## Technical Architecture

### DirectX 11 Compute Pipeline

```
┌────────────────────────────────────────────────────────────────┐
│                     GPU Rendering Pipeline                     │
├────────────────────────────────────────────────────────────────┤
│                                                                  │
│  1. Device Initialization                                       │
│     ├─ D3D11CreateDevice (feature level 11_0)                   │
│     ├─ Create ID3D11Device                                      │
│     └─ Create ID3D11DeviceContext                               │
│                                                                  │
│  2. Shader Compilation                                          │
│     ├─ Load IterationKernel.hlsl from disk                      │
│     ├─ D3DCompile (target: cs_5_0)                              │
│     ├─ ID3D11CreateComputeShader                                │
│     └─ Cache compiled bytecode                                  │
│                                                                  │
│  3. Buffer Allocation                                           │
│     ├─ Histogram UAV (RWStructuredBuffer<uint4>)                │
│     ├─ Transform SRV (StructuredBuffer<Transform>)              │
│     ├─ Constant Buffer (PerRender params)                       │
│     ├─ Gradient SRV (Texture1D)                                 │
│     └─ Staging buffer (for read-back)                           │
│                                                                  │
│  4. Batch Dispatch                                              │
│     ├─ Update constant buffer                                   │
│     ├─ Bind resources (UAV, SRV, constant buffer)               │
│     ├─ Dispatch((batchSize + 255) / 256, 1, 1)                  │
│     ├─ Flush device context                                     │
│     └─ Wait for GPU completion                                  │
│                                                                  │
│  5. Histogram Read-Back                                         │
│     ├─ Copy GPU buffer to staging buffer                        │
│     ├─ Map staging buffer to CPU memory                         │
│     ├─ Copy to output histogram array                           │
│     └─ Unmap staging buffer                                     │
│                                                                  │
└────────────────────────────────────────────────────────────────┘
```

---

## Implementation Tasks

### Task 1: DirectX Headers and COM Interfaces

**File:** `src/Rendering/GPUDevice.pas`  
**Complexity:** Medium  
**Prerequisite:** Windows DirectX SDK or header files

**What to do:**

1. Import DirectX COM interfaces:
   ```pascal
   uses
     Windows, Classes, SysUtils, Math, GPUBuffers, GPUShaders;
   
   // DirectX interfaces (define or import from d3d11.pas)
   type
     // ID3D11Device: GPU device creation and resource management
     // ID3D11DeviceContext: Command submission and resource binding
     // ID3D11ComputeShader: Compiled compute shader
     // ID3D11Buffer: GPU buffer (histogram, transforms, constant, staging)
     // ID3D11UnorderedAccessView (UAV): Write access to histogram
     // ID3D11ShaderResourceView (SRV): Read access to transforms, gradient
   ```

2. Add private fields to TGPUDevice:
   ```pascal
   private
     FDevice: ID3D11Device;
     FContext: ID3D11DeviceContext;
     FComputeShader: ID3D11ComputeShader;
     FHistogramUAV: ID3D11UnorderedAccessView;
     FTransformSRV: ID3D11ShaderResourceView;
     FConstantBufferGPU: ID3D11Buffer;
     FGradientTexture: ID3D11Texture1D;
     FGradientSRV: ID3D11ShaderResourceView;
     FStagingBuffer: ID3D11Buffer;
   ```

3. Implement initialization in `Initialize()`:
   ```pascal
   function TGPUDevice.Initialize: boolean;
   var
     Device: ID3D11Device;
     Context: ID3D11DeviceContext;
     HResult: HRESULT;
   begin
     // D3D11CreateDevice(...)
     // Set FDevice, FContext
     // Load and compile shader
     // Create all GPU buffers
     Result := True;
   end;
   ```

**Completion Criteria:**
- [ ] DirectX headers imported
- [ ] COM interfaces defined (or imported)
- [ ] Device and context successfully created
- [ ] No compilation errors

---

### Task 2: Shader Compilation Implementation

**File:** `src/Rendering/GPUShaders.pas`  
**Complexity:** Medium  
**Prerequisite:** d3dcompile.lib available, D3DCompile function accessible

**What to do:**

1. Implement D3DCompile wrapper:
   ```pascal
   function D3DCompile(
     SrcData: Pointer;
     SrcDataSize: SIZE_T;
     FileName: PChar;
     Defines: Pointer;
     Includes: Pointer;
     EntryPoint: PChar;
     Target: PChar;
     Flags1: UINT;
     Flags2: UINT;
     out Code: ID3DBlob;
     out ErrorMsgs: ID3DBlob
   ): HRESULT; external 'd3dcompile.dll';
   ```

2. Implement `TGPUShader.CompileFromSource()`:
   ```pascal
   function TGPUShader.CompileFromSource(...): boolean;
   var
     CompileBlob, ErrorBlob: ID3DBlob;
     HResult: HRESULT;
   begin
     HResult := D3DCompile(
       PChar(Source), Length(Source), 'IterationKernel.hlsl',
       nil, nil, PChar(EntryPoint), PChar(ShaderModel),
       0, 0, CompileBlob, ErrorBlob);
     
     if Failed(HResult) then
     begin
       FLastError := ErrorBlob.GetBufferPointer();
       Result := False;
     end
     else
     begin
       FCompiledSize := CompileBlob.GetBufferSize();
       GetMem(FCompiledCode, FCompiledSize);
       Move(CompileBlob.GetBufferPointer()^, FCompiledCode^, FCompiledSize);
       Result := True;
     end;
   end;
   ```

3. Update `TGPUDevice.Initialize()` to compile shader:
   ```pascal
   var Shader: TGPUShader;
   begin
     Shader := TGPUShader.Create;
     if Shader.CompileFromFile('IterationKernel.hlsl', 'CSMain', 'cs_5_0') then
     begin
       // Create compute shader from compiled code
       FDevice.CreateComputeShader(Shader.CompiledCode, 
                                 Shader.CompiledSize, nil, 
                                 @FComputeShader);
     end;
   end;
   ```

**Completion Criteria:**
- [ ] D3DCompile wrapper implemented
- [ ] Shader compilation succeeds for IterationKernel.hlsl
- [ ] Compiled bytecode used to create ID3D11ComputeShader
- [ ] Error messages captured on compilation failure

---

### Task 3: GPU Buffer Allocation

**File:** `src/Rendering/GPUDevice.pas`  
**Complexity:** Medium-High  
**Prerequisite:** Task 1 (DirectX headers)

**What to do:**

1. **Histogram Buffer (RWStructuredBuffer)**:
   ```pascal
   procedure TGPUDevice.AllocateHistogramBuffer(bucketCount: int64);
   var
     Desc: D3D11_BUFFER_DESC;
     SRVDesc: D3D11_SHADER_RESOURCE_VIEW_DESC;
     UAVDesc: D3D11_UNORDERED_ACCESS_VIEW_DESC;
   begin
     // Create D3D11_BUFFER_DESC for RWStructuredBuffer
     Desc.ByteWidth := bucketCount * sizeof(TGPUBucket);
     Desc.Usage := D3D11_USAGE_DEFAULT;
     Desc.BindFlags := D3D11_BIND_UNORDERED_ACCESS or D3D11_BIND_SHADER_RESOURCE;
     Desc.CPUAccessFlags := 0;
     Desc.MiscFlags := D3D11_RESOURCE_MISC_BUFFER_STRUCTURED;
     Desc.StructureByteStride := sizeof(TGPUBucket);
     
     // Create buffer
     FDevice.CreateBuffer(@Desc, nil, @FHistogramBuffer);
     
     // Create UAV for atomic operations
     UAVDesc.Format := DXGI_FORMAT_UNKNOWN;
     UAVDesc.ViewDimension := D3D11_UAV_DIMENSION_BUFFER;
     UAVDesc.Buffer.FirstElement := 0;
     UAVDesc.Buffer.NumElements := bucketCount;
     
     FDevice.CreateUnorderedAccessView(FHistogramBuffer, 
                                     @UAVDesc, @FHistogramUAV);
   end;
   ```

2. **Transform Buffer (StructuredBuffer)**:
   ```pascal
   procedure TGPUDevice.UploadTransforms(const transforms: TGPUTransformArray);
   var
     Desc: D3D11_BUFFER_DESC;
     Data: D3D11_SUBRESOURCE_DATA;
     SRVDesc: D3D11_SHADER_RESOURCE_VIEW_DESC;
   begin
     Desc.ByteWidth := Length(transforms) * sizeof(TGPUTransform);
     Desc.Usage := D3D11_USAGE_DEFAULT;
     Desc.BindFlags := D3D11_BIND_SHADER_RESOURCE;
     Desc.StructureByteStride := sizeof(TGPUTransform);
     Desc.MiscFlags := D3D11_RESOURCE_MISC_BUFFER_STRUCTURED;
     
     Data.pSysMem := @transforms[0];
     
     FDevice.CreateBuffer(@Desc, @Data, @FTransformBuffer);
     
     // Create SRV for shader access
     SRVDesc.Format := DXGI_FORMAT_UNKNOWN;
     SRVDesc.ViewDimension := D3D11_SRV_DIMENSION_BUFFER;
     SRVDesc.Buffer.FirstElement := 0;
     SRVDesc.Buffer.NumElements := Length(transforms);
     
     FDevice.CreateShaderResourceView(FTransformBuffer, 
                                     @SRVDesc, @FTransformSRV);
   end;
   ```

3. **Constant Buffer**:
   ```pascal
   // In AllocateHistogramBuffer or separate method
   procedure CreateConstantBuffer;
   var Desc: D3D11_BUFFER_DESC;
   begin
     Desc.ByteWidth := 256;  // TGPURenderParams + padding (16-byte aligned)
     Desc.Usage := D3D11_USAGE_DYNAMIC;
     Desc.BindFlags := D3D11_BIND_CONSTANT_BUFFER;
     Desc.CPUAccessFlags := D3D11_CPU_ACCESS_WRITE;
     
     FDevice.CreateBuffer(@Desc, nil, @FConstantBufferGPU);
   end;
   ```

4. **Gradient Texture (1D Texture)**:
   ```pascal
   procedure TGPUDevice.UploadColorGradient(const gradient: array of TRGBTriple);
   var
     Desc: D3D11_TEXTURE1D_DESC;
     Data: D3D11_SUBRESOURCE_DATA;
     SRVDesc: D3D11_SHADER_RESOURCE_VIEW_DESC;
     Tex: ID3D11Texture1D;
   begin
     // Convert gradient to float32 RGBA
     // Allocate temp buffer and copy
     
     Desc.Width := 256;
     Desc.MipLevels := 1;
     Desc.ArraySize := 1;
     Desc.Format := DXGI_FORMAT_R32G32B32A32_FLOAT;
     Desc.Usage := D3D11_USAGE_IMMUTABLE;
     Desc.BindFlags := D3D11_BIND_SHADER_RESOURCE;
     
     Data.pSysMem := ConvertedGradientData;
     
     FDevice.CreateTexture1D(@Desc, @Data, @Tex);
     
     // Create SRV
     FDevice.CreateShaderResourceView(Tex, nil, @FGradientSRV);
   end;
   ```

5. **Staging Buffer (for read-back)**:
   ```pascal
   // In AllocateHistogramBuffer
   var StagingDesc: D3D11_BUFFER_DESC;
   begin
     StagingDesc := Desc;
     StagingDesc.Usage := D3D11_USAGE_STAGING;
     StagingDesc.BindFlags := 0;
     StagingDesc.CPUAccessFlags := D3D11_CPU_ACCESS_READ;
     
     FDevice.CreateBuffer(@StagingDesc, nil, @FStagingBuffer);
   end;
   ```

**Completion Criteria:**
- [ ] Histogram buffer successfully allocated as RWStructuredBuffer
- [ ] Transform buffer uploaded with SRV binding
- [ ] Constant buffer created with dynamic CPU update capability
- [ ] Gradient texture loaded from TRGBTriple array
- [ ] Staging buffer created for GPU-to-CPU transfers
- [ ] All UAVs/SRVs correctly bound

---

### Task 4: Batch Dispatch Implementation

**File:** `src/Rendering/GPUDevice.pas`  
**Complexity:** High  
**Prerequisite:** Tasks 1-3

**What to do:**

1. Implement `DispatchComputeKernel()`:
   ```pascal
   procedure TGPUDevice.DispatchComputeKernel(batchSize: int64; 
     const params: TGPURenderParams);
   var
     ThreadGroupCount: uint32;
     MappedCB: D3D11_MAPPED_SUBRESOURCE;
     HResult: HRESULT;
   begin
     // Update constant buffer
     HResult := FContext.Map(FConstantBufferGPU, 0, 
                            D3D11_MAP_WRITE_DISCARD, 0, @MappedCB);
     if Succeeded(HResult) then
     begin
       Move(params, MappedCB.pData^, SizeOf(TGPURenderParams));
       FContext.Unmap(FConstantBufferGPU, 0);
     end;
     
     // Bind resources
     FContext.CSSetShader(FComputeShader, nil, 0);
     FContext.CSSetConstantBuffers(0, 1, @FConstantBufferGPU);
     FContext.CSSetShaderResources(0, 1, @FTransformSRV);
     FContext.CSSetShaderResources(1, 1, @FGradientSRV);
     
     var UAV: ID3D11UnorderedAccessView := FHistogramUAV;
     FContext.CSSetUnorderedAccessViews(0, 1, @UAV, nil);
     
     // Calculate thread group count
     // Each thread group has 256 threads
     // So groups needed = (batchSize + 255) / 256
     ThreadGroupCount := uint32((batchSize + 255) div 256);
     
     // Dispatch
     FContext.Dispatch(ThreadGroupCount, 1, 1);
     
     // Flush to ensure GPU starts execution
     FContext.Flush;
   end;
   ```

2. Synchronization (wait for GPU):
   ```pascal
   procedure TGPUDevice.WaitForGPU;
   var
     Query: ID3D11Query;
     Desc: D3D11_QUERY_DESC;
     Data: uint64;
   begin
     // Create event query
     Desc.Query := D3D11_QUERY_EVENT;
     Desc.MiscFlags := 0;
     FDevice.CreateQuery(@Desc, @Query);
     
     // Queue query at end of GPU work
     FContext.End(Query);
     
     // Wait for result
     while S_FALSE = FContext.GetData(Query, @Data, 8, 0) do
       Sleep(1);
   end;
   ```

3. Alternative: Use D3D11_RESOURCE_MISC_SHARED for synchronization (simpler):
   ```pascal
   // Simply flush and do blocking read-back (simpler approach)
   FContext.Flush;
   // Proceed to read-back (which blocks on GPU completion)
   ```

**Completion Criteria:**
- [ ] Constant buffer successfully updated each dispatch
- [ ] All resources bound correctly (UAV, SRV, CB)
- [ ] Dispatch call computed with correct thread group count
- [ ] GPU synchronization works (event query or blocking read)
- [ ] No memory corruption or GPU lockups

---

### Task 5: Histogram Read-Back

**File:** `src/Rendering/GPUDevice.pas`  
**Complexity:** Medium  
**Prerequisite:** Task 4

**What to do:**

1. Implement `ReadHistogramBuffer()`:
   ```pascal
   procedure TGPUDevice.ReadHistogramBuffer(out buckets: TGPUBucketArray);
   var
     bucketCount: int64;
     MappedResource: D3D11_MAPPED_SUBRESOURCE;
     SrcPtr: Pointer;
   begin
     if FHistogramBuffer = nil then
     begin
       SetLength(buckets, 0);
       Exit;
     end;
     
     bucketCount := FHistogramBuffer.ElementCount;
     SetLength(buckets, bucketCount);
     
     // Copy GPU buffer to staging buffer
     FContext.CopyResource(FStagingBuffer, FHistogramBuffer);
     
     // Map staging buffer (blocks until GPU finishes)
     if Succeeded(FContext.Map(FStagingBuffer, 0, D3D11_MAP_READ, 
                              0, @MappedResource)) then
     begin
       try
         // Copy from mapped buffer to output array
         Move(MappedResource.pData^, buckets[0], 
              bucketCount * SizeOf(TGPUBucket));
       finally
         FContext.Unmap(FStagingBuffer, 0);
       end;
     end;
   end;
   ```

2. Validation:
   ```pascal
   // In TGPUDevice.ReadHistogramBuffer, after copy:
   var
     SampleBucket: TGPUBucket;
   begin
     if Length(buckets) > 0 then
     begin
       SampleBucket := buckets[0];
       // Verify data looks reasonable (not all zeros/max on first attempt)
       if (SampleBucket.Count = 0) and (SampleBucket.Red = 0) then
         FLastError := 'Warning: First histogram read returned zeros (GPU may not have run)'
       else
         FLastError := '';
     end;
   end;
   ```

**Completion Criteria:**
- [ ] Histogram buffer successfully copied to CPU
- [ ] No data corruption during transfer
- [ ] Read-back blocks correctly until GPU finishes
- [ ] Output array has correct size and data

---

### Task 6: Testing and Validation

**File:** `src/Rendering/GPU/GPUDeviceTests.pas`  
**Complexity:** Medium  
**Prerequisite:** Tasks 1-5

**What to do:**

1. Add GPU iteration tests:
   ```pascal
   class function TGPUDeviceTests.TestGPUIteration: boolean;
   var
     Device: TGPUDevice;
     Transforms: TGPUTransformArray;
     Params: TGPURenderParams;
     Buckets: TGPUBucketArray;
   begin
     Device := TGPUDevice.Create;
     try
       // Initialize GPU device
       if not Device.Initialize then
         Exit(False);
       
       // Setup simple test: single linear transform
       SetLength(Transforms, 1);
       FillChar(Transforms[0], SizeOf(TGPUTransform), 0);
       Transforms[0].density := 1.0;
       
       Device.AllocateHistogramBuffer(1024 * 1024);
       Device.UploadTransforms(Transforms);
       
       // Setup render params
       FillChar(Params, SizeOf(Params), 0);
       Params.camX0 := -2.0;
       Params.camY0 := -2.0;
       Params.camW := 4.0;
       Params.camH := 4.0;
       Params.num_buckets_x := 1024;
       Params.num_buckets_y := 1024;
       Params.num_transforms := 1;
       Params.iterations_per_thread := 1000;
       Params.accum_scale := GPU_ACCUM_SCALE;
       
       // Dispatch batch
       Device.DispatchComputeKernel(256 * 256, Params);
       
       // Read back
       Device.ReadHistogramBuffer(Buckets);
       
       // Verify: should have accumulated samples
       Result := (Length(Buckets) > 0) and (Buckets[0].Count > 0);
       
     finally
       Device.Free;
     end;
   end;
   ```

2. Add CPU vs GPU comparison:
   ```pascal
   class function TGPUDeviceTests.TestCPUVsGPU: boolean;
   var
     CPUBuckets, GPUBuckets: TGPUBucketArray;
     i: Integer;
     CPUSum, GPUSum: int64;
     Variance: Double;
   begin
     // Run CPU iteration (existing)
     CPUBuckets := RunCPUIteration;
     
     // Run GPU iteration
     GPUBuckets := RunGPUIteration;
     
     if Length(CPUBuckets) <> Length(GPUBuckets) then
       Exit(False);
     
     // Calculate total samples
     CPUSum := 0;
     GPUSum := 0;
     for i := 0 to High(CPUBuckets) do
     begin
       Inc(CPUSum, CPUBuckets[i].Count);
       Inc(GPUSum, GPUBuckets[i].Count);
     end;
     
     // Within 1% statistical variance
     Variance := Abs(CPUSum - GPUSum) / Max(CPUSum, GPUSum);
     Result := Variance < 0.01;
   end;
   ```

**Completion Criteria:**
- [ ] GPU iteration produces non-zero histogram
- [ ] GPU vs CPU results within 1% statistical variance
- [ ] All 20 Tier-1 variations tested
- [ ] No crashes or memory leaks during testing

---

## Blocking Issues and Solutions

### Issue 1: DirectX SDK Not Available

**Problem:** Windows DirectX SDK headers may not be installed on dev machine.

**Solution Options:**
1. Download Windows 10 SDK (includes d3d11.h, dxgi.h, d3dcompile.h)
2. Use pre-built DirectX headers from NuGet
3. Define COM interfaces manually in Delphi code (last resort)

**Action:** Verify DirectX headers available before Phase 3 start.

### Issue 2: d3dcompile.lib Not Found

**Problem:** D3DCompile linking may fail if library not in linker path.

**Solution Options:**
1. Add Windows SDK lib directory to Delphi linker paths
2. Load D3DCompile dynamically from d3dcompile.dll (runtime import)
3. Use pre-compiled HLSL bytecode (skip compilation)

**Recommended:** Option 2 (dynamic loading) is most portable.

### Issue 3: GPU Feature Level Negotiation

**Problem:** Some GPUs may not support compute shaders (cs_5_0).

**Solution:** In `Initialize()`, fallback gracefully:
```pascal
// Try cs_5_0
if not Succeeded(CompileShader('cs_5_0')) then
begin
  FLastError := 'cs_5_0 not supported, trying cs_4_0';
  if not Succeeded(CompileShader('cs_4_0')) then
  begin
    FDeviceAvailable := False;
    FLastError := 'GPU compute not supported on this device';
  end;
end;
```

---

## Success Criteria

**Phase 3 is COMPLETE when:**

1. ✓ DirectX device initialization succeeds
2. ✓ IterationKernel.hlsl compiles without errors
3. ✓ All GPU buffers allocated and bound
4. ✓ Dispatch and histogram read-back work
5. ✓ GPU iteration matches CPU (< 1% variance)
6. ✓ All 20 Tier-1 variations tested
7. ✓ No memory leaks or GPU crashes
8. ✓ Unit tests passing

---

## Estimated Timeline

| Task | Duration | Status |
|------|----------|--------|
| Task 1: DirectX Headers | 0.5 days | Pending |
| Task 2: Shader Compilation | 1 day | Pending |
| Task 3: Buffer Allocation | 1.5 days | Pending |
| Task 4: Batch Dispatch | 1 day | Pending |
| Task 5: Histogram Read-Back | 0.5 days | Pending |
| Task 6: Testing & Validation | 1 day | Pending |
| **Total Phase 3** | **5-6 days** | **IN PROGRESS** |

---

## Next Steps

1. Verify DirectX headers and SDK availability
2. Import or define DirectX COM interfaces
3. Begin Task 1 implementation
4. Test each component independently before integration
5. Create GPU iteration test fixture
6. Compare GPU output against CPU baseline

---

*Phase 3 Plan: 2026-12-06*  
*Status: Ready to implement*

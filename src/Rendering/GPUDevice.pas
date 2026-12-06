{
     Apophysis 7X GPU Device Management

     This program is free software; you can redistribute it and/or modify
     it under the terms of the GNU General Public License as published by
     the Free Software Foundation; either version 2 of the License, or
     (at your option) any later version.
}

unit GPUDevice;

interface

uses
  Windows, Classes, SysUtils, Math, GPUBuffers;

type
  // GPU Bucket structure for accumulation
  TGPUBucket = packed record
    Red: uint32;      // Fixed-point accumulation: color * ACCUM_SCALE
    Green: uint32;
    Blue: uint32;
    Count: uint32;    // Sample count
  end;
  PGPUBucket = ^TGPUBucket;
  TGPUBucketArray = array of TGPUBucket;

  // Transform data for GPU
  TGPUTransform = packed record
    c: array[0..5] of single;      // Pre-affine coefficients (3×2 matrix)
    p: array[0..5] of single;      // Post-affine coefficients (3×2 matrix)
    density: single;                // Transform selection weight
    color: single;                  // Primary color index [0..1]
    color2: single;                 // Secondary color index [0..1]
    variation_mask: uint32;         // Bit mask of active variations
    padding: uint32;                // Padding for alignment
  end;
  TGPUTransformArray = array of TGPUTransform;

  // Constant buffer for GPU rendering
  TGPURenderParams = packed record
    camX0, camY0: single;          // Camera bottom-left
    camW, camH: single;             // Camera dimensions
    bws, bhs: single;               // Bucket scales
    cosa, sina: single;             // Rotation coefficients
    num_transforms: uint32;
    num_buckets_x: uint32;
    num_buckets_y: uint32;
    random_seed: uint32;
    iterations_per_thread: uint32;
    accum_scale: uint32;
    padding1, padding2: uint32;     // Padding for 16-byte alignment
  end;

const
  GPU_ACCUM_SCALE = 65536u;         // Fixed-point scale factor (2^16)
  GPU_ACCUM_SCALE_HIGH = 262144u;   // Higher precision for dense renders (2^18)
  
  // DirectX 11 error codes (commonly used)
  D3D_OK = 0;
  E_FAIL = $80004005;
  E_OUTOFMEMORY = $8007000E;

type
  TGPUDevice = class
  private
    FInitialized: boolean;
    FDeviceAvailable: boolean;
    FMaxBucketSize: int64;
    FLastError: string;
    
    // DirectX COM objects would go here (Phase 2)
    // FDevice: ID3D11Device;
    // FContext: ID3D11DeviceContext;
    // FComputeShader: ID3D11ComputeShader;
    // FHistogramBuffer: ID3D11Buffer;
    // FTransformBuffer: ID3D11Buffer;
    // FConstantBuffer: ID3D11Buffer;
    // FColorGradientTexture: ID3D11Texture1D;
    // etc.
    
    // Local buffer copies for CPU-side data management
    FHistogramBuffer: TGPUHistogramBuffer;
    FTransformBuffer: TGPUTransformBuffer;
    FConstantBuffer: TGPUConstantBuffer;
    FGradientBuffer: TGPUGradientBuffer;
    
    procedure InitializeBuffers;
    procedure ReleaseBuffers;
    
  public
    constructor Create;
    destructor Destroy; override;
    
    function Initialize: boolean;
    procedure Cleanup;
    
    function IsAvailable: boolean;
    function GetLastError: string;
    function GetMaxBucketCount: int64;
    
    // Phase 2: Implement GPU operations
    procedure AllocateHistogramBuffer(bucketCount: int64);
    procedure ReleaseHistogramBuffer;
    procedure DispatchComputeKernel(batchSize: int64; const params: TGPURenderParams);
    procedure ReadHistogramBuffer(out buckets: TGPUBucketArray);
    procedure UploadTransforms(const transforms: TGPUTransformArray);
    procedure UploadColorGradient(const gradient: array of TRGBTriple);
    
    // Buffer access for testing
    function GetHistogramBuffer: TGPUHistogramBuffer;
    function GetTransformBuffer: TGPUTransformBuffer;
    function GetConstantBuffer: TGPUConstantBuffer;
    
    property Initialized: boolean read FInitialized;
    property DeviceAvailable: boolean read FDeviceAvailable;
    property HistogramBuffer: TGPUHistogramBuffer read GetHistogramBuffer;
  end;

implementation

{ TGPUDevice }

constructor TGPUDevice.Create;
begin
  FInitialized := False;
  FDeviceAvailable := False;
  FLastError := '';
  FMaxBucketSize := 128_000_000;  // ~2GB / 16 bytes per bucket
  
  FHistogramBuffer := nil;
  FTransformBuffer := nil;
  FConstantBuffer := nil;
  FGradientBuffer := nil;
end;

destructor TGPUDevice.Destroy;
begin
  if FInitialized then
    Cleanup;
  inherited;
end;

procedure TGPUDevice.InitializeBuffers;
begin
  // Create local buffer objects for CPU-side data management
  // These are used even without GPU device for testing/CPU fallback
  
  // Buffers will be allocated when needed
  if FHistogramBuffer <> nil then
    FHistogramBuffer.Free;
  if FConstantBuffer <> nil then
    FConstantBuffer.Free;
  if FTransformBuffer <> nil then
    FTransformBuffer.Free;
  if FGradientBuffer <> nil then
    FGradientBuffer.Free;
    
  FHistogramBuffer := nil;
  FTransformBuffer := nil;
  FConstantBuffer := TGPUConstantBuffer.Create;
  FGradientBuffer := TGPUGradientBuffer.Create;
end;

procedure TGPUDevice.ReleaseBuffers;
begin
  if FHistogramBuffer <> nil then
  begin
    FHistogramBuffer.Free;
    FHistogramBuffer := nil;
  end;
  if FTransformBuffer <> nil then
  begin
    FTransformBuffer.Free;
    FTransformBuffer := nil;
  end;
  if FConstantBuffer <> nil then
  begin
    FConstantBuffer.Free;
    FConstantBuffer := nil;
  end;
  if FGradientBuffer <> nil then
  begin
    FGradientBuffer.Free;
    FGradientBuffer := nil;
  end;
end;

function TGPUDevice.Initialize: boolean;
begin
  // TODO: Phase 2 - Implement DirectX initialization
  // This would:
  // 1. Call D3D11CreateDevice
  // 2. Create command queue (if needed)
  // 3. Load and compile shaders
  // 4. Create UAV for histogram buffer
  // 5. Set feature level
  
  InitializeBuffers;
  
  FLastError := 'GPU initialization deferred to Phase 2 (DirectX COM implementation)';
  FDeviceAvailable := False;  // GPU unavailable - use CPU fallback
  FInitialized := False;
  
  Result := False;
end;

procedure TGPUDevice.Cleanup;
begin
  if FInitialized then
  begin
    // TODO: Phase 2 - Release all DirectX resources
    // - Release compute shader
    // - Release buffers and textures
    // - Release device context
    // - Release device
  end;
  
  ReleaseBuffers;
  FInitialized := False;
  FDeviceAvailable := False;
end;

function TGPUDevice.IsAvailable: boolean;
begin
  Result := FDeviceAvailable and FInitialized;
end;

function TGPUDevice.GetLastError: string;
begin
  Result := FLastError;
end;

function TGPUDevice.GetMaxBucketCount: int64;
begin
  // DirectX 11 supports 2GB UAV, each bucket is 16 bytes
  // So maximum: 2GB / 16 = 128 million buckets
  Result := 128_000_000;
end;

procedure TGPUDevice.AllocateHistogramBuffer(bucketCount: int64);
begin
  if bucketCount > GetMaxBucketCount then
    raise Exception.Create(
      Format('Bucket count (%d) exceeds maximum (%d)',
             [bucketCount, GetMaxBucketCount]));
  
  // TODO: Phase 2 - Allocate GPU buffer for histogram
  // - bucketCount * sizeof(TGPUBucket) bytes
  // - Create UAV for atomic operations
  // - Allocate staging buffer for read-back
  
  // Create CPU-side buffer for testing
  if FHistogramBuffer <> nil then
    FHistogramBuffer.Free;
    
  // Calculate dimensions
  // For square-ish buckets: width ≈ sqrt(bucketCount)
  FHistogramBuffer := TGPUHistogramBuffer.Create(
    Max(1, Trunc(Sqrt(bucketCount))),
    Max(1, Trunc(bucketCount / Max(1, Trunc(Sqrt(bucketCount)))))
  );
  
  FHistogramBuffer.AllocateMemory;
end;

procedure TGPUDevice.ReleaseHistogramBuffer;
begin
  if FHistogramBuffer <> nil then
  begin
    FHistogramBuffer.Free;
    FHistogramBuffer := nil;
  end;
  
  // TODO: Phase 2 - Release GPU histogram buffer
end;

procedure TGPUDevice.DispatchComputeKernel(batchSize: int64; 
  const params: TGPURenderParams);
begin
  // TODO: Phase 2 - Dispatch compute shader
  // - Calculate thread group count: (batchSize + 255) div 256
  // - Update constant buffer with params
  // - Set resources (histogram UAV, transform SRV, gradient texture)
  // - Dispatch: Dispatch(numGroups, 1, 1)
  // - Wait for GPU to complete (device.Wait() or device.Flush())
  
  FConstantBuffer.CopyToBuffer(@params, SizeOf(TGPURenderParams));
end;

procedure TGPUDevice.ReadHistogramBuffer(out buckets: TGPUBucketArray);
begin
  // TODO: Phase 2 - Transfer histogram from GPU to CPU
  // - Create staging buffer (read-back capable)
  // - Copy from GPU buffer to staging
  // - Map staging buffer to CPU memory
  // - Copy to output array
  
  // For now, copy from CPU-side buffer if available
  if FHistogramBuffer <> nil then
  begin
    SetLength(buckets, FHistogramBuffer.ElementCount);
    FHistogramBuffer.CopyFromBuffer(Pointer(buckets), FHistogramBuffer.BufferSize);
  end
  else
  begin
    SetLength(buckets, 0);
  end;
end;

procedure TGPUDevice.UploadTransforms(const transforms: TGPUTransformArray);
begin
  // TODO: Phase 2 - Upload transform data to GPU
  // - Create constant buffer or structured buffer
  // - Copy transform array
  // - Bind to shader as SRV
  
  if FTransformBuffer <> nil then
    FTransformBuffer.Free;
    
  FTransformBuffer := TGPUTransformBuffer.Create(Length(transforms));
  FTransformBuffer.AllocateMemory;
  
  if Length(transforms) > 0 then
    FTransformBuffer.CopyToBuffer(@transforms[0], 
                                 Length(transforms) * SizeOf(TGPUTransform));
end;

procedure TGPUDevice.UploadColorGradient(const gradient: array of TRGBTriple);
begin
  // TODO: Phase 2 - Upload color gradient as 1D texture
  // - Create 1D texture (256 x 1)
  // - Copy gradient data with format conversion
  // - Bind to shader as texture resource
  
  FGradientBuffer.LoadGradient(gradient);
end;

function TGPUDevice.GetHistogramBuffer: TGPUHistogramBuffer;
begin
  Result := FHistogramBuffer;
end;

function TGPUDevice.GetTransformBuffer: TGPUTransformBuffer;
begin
  Result := FTransformBuffer;
end;

function TGPUDevice.GetConstantBuffer: TGPUConstantBuffer;
begin
  Result := FConstantBuffer;
end;

end.

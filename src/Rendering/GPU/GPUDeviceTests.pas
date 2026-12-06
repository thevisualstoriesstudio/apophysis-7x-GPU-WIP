{
     Apophysis 7X GPU Device Tests

     Unit tests for GPU buffer management and device operations.
     This validates CPU-side buffer behavior before DirectX integration.

     This program is free software; you can redistribute it and/or modify
     it under the terms of the GNU General Public License as published by
     the Free Software Foundation; either version 2 of the License, or
     (at your option) any later version.
}

unit GPUDeviceTests;

interface

uses
  Windows, Classes, SysUtils, Math,
  GPUDevice, GPUBuffers, GPUShaders;

type
  TGPUDeviceTests = class
  public
    // Buffer allocation tests
    class function TestHistogramBufferAllocation: boolean;
    class function TestHistogramBufferClear: boolean;
    class function TestHistogramBufferBucketAccess: boolean;
    
    // Transform buffer tests
    class function TestTransformBufferAllocation: boolean;
    class function TestTransformBufferCopyData: boolean;
    
    // Constant buffer tests
    class function TestConstantBufferAllocation: boolean;
    class function TestConstantBufferUpdate: boolean;
    
    // Gradient buffer tests
    class function TestGradientBufferLoad: boolean;
    
    // GPU device initialization tests
    class function TestGPUDeviceCreation: boolean;
    class function TestGPUDeviceMaxBuckets: boolean;
    
    // Run all tests
    class procedure RunAllTests(var PassCount, FailCount: Integer);
  end;

  TGPUTestResults = record
    TestName: string;
    Passed: boolean;
    ErrorMsg: string;
  end;

implementation

{ TGPUDeviceTests }

class function TGPUDeviceTests.TestHistogramBufferAllocation: boolean;
var
  Buffer: TGPUHistogramBuffer;
begin
  Result := False;
  Buffer := nil;
  
  try
    // Create a small histogram buffer (256 x 256 buckets = 64K buckets)
    Buffer := TGPUHistogramBuffer.Create(256, 256);
    
    // Verify dimensions
    if Buffer.BucketsWide <> 256 then
      Exit;
    if Buffer.BucketsHigh <> 256 then
      Exit;
      
    // Verify buffer size
    // Each bucket: 4 uint32 = 16 bytes
    // 256 * 256 * 16 = 1,048,576 bytes
    if Buffer.BufferSize <> 1_048_576 then
      Exit;
      
    // Allocate memory
    Buffer.AllocateMemory;
    
    if Buffer.Data = nil then
      Exit;
      
    Result := True;
    
  finally
    if Buffer <> nil then
      Buffer.Free;
  end;
end;

class function TGPUDeviceTests.TestHistogramBufferClear: boolean;
var
  Buffer: TGPUHistogramBuffer;
  i: Cardinal;
  Red, Green, Blue, Count: uint32;
begin
  Result := False;
  Buffer := nil;
  
  try
    Buffer := TGPUHistogramBuffer.Create(100, 100);
    Buffer.AllocateMemory;
    
    // Write some data
    Buffer.WriteBucket(50, 50, 1000, 2000, 3000, 100);
    
    // Clear buffer
    Buffer.Clear;
    
    // Verify all buckets are zero
    for i := 0 to 99 do
    begin
      Buffer.ReadBucket(i, 50, Red, Green, Blue, Count);
      if (Red <> 0) or (Green <> 0) or (Blue <> 0) or (Count <> 0) then
        Exit;
    end;
    
    Result := True;
    
  finally
    if Buffer <> nil then
      Buffer.Free;
  end;
end;

class function TGPUDeviceTests.TestHistogramBufferBucketAccess: boolean;
var
  Buffer: TGPUHistogramBuffer;
  Red, Green, Blue, Count: uint32;
  TestRed, TestGreen, TestBlue, TestCount: uint32;
begin
  Result := False;
  Buffer := nil;
  
  try
    Buffer := TGPUHistogramBuffer.Create(512, 512);
    Buffer.AllocateMemory;
    Buffer.Clear;
    
    // Test data
    TestRed := 65535;
    TestGreen := 32768;
    TestBlue := 16384;
    TestCount := 100;
    
    // Write to multiple buckets
    Buffer.WriteBucket(0, 0, TestRed, TestGreen, TestBlue, TestCount);
    Buffer.WriteBucket(255, 255, TestRed + 1, TestGreen + 1, TestBlue + 1, TestCount + 1);
    Buffer.WriteBucket(511, 511, TestRed + 2, TestGreen + 2, TestBlue + 2, TestCount + 2);
    
    // Read back and verify
    Buffer.ReadBucket(0, 0, Red, Green, Blue, Count);
    if (Red <> TestRed) or (Green <> TestGreen) or (Blue <> TestBlue) or (Count <> TestCount) then
      Exit;
      
    Buffer.ReadBucket(255, 255, Red, Green, Blue, Count);
    if (Red <> TestRed + 1) or (Green <> TestGreen + 1) or (Blue <> TestBlue + 1) or (Count <> TestCount + 1) then
      Exit;
      
    Buffer.ReadBucket(511, 511, Red, Green, Blue, Count);
    if (Red <> TestRed + 2) or (Green <> TestGreen + 2) or (Blue <> TestBlue + 2) or (Count <> TestCount + 2) then
      Exit;
    
    Result := True;
    
  finally
    if Buffer <> nil then
      Buffer.Free;
  end;
end;

class function TGPUDeviceTests.TestTransformBufferAllocation: boolean;
var
  Buffer: TGPUTransformBuffer;
begin
  Result := False;
  Buffer := nil;
  
  try
    // Create buffer for 20 transforms
    Buffer := TGPUTransformBuffer.Create(20);
    
    if Buffer.TransformCount <> 20 then
      Exit;
      
    // Allocate memory
    Buffer.AllocateMemory;
    
    if Buffer.Data = nil then
      Exit;
      
    if Buffer.BufferSize <> 20 * 128 then  // 128 bytes per transform
      Exit;
    
    Result := True;
    
  finally
    if Buffer <> nil then
      Buffer.Free;
  end;
end;

class function TGPUDeviceTests.TestTransformBufferCopyData: boolean;
var
  Buffer: TGPUTransformBuffer;
  TransformData: array[0..19] of TGPUTransform;
  i: Integer;
begin
  Result := False;
  Buffer := nil;
  
  try
    // Initialize test data
    for i := 0 to 19 do
    begin
      TransformData[i].c[0] := i * 1.0;
      TransformData[i].c[1] := i * 1.5;
      TransformData[i].density := i * 0.1;
      TransformData[i].color := i * 0.05;
      TransformData[i].variation_mask := i;
    end;
    
    Buffer := TGPUTransformBuffer.Create(20);
    Buffer.AllocateMemory;
    
    // Copy to buffer
    Buffer.CopyToBuffer(@TransformData[0], 20 * SizeOf(TGPUTransform));
    
    // Verify (read back)
    var ReadData: array[0..19] of TGPUTransform;
    Buffer.CopyFromBuffer(@ReadData[0], 20 * SizeOf(TGPUTransform));
    
    for i := 0 to 19 do
    begin
      if Abs(ReadData[i].c[0] - (i * 1.0)) > 0.001 then
        Exit;
      if ReadData[i].variation_mask <> Cardinal(i) then
        Exit;
    end;
    
    Result := True;
    
  finally
    if Buffer <> nil then
      Buffer.Free;
  end;
end;

class function TGPUDeviceTests.TestConstantBufferAllocation: boolean;
var
  Buffer: TGPUConstantBuffer;
begin
  Result := False;
  Buffer := nil;
  
  try
    Buffer := TGPUConstantBuffer.Create;
    
    // Allocate memory
    Buffer.AllocateMemory;
    
    if Buffer.Data = nil then
      Exit;
      
    if Buffer.BufferSize <> 256 then
      Exit;
    
    Result := True;
    
  finally
    if Buffer <> nil then
      Buffer.Free;
  end;
end;

class function TGPUDeviceTests.TestConstantBufferUpdate: boolean;
var
  Buffer: TGPUConstantBuffer;
  Params: TGPURenderParams;
  ReadParams: TGPURenderParams;
begin
  Result := False;
  Buffer := nil;
  
  try
    // Initialize test parameters
    FillChar(Params, SizeOf(Params), 0);
    Params.camX0 := 1.5;
    Params.camY0 := 2.5;
    Params.camW := 3.0;
    Params.camH := 4.0;
    Params.num_transforms := 5;
    Params.num_buckets_x := 1024;
    Params.num_buckets_y := 1024;
    Params.accum_scale := GPU_ACCUM_SCALE;
    
    Buffer := TGPUConstantBuffer.Create;
    Buffer.AllocateMemory;
    
    // Copy parameters into buffer
    Buffer.CopyToBuffer(@Params, SizeOf(TGPURenderParams));
    
    // Read back and verify
    Buffer.CopyFromBuffer(@ReadParams, SizeOf(TGPURenderParams));
    
    if Abs(ReadParams.camX0 - 1.5) > 0.001 then
      Exit;
    if Abs(ReadParams.camY0 - 2.5) > 0.001 then
      Exit;
    if ReadParams.num_buckets_x <> 1024 then
      Exit;
    if ReadParams.accum_scale <> GPU_ACCUM_SCALE then
      Exit;
    
    Result := True;
    
  finally
    if Buffer <> nil then
      Buffer.Free;
  end;
end;

class function TGPUDeviceTests.TestGradientBufferLoad: boolean;
var
  Buffer: TGPUGradientBuffer;
  Gradient: array[0..255] of TRGBTriple;
  i: Integer;
  FloatPtr: PSingle;
begin
  Result := False;
  Buffer := nil;
  
  try
    // Create a simple gradient (grayscale)
    for i := 0 to 255 do
    begin
      Gradient[i].rgbtRed := i;
      Gradient[i].rgbtGreen := i;
      Gradient[i].rgbtBlue := i;
    end;
    
    Buffer := TGPUGradientBuffer.Create;
    Buffer.LoadGradient(Gradient);
    
    if Buffer.Data = nil then
      Exit;
      
    // Verify first entry (should be black: 0, 0, 0, 1)
    FloatPtr := PSingle(Buffer.Data);
    if Abs(FloatPtr^ - 0.0) > 0.001 then
      Exit;
    Inc(FloatPtr);
    if Abs(FloatPtr^ - 0.0) > 0.001 then
      Exit;
    Inc(FloatPtr);
    if Abs(FloatPtr^ - 0.0) > 0.001 then
      Exit;
    Inc(FloatPtr);
    if Abs(FloatPtr^ - 1.0) > 0.001 then
      Exit;
      
    // Verify middle entry (should be ~0.5, ~0.5, ~0.5, 1)
    FloatPtr := PSingle(Cardinal(Buffer.Data) + Cardinal(128 * 16));
    if Abs(FloatPtr^ - (128 / 255.0)) > 0.01 then
      Exit;
    
    Result := True;
    
  finally
    if Buffer <> nil then
      Buffer.Free;
  end;
end;

class function TGPUDeviceTests.TestGPUDeviceCreation: boolean;
var
  Device: TGPUDevice;
begin
  Result := False;
  Device := nil;
  
  try
    Device := TGPUDevice.Create;
    
    if Device = nil then
      Exit;
      
    // Should not be initialized yet
    if Device.Initialized then
      Exit;
      
    if Device.DeviceAvailable then
      Exit;
    
    Result := True;
    
  finally
    if Device <> nil then
      Device.Free;
  end;
end;

class function TGPUDeviceTests.TestGPUDeviceMaxBuckets: boolean;
var
  Device: TGPUDevice;
  MaxBuckets: int64;
begin
  Result := False;
  Device := nil;
  
  try
    Device := TGPUDevice.Create;
    
    MaxBuckets := Device.GetMaxBucketCount;
    
    // Should be 128 million (2GB / 16 bytes)
    if MaxBuckets <> 128_000_000 then
      Exit;
    
    Result := True;
    
  finally
    if Device <> nil then
      Device.Free;
  end;
end;

class procedure TGPUDeviceTests.RunAllTests(var PassCount, FailCount: Integer);
var
  Results: array[0..10] of TGPUTestResults;
  i: Integer;
begin
  PassCount := 0;
  FailCount := 0;
  
  // Run all tests
  Results[0].TestName := 'HistogramBufferAllocation';
  Results[0].Passed := TestHistogramBufferAllocation;
  
  Results[1].TestName := 'HistogramBufferClear';
  Results[1].Passed := TestHistogramBufferClear;
  
  Results[2].TestName := 'HistogramBufferBucketAccess';
  Results[2].Passed := TestHistogramBufferBucketAccess;
  
  Results[3].TestName := 'TransformBufferAllocation';
  Results[3].Passed := TestTransformBufferAllocation;
  
  Results[4].TestName := 'TransformBufferCopyData';
  Results[4].Passed := TestTransformBufferCopyData;
  
  Results[5].TestName := 'ConstantBufferAllocation';
  Results[5].Passed := TestConstantBufferAllocation;
  
  Results[6].TestName := 'ConstantBufferUpdate';
  Results[6].Passed := TestConstantBufferUpdate;
  
  Results[7].TestName := 'GradientBufferLoad';
  Results[7].Passed := TestGradientBufferLoad;
  
  Results[8].TestName := 'GPUDeviceCreation';
  Results[8].Passed := TestGPUDeviceCreation;
  
  Results[9].TestName := 'GPUDeviceMaxBuckets';
  Results[9].Passed := TestGPUDeviceMaxBuckets;
  
  // Count results
  for i := 0 to 9 do
  begin
    if Results[i].Passed then
      Inc(PassCount)
    else
      Inc(FailCount);
  end;
end;

end.

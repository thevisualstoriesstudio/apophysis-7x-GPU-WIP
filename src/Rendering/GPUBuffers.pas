{
     Apophysis 7X GPU Buffer Management

     This program is free software; you can redistribute it and/or modify
     it under the terms of the GNU General Public License as published by
     the Free Software Foundation; either version 2 of the License, or
     (at your option) any later version.
}

unit GPUBuffers;

interface

uses
  Windows, Classes, SysUtils, Math;

type
  // GPU Buffer types
  EGPUBufferException = class(Exception);

  TGPUBufferType = (
    gbtReadWrite,     // RWStructuredBuffer (GPU write, CPU read)
    gbtReadOnly,      // StructuredBuffer (GPU read, CPU read)
    gbtConstant,      // ConstantBuffer (GPU read)
    gbtStaging        // Staging buffer (CPU read-write, GPU read)
  );

  TGPUBuffer = class
  private
    FBufferSize: int64;
    FBufferType: TGPUBufferType;
    FElementCount: int64;
    FElementSize: Cardinal;
    FData: Pointer;
    FMapped: boolean;
    
  public
    constructor Create(BufferType: TGPUBufferType; ElementCount: int64; ElementSize: Cardinal);
    destructor Destroy; override;
    
    procedure AllocateMemory;
    procedure ReleaseMemory;
    procedure MapBuffer(out MappedPtr: Pointer);
    procedure UnmapBuffer;
    procedure CopyToBuffer(const Source: Pointer; Size: int64);
    procedure CopyFromBuffer(Dest: Pointer; Size: int64);
    
    property BufferSize: int64 read FBufferSize;
    property BufferType: TGPUBufferType read FBufferType;
    property ElementCount: int64 read FElementCount;
    property ElementSize: Cardinal read FElementSize;
    property Data: Pointer read FData;
    property Mapped: boolean read FMapped;
  end;

  // Histogram buffer manager
  TGPUHistogramBuffer = class(TGPUBuffer)
  private
    FBucketsWide: Cardinal;
    FBucketsHigh: Cardinal;
    
  public
    constructor Create(BucketsWide, BucketsHigh: Cardinal);
    
    procedure Clear;
    procedure ReadBucket(X, Y: Cardinal; out Red, Green, Blue, Count: uint32);
    procedure WriteBucket(X, Y: Cardinal; Red, Green, Blue, Count: uint32);
    
    property BucketsWide: Cardinal read FBucketsWide;
    property BucketsHigh: Cardinal read FBucketsHigh;
  end;

  // Transform buffer manager
  TGPUTransformBuffer = class(TGPUBuffer)
  private
    FTransformCount: Cardinal;
    
  public
    constructor Create(TransformCount: Cardinal);
    
    procedure Clear;
    
    property TransformCount: Cardinal read FTransformCount;
  end;

  // Constant buffer manager
  TGPUConstantBuffer = class(TGPUBuffer)
  public
    constructor Create;
    
    procedure UpdateParams;
  end;

  // Color gradient texture buffer
  TGPUGradientBuffer = class(TGPUBuffer)
  public
    constructor Create;
    
    procedure LoadGradient(const GradientData: array of TRGBTriple);
  end;

implementation

{ TGPUBuffer }

constructor TGPUBuffer.Create(BufferType: TGPUBufferType; ElementCount: int64; ElementSize: Cardinal);
begin
  inherited Create;
  FBufferType := BufferType;
  FElementCount := ElementCount;
  FElementSize := ElementSize;
  FBufferSize := ElementCount * ElementSize;
  FData := nil;
  FMapped := False;
end;

destructor TGPUBuffer.Destroy;
begin
  if FMapped then
    UnmapBuffer;
  if FData <> nil then
    ReleaseMemory;
  inherited;
end;

procedure TGPUBuffer.AllocateMemory;
begin
  if FData <> nil then
    raise EGPUBufferException.Create('Buffer already allocated');
    
  if FBufferSize <= 0 then
    raise EGPUBufferException.Create('Invalid buffer size');
  
  try
    GetMem(FData, FBufferSize);
    // Initialize to zero
    FillChar(FData^, FBufferSize, 0);
  except
    raise EGPUBufferException.Create(
      Format('Failed to allocate buffer (%d bytes)', [FBufferSize]));
  end;
end;

procedure TGPUBuffer.ReleaseMemory;
begin
  if FMapped then
    UnmapBuffer;
    
  if FData <> nil then
  begin
    FreeMem(FData);
    FData := nil;
  end;
end;

procedure TGPUBuffer.MapBuffer(out MappedPtr: Pointer);
begin
  if FData = nil then
    raise EGPUBufferException.Create('Buffer not allocated');
    
  if FMapped then
    raise EGPUBufferException.Create('Buffer already mapped');
    
  MappedPtr := FData;
  FMapped := True;
end;

procedure TGPUBuffer.UnmapBuffer;
begin
  FMapped := False;
end;

procedure TGPUBuffer.CopyToBuffer(const Source: Pointer; Size: int64);
begin
  if FData = nil then
    raise EGPUBufferException.Create('Buffer not allocated');
    
  if Size > FBufferSize then
    raise EGPUBufferException.Create('Copy size exceeds buffer size');
    
  if Source <> nil then
    Move(Source^, FData^, Size);
end;

procedure TGPUBuffer.CopyFromBuffer(Dest: Pointer; Size: int64);
begin
  if FData = nil then
    raise EGPUBufferException.Create('Buffer not allocated');
    
  if Size > FBufferSize then
    raise EGPUBufferException.Create('Copy size exceeds buffer size');
    
  if Dest <> nil then
    Move(FData^, Dest^, Size);
end;

{ TGPUHistogramBuffer }

constructor TGPUHistogramBuffer.Create(BucketsWide, BucketsHigh: Cardinal);
const
  BUCKET_SIZE = 16;  // 4 uint32 values per bucket (Red, Green, Blue, Count)
begin
  FBucketsWide := BucketsWide;
  FBucketsHigh := BucketsHigh;
  inherited Create(gbtReadWrite, int64(BucketsWide) * int64(BucketsHigh), BUCKET_SIZE);
end;

procedure TGPUHistogramBuffer.Clear;
begin
  if FData <> nil then
    FillChar(FData^, FBufferSize, 0);
end;

procedure TGPUHistogramBuffer.ReadBucket(X, Y: Cardinal; out Red, Green, Blue, Count: uint32);
var
  BucketIndex: int64;
  BucketPtr: ^array[0..3] of uint32;
begin
  if (X >= FBucketsWide) or (Y >= FBucketsHigh) then
    raise EGPUBufferException.Create('Bucket index out of bounds');
    
  BucketIndex := int64(Y) * int64(FBucketsWide) + int64(X);
  BucketPtr := Pointer(Cardinal(FData) + Cardinal(BucketIndex * 16));
  
  Red := BucketPtr^[0];
  Green := BucketPtr^[1];
  Blue := BucketPtr^[2];
  Count := BucketPtr^[3];
end;

procedure TGPUHistogramBuffer.WriteBucket(X, Y: Cardinal; Red, Green, Blue, Count: uint32);
var
  BucketIndex: int64;
  BucketPtr: ^array[0..3] of uint32;
begin
  if (X >= FBucketsWide) or (Y >= FBucketsHigh) then
    raise EGPUBufferException.Create('Bucket index out of bounds');
    
  BucketIndex := int64(Y) * int64(FBucketsWide) + int64(X);
  BucketPtr := Pointer(Cardinal(FData) + Cardinal(BucketIndex * 16));
  
  BucketPtr^[0] := Red;
  BucketPtr^[1] := Green;
  BucketPtr^[2] := Blue;
  BucketPtr^[3] := Count;
end;

{ TGPUTransformBuffer }

constructor TGPUTransformBuffer.Create(TransformCount: Cardinal);
const
  TRANSFORM_SIZE = 128;  // Approximate size of GPU Transform structure
begin
  FTransformCount := TransformCount;
  inherited Create(gbtReadOnly, TransformCount, TRANSFORM_SIZE);
end;

procedure TGPUTransformBuffer.Clear;
begin
  if FData <> nil then
    FillChar(FData^, FBufferSize, 0);
end;

{ TGPUConstantBuffer }

constructor TGPUConstantBuffer.Create;
const
  CONSTANT_BUFFER_SIZE = 256;  // Size of TGPURenderParams + padding
begin
  inherited Create(gbtConstant, 1, CONSTANT_BUFFER_SIZE);
end;

procedure TGPUConstantBuffer.UpdateParams;
begin
  // TODO: Phase 2 - Update constant buffer with current render parameters
  // This would copy render parameters from rendering pipeline into the buffer
end;

{ TGPUGradientBuffer }

constructor TGPUGradientBuffer.Create;
const
  GRADIENT_ENTRY_SIZE = 16;  // 4 floats (R, G, B, A) per entry
  GRADIENT_ENTRIES = 256;    // Standard color gradient size
begin
  inherited Create(gbtReadOnly, GRADIENT_ENTRIES, GRADIENT_ENTRY_SIZE);
end;

procedure TGPUGradientBuffer.LoadGradient(const GradientData: array of TRGBTriple);
var
  i: Integer;
  Src: PByte;
  Dst: Pointer;
  FloatPtr: PSingle;
begin
  if Length(GradientData) <> 256 then
    raise EGPUBufferException.Create('Gradient must have exactly 256 entries');
    
  if FData = nil then
    AllocateMemory;
    
  Dst := FData;
  
  for i := 0 to 255 do
  begin
    FloatPtr := PSingle(Cardinal(Dst) + Cardinal(i * 16));
    FloatPtr^ := GradientData[i].rgbtRed / 255.0;
    Inc(FloatPtr);
    FloatPtr^ := GradientData[i].rgbtGreen / 255.0;
    Inc(FloatPtr);
    FloatPtr^ := GradientData[i].rgbtBlue / 255.0;
    Inc(FloatPtr);
    FloatPtr^ := 1.0;  // Alpha
  end;
end;

end.

unit GPUMemory;

interface

uses
  SysUtils,
  Generics.Collections,
  GPUError;

type
  TGPUBufferType = (
    gbtHistogram,
    gbtRandom,
    gbtFlameParams,
    gbtOutput,
    gbtInput,
    gbtConstant
  );

  TGPUBufferState = (
    gbsUnallocated,
    gbsAllocated,
    gbsMapped,
    gbsReadable,
    gbsWritable
  );

  IGPUBuffer = interface
    function GetBufferType: TGPUBufferType;
    function GetSize: Int64;
    function GetState: TGPUBufferState;
    function GetDevicePtr: Pointer;
    function GetHostPtr: Pointer;
    
    function MapBuffer: Boolean;
    function UnmapBuffer: Boolean;
    procedure ClearBuffer;
  end;

  TGPUBuffer = class(TInterfacedObject, IGPUBuffer)
  private
    FBufferType: TGPUBufferType;
    FSize: Int64;
    FState: TGPUBufferState;
    FDevicePtr: Pointer;
    FHostPtr: Pointer;
    FAllocated: Boolean;
    FMapped: Boolean;
  public
    constructor Create(BufferType: TGPUBufferType; Size: Int64);
    destructor Destroy; override;
    
    function GetBufferType: TGPUBufferType;
    function GetSize: Int64;
    function GetState: TGPUBufferState;
    function GetDevicePtr: Pointer;
    function GetHostPtr: Pointer;
    
    function Allocate: Boolean;
    function Deallocate: Boolean;
    function MapBuffer: Boolean;
    function UnmapBuffer: Boolean;
    procedure ClearBuffer;
  end;

  IGPUMemoryManager = interface
    function AllocateBuffer(BufferType: TGPUBufferType; Size: Int64): IGPUBuffer;
    function GetBuffer(BufferType: TGPUBufferType): IGPUBuffer;
    function ReleaseBuffer(Buffer: IGPUBuffer): Boolean;
    function ReleaseAllBuffers: Boolean;
    function GetTotalAllocatedMemory: Int64;
    function GetAvailableMemory: Int64;
  end;

  TGPUMemoryManager = class(TInterfacedObject, IGPUMemoryManager)
  private
    FBuffers: TDictionary<TGPUBufferType, IGPUBuffer>;
    FTotalAllocatedMemory: Int64;
    FMaxMemory: Int64;
    FLastError: IGPUError;
  public
    constructor Create(MaxMemory: Int64 = 2147483648);
    destructor Destroy; override;
    
    function AllocateBuffer(BufferType: TGPUBufferType; Size: Int64): IGPUBuffer;
    function GetBuffer(BufferType: TGPUBufferType): IGPUBuffer;
    function ReleaseBuffer(Buffer: IGPUBuffer): Boolean;
    function ReleaseAllBuffers: Boolean;
    function GetTotalAllocatedMemory: Int64;
    function GetAvailableMemory: Int64;
  end;

function GetMemoryManager: IGPUMemoryManager;

implementation

var
  GMemoryManagerInstance: IGPUMemoryManager;

function GetMemoryManager: IGPUMemoryManager;
begin
  if GMemoryManagerInstance = nil then
    GMemoryManagerInstance := TGPUMemoryManager.Create;
  Result := GMemoryManagerInstance;
end;

{ TGPUBuffer }

constructor TGPUBuffer.Create(BufferType: TGPUBufferType; Size: Int64);
begin
  inherited Create;
  FBufferType := BufferType;
  FSize := Size;
  FState := gbsUnallocated;
  FDevicePtr := nil;
  FHostPtr := nil;
  FAllocated := False;
  FMapped := False;
end;

destructor TGPUBuffer.Destroy;
begin
  if FAllocated then
    Deallocate;
  inherited;
end;

function TGPUBuffer.GetBufferType: TGPUBufferType;
begin
  Result := FBufferType;
end;

function TGPUBuffer.GetSize: Int64;
begin
  Result := FSize;
end;

function TGPUBuffer.GetState: TGPUBufferState;
begin
  Result := FState;
end;

function TGPUBuffer.GetDevicePtr: Pointer;
begin
  Result := FDevicePtr;
end;

function TGPUBuffer.GetHostPtr: Pointer;
begin
  Result := FHostPtr;
end;

function TGPUBuffer.Allocate: Boolean;
begin
  Result := False;
  
  if FAllocated then
  begin
    WriteLn('[GPU Memory] Buffer already allocated');
    Exit;
  end;
  
  WriteLn(Format('[GPU Memory] Allocating %d bytes for buffer type %d', [FSize, Ord(FBufferType)]));
  
  try
    GetMem(FHostPtr, FSize);
    if FHostPtr = nil then
    begin
      WriteLn('[GPU Error] Failed to allocate host memory');
      Exit;
    end;
    
    FDevicePtr := FHostPtr;
    FAllocated := True;
    FState := gbsAllocated;
    Result := True;
    
    WriteLn(Format('[GPU Memory] Buffer allocated successfully (Host: %p, Device: %p)', [FHostPtr, FDevicePtr]));
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Memory allocation failed: %s', [E.Message]));
      if FHostPtr <> nil then
        FreeMem(FHostPtr);
      FHostPtr := nil;
      FDevicePtr := nil;
      Result := False;
    end;
  end;
end;

function TGPUBuffer.Deallocate: Boolean;
begin
  Result := False;
  
  if not FAllocated then
  begin
    WriteLn('[GPU Memory] Buffer not allocated, skipping deallocation');
    Result := True;
    Exit;
  end;
  
  WriteLn(Format('[GPU Memory] Deallocating buffer type %d', [Ord(FBufferType)]));
  
  try
    if FMapped then
      UnmapBuffer;
    
    if FHostPtr <> nil then
      FreeMem(FHostPtr);
    
    FHostPtr := nil;
    FDevicePtr := nil;
    FAllocated := False;
    FState := gbsUnallocated;
    Result := True;
    
    WriteLn('[GPU Memory] Buffer deallocated successfully');
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Deallocation failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUBuffer.MapBuffer: Boolean;
begin
  Result := False;
  
  if not FAllocated then
  begin
    WriteLn('[GPU Error] Cannot map unallocated buffer');
    Exit;
  end;
  
  if FMapped then
  begin
    WriteLn('[GPU Memory] Buffer already mapped');
    Result := True;
    Exit;
  end;
  
  WriteLn(Format('[GPU Memory] Mapping buffer type %d', [Ord(FBufferType)]));
  
  try
    FMapped := True;
    FState := gbsMapped;
    Result := True;
    WriteLn('[GPU Memory] Buffer mapped successfully');
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Map failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUBuffer.UnmapBuffer: Boolean;
begin
  Result := False;
  
  if not FMapped then
  begin
    WriteLn('[GPU Memory] Buffer not mapped, skipping unmap');
    Result := True;
    Exit;
  end;
  
  WriteLn(Format('[GPU Memory] Unmapping buffer type %d', [Ord(FBufferType)]));
  
  try
    FMapped := False;
    FState := gbsAllocated;
    Result := True;
    WriteLn('[GPU Memory] Buffer unmapped successfully');
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Unmap failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

procedure TGPUBuffer.ClearBuffer;
begin
  if FHostPtr <> nil then
  begin
    FillChar(FHostPtr^, FSize, 0);
    WriteLn(Format('[GPU Memory] Buffer type %d cleared', [Ord(FBufferType)]));
  end;
end;

{ TGPUMemoryManager }

constructor TGPUMemoryManager.Create(MaxMemory: Int64);
begin
  inherited Create;
  FBuffers := TDictionary<TGPUBufferType, IGPUBuffer>.Create;
  FMaxMemory := MaxMemory;
  FTotalAllocatedMemory := 0;
  FLastError := nil;
  
  WriteLn(Format('[GPU Memory] Memory manager initialized (Max: %.2f MB)', [MaxMemory / 1024 / 1024]));
end;

destructor TGPUMemoryManager.Destroy;
begin
  ReleaseAllBuffers;
  FBuffers.Free;
  inherited;
end;

function TGPUMemoryManager.AllocateBuffer(BufferType: TGPUBufferType; Size: Int64): IGPUBuffer;
var
  Buffer: TGPUBuffer;
begin
  Result := nil;
  
  if GetAvailableMemory < Size then
  begin
    WriteLn(Format('[GPU Error] Insufficient memory: need %d MB, available %.2f MB',
      [Size div 1024 div 1024, GetAvailableMemory / 1024 / 1024]));
    FLastError := TGPUError.Create(
      gcMemoryAllocationFailed,
      'Insufficient GPU memory'
    );
    Exit;
  end;
  
  if FBuffers.ContainsKey(BufferType) then
  begin
    WriteLn(Format('[GPU Memory] Buffer type %d already exists', [Ord(BufferType)]));
    Result := FBuffers[BufferType];
    Exit;
  end;
  
  WriteLn(Format('[GPU Memory] Creating buffer type %d (Size: %.2f MB)', [Ord(BufferType), Size / 1024 / 1024]));
  
  Buffer := TGPUBuffer.Create(BufferType, Size);
  
  if not Buffer.Allocate then
  begin
    FLastError := TGPUError.Create(
      gcMemoryAllocationFailed,
      Format('Failed to allocate buffer type %d', [Ord(BufferType)])
    );
    Buffer.Free;
    Exit;
  end;
  
  FBuffers.Add(BufferType, Buffer);
  FTotalAllocatedMemory := FTotalAllocatedMemory + Size;
  Result := Buffer;
  
  WriteLn(Format('[GPU Memory] Total allocated: %.2f MB', [FTotalAllocatedMemory / 1024 / 1024]));
end;

function TGPUMemoryManager.GetBuffer(BufferType: TGPUBufferType): IGPUBuffer;
begin
  if FBuffers.ContainsKey(BufferType) then
    Result := FBuffers[BufferType]
  else
    Result := nil;
end;

function TGPUMemoryManager.ReleaseBuffer(Buffer: IGPUBuffer): Boolean;
var
  BufferType: TGPUBufferType;
begin
  Result := False;
  
  if Buffer = nil then
    Exit;
  
  BufferType := Buffer.GetBufferType;
  
  if not FBuffers.ContainsKey(BufferType) then
  begin
    WriteLn(Format('[GPU Memory] Buffer type %d not found', [Ord(BufferType)]));
    Exit;
  end;
  
  WriteLn(Format('[GPU Memory] Releasing buffer type %d', [Ord(BufferType)]));
  
  FTotalAllocatedMemory := FTotalAllocatedMemory - Buffer.GetSize;
  FBuffers.Remove(BufferType);
  Result := True;
  
  WriteLn(Format('[GPU Memory] Total allocated: %.2f MB', [FTotalAllocatedMemory / 1024 / 1024]));
end;

function TGPUMemoryManager.ReleaseAllBuffers: Boolean;
var
  Pair: TPair<TGPUBufferType, IGPUBuffer>;
begin
  Result := True;
  
  WriteLn('[GPU Memory] Releasing all buffers...');
  
  for Pair in FBuffers do
    if Pair.Value <> nil then
      ReleaseBuffer(Pair.Value);
  
  FBuffers.Clear;
  FTotalAllocatedMemory := 0;
  
  WriteLn('[GPU Memory] All buffers released');
end;

function TGPUMemoryManager.GetTotalAllocatedMemory: Int64;
begin
  Result := FTotalAllocatedMemory;
end;

function TGPUMemoryManager.GetAvailableMemory: Int64;
begin
  Result := FMaxMemory - FTotalAllocatedMemory;
end;

end.

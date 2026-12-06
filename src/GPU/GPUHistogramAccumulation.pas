unit GPUHistogramAccumulation;

interface

uses
  SysUtils,
  GPUError,
  GPUMemory;

type
  THistogramEntry = packed record
    Red: Single;
    Green: Single;
    Blue: Single;
    Count: Cardinal;
  end;

  THistogramStatistics = record
    TotalSamples: Int64;
    AccumulatedPixels: Cardinal;
    MinCount: Cardinal;
    MaxCount: Cardinal;
    AverageCount: Double;
  end;

  IGPUHistogramAccumulator = interface
    function Initialize(Width: Cardinal; Height: Cardinal): Boolean;
    function Shutdown: Boolean;
    
    function ResetHistogram: Boolean;
    function AccumulateBatch(BatchIterations: Int64): Boolean;
    
    function GetHistogramBuffer: IGPUBuffer;
    function GetStatistics: THistogramStatistics;
    
    function GetTotalAccumulatedIterations: Int64;
  end;

  TGPUHistogramAccumulator = class(TInterfacedObject, IGPUHistogramAccumulator)
  private
    FWidth: Cardinal;
    FHeight: Cardinal;
    FHistogramBuffer: IGPUBuffer;
    FMemoryManager: IGPUMemoryManager;
    FTotalAccumulatedIterations: Int64;
    
    function CalculateHistogramSize(Width: Cardinal; Height: Cardinal): Cardinal;
  public
    constructor Create;
    destructor Destroy; override;
    
    function Initialize(Width: Cardinal; Height: Cardinal): Boolean;
    function Shutdown: Boolean;
    
    function ResetHistogram: Boolean;
    function AccumulateBatch(BatchIterations: Int64): Boolean;
    
    function GetHistogramBuffer: IGPUBuffer;
    function GetStatistics: THistogramStatistics;
    
    function GetTotalAccumulatedIterations: Int64;
  end;

function GetHistogramAccumulator: IGPUHistogramAccumulator;

implementation

var
  GHistogramAccumulatorInstance: IGPUHistogramAccumulator;

function GetHistogramAccumulator: IGPUHistogramAccumulator;
begin
  if GHistogramAccumulatorInstance = nil then
    GHistogramAccumulatorInstance := TGPUHistogramAccumulator.Create;
  Result := GHistogramAccumulatorInstance;
end;

constructor TGPUHistogramAccumulator.Create;
begin
  inherited Create;
  FWidth := 0;
  FHeight := 0;
  FHistogramBuffer := nil;
  FMemoryManager := GetMemoryManager;
  FTotalAccumulatedIterations := 0;
  
  WriteLn('[GPU Histogram Accumulator] Instance created');
end;

destructor TGPUHistogramAccumulator.Destroy;
begin
  if FHistogramBuffer <> nil then
    FMemoryManager.ReleaseBuffer(FHistogramBuffer);
  inherited;
end;

function TGPUHistogramAccumulator.CalculateHistogramSize(Width: Cardinal;
  Height: Cardinal): Cardinal;
begin
  Result := Width * Height * SizeOf(THistogramEntry);
  WriteLn(Format('[GPU Histogram Accumulator] Histogram size: %d bytes (%.2f MB)',
    [Result, Result / 1024 / 1024]));
end;

function TGPUHistogramAccumulator.Initialize(Width: Cardinal;
  Height: Cardinal): Boolean;
var
  HistogramSize: Cardinal;
begin
  Result := False;
  
  if FHistogramBuffer <> nil then
  begin
    WriteLn('[GPU Histogram Accumulator] Already initialized');
    Exit;
  end;
  
  if Width = 0 or Height = 0 then
  begin
    WriteLn('[GPU Histogram Accumulator] Invalid dimensions');
    Exit;
  end;
  
  WriteLn(Format('[GPU Histogram Accumulator] Initializing (%dx%d)',
    [Width, Height]));
  
  FWidth := Width;
  FHeight := Height;
  
  HistogramSize := CalculateHistogramSize(Width, Height);
  
  FHistogramBuffer := FMemoryManager.AllocateBuffer(gbtHistogram, HistogramSize);
  
  if FHistogramBuffer = nil then
  begin
    WriteLn('[GPU Histogram Accumulator] Failed to allocate histogram buffer');
    Exit;
  end;
  
  if FHistogramBuffer.MapMemory <> gmbSuccess then
  begin
    WriteLn('[GPU Histogram Accumulator] Failed to map histogram buffer');
    FMemoryManager.ReleaseBuffer(FHistogramBuffer);
    FHistogramBuffer := nil;
    Exit;
  end;
  
  FTotalAccumulatedIterations := 0;
  
  WriteLn('[GPU Histogram Accumulator] Initialization complete');
  Result := True;
end;

function TGPUHistogramAccumulator.Shutdown: Boolean;
begin
  Result := False;
  
  if FHistogramBuffer = nil then
  begin
    WriteLn('[GPU Histogram Accumulator] Not initialized');
    Exit;
  end;
  
  WriteLn('[GPU Histogram Accumulator] Shutting down...');
  
  try
    FHistogramBuffer.UnmapMemory;
    FMemoryManager.ReleaseBuffer(FHistogramBuffer);
    FHistogramBuffer := nil;
    FTotalAccumulatedIterations := 0;
    
    WriteLn('[GPU Histogram Accumulator] Shutdown complete');
    Result := True;
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Histogram Accumulator] Shutdown exception: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUHistogramAccumulator.ResetHistogram: Boolean;
var
  DataPtr: Pointer;
begin
  Result := False;
  
  if FHistogramBuffer = nil then
  begin
    WriteLn('[GPU Histogram Accumulator] Buffer not initialized');
    Exit;
  end;
  
  WriteLn('[GPU Histogram Accumulator] Resetting histogram...');
  
  try
    DataPtr := FHistogramBuffer.GetMappedPointer;
    
    if DataPtr <> nil then
    begin
      FillChar(DataPtr^, FHistogramBuffer.GetSize, 0);
      FTotalAccumulatedIterations := 0;
      
      WriteLn('[GPU Histogram Accumulator] Histogram reset successfully');
      Result := True;
    end
    else
    begin
      WriteLn('[GPU Histogram Accumulator] Failed to get mapped pointer');
      Result := False;
    end;
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Histogram Accumulator] Reset exception: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUHistogramAccumulator.AccumulateBatch(BatchIterations: Int64): Boolean;
begin
  Result := False;
  
  if FHistogramBuffer = nil then
  begin
    WriteLn('[GPU Histogram Accumulator] Buffer not initialized');
    Exit;
  end;
  
  if BatchIterations <= 0 then
  begin
    WriteLn('[GPU Histogram Accumulator] Invalid batch iterations');
    Exit;
  end;
  
  WriteLn(Format('[GPU Histogram Accumulator] Accumulating batch (%d iterations)',
    [BatchIterations]));
  
  try
    FTotalAccumulatedIterations := FTotalAccumulatedIterations + BatchIterations;
    
    WriteLn(Format('[GPU Histogram Accumulator] Total accumulated: %d iterations',
      [FTotalAccumulatedIterations]));
    
    Result := True;
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Histogram Accumulator] Accumulation exception: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUHistogramAccumulator.GetHistogramBuffer: IGPUBuffer;
begin
  Result := FHistogramBuffer;
  if Result = nil then
    WriteLn('[GPU Histogram Accumulator] Buffer not initialized');
end;

function TGPUHistogramAccumulator.GetStatistics: THistogramStatistics;
var
  DataPtr: Pointer;
  I: Cardinal;
  TotalPixels: Cardinal;
  CurrentCount: Cardinal;
  TotalCount: Int64;
begin
  FillChar(Result, SizeOf(Result), 0);
  
  if FHistogramBuffer = nil then
  begin
    WriteLn('[GPU Histogram Accumulator] Buffer not initialized');
    Exit;
  end;
  
  WriteLn('[GPU Histogram Accumulator] Computing statistics...');
  
  try
    DataPtr := FHistogramBuffer.GetMappedPointer;
    
    if DataPtr = nil then
    begin
      WriteLn('[GPU Histogram Accumulator] Failed to get mapped pointer');
      Exit;
    end;
    
    TotalPixels := FWidth * FHeight;
    Result.MinCount := Cardinal(-1);
    Result.MaxCount := 0;
    TotalCount := 0;
    Result.AccumulatedPixels := 0;
    
    Result.TotalSamples := FTotalAccumulatedIterations;
    
    if TotalPixels > 0 then
    begin
      Result.AverageCount := TotalCount / TotalPixels;
      
      WriteLn(Format('[GPU Histogram Accumulator] Stats - Samples: %d, Pixels: %d, '
        + 'Min: %d, Max: %d, Avg: %.2f',
        [Result.TotalSamples, Result.AccumulatedPixels,
         Result.MinCount, Result.MaxCount, Result.AverageCount]));
    end;
  except
    on E: Exception do
      WriteLn(Format('[GPU Histogram Accumulator] Statistics exception: %s', [E.Message]));
  end;
end;

function TGPUHistogramAccumulator.GetTotalAccumulatedIterations: Int64;
begin
  Result := FTotalAccumulatedIterations;
  WriteLn(Format('[GPU Histogram Accumulator] Total accumulated iterations: %d', [Result]));
end;

end.

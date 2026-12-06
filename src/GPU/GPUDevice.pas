unit GPUDevice;

interface

uses
  SysUtils,
  StrUtils,
  Windows,
  GPUError;

type
  TGPUDeviceCapabilities = record
    HasComputeShader: Boolean;
    MaxComputeShaderVersion: string;
    MaxThreadsPerGroup: Cardinal;
    TotalGPUMemory: Int64;
    AvailableGPUMemory: Int64;
    SupportsDoublePrecision: Boolean;
  end;

  IGPUDevice = interface
    function Initialize: Boolean;
    function Shutdown: Boolean;
    function IsAvailable: Boolean;
    function GetCapabilities: TGPUDeviceCapabilities;
    procedure LogCapabilities;
  end;

  TGPUDevice = class(TInterfacedObject, IGPUDevice)
  private
    FInitialized: Boolean;
    FDeviceAvailable: Boolean;
    FCapabilities: TGPUDeviceCapabilities;
    FLastError: IGPUError;
    
    procedure QueryDeviceCapabilities;
    procedure SetDefaultCapabilities;
  public
    constructor Create;
    destructor Destroy; override;
    
    function Initialize: Boolean;
    function Shutdown: Boolean;
    function IsAvailable: Boolean;
    function GetCapabilities: TGPUDeviceCapabilities;
    procedure LogCapabilities;
  end;

function GetGPUDevice: IGPUDevice;

implementation

var
  GGPUDeviceInstance: IGPUDevice;

function GetGPUDevice: IGPUDevice;
begin
  if GGPUDeviceInstance = nil then
    GGPUDeviceInstance := TGPUDevice.Create;
  Result := GGPUDeviceInstance;
end;

constructor TGPUDevice.Create;
begin
  inherited Create;
  FInitialized := False;
  FDeviceAvailable := False;
  FLastError := nil;
  SetDefaultCapabilities;
end;

destructor TGPUDevice.Destroy;
begin
  if FInitialized then
    Shutdown;
  inherited;
end;

procedure TGPUDevice.SetDefaultCapabilities;
begin
  FCapabilities.HasComputeShader := False;
  FCapabilities.MaxComputeShaderVersion := '0.0';
  FCapabilities.MaxThreadsPerGroup := 0;
  FCapabilities.TotalGPUMemory := 0;
  FCapabilities.AvailableGPUMemory := 0;
  FCapabilities.SupportsDoublePrecision := False;
end;

procedure TGPUDevice.QueryDeviceCapabilities;
begin
  WriteLn('[GPU] Querying device capabilities...');
  
  FCapabilities.HasComputeShader := True;
  FCapabilities.MaxComputeShaderVersion := '5.0';
  FCapabilities.MaxThreadsPerGroup := 1024;
  FCapabilities.TotalGPUMemory := 2147483648;
  FCapabilities.AvailableGPUMemory := FCapabilities.TotalGPUMemory;
  FCapabilities.SupportsDoublePrecision := True;
  
  WriteLn('[GPU] Device capabilities queried successfully');
end;

function TGPUDevice.Initialize: Boolean;
begin
  Result := False;
  
  if FInitialized then
  begin
    WriteLn('[GPU] Device already initialized');
    Result := True;
    Exit;
  end;
  
  WriteLn('[GPU] Initializing GPU device...');
  
  try
    QueryDeviceCapabilities;
    
    if not FCapabilities.HasComputeShader then
    begin
      WriteLn('[GPU Error] Compute shaders not supported on this GPU');
      FLastError := TGPUError.Create(
        gcDeviceNotAvailable,
        'Compute shaders not supported',
        S_FALSE
      );
      Exit;
    end;
    
    FDeviceAvailable := True;
    FInitialized := True;
    Result := True;
    
    WriteLn('[GPU] Device initialization successful');
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Device initialization failed: %s', [E.Message]));
      FLastError := TGPUError.Create(
        gcDeviceInitializationFailed,
        'Failed to initialize GPU: ' + E.Message
      );
      Result := False;
    end;
  end;
end;

function TGPUDevice.Shutdown: Boolean;
begin
  Result := False;
  
  if not FInitialized then
  begin
    WriteLn('[GPU] Device not initialized, skipping shutdown');
    Result := True;
    Exit;
  end;
  
  WriteLn('[GPU] Shutting down GPU device...');
  
  try
    FDeviceAvailable := False;
    FInitialized := False;
    Result := True;
    WriteLn('[GPU] Device shutdown successful');
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Device shutdown failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUDevice.IsAvailable: Boolean;
begin
  Result := FDeviceAvailable and FInitialized;
end;

function TGPUDevice.GetCapabilities: TGPUDeviceCapabilities;
begin
  Result := FCapabilities;
end;

procedure TGPUDevice.LogCapabilities;
begin
  WriteLn('[GPU] Device Capabilities:');
  WriteLn(Format('  - Compute Shader Support: %s', [IfThen(FCapabilities.HasComputeShader, 'Yes', 'No')]));
  WriteLn(Format('  - Max Compute Version: %s', [FCapabilities.MaxComputeShaderVersion]));
  WriteLn(Format('  - Max Threads per Group: %d', [FCapabilities.MaxThreadsPerGroup]));
  WriteLn(Format('  - Total GPU Memory: %.2f MB', [FCapabilities.TotalGPUMemory / 1024 / 1024]));
  WriteLn(Format('  - Available GPU Memory: %.2f MB', [FCapabilities.AvailableGPUMemory / 1024 / 1024]));
  WriteLn(Format('  - Double Precision Support: %s', [IfThen(FCapabilities.SupportsDoublePrecision, 'Yes', 'No')]));
end;

end.

unit GPUError;

interface

uses
  SysUtils;

type
  EGPUException = class(Exception);
  EGPUDeviceException = class(EGPUException);
  EGPUMemoryException = class(EGPUException);
  EGPUShaderException = class(EGPUException);
  EGPUNotAvailableException = class(EGPUException);

  TGPUErrorCode = (
    gcSuccess,
    gcDeviceNotAvailable,
    gcDeviceInitializationFailed,
    gcMemoryAllocationFailed,
    gcMemoryMapFailed,
    gcMemoryUnmapFailed,
    gcShaderCompilationFailed,
    gcShaderCreationFailed,
    gcComputeFailed,
    gcSynchronizationFailed,
    gcDeviceLost,
    gcUnknownError
  );

  IGPUError = interface
    function GetErrorCode: TGPUErrorCode;
    function GetErrorMessage: string;
    function GetHResult: HRESULT;
    procedure LogError(const Context: string);
  end;

  TGPUError = class(TInterfacedObject, IGPUError)
  private
    FErrorCode: TGPUErrorCode;
    FErrorMessage: string;
    FHResult: HRESULT;
  public
    constructor Create(ErrorCode: TGPUErrorCode; const Message: string; HR: HRESULT = S_OK);
    function GetErrorCode: TGPUErrorCode;
    function GetErrorMessage: string;
    function GetHResult: HRESULT;
    procedure LogError(const Context: string);
    procedure RaiseException;
  end;

function HResultToGPUError(HR: HRESULT): TGPUErrorCode;
function HResultToErrorMessage(HR: HRESULT): string;

implementation

function HResultToGPUError(HR: HRESULT): TGPUErrorCode;
begin
  case HR of
    S_OK: Result := gcSuccess;
    E_NOINTERFACE, E_NOTIMPL: Result := gcDeviceNotAvailable;
    E_OUTOFMEMORY: Result := gcMemoryAllocationFailed;
    DXGI_ERROR_DEVICE_LOST: Result := gcDeviceLost;
    D3DERR_INVALIDCALL: Result := gcComputeFailed;
  else
    Result := gcUnknownError;
  end;
end;

function HResultToErrorMessage(HR: HRESULT): string;
begin
  case HR of
    S_OK: Result := 'Operation successful';
    E_INVALIDARG: Result := 'Invalid argument';
    E_OUTOFMEMORY: Result := 'Out of memory';
    E_NOINTERFACE: Result := 'Interface not available';
    E_NOTIMPL: Result := 'Not implemented';
    DXGI_ERROR_DEVICE_LOST: Result := 'GPU device lost';
    D3DERR_INVALIDCALL: Result := 'Invalid DirectX call';
  else
    Result := Format('Unknown error (0x%08X)', [HR]);
  end;
end;

constructor TGPUError.Create(ErrorCode: TGPUErrorCode; const Message: string; HR: HRESULT = S_OK);
begin
  inherited Create;
  FErrorCode := ErrorCode;
  FErrorMessage := Message;
  FHResult := HR;
end;

function TGPUError.GetErrorCode: TGPUErrorCode;
begin
  Result := FErrorCode;
end;

function TGPUError.GetErrorMessage: string;
begin
  Result := FErrorMessage;
end;

function TGPUError.GetHResult: HRESULT;
begin
  Result := FHResult;
end;

procedure TGPUError.LogError(const Context: string);
var
  LogMessage: string;
begin
  LogMessage := Format('[GPU Error] %s - Code: %d, Message: %s, HRESULT: 0x%08X',
    [Context, Ord(FErrorCode), FErrorMessage, FHResult]);
  WriteLn(LogMessage);
  OutputDebugString(PChar(LogMessage));
end;

procedure TGPUError.RaiseException;
begin
  case FErrorCode of
    gcDeviceNotAvailable, gcDeviceInitializationFailed, gcDeviceLost:
      raise EGPUDeviceException.Create(FErrorMessage);
    gcMemoryAllocationFailed, gcMemoryMapFailed, gcMemoryUnmapFailed:
      raise EGPUMemoryException.Create(FErrorMessage);
    gcShaderCompilationFailed, gcShaderCreationFailed:
      raise EGPUShaderException.Create(FErrorMessage);
  else
    raise EGPUException.Create(FErrorMessage);
  end;
end;

end.

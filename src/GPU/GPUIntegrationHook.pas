unit GPUIntegrationHook;

{
  GPU Integration Hook for Apophysis 7X
  Provides bridge between existing CPU rendering and GPU adapter
}

interface

uses
  SysUtils, Classes,
  ControlPoint,
  GPUApophysisAdapter, RenderingCommon, Xform;

type
  TGPUIntegrationHook = class
  private
    FAdapter: TGPUApophysisAdapter;
    FEnabled: Boolean;
    FRenderingMode: TGPURenderingMode;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Initialize;
    procedure Finalize;

    function CanUseGPU(const FlameParams: TFlameParameterSet): Boolean;

    { Start progressive GPU render from a TControlPoint directly }
    procedure StartRender(const CP: TControlPoint; Width, Height: Integer);

    function RenderWithGPU(const FlameParams: TFlameParameterSet;
                           const IterationCount: Int64;
                           const ImageWidth, ImageHeight: Integer): TRenderingResult;

    procedure Pause;
    procedure Resume;
    procedure Stop;

    property Enabled: Boolean read FEnabled write FEnabled;
    property RenderingMode: TGPURenderingMode read FRenderingMode write FRenderingMode;
    property Adapter: TGPUApophysisAdapter read FAdapter;
  end;

implementation

constructor TGPUIntegrationHook.Create;
begin
  inherited Create;
  FEnabled := False;
  FRenderingMode := gmGPUPreferred;
  FAdapter := nil;
end;

destructor TGPUIntegrationHook.Destroy;
begin
  Finalize;
  inherited Destroy;
end;

procedure TGPUIntegrationHook.Initialize;
begin
  if FAdapter <> nil then Exit;

  try
    FAdapter := TGPUApophysisAdapter.Create;
    FAdapter.InitializeGPU;
    FEnabled := FAdapter.IsGPUAvailable;
  except
    FEnabled := False;
    FreeAndNil(FAdapter);
  end;
end;

procedure TGPUIntegrationHook.Finalize;
begin
  if FAdapter <> nil then
  begin
    FreeAndNil(FAdapter);
    FEnabled := False;
  end;
end;

function TGPUIntegrationHook.CanUseGPU(const FlameParams: TFlameParameterSet): Boolean;
begin
  Result := FEnabled and (FAdapter <> nil) and FAdapter.IsGPUAvailable;
end;

procedure TGPUIntegrationHook.StartRender(const CP: TControlPoint; Width, Height: Integer);
begin
  if (FAdapter <> nil) and FAdapter.IsGPUAvailable then
    FAdapter.StartGPURender(CP, Width, Height);
end;

function TGPUIntegrationHook.RenderWithGPU(const FlameParams: TFlameParameterSet;
                                            const IterationCount: Int64;
                                            const ImageWidth, ImageHeight: Integer): TRenderingResult;
begin
  if not CanUseGPU(FlameParams) then
  begin
    FillChar(Result, SizeOf(TRenderingResult), 0);
    Result.WasGPURendered := False;
    Result.ErrorMessage := 'GPU not available or not enabled';
    Exit;
  end;

  try
    FAdapter.SetRenderingMode(FRenderingMode);
    Result := FAdapter.RenderFlameWithGPU(FlameParams, IterationCount, ImageWidth, ImageHeight);
  except
    on E: Exception do
    begin
      FillChar(Result, SizeOf(TRenderingResult), 0);
      Result.WasGPURendered := False;
      Result.ErrorMessage := 'GPU rendering error: ' + E.Message;
    end;
  end;
end;

procedure TGPUIntegrationHook.Pause;
begin
  if FAdapter <> nil then FAdapter.Pause;
end;

procedure TGPUIntegrationHook.Resume;
begin
  if FAdapter <> nil then FAdapter.Resume;
end;

procedure TGPUIntegrationHook.Stop;
begin
  if FAdapter <> nil then FAdapter.Stop;
end;

end.

{
  GPU Integration Hook for Apophysis 7X
  Provides bridge between existing CPU rendering and GPU adapter
}

interface

uses
  SysUtils, Classes,
  GPUApophysisAdapter, RenderingCommon, Xform;

type
  TGPUIntegrationHook = class
  private
    FAdapter: TGPUApophysisAdapter;
    FEnabled: Boolean;
    FRenderingMode: TGPURenderingMode;
  public
    constructor Create;
    destructor Destroy; override;
    
    procedure Initialize;
    procedure Finalize;
    
    function CanUseGPU(const FlameParams: TFlameParameterSet): Boolean;
    function RenderWithGPU(const FlameParams: TFlameParameterSet;
                          const IterationCount: Int64;
                          const ImageWidth, ImageHeight: Integer): TRenderingResult;
    
    procedure Pause;
    procedure Resume;
    procedure Stop;
    
    property Enabled: Boolean read FEnabled write FEnabled;
    property RenderingMode: TGPURenderingMode read FRenderingMode write FRenderingMode;
    property Adapter: TGPUApophysisAdapter read FAdapter;
  end;

implementation

constructor TGPUIntegrationHook.Create;
begin
  inherited Create;
  FEnabled := False;
  FRenderingMode := gmGPUPreferred;
  FAdapter := nil;
end;

destructor TGPUIntegrationHook.Destroy;
begin
  Finalize;
  inherited Destroy;
end;

procedure TGPUIntegrationHook.Initialize;
begin
  if FAdapter <> nil then
    Exit;
  
  try
    FAdapter := TGPUApophysisAdapter.Create;
    FEnabled := FAdapter.IsGPUAvailable;
  except
    FEnabled := False;
    FreeAndNil(FAdapter);
  end;
end;

procedure TGPUIntegrationHook.Finalize;
begin
  if FAdapter <> nil then
  begin
    FreeAndNil(FAdapter);
    FEnabled := False;
  end;
end;

function TGPUIntegrationHook.CanUseGPU(const FlameParams: TFlameParameterSet): Boolean;
begin
  Result := FEnabled and (FAdapter <> nil) and FAdapter.IsGPUAvailable;
end;

function TGPUIntegrationHook.RenderWithGPU(const FlameParams: TFlameParameterSet;
                                          const IterationCount: Int64;
                                          const ImageWidth, ImageHeight: Integer): TRenderingResult;
begin
  if not CanUseGPU(FlameParams) then
  begin
    FillChar(Result, SizeOf(TRenderingResult), 0);
    Result.WasGPURendered := False;
    Result.ErrorMessage := 'GPU not available or not enabled';
    Exit;
  end;

  try
    FAdapter.SetRenderingMode(FRenderingMode);
    Result := FAdapter.RenderFlameWithGPU(FlameParams, IterationCount, ImageWidth, ImageHeight);
  except
    on E: Exception do
    begin
      FillChar(Result, SizeOf(TRenderingResult), 0);
      Result.WasGPURendered := False;
      Result.ErrorMessage := 'GPU rendering error: ' + E.Message;
    end;
  end;
end;

procedure TGPUIntegrationHook.Pause;
begin
  if FAdapter <> nil then
    FAdapter.Pause;
end;

procedure TGPUIntegrationHook.Resume;
begin
  if FAdapter <> nil then
    FAdapter.Resume;
end;

procedure TGPUIntegrationHook.Stop;
begin
  if FAdapter <> nil then
    FAdapter.Stop;
end;

end.

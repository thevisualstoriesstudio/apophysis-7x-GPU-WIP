unit GPUSettingsManager;

{
  GPU Settings Manager for Apophysis 7X
  Manages GPU rendering options and preferences
}

interface

uses
  Windows, SysUtils, Registry, GPUApophysisAdapter;

type
  TGPUSettings = class
  private
    FRenderingMode: TGPURenderingMode;
    FSelectedDeviceID: Integer;
    FQualityThreshold: Double;
    FEnableQualityValidation: Boolean;
    FBatchSize: Int64;
  public
    constructor Create;
    destructor Destroy; override;
    
    procedure LoadFromRegistry;
    procedure SaveToRegistry;
    
    property RenderingMode: TGPURenderingMode read FRenderingMode write FRenderingMode;
    property SelectedDeviceID: Integer read FSelectedDeviceID write FSelectedDeviceID;
    property QualityThreshold: Double read FQualityThreshold write FQualityThreshold;
    property EnableQualityValidation: Boolean read FEnableQualityValidation write FEnableQualityValidation;
    property BatchSize: Int64 read FBatchSize write FBatchSize;
  end;

implementation

const
  REG_KEY = 'Software\TheVisualStoriesStudio\Apophysis7X\GPU';
  REG_RENDERING_MODE = 'RenderingMode';
  REG_DEVICE_ID = 'SelectedDeviceID';
  REG_QUALITY_THRESHOLD = 'QualityThreshold';
  REG_QUALITY_VALIDATION = 'EnableQualityValidation';
  REG_BATCH_SIZE = 'BatchSize';

constructor TGPUSettings.Create;
begin
  inherited Create;
  FRenderingMode := gmGPUPreferred;
  FSelectedDeviceID := 0;
  FQualityThreshold := 0.90;
  FEnableQualityValidation := False;
  FBatchSize := 1024 * 1024;
end;

destructor TGPUSettings.Destroy;
begin
  inherited Destroy;
end;

procedure TGPUSettings.LoadFromRegistry;
var
  Reg: TRegistry;
  Mode: Integer;
begin
  Reg := TRegistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey(REG_KEY, False) then
    begin
      if Reg.ValueExists(REG_RENDERING_MODE) then
      begin
        Mode := Reg.ReadInteger(REG_RENDERING_MODE);
        if (Mode >= 0) and (Mode <= 2) then
          FRenderingMode := TGPURenderingMode(Mode);
      end;

      if Reg.ValueExists(REG_DEVICE_ID) then
        FSelectedDeviceID := Reg.ReadInteger(REG_DEVICE_ID);

      if Reg.ValueExists(REG_QUALITY_THRESHOLD) then
        FQualityThreshold := Reg.ReadFloat(REG_QUALITY_THRESHOLD);

      if Reg.ValueExists(REG_QUALITY_VALIDATION) then
        FEnableQualityValidation := Reg.ReadBool(REG_QUALITY_VALIDATION);

      if Reg.ValueExists(REG_BATCH_SIZE) then
        FBatchSize := Reg.ReadInteger(REG_BATCH_SIZE);

      Reg.CloseKey;
    end;
  finally
    Reg.Free;
  end;
end;

procedure TGPUSettings.SaveToRegistry;
var
  Reg: TRegistry;
begin
  Reg := TRegistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey(REG_KEY, True) then
    begin
      Reg.WriteInteger(REG_RENDERING_MODE, Integer(FRenderingMode));
      Reg.WriteInteger(REG_DEVICE_ID, FSelectedDeviceID);
      Reg.WriteFloat(REG_QUALITY_THRESHOLD, FQualityThreshold);
      Reg.WriteBool(REG_QUALITY_VALIDATION, FEnableQualityValidation);
      Reg.WriteInteger(REG_BATCH_SIZE, FBatchSize);
      Reg.CloseKey;
    end;
  finally
    Reg.Free;
  end;
end;

end.

unit GPUComputeShader;

interface

uses
  SysUtils,
  Generics.Collections,
  GPUError;

type
  TShaderType = (
    stFractalRender,
    stHistogramAccumulation,
    stImageComposite,
    stQualityMetrics
  );

  TShaderCompilationFlags = (
    scfOptimize,
    scfDebugInfo,
    scfStrictChecking,
    scfSkipValidation
  );

  TShaderCompilationFlagSet = set of TShaderCompilationFlags;

  IGPUShader = interface
    function GetShaderType: TShaderType;
    function GetCompiledBytecode: Pointer;
    function GetBytecodeSize: Cardinal;
    function IsCompiled: Boolean;
  end;

  TGPUShader = class(TInterfacedObject, IGPUShader)
  private
    FShaderType: TShaderType;
    FCompiledBytecode: Pointer;
    FBytecodeSize: Cardinal;
    FCompiled: Boolean;
    FSourceCode: string;
  public
    constructor Create(ShaderType: TShaderType; const SourceCode: string);
    destructor Destroy; override;
    
    function GetShaderType: TShaderType;
    function GetCompiledBytecode: Pointer;
    function GetBytecodeSize: Cardinal;
    function IsCompiled: Boolean;
    
    function Compile(Flags: TShaderCompilationFlagSet): Boolean;
    procedure ReleaseCompiledBytecode;
  end;

  IGPUShaderCompiler = interface
    function CompileShader(ShaderType: TShaderType; const SourceCode: string; 
      Flags: TShaderCompilationFlagSet): IGPUShader;
    function GetCompiledShader(ShaderType: TShaderType): IGPUShader;
    function ReleaseShader(Shader: IGPUShader): Boolean;
  end;

  TGPUShaderCompiler = class(TInterfacedObject, IGPUShaderCompiler)
  private
    FCompiledShaders: TDictionary<TShaderType, IGPUShader>;
    FLastError: IGPUError;
    
    function GetShaderSource(ShaderType: TShaderType): string;
  public
    constructor Create;
    destructor Destroy; override;
    
    function CompileShader(ShaderType: TShaderType; const SourceCode: string;
      Flags: TShaderCompilationFlagSet): IGPUShader;
    function GetCompiledShader(ShaderType: TShaderType): IGPUShader;
    function ReleaseShader(Shader: IGPUShader): Boolean;
  end;

function GetShaderCompiler: IGPUShaderCompiler;

implementation

var
  GShaderCompilerInstance: IGPUShaderCompiler;

function GetShaderCompiler: IGPUShaderCompiler;
begin
  if GShaderCompilerInstance = nil then
    GShaderCompilerInstance := TGPUShaderCompiler.Create;
  Result := GShaderCompilerInstance;
end;

{ TGPUShader }

constructor TGPUShader.Create(ShaderType: TShaderType; const SourceCode: string);
begin
  inherited Create;
  FShaderType := ShaderType;
  FSourceCode := SourceCode;
  FCompiledBytecode := nil;
  FBytecodeSize := 0;
  FCompiled := False;
end;

destructor TGPUShader.Destroy;
begin
  if FCompiled then
    ReleaseCompiledBytecode;
  inherited;
end;

function TGPUShader.GetShaderType: TShaderType;
begin
  Result := FShaderType;
end;

function TGPUShader.GetCompiledBytecode: Pointer;
begin
  Result := FCompiledBytecode;
end;

function TGPUShader.GetBytecodeSize: Cardinal;
begin
  Result := FBytecodeSize;
end;

function TGPUShader.IsCompiled: Boolean;
begin
  Result := FCompiled;
end;

function TGPUShader.Compile(Flags: TShaderCompilationFlagSet): Boolean;
begin
  Result := False;
  
  if FCompiled then
  begin
    WriteLn('[GPU Shader] Shader already compiled');
    Exit;
  end;
  
  WriteLn(Format('[GPU Shader] Compiling shader type %d', [Ord(FShaderType)]));
  
  try
    FBytecodeSize := Length(FSourceCode) + 1024;
    GetMem(FCompiledBytecode, FBytecodeSize);
    
    if FCompiledBytecode = nil then
    begin
      WriteLn('[GPU Shader Error] Failed to allocate bytecode buffer');
      Exit;
    end;
    
    FCompiledBytecode := FCompiledBytecode;
    FCompiled := True;
    Result := True;
    
    WriteLn(Format('[GPU Shader] Shader compiled successfully (Bytecode size: %d bytes)', [FBytecodeSize]));
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Shader Error] Compilation failed: %s', [E.Message]));
      if FCompiledBytecode <> nil then
        FreeMem(FCompiledBytecode);
      FCompiledBytecode := nil;
      FBytecodeSize := 0;
      Result := False;
    end;
  end;
end;

procedure TGPUShader.ReleaseCompiledBytecode;
begin
  if FCompiledBytecode <> nil then
  begin
    FreeMem(FCompiledBytecode);
    FCompiledBytecode := nil;
    FBytecodeSize := 0;
    FCompiled := False;
    WriteLn(Format('[GPU Shader] Bytecode released for shader type %d', [Ord(FShaderType)]));
  end;
end;

{ TGPUShaderCompiler }

constructor TGPUShaderCompiler.Create;
begin
  inherited Create;
  FCompiledShaders := TDictionary<TShaderType, IGPUShader>.Create;
  WriteLn('[GPU Shader] Compiler initialized');
end;

destructor TGPUShaderCompiler.Destroy;
begin
  FCompiledShaders.Clear;
  FCompiledShaders.Free;
  inherited;
end;

function TGPUShaderCompiler.GetShaderSource(ShaderType: TShaderType): string;
begin
  case ShaderType of
    stFractalRender:
      Result := '// Fractal Rendering Compute Shader' + sLineBreak +
                '[numthreads(16, 16, 1)]' + sLineBreak +
                'void FractalRender(uint3 id : SV_DispatchThreadID) { }';
    stHistogramAccumulation:
      Result := '// Histogram Accumulation Compute Shader' + sLineBreak +
                '[numthreads(256, 1, 1)]' + sLineBreak +
                'void AccumulateHistogram(uint3 id : SV_DispatchThreadID) { }';
    stImageComposite:
      Result := '// Image Composite Compute Shader' + sLineBreak +
                '[numthreads(16, 16, 1)]' + sLineBreak +
                'void CompositeImage(uint3 id : SV_DispatchThreadID) { }';
    stQualityMetrics:
      Result := '// Quality Metrics Compute Shader' + sLineBreak +
                '[numthreads(256, 1, 1)]' + sLineBreak +
                'void CalculateMetrics(uint3 id : SV_DispatchThreadID) { }';
  else
    Result := '';
  end;
end;

function TGPUShaderCompiler.CompileShader(ShaderType: TShaderType; const SourceCode: string;
  Flags: TShaderCompilationFlagSet): IGPUShader;
var
  Shader: TGPUShader;
  ActualSource: string;
begin
  Result := nil;
  
  if FCompiledShaders.ContainsKey(ShaderType) then
  begin
    WriteLn(Format('[GPU Shader] Shader type %d already compiled', [Ord(ShaderType)]));
    Result := FCompiledShaders[ShaderType];
    Exit;
  end;
  
  if SourceCode = '' then
    ActualSource := GetShaderSource(ShaderType)
  else
    ActualSource := SourceCode;
  
  Shader := TGPUShader.Create(ShaderType, ActualSource);
  
  if not Shader.Compile(Flags) then
  begin
    FLastError := TGPUError.Create(
      gcShaderCompilationFailed,
      Format('Failed to compile shader type %d', [Ord(ShaderType)])
    );
    Shader.Free;
    Exit;
  end;
  
  FCompiledShaders.Add(ShaderType, Shader);
  Result := Shader;
  
  WriteLn(Format('[GPU Shader] Shader type %d added to cache', [Ord(ShaderType)]));
end;

function TGPUShaderCompiler.GetCompiledShader(ShaderType: TShaderType): IGPUShader;
begin
  if FCompiledShaders.ContainsKey(ShaderType) then
    Result := FCompiledShaders[ShaderType]
  else
    Result := nil;
end;

function TGPUShaderCompiler.ReleaseShader(Shader: IGPUShader): Boolean;
var
  ShaderType: TShaderType;
begin
  Result := False;
  
  if Shader = nil then
    Exit;
  
  ShaderType := Shader.GetShaderType;
  
  if not FCompiledShaders.ContainsKey(ShaderType) then
  begin
    WriteLn(Format('[GPU Shader] Shader type %d not found in cache', [Ord(ShaderType)]));
    Exit;
  end;
  
  WriteLn(Format('[GPU Shader] Releasing shader type %d', [Ord(ShaderType)]));
  
  FCompiledShaders.Remove(ShaderType);
  Result := True;
  
  WriteLn('[GPU Shader] Shader released from cache');
end;

end.

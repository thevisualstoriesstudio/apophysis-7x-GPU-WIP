{
     Apophysis 7X GPU Shader Management

     This program is free software; you can redistribute it and/or modify
     it under the terms of the GNU General Public License as published by
     the Free Software Foundation; either version 2 of the License, or
     (at your option) any later version.
}

unit GPUShaders;

interface

uses
  Windows, Classes, SysUtils;

type
  TShaderCompileError = class(Exception);

  TGPUShader = class
  private
    FCompiledCode: Pointer;
    FCompiledSize: Cardinal;
    FShaderModel: string;
    FEntryPoint: string;
    FLastError: string;
    
  public
    constructor Create;
    destructor Destroy; override;
    
    function CompileFromSource(const Source: string; const EntryPoint: string = 'main';
                               const ShaderModel: string = 'cs_5_0'): boolean;
    function CompileFromFile(const FilePath: string; const EntryPoint: string = 'main';
                             const ShaderModel: string = 'cs_5_0'): boolean;
    
    function GetCompiledCode: Pointer;
    function GetCompiledSize: Cardinal;
    function GetLastError: string;
    
    property CompiledCode: Pointer read GetCompiledCode;
    property CompiledSize: Cardinal read GetCompiledSize;
    property LastError: string read GetLastError;
  end;

  // Shader cache manager for avoiding recompilation
  TGPUShaderCache = class
  private
    FCache: TStringList;
    FCachePath: string;
    
  public
    constructor Create(const CachePath: string = '');
    destructor Destroy; override;
    
    function GetCachedShader(const SourceHash: string; out CompiledCode: Pointer; 
                            out CompiledSize: Cardinal): boolean;
    procedure CacheShader(const SourceHash: string; const CompiledCode: Pointer;
                        const CompiledSize: Cardinal);
    procedure ClearCache;
    
    property CachePath: string read FCachePath write FCachePath;
  end;

implementation

{ TGPUShader }

constructor TGPUShader.Create;
begin
  inherited Create;
  FCompiledCode := nil;
  FCompiledSize := 0;
  FShaderModel := 'cs_5_0';
  FEntryPoint := 'main';
  FLastError := '';
end;

destructor TGPUShader.Destroy;
begin
  if FCompiledCode <> nil then
  begin
    FreeMem(FCompiledCode);
    FCompiledCode := nil;
  end;
  inherited;
end;

function TGPUShader.CompileFromSource(const Source: string; const EntryPoint: string = 'main';
                                     const ShaderModel: string = 'cs_5_0'): boolean;
begin
  // TODO: Phase 2 - Implement D3DCompile wrapper
  // This requires Windows DirectX SDK and D3DCompile.lib
  //
  // Pseudo-code:
  // var
  //   CompiledBlob, ErrorBlob: ID3DBlob;
  //   ShaderBlob: ID3DBlob;
  // begin
  //   HResult := D3DCompile(
  //     PChar(Source),
  //     Length(Source),
  //     'IterationKernel.hlsl',
  //     nil,  // defines
  //     nil,  // includes
  //     PChar(EntryPoint),
  //     PChar(ShaderModel),
  //     0,    // flags
  //     0,    // effectFlags
  //     @CompiledBlob,
  //     @ErrorBlob
  //   );
  //   if Failed(HResult) then
  //   begin
  //     FLastError := ErrorBlob.GetBufferPointer();
  //     Result := False;
  //   end
  //   else
  //   begin
  //     FCompiledSize := CompiledBlob.GetBufferSize();
  //     GetMem(FCompiledCode, FCompiledSize);
  //     Move(CompiledBlob.GetBufferPointer()^, FCompiledCode^, FCompiledSize);
  //     Result := True;
  //   end;
  // end;
  
  FLastError := 'D3DCompile not yet implemented (Phase 2 work)';
  Result := False;
end;

function TGPUShader.CompileFromFile(const FilePath: string; const EntryPoint: string = 'main';
                                   const ShaderModel: string = 'cs_5_0'): boolean;
var
  FileContents: TStringList;
begin
  FileContents := TStringList.Create;
  try
    if FileExists(FilePath) then
    begin
      FileContents.LoadFromFile(FilePath);
      Result := CompileFromSource(FileContents.Text, EntryPoint, ShaderModel);
    end
    else
    begin
      FLastError := 'Shader file not found: ' + FilePath;
      Result := False;
    end;
  finally
    FileContents.Free;
  end;
end;

function TGPUShader.GetCompiledCode: Pointer;
begin
  Result := FCompiledCode;
end;

function TGPUShader.GetCompiledSize: Cardinal;
begin
  Result := FCompiledSize;
end;

function TGPUShader.GetLastError: string;
begin
  Result := FLastError;
end;

{ TGPUShaderCache }

constructor TGPUShaderCache.Create(const CachePath: string = '');
begin
  inherited Create;
  FCache := TStringList.Create;
  FCache.Sorted := True;
  
  if CachePath = '' then
    FCachePath := GetEnvironmentVariable('TEMP') + '\ApophysisGPUShaderCache'
  else
    FCachePath := CachePath;
    
  // Create cache directory if it doesn't exist
  if not DirectoryExists(FCachePath) then
  begin
    try
      CreateDir(FCachePath);
    except
      // If we can't create cache directory, that's okay - just won't cache
    end;
  end;
end;

destructor TGPUShaderCache.Destroy;
begin
  FCache.Free;
  inherited;
end;

function TGPUShaderCache.GetCachedShader(const SourceHash: string; out CompiledCode: Pointer;
                                        out CompiledSize: Cardinal): boolean;
var
  CacheFile: string;
  FileStream: TFileStream;
begin
  Result := False;
  CompiledCode := nil;
  CompiledSize := 0;
  
  CacheFile := FCachePath + '\' + SourceHash + '.bin';
  
  if FileExists(CacheFile) then
  begin
    try
      FileStream := TFileStream.Create(CacheFile, fmOpenRead);
      try
        CompiledSize := FileStream.Size;
        GetMem(CompiledCode, CompiledSize);
        FileStream.Read(CompiledCode^, CompiledSize);
        Result := True;
      finally
        FileStream.Free;
      end;
    except
      // If we can't read cache file, just continue without cache
      if CompiledCode <> nil then
        FreeMem(CompiledCode);
      CompiledCode := nil;
      CompiledSize := 0;
    end;
  end;
end;

procedure TGPUShaderCache.CacheShader(const SourceHash: string; const CompiledCode: Pointer;
                                     const CompiledSize: Cardinal);
var
  CacheFile: string;
  FileStream: TFileStream;
begin
  if not DirectoryExists(FCachePath) then
    Exit;
    
  CacheFile := FCachePath + '\' + SourceHash + '.bin';
  
  try
    FileStream := TFileStream.Create(CacheFile, fmCreate);
    try
      FileStream.Write(CompiledCode^, CompiledSize);
    finally
      FileStream.Free;
    end;
  except
    // If we can't write cache, just continue without caching
  end;
end;

procedure TGPUShaderCache.ClearCache;
var
  SearchRec: TSearchRec;
  FilePath: string;
begin
  if DirectoryExists(FCachePath) then
  begin
    if FindFirst(FCachePath + '\*.bin', faAnyFile, SearchRec) = 0 then
    begin
      repeat
        FilePath := FCachePath + '\' + SearchRec.Name;
        try
          DeleteFile(FilePath);
        except
          // Continue even if we can't delete
        end;
      until FindNext(SearchRec) <> 0;
      FindClose(SearchRec);
    end;
  end;
end;

end.

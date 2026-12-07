unit GPUFlameConverter;

{
  Converts Apophysis TControlPoint flame parameters into TFlameParameterSet
  for use with the GPU rendering adapter.
}

interface

uses
  SysUtils,
  ControlPoint,
  GPUApophysisAdapter;

function ConvertControlPointToFlameParams(const CP: TControlPoint): TFlameParameterSet;

implementation

function ConvertControlPointToFlameParams(const CP: TControlPoint): TFlameParameterSet;
var
  TotalVariations: Integer;
  i: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);

  Result.TransformCount := CP.NumXForms;
  Result.FinalTransformPresent := CP.finalXformEnabled;
  Result.PaletteSize := 256;

  // Count total active variations across all transforms
  TotalVariations := 0;
  for i := 0 to CP.NumXForms - 1 do
    TotalVariations := TotalVariations + CP.xform[i].NumVariations;
  if CP.finalXformEnabled then
    TotalVariations := TotalVariations + CP.finalXform.NumVariations;

  Result.VariationCount := TotalVariations;
end;

end.

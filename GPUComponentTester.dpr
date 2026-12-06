program GPUComponentTester;

{$APPTYPE CONSOLE}

uses
  SysUtils,
  GPUError,
  GPUDevice,
  GPUMemory,
  GPUComputeShader,
  GPUIntegration,
  GPUBatch,
  GPUProgressiveRenderer,
  GPUHistogramAccumulation,
  GPURenderingCheckpoint,
  GPURenderingStateMachine,
  GPUTests,
  GPUIntegrationTests;

var
  TestSuite: IGPUTestSuite;
  IntegrationSuite: IGPUIntegrationTestSuite;
  Results: TArray<TTestResult>;
  IntResults: TArray<TIntegrationTestResult>;
  I: Integer;
  TotalTests: Integer;
  PassedTests: Integer;

begin
  try
    WriteLn('');
    WriteLn('╔════════════════════════════════════════════════════════════╗');
    WriteLn('║          GPU COMPONENT TEST SUITE - COMPREHENSIVE          ║');
    WriteLn('╚════════════════════════════════════════════════════════════╝');
    WriteLn('');
    
    { Run Unit Tests }
    WriteLn('[TEST RUNNER] Running GPU Unit Tests...');
    WriteLn('');
    
    TestSuite := GetTestSuite;
    if not TestSuite.RunAllTests then
      WriteLn('[TEST RUNNER] Unit tests completed with failures');
    
    Results := TestSuite.GetTestResults;
    
    WriteLn('');
    WriteLn('[TEST RUNNER] Unit Test Summary:');
    WriteLn(Format('  Total Unit Tests: %d', [Length(Results)]));
    WriteLn(Format('  Passed: %d', [TestSuite.GetPassCount]));
    WriteLn(Format('  Failed: %d', [TestSuite.GetFailCount]));
    WriteLn('');
    
    { Run Integration Tests }
    WriteLn('[TEST RUNNER] Running GPU Integration Tests...');
    WriteLn('');
    
    IntegrationSuite := TGPUIntegrationTestSuite.Create;
    if not IntegrationSuite.RunFullIntegrationTests then
      WriteLn('[TEST RUNNER] Integration tests completed with failures');
    
    IntResults := IntegrationSuite.GetResults;
    
    WriteLn('');
    WriteLn('[TEST RUNNER] Integration Test Summary:');
    WriteLn(Format('  Total Integration Tests: %d', [Length(IntResults)]));
    
    { Calculate overall pass/fail }
    TotalTests := Length(Results) + Length(IntResults);
    PassedTests := TestSuite.GetPassCount;
    
    for I := 0 to Length(IntResults) - 1 do
      if IntResults[I].Passed then
        Inc(PassedTests);
    
    WriteLn('');
    WriteLn('╔════════════════════════════════════════════════════════════╗');
    WriteLn('║                   FINAL TEST RESULTS                       ║');
    WriteLn('╚════════════════════════════════════════════════════════════╝');
    WriteLn('');
    WriteLn(Format('Total Tests Run:     %d', [TotalTests]));
    WriteLn(Format('Tests Passed:        %d', [PassedTests]));
    WriteLn(Format('Tests Failed:        %d', [TotalTests - PassedTests]));
    WriteLn(Format('Success Rate:        %.1f%%', [(PassedTests / TotalTests) * 100]));
    WriteLn('');
    
    if PassedTests = TotalTests then
    begin
      WriteLn('✓ ALL TESTS PASSED - READY FOR COMMIT');
      WriteLn('');
      ExitCode := 0;
    end
    else
    begin
      WriteLn('✗ SOME TESTS FAILED - REVIEW ERRORS ABOVE');
      WriteLn('');
      ExitCode := 1;
    end;
    
  except
    on E: Exception do
    begin
      WriteLn('[ERROR] Test suite exception: ' + E.Message);
      ExitCode := 1;
    end;
  end;
end.

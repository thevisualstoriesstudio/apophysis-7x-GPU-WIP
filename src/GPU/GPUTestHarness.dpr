program GPUTestHarness;
{$APPTYPE CONSOLE}

uses
  SysUtils,
  GPUTests,
  GPUIntegrationTests;

var
  TestSuite: IGPUTestSuite;
  Results: TArray<TTestResult>;
  i: Integer;
  PassCount, FailCount: Integer;

begin
  try
    WriteLn('');
    WriteLn('========================================');
    WriteLn('GPU Framework Unit Test Harness');
    WriteLn('========================================');
    WriteLn('');

    TestSuite := GetTestSuite;

    WriteLn('Running tests...');
    WriteLn('');

    if TestSuite.RunAllTests then
    begin
      Results := TestSuite.GetTestResults;
      PassCount := TestSuite.GetPassCount;
      FailCount := TestSuite.GetFailCount;

      WriteLn('');
      WriteLn('========================================');
      WriteLn('Test Results');
      WriteLn('========================================');
      WriteLn('');

      for i := 0 to Length(Results) - 1 do
      begin
        if Results[i].Passed then
          WriteLn(Format('[PASS] %s (%d ms)', [Results[i].TestName, Results[i].ExecutionTimeMs]))
        else
          WriteLn(Format('[FAIL] %s: %s', [Results[i].TestName, Results[i].ErrorMessage]));
      end;

      WriteLn('');
      WriteLn('========================================');
      WriteLn(Format('Passed: %d', [PassCount]));
      WriteLn(Format('Failed: %d', [FailCount]));
      WriteLn('========================================');
      WriteLn('');

      if FailCount = 0 then
      begin
        WriteLn('✓ ALL TESTS PASSED');
        WriteLn('');
        WriteLn('Phase 4A complete. Ready for Phase 4B: GUI Integration');
        ExitCode := 0;
      end
      else
      begin
        WriteLn('✗ SOME TESTS FAILED');
        WriteLn('');
        WriteLn('Fix failures before proceeding to Phase 4B');
        ExitCode := 1;
      end;
    end
    else
    begin
      WriteLn('✗ TEST SUITE EXECUTION FAILED');
      ExitCode := 2;
    end;

  except
    on E: Exception do
    begin
      WriteLn('ERROR: ' + E.Message);
      ExitCode := 3;
    end;
  end;

end.

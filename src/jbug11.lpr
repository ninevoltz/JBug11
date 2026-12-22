program JBug11;

uses
  {$IFNDEF MSWINDOWS} CThreads, {$ENDIF}
  Interfaces, SysUtils, // LCL widgetset
  Forms,
  TypeDefs in 'TypeDefs.pas',
  MiscUnit in 'MiscUnit.pas',
  SettingsUnit in 'SettingsUnit.pas' {SettingsForm},
  CFGUnit in 'CFGUnit.pas',
  FileUnit in 'FileUnit.pas',
  InitUnit in 'InitUnit.pas',
  CheckUnit in 'CheckUnit.pas',
  MemUnit in 'MemUnit.pas' {MapForm},
  Main in 'Main.pas' {MainForm},
  Comms1 in 'Comms1.pas' {CommsForm},
  AddToWatchUnit in 'AddToWatchUnit.pas' {AddToWatchForm},
  CalcUnit in 'CalcUnit.pas' {CalcForm},
  SymbolUnit in 'SymbolUnit.pas' {SymbolForm},
  AboutUnit in 'AboutUnit.pas' {AboutBox},
  VIUnit in 'VIUnit.pas',
  CmdUnit in 'CmdUnit.pas',
  LookupUnit in 'LookupUnit.pas',
  ConfigUnit in 'ConfigUnit.pas',
  UnAsmUnit in 'UnAsmUnit.pas',
  MMUnit in 'MMUnit.pas',
  RegUnit in 'RegUnit.pas',
  VerifyUnit in 'VerifyUnit.pas',
  SaveUnit in 'SaveUnit.pas' {SaveAddrForm},
  EraseUnit in 'EraseUnit.pas',
  AsciiUnit in 'AsciiUnit.pas' {AsciiForm},
  RunTraceUnit in 'RunTraceUnit.pas',
  MacroUnit in 'MacroUnit.pas' {MEForm},
  PauseUnit in 'PauseUnit.pas',
  ERUnit in 'ERUnit.pas' {ERDialog},
  ImportUnit in 'ImportUnit.pas' {ImportForm},
  PreviewUnit in 'PreviewUnit.pas' {PreviewForm},
  RegRW in 'RegRW.pas',
  BPUnit in 'BPUnit.pas',
  FillUnit in 'FillUnit.pas',
  DupUnit in 'DupUnit.pas',
  CompUnit in 'CompUnit.pas',
  CRCUnit in 'CRCUnit.pas',
  FindUnit in 'FindUnit.pas',
  TermUnit in 'TermUnit.pas' {TermForm},
  TermSettingsUnit in 'TermSettingsUnit.pas' {TermSettingsForm},
  AddBPUnit in 'AddBPUnit.pas' {AddBPForm},
  MemRW in 'MemRW.pas',
  LoadUnit in 'LoadUnit.pas' {LoadAddrForm},
  IndRW in 'IndRW.pas',
  ExecUnit in 'ExecUnit.pas',
  ClearUnit in 'ClearUnit.pas';



begin
  Application.Initialize;
  Application.Title := 'JBug11';
  try Application.CreateForm(TMainForm, MainForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TMainForm: ', E.Message); end;

  try Application.CreateForm(TMapForm, MapForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TMapForm: ', E.Message); end;

  try Application.CreateForm(TAddToWatchForm, AddToWatchForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TAddToWatchForm: ', E.Message); end;

  try Application.CreateForm(TCommsForm, CommsForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TCommsForm: ', E.Message); end;

  try Application.CreateForm(TCalcForm, CalcForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TCalcForm: ', E.Message); end;

  try Application.CreateForm(TSymbolForm, SymbolForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TSymbolForm: ', E.Message); end;

  try Application.CreateForm(TAboutBox, AboutBox) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TAboutBox: ', E.Message); end;

  try Application.CreateForm(TSaveAddrForm, SaveAddrForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TSaveAddrForm: ', E.Message); end;

  try Application.CreateForm(TAsciiForm, AsciiForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TAsciiForm: ', E.Message); end;

  try Application.CreateForm(TMEForm, MEForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TMEForm: ', E.Message); end;

  try Application.CreateForm(TImportForm, ImportForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TImportForm: ', E.Message); end;

  try Application.CreateForm(TERDialog, ERDialog) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TERDialog: ', E.Message); end;

  try Application.CreateForm(TPreviewForm, PreviewForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TPreviewForm: ', E.Message); end;

  try Application.CreateForm(TTermForm, TermForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TTermForm: ', E.Message); end;

  try Application.CreateForm(TTermSettingsForm, TermSettingsForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TTermSettingsForm: ', E.Message); end;

  try Application.CreateForm(TAddBPForm, AddBPForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TAddBPForm: ', E.Message); end;

  try Application.CreateForm(TSettingsForm, SettingsForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TSettingsForm: ', E.Message); end;

  try Application.CreateForm(TLoadAddrForm, LoadAddrForm) except on E: Exception do
    Writeln(ErrOutput, 'FORMFAIL TLoadAddrForm: ', E.Message); end;

  Application.Run;
end.

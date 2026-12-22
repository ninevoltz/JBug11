program JBug11;

uses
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
  OKCANCL1 in '..\..\ObjRepos\OKCANCL1.PAS' {OKBottomDlg},
  ExecUnit in 'ExecUnit.pas',
  ClearUnit in 'ClearUnit.pas';

{$R *.RES}

begin
  Application.Initialize;
  Application.Title := 'JBug11';
  Application.CreateForm(TMainForm, MainForm);
  Application.CreateForm(TMapForm, MapForm);
  Application.CreateForm(TAddToWatchForm, AddToWatchForm);
  Application.CreateForm(TCommsForm, CommsForm);
  Application.CreateForm(TCalcForm, CalcForm);
  Application.CreateForm(TSymbolForm, SymbolForm);
  Application.CreateForm(TAboutBox, AboutBox);
  Application.CreateForm(TSaveAddrForm, SaveAddrForm);
  Application.CreateForm(TAsciiForm, AsciiForm);
  Application.CreateForm(TMEForm, MEForm);
  Application.CreateForm(TImportForm, ImportForm);
  Application.CreateForm(TERDialog, ERDialog);
  Application.CreateForm(TPreviewForm, PreviewForm);
  Application.CreateForm(TTermForm, TermForm);
  Application.CreateForm(TTermSettingsForm, TermSettingsForm);
  Application.CreateForm(TAddBPForm, AddBPForm);
  Application.CreateForm(TSettingsForm, SettingsForm);
  Application.CreateForm(TLoadAddrForm, LoadAddrForm);
  Application.Run;
end.

#define AppName "GVSX Mod v2.7.1 (EA FC 26) TU1.1.3"
#define AppVersion "1.0"
#define AppPublisher "GVSX"
#define ServerURL "https://gvsx-licensing.onrender.com/api/activate"

[Setup]
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={userdesktop}\{#AppName}
OutputBaseFilename=GVSX Mod v2.7.1 (EA FC 26) TU1.1.3
Compression=lzma
SolidCompression=yes
WizardStyle=modern
SetupIconFile="icon.ico"
WizardImageFile="branding.bmp"
WizardSmallImageFile="logo.bmp"
LicenseFile="license.txt"
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
DisableWelcomePage=no
DisableReadyPage=no
DisableDirPage=no
DisableFinishedPage=no

[Languages]
Name: "portuguese"; MessagesFile: "compiler:Languages\\BrazilianPortuguese.isl"

[Files]
Source: "hwid.vbs"; DestDir: "{tmp}"; Flags: dontcopy
Source: "license.txt"; DestDir: "{tmp}"; Flags: dontcopy
Source: "GVSX Mod v2.7.1 (EA FC 26) TU1.1.3\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs
Source: "icon.ico"; DestDir: "{app}"; Flags: dontcopy
Source: "branding.bmp"; DestDir: "{app}"; Flags: dontcopy
Source: "logo.bmp"; DestDir: "{app}"; Flags: dontcopy

[Code]
var
  UserInfoPage, ValidationPage: TWizardPage;
  EditNome, EditEmail, EditSerial1, EditSerial2, EditSerial3: TEdit;
  LabelNome, LabelEmail, LabelSerial: TLabel;
  DashLabel1, DashLabel2: TLabel;
  ValidationLabel: TLabel;
  ProgressBar: TNewProgressBar;
  ValidatedSerial: String;

// Declaração da função SetFileAttributes (necessária para o atributo oculto)
function SetFileAttributes(lpFileName: String; dwFileAttributes: DWORD): Boolean;
  external 'SetFileAttributesA@kernel32.dll stdcall';
  
procedure ExitProcess(uExitCode: Integer);
  external 'ExitProcess@kernel32.dll stdcall';  
  
const
  WM_CLOSE = $0010;
  
var
  AllowClose: Boolean;    

function GetHWID(): String;
var
  ResultCode: Integer;
  VBScriptPath, OutputPath: String;
  FileLines: TArrayOfString;
begin
  VBScriptPath := ExpandConstant('{tmp}\hwid.vbs');
  ExtractTemporaryFile('hwid.vbs');
  OutputPath := ExpandConstant('{tmp}\hwid_result.txt');

  if Exec(ExpandConstant('{sys}\cscript.exe'),
    '//B //Nologo "' + VBScriptPath + '" "' + OutputPath + '"',
    '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
  begin
    if LoadStringsFromFile(OutputPath, FileLines) then
      Result := Trim(FileLines[0])
    else
      Result := 'UNKNOWN';
  end
  else
    Result := 'ERROR';
end;

function HTTPPostJSON(URL, JSONData: String): String;
var
  WinHttpReq: Variant;
begin
  Result := '';
  try
    WinHttpReq := CreateOleObject('WinHttp.WinHttpRequest.5.1');
    WinHttpReq.Option(4) := 13056;
    WinHttpReq.Open('POST', URL, False);
    WinHttpReq.SetRequestHeader('Content-Type', 'application/json');
    WinHttpReq.Send(JSONData);
    Result := WinHttpReq.ResponseText;
  except
    MsgBox('Falha ao conectar ao servidor GVSX. Verifique sua conexão e tente novamente.' + #13#10 +
      'URL: ' + URL, mbError, MB_OK);
  end;
end;

function FindPosEx(const SubStr, Str: String; Offset: Integer): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := Offset to Length(Str) do
  begin
    if Copy(Str, i, Length(SubStr)) = SubStr then
    begin
      Result := i;
      Exit;
    end;
  end;
end;

procedure SplitSerial(const Serial: String; var Part1, Part2, Part3: String);
var
  p1, p2: Integer;
begin
  Part1 := '';
  Part2 := '';
  Part3 := '';
  p1 := Pos('-', Serial);
  if p1 > 0 then
  begin
    Part1 := Copy(Serial, 1, p1 - 1);
    p2 := FindPosEx('-', Serial, p1 + 1);
    if p2 > 0 then
    begin
      Part2 := Copy(Serial, p1 + 1, p2 - p1 - 1);
      Part3 := Copy(Serial, p2 + 1, Length(Serial));
    end;
  end;
end;

function GetClipboardText(): String;
var
  Clip: Variant;
begin
  try
    Clip := CreateOleObject('htmlfile');
    Result := Clip.parentWindow.clipboardData.GetData('text');
  except
    Result := '';
  end;
end;

procedure AutoFillSerial();
var
  ClipSerial, Part1, Part2, Part3: String;
  p1, p2: Integer;
begin
  ClipSerial := Trim(GetClipboardText());
  if Pos('-', ClipSerial) > 0 then
  begin
    StringChange(ClipSerial, ' ', '');
    StringChange(ClipSerial, #13, '');
    StringChange(ClipSerial, #10, '');

    // Divide o serial em 3 partes
    p1 := Pos('-', ClipSerial);
    if p1 > 0 then
    begin
      Part1 := Copy(ClipSerial, 1, p1 - 1);
      p2 := Pos('-', Copy(ClipSerial, p1 + 1, Length(ClipSerial))) + p1;
      if p2 > p1 then
      begin
        Part2 := Copy(ClipSerial, p1 + 1, p2 - p1 - 1);
        Part3 := Copy(ClipSerial, p2 + 1, Length(ClipSerial));
      end;
    end;

    if (Part1 <> '') and (Part2 <> '') and (Part3 <> '') then
    begin
      EditSerial1.Text := Part1;
      EditSerial2.Text := Part2;
      EditSerial3.Text := Part3;
      MsgBox('Serial detectado automaticamente da área de transferência.', mbInformation, MB_OK);
    end;
  end;
end;

procedure CreateLogFile(const DirPath: String);
var
  LogFileName, LogFilePath, LogContent, Cmd: String;
  i: Integer;
begin
  // Gera um nome aleatório de 8 caracteres + .dat
  for i := 1 to 8 do
    LogFileName := LogFileName + Chr(Random(26) + Ord('a'));

  LogFileName := LogFileName + '.dat';
  LogFilePath := DirPath + '\' + LogFileName;

  // Conteúdo do log (serial validado)
  LogContent := ValidatedSerial;

  // Cria o arquivo normalmente
  if SaveStringToFile(LogFilePath, LogContent, False) then
  begin
    // Usa o cmd.exe para definir o atributo oculto (método confiável)
    Cmd := ExpandConstant('{cmd}') + ' /C attrib +h +r "' + LogFilePath + '"';
    Exec(ExpandConstant('{cmd}'), '/C attrib +h +r "' + LogFilePath + '"', '', SW_HIDE, ewWaitUntilTerminated, i);
  end;
end;

// Chamada principal após a instalação dos arquivos



// Função recursiva para criar o log em todos os subdiretórios
procedure CreateLogFileInAllDirs(const DirPath: String);
var
  FindRec: TFindRec;
begin
  // Cria o log no diretório atual
  CreateLogFile(DirPath);

  // Percorre todos os arquivos e subdiretórios
  if FindFirst(DirPath + '\*', FindRec) then
  begin
    try
      repeat
        // Ignora "." e ".."
        if (FindRec.Name <> '.') and (FindRec.Name <> '..') then
        begin
          // Verifica se é um diretório (bit 4 = 16)
          if (FindRec.Attributes and FILE_ATTRIBUTE_DIRECTORY) <> 0 then
          begin
            // Chamada recursiva para o subdiretório
            CreateLogFileInAllDirs(DirPath + '\' + FindRec.Name);
          end;
        end;
      until not FindNext(FindRec);
    finally
      FindClose(FindRec);
    end;
  end;
end;




procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    // Inicia o processo de criação de log em todos os subdiretórios
    CreateLogFileInAllDirs(ExpandConstant('{app}'));
  end;
end;

// ================================================
// Fecha o instalador completamente ao clicar no "X"
// ================================================
procedure HandleCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  // Se a flag AllowClose já estiver definida, permite o fechamento imediato
  if AllowClose then
  begin
    CanClose := True;
    Exit;
  end;

  // Se estiver na página de validação e o usuário tentar fechar
  if (WizardForm.CurPageID = ValidationPage.ID) then
  begin
    // 1. Exibe a mensagem de cancelamento
    MsgBox('Instalação cancelada.', mbInformation, MB_OK);

    // 2. Define a flag para permitir o fechamento no próximo ciclo (redundante, mas seguro)
    AllowClose := True;
    
    // 3. Permite o fechamento no próximo ciclo
    CanClose := True; 
    
    // 4. Encerra o processo de vez para garantir o fechamento
    ExitProcess(0); // <--- ESTA LINHA GARANTE O FECHAMENTO IMEDIATO
  end
  else
    CanClose := True;
end;

procedure InitializeWizard();
begin
  WizardForm.Caption := 'Instalador GVSX Mod 26 Licensing';
  WizardForm.WelcomeLabel1.Caption := 'Bem-vindo ao Instalador Oficial GVSX Licensing!';
  WizardForm.WelcomeLabel2.Caption :=
    'Antes de iniciar, certifique-se de:' + #13#10 +
    '  • Ter conexão com a internet para validar sua licença;' + #13#10 +
    '  • Fechar o jogo EA FC 26 e outros programas abertos;' + #13#10 +
    '  • Ter espaço livre suficiente no local de instalação.' + #13#10#13#10 +
    'Clique em Avançar para continuar.';

  UserInfoPage := CreateCustomPage(wpLicense, 'Registrar / Validação', 'Informe seus dados e o serial recebido por e-mail.');
  
  ValidationPage := CreateCustomPage(UserInfoPage.ID, 'Validando Licença', '');
  
  WizardForm.OnCloseQuery := @HandleCloseQuery;

  LabelNome := TLabel.Create(WizardForm);
  LabelNome.Parent := UserInfoPage.Surface;
  LabelNome.Caption := 'Nome completo:';
  LabelNome.Top := 8;

  EditNome := TEdit.Create(WizardForm);
  EditNome.Parent := UserInfoPage.Surface;
  EditNome.Top := LabelNome.Top + 18;
  EditNome.Width := 350;

  LabelEmail := TLabel.Create(WizardForm);
  LabelEmail.Parent := UserInfoPage.Surface;
  LabelEmail.Caption := 'E-mail:';
  LabelEmail.Top := EditNome.Top + 30;

  EditEmail := TEdit.Create(WizardForm);
  EditEmail.Parent := UserInfoPage.Surface;
  EditEmail.Top := LabelEmail.Top + 18;
  EditEmail.Width := 350;

  LabelSerial := TLabel.Create(WizardForm);
  LabelSerial.Parent := UserInfoPage.Surface;
  LabelSerial.Caption := 'Serial de instalação:';
  LabelSerial.Top := EditEmail.Top + 35;

  EditSerial1 := TEdit.Create(WizardForm);
  EditSerial1.Parent := UserInfoPage.Surface;
  EditSerial1.Top := LabelSerial.Top + 18;
  EditSerial1.Width := 60;
  EditSerial1.MaxLength := 6;

  DashLabel1 := TLabel.Create(WizardForm);
  DashLabel1.Parent := UserInfoPage.Surface;
  DashLabel1.Caption := '-';
  DashLabel1.Left := EditSerial1.Left + EditSerial1.Width + 6;
  DashLabel1.Top := EditSerial1.Top + 4;

  EditSerial2 := TEdit.Create(WizardForm);
  EditSerial2.Parent := UserInfoPage.Surface;
  EditSerial2.Left := DashLabel1.Left + 10;
  EditSerial2.Top := EditSerial1.Top;
  EditSerial2.Width := 80;
  EditSerial2.MaxLength := 8;

  DashLabel2 := TLabel.Create(WizardForm);
  DashLabel2.Parent := UserInfoPage.Surface;
  DashLabel2.Caption := '-';
  DashLabel2.Left := EditSerial2.Left + EditSerial2.Width + 6;
  DashLabel2.Top := EditSerial1.Top + 4;

  EditSerial3 := TEdit.Create(WizardForm);
  EditSerial3.Parent := UserInfoPage.Surface;
  EditSerial3.Left := DashLabel2.Left + 10;
  EditSerial3.Top := EditSerial1.Top;
  EditSerial3.Width := 70;
  EditSerial3.MaxLength := 7;
  
  ValidationLabel := TLabel.Create(WizardForm);
  ValidationLabel.Parent := ValidationPage.Surface;
  ValidationLabel.Caption := 'Validando sua licença online...';
  ValidationLabel.Left := 0;
  ValidationLabel.Top := 40;
  ValidationLabel.Font.Style := [fsBold];
  ValidationLabel.Font.Color := clWindowText;
  ValidationLabel.Font.Size := 10;
  ValidationLabel.AutoSize := True;

  ProgressBar := TNewProgressBar.Create(WizardForm);
  ProgressBar.Parent := ValidationPage.Surface;
  ProgressBar.Left := 0;
  ProgressBar.Top := ValidationLabel.Top + 25;
  ProgressBar.Width := 400;
  ProgressBar.Height := 20;  // <-- altura aumentada
  ProgressBar.Style := npbstNormal;
  ProgressBar.Position := 0;
  ProgressBar.Max := 100;
  ProgressBar.Visible := False;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Nome, Email, Serial, HWID, JSONData, Response, ServerMessage: String;
  msgStart, msgEnd, i: Integer;
begin
  Result := True;

  if CurPageID = UserInfoPage.ID then
  begin
    Nome := Trim(EditNome.Text);
    Email := Trim(EditEmail.Text);
    Serial := Trim(EditSerial1.Text) + '-' + Trim(EditSerial2.Text) + '-' + Trim(EditSerial3.Text);

    if (Nome = '') or (Email = '') or (Serial = '--') then
    begin
      MsgBox('Por favor, preencha todos os campos antes de continuar.', mbError, MB_OK);
      Result := False;
      Exit;
    end;
  end;
end;

// Agora sim, fora da função:
procedure CurPageChanged(CurPageID: Integer);
var
  Nome, Email, Serial, HWID, JSONData, Response, ServerMessage: String;
  msgStart, msgEnd, i: Integer;
begin
  // Quando o usuário estiver na página de registro, tenta detectar o serial
  if (UserInfoPage <> nil) and (CurPageID = UserInfoPage.ID) then
    AutoFillSerial();
    
  // NOVO BLOCO: Lógica de Validação na ValidationPage
  if (ValidationPage <> nil) and (CurPageID = ValidationPage.ID) then
  begin
    // 1. Garante que a barra de progresso e o rótulo de validação estejam visíveis
    ValidationLabel.Visible := True;
    ProgressBar.Visible := True;
    WizardForm.NextButton.Enabled := False;
    WizardForm.BackButton.Enabled := False;
    WizardForm.CancelButton.Enabled := False;
    
    ValidationLabel.Caption := 'Validando licença online...';
    ProgressBar.Position := 0;
    ProgressBar.Update;
    
    // 2. Coleta os dados (os campos de edição ainda estão preenchidos)
    Nome := Trim(EditNome.Text);
    Email := Trim(EditEmail.Text);
    Serial := Trim(EditSerial1.Text) + '-' + Trim(EditSerial2.Text) + '-' + Trim(EditSerial3.Text);
    
    HWID := GetHWID();

    JSONData := '{' +
      '"name":"' + Nome + '",' +
      '"email":"' + Email + '",' +
      '"serial":"' + Serial + '",' +
      '"hwid":"' + HWID + '"' +
    '}';

    // 3. Simulação de progresso (opcional, mas mantém a barra indeterminada)
    for i := 1 to 40 do
    begin
      Sleep(80);
      ProgressBar.Position := (i * 3) mod 100;
      ProgressBar.Update;
    end;

    // 4. Chamada real ao servidor (esta linha bloqueia, mas a página já está visível)
    Response := HTTPPostJSON('{#ServerURL}', JSONData);

    if Pos('"ok"', LowerCase(Response)) > 0 then
    begin
      // Lógica de Sucesso
      // ... (Mantenha o código de extração de mensagem e finalização de progresso)
      
      // Extrai a mensagem retornada pelo servidor (sem PosEx)
      msgStart := Pos('"message":"', Response);
      if msgStart > 0 then
      begin
        msgStart := msgStart + Length('"message":"');
        msgEnd := msgStart;
        while (msgEnd <= Length(Response)) and (Copy(Response, msgEnd, 1) <> '"') do
          msgEnd := msgEnd + 1;
        ServerMessage := Copy(Response, msgStart, msgEnd - msgStart);
      end;

      if ServerMessage <> '' then
        ValidationLabel.Caption := ServerMessage
      else
        ValidationLabel.Caption := 'Licença validada com sucesso.';

      for i := ProgressBar.Position to 100 do
      begin
        ProgressBar.Position := i;
        Sleep(10);
      end;

      Sleep(800);
      MsgBox('✅ ' + ValidationLabel.Caption, mbInformation, MB_OK);
      
      ValidatedSerial := Serial;
      
      // Habilita o botão "Avançar" para continuar a instalação
      WizardForm.NextButton.Enabled := True;
      
      // Força o avanço para a próxima página (que será a de seleção de diretório)
      // // // WizardForm.Next; // Removido para evitar o avanço forçado // Removido para evitar o avanço forçado // Removido para evitar o avanço forçado
      
      // Força o avanço para a próxima página (que será a de seleção de diretório)
      // // // WizardForm.Next; // Removido para evitar o avanço forçado // Removido para evitar o avanço forçado // Removido para evitar o avanço forçado
    end
    else
    begin
     if Pos('"blocked"', LowerCase(Response)) > 0 then
      begin
      // ==============================
      // Lógica de bloqueio de licença
      // ==============================
      ValidationLabel.Caption := '❌ Serial bloqueado por uso em outro computador.';
      ProgressBar.Visible := False;
      MsgBox('Este serial foi bloqueado automaticamente por uso em outro computador.', mbError, MB_OK);
      Exit;
    end
    else
    begin
      // Lógica de Falha
      MsgBox('Licença inválida.', mbError, MB_OK);
      
      // Oculta os controles de validação novamente
      ValidationLabel.Visible := False;
      ProgressBar.Visible := False;
      
      // Os botões serão reabilitados automaticamente ao voltar para a página anterior
      // O usuário terá que clicar manualmente no botão "Voltar"
    end;
  end;
  end;
end;
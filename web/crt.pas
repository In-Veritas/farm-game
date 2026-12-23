{ crt para o navegador (pas2js).

  Implementa a parte da unit crt que o Farm Game usa, desenhando numa grade
  de caracteres dentro da pagina. Write/WriteLn do jogo sao capturados pelo
  SetWriteCallBack e escritos na posicao do cursor, com a cor atual.

  Delay e ReadKey sao async: no navegador nao da para bloquear a pagina.
  O web/build.py marca como async as rotinas do jogo que as chamam. }
unit crt;

{$mode objfpc}

interface

uses JS, Web;

const
  Black = 0; Blue = 1; Green = 2; Cyan = 3; Red = 4; Magenta = 5; Brown = 6;
  LightGray = 7; DarkGray = 8; LightBlue = 9; LightGreen = 10; LightCyan = 11;
  LightRed = 12; LightMagenta = 13; Yellow = 14; White = 15;

  ScreenCols = 100;
  ScreenRows = 34;

procedure TextColor(c: Byte);
procedure TextBackground(c: Byte);
procedure LowVideo;
procedure HighVideo;
procedure NormVideo;
procedure CursorOn;
procedure CursorOff;
procedure ClrScr;
procedure ClrEol;
procedure GotoXY(x, y: Integer);
function WhereX: Integer;
function WhereY: Integer;
function KeyPressed: Boolean;
function ReadKey: Char; async;
procedure Delay(ms: Integer); async;

{ Para a pagina: elemento onde o jogo e desenhado. }
procedure AttachScreen(el: TJSElement);

implementation

uses SysUtils;

var
  Chars: array of string;      // um caractere por celula
  Attrs: array of Integer;     // cor de cada celula
  DirtyRow: array of Boolean;
  CurX, CurY, CurAttr: Integer;
  Keys: array of string;       // fila de teclas (cada item: 1 caractere)
  Screen: TJSElement;
  RowEls: array of TJSElement;
  RenderQueued: Boolean;
  InputEl: TJSElement;

procedure QueueRender; forward;

function Sleep(ms: Integer): TJSPromise;
begin
  Result := TJSPromise.New(
    procedure(resolve, reject: TJSPromiseResolver)
    begin
      window.setTimeout(procedure begin resolve(true); end, ms);
    end);
end;

procedure MarkRow(y: Integer);
begin
  DirtyRow[y] := True;
  QueueRender;
end;

procedure ClearRow(y: Integer);
var
  x: Integer;
begin
  for x := 0 to ScreenCols - 1 do
  begin
    Chars[y * ScreenCols + x] := ' ';
    Attrs[y * ScreenCols + x] := LightGray;
  end;
  MarkRow(y);
end;

procedure ScrollUp;
var
  i, y: Integer;
begin
  for i := 0 to (ScreenRows - 1) * ScreenCols - 1 do
  begin
    Chars[i] := Chars[i + ScreenCols];
    Attrs[i] := Attrs[i + ScreenCols];
  end;
  ClearRow(ScreenRows - 1);
  for y := 0 to ScreenRows - 1 do DirtyRow[y] := True;
  QueueRender;
end;

procedure NewLine;
begin
  CurX := 1;
  Inc(CurY);
  if CurY > ScreenRows then
  begin
    ScrollUp;
    CurY := ScreenRows;
  end;
end;

procedure PutChar(c: string);
var
  i: Integer;
begin
  if CurX > ScreenCols then NewLine;
  i := (CurY - 1) * ScreenCols + (CurX - 1);
  Chars[i] := c;
  Attrs[i] := CurAttr;
  MarkRow(CurY - 1);
  Inc(CurX);
end;

procedure WriteText(S: JSValue; NewLineAfter: Boolean);
var
  t: string;
  i: Integer;
begin
  t := String(S);
  for i := 1 to Length(t) do
    case t[i] of
      #10: NewLine;
      #13: CurX := 1;
    else
      PutChar(t[i]);
    end;
  if NewLineAfter then NewLine;
end;

procedure TextColor(c: Byte);
begin
  CurAttr := c and 15;
end;

procedure TextBackground(c: Byte);
begin
  // o jogo so usa fundo preto
end;

procedure LowVideo; begin end;
procedure HighVideo; begin end;
procedure NormVideo; begin CurAttr := LightGray; end;
procedure CursorOn; begin end;
procedure CursorOff; begin end;

procedure ClrScr;
var
  y: Integer;
begin
  for y := 0 to ScreenRows - 1 do ClearRow(y);
  CurX := 1;
  CurY := 1;
end;

procedure ClrEol;
var
  x: Integer;
begin
  for x := CurX to ScreenCols do
  begin
    Chars[(CurY - 1) * ScreenCols + x - 1] := ' ';
    Attrs[(CurY - 1) * ScreenCols + x - 1] := LightGray;
  end;
  MarkRow(CurY - 1);
end;

procedure GotoXY(x, y: Integer);
begin
  // como no crt: coordenadas fora da tela sao ignoradas
  if (x >= 1) and (x <= ScreenCols) and (y >= 1) and (y <= ScreenRows) then
  begin
    CurX := x;
    CurY := y;
  end;
end;

function WhereX: Integer;
begin
  Result := CurX;
end;

function WhereY: Integer;
begin
  Result := CurY;
end;

function KeyPressed: Boolean;
begin
  Result := Length(Keys) > 0;
end;

function ReadKey: Char; async;
var
  k: string;
begin
  while Length(Keys) = 0 do
    await(JSValue, Sleep(15));
  k := Keys[0];
  Delete(Keys, 0, 1);
  Result := k[1];
end;

procedure Delay(ms: Integer); async;
begin
  await(JSValue, Sleep(ms));
end;

procedure PushKey(k: string);
begin
  if Length(Keys) < 64 then
    TJSArray(Keys).push(k);
end;

{ ---------- desenho ---------- }

function RowHTML(y: Integer): string;
var
  x, a, last: Integer;
  c, run: string;
begin
  Result := '';
  run := '';
  last := -1;
  for x := 0 to ScreenCols - 1 do
  begin
    a := Attrs[y * ScreenCols + x];
    c := Chars[y * ScreenCols + x];
    if c = ' ' then a := last;          // espaco nao muda de cor
    if (a <> last) and (last <> -1) then
    begin
      Result := Result + '<span class="c' + IntToStr(last) + '">' + run + '</span>';
      run := '';
    end;
    if last = -1 then last := a else if a <> last then last := a;
    if c = '<' then c := '&lt;'
    else if c = '>' then c := '&gt;'
    else if c = '&' then c := '&amp;';
    run := run + c;
  end;
  if last = -1 then last := LightGray;
  Result := Result + '<span class="c' + IntToStr(last) + '">' + run + '</span>';
end;

procedure Render;
var
  y: Integer;
begin
  RenderQueued := False;
  if Screen = nil then Exit;
  for y := 0 to ScreenRows - 1 do
    if DirtyRow[y] then
    begin
      RowEls[y].innerHTML := RowHTML(y);
      DirtyRow[y] := False;
    end;
end;

procedure QueueRender;
begin
  if RenderQueued then Exit;
  RenderQueued := True;
  window.requestAnimationFrame(procedure(t: Double) begin Render; end);
end;

{ ---------- teclado ---------- }

procedure OnKey(Event: TJSEvent);
var
  k: string;
  ev: TJSKeyboardEvent;
begin
  ev := TJSKeyboardEvent(Event);
  if ev.ctrlKey or ev.altKey or ev.metaKey then Exit;
  k := ev.key;
  if k = 'Enter' then PushKey(#13)
  else if k = 'Backspace' then PushKey(#8)
  else if k = 'Escape' then PushKey(#27)
  else if (k = 'ArrowUp') or (k = 'ArrowDown') or (k = 'ArrowLeft') or (k = 'ArrowRight') then
  begin
    PushKey(#0);
    if k = 'ArrowUp' then PushKey('H') else if k = 'ArrowDown' then PushKey('P')
    else if k = 'ArrowLeft' then PushKey('K') else PushKey('M');
  end
  else if Length(k) = 1 then PushKey(k)
  else Exit;
  ev.preventDefault;
end;

// teclados virtuais (celular) nem sempre mandam keydown com a tecla certa
procedure OnInput(Event: TJSEvent);
var
  v: string;
  i: Integer;
begin
  v := String(TJSObject(InputEl)['value']);
  for i := 1 to Length(v) do PushKey(v[i]);
  TJSObject(InputEl)['value'] := '';
end;

procedure OnClick(Event: TJSEvent);
begin
  TJSHTMLElement(InputEl).focus;
end;

procedure AttachScreen(el: TJSElement);
var
  y: Integer;
  row, input: TJSElement;
begin
  Screen := el;
  el.innerHTML := '';
  SetLength(RowEls, ScreenRows);
  for y := 0 to ScreenRows - 1 do
  begin
    row := document.createElement('div');
    row.className := 'farm-row';
    el.appendChild(row);
    RowEls[y] := row;
    DirtyRow[y] := True;
  end;
  // campo invisivel: recebe o teclado (inclusive o virtual, no celular)
  input := document.createElement('textarea');
  input.className := 'farm-input';
  input.setAttribute('aria-label', 'Game input');
  input.setAttribute('autocapitalize', 'off');
  input.setAttribute('autocomplete', 'off');
  input.setAttribute('spellcheck', 'false');
  el.appendChild(input);
  InputEl := input;
  input.addEventListener('keydown', TJSRawEventHandler(@OnKey));
  input.addEventListener('input', TJSRawEventHandler(@OnInput));
  el.addEventListener('click', TJSRawEventHandler(@OnClick));
  QueueRender;
end;

procedure InitScreen;
var
  y: Integer;
begin
  SetLength(Chars, ScreenCols * ScreenRows);
  SetLength(Attrs, ScreenCols * ScreenRows);
  SetLength(DirtyRow, ScreenRows);
  for y := 0 to ScreenRows - 1 do ClearRow(y);
  CurX := 1;
  CurY := 1;
  CurAttr := LightGray;
  SetLength(Keys, 0);
  SetWriteCallBack(@WriteText);
  // a pagina so precisa ter um elemento com id="farmgame-screen"
  if document.getElementById('farmgame-screen') <> nil then
    AttachScreen(document.getElementById('farmgame-screen'));
end;

initialization
  InitScreen;
end.

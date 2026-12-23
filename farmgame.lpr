program FarmGame;
{$mode objfpc}{$H+}
{ Compila com Free Pascal/Lazarus (terminal) e com pas2js (navegador,
  ver web/). No navegador, a unit crt e a de web/crt.pas. }
uses
  {$IFDEF PAS2JS}JS, Web, {$ENDIF}
  crt, sysutils;
type
  {$IFDEF PAS2JS}
  TBig = NativeInt;     // inteiros de 53 bits do JavaScript bastam
  {$ELSE}
  TBig = Int64;
  {$ENDIF}
  TWords = array of string;
  TPlotSave = record id,left:LongInt; used:boolean; end;   // canteiro lido do save
type
  crop = record
      name: string;
      id:integer;
      active:boolean;
      growth: integer;
      coord:array[1..2] of integer;
      timeleft: integer;
      harvest_ammount: integer;


end;
type
  item = record
    name: string;
    sellprice: integer;
    buyprice: integer;
    quantity: integer;
    color: byte;
  end;


var
  i:integer;
  gameloop,rosefound:boolean;
  garden:array [1..3, 1..3] of crop;
  croplist:array[1..6] of crop;
  itemlist:array[1..12] of item;
  bag:array[1..10] of item;
  starttick:TBig;      // momento em que a partida comecou (ms)
  lastsec:TBig;        // ultimo segundo ja processado
  lastautosave:TBig;   // segundo em que o ultimo autosave foi feito
  anim:integer;
  gold:TBig;
  gamewon:boolean;

const
  SAVEFILE='farmgame.sav';
  WONFILE='farmgame.won';   // existe depois que a Crystal Rose foi encontrada
  SAVEVERSION=1;
  AUTOSAVE_INTERVAL=60;  // segundos


procedure statuscheck; forward;
procedure opening(var gamemode:boolean); forward;
procedure timecount; forward;

{ ---------- Plataforma ----------
  Tudo que muda entre o terminal (Free Pascal) e o navegador (pas2js) fica
  aqui: relogio e onde o save e guardado. No terminal o save e um arquivo
  ao lado do executavel; no navegador fica no localStorage. }

function nowms:TBig;
begin
{$IFDEF PAS2JS}
  nowms:=TJSDate.now;
{$ELSE}
  nowms:=GetTickCount64;
{$ENDIF}
end;

{$IFDEF PAS2JS}
function storeexists(const name:string):boolean;
var
  v:JSValue;
begin
  v:=window.localStorage.getItem(name);
  storeexists:=not isNull(v) and not isUndefined(v);
end;

function storeread(const name:string; out text:string):boolean;
var
  v:JSValue;
begin
  text:='';
  v:=window.localStorage.getItem(name);
  if not isNull(v) and isString(v) then
  begin
    text:=string(v);
    storeread:=true;
  end
  else
    storeread:=false;
end;

function storewrite(const name,text:string):boolean;
begin
  try
    window.localStorage.setItem(name,text);
    storewrite:=true;
  except
    storewrite:=false;   // armazenamento cheio ou bloqueado
  end;
end;

procedure storedelete(const name:string);
begin
  window.localStorage.removeItem(name);
end;
{$ELSE}
function storepath(const name:string):string;
begin
  storepath:=ExtractFilePath(ParamStr(0))+name;
end;

function storeexists(const name:string):boolean;
begin
  storeexists:=FileExists(storepath(name));
end;

function storeread(const name:string; out text:string):boolean;
var
  f:TextFile;
  line:string;
begin
  storeread:=false;
  text:='';
  try
    AssignFile(f,storepath(name));
    Reset(f);
    try
      while not EOF(f) do
      begin
        READLN(f,line);
        text:=text+line+#10;
      end;
    finally
      CloseFile(f);
    end;
    storeread:=true;
  except
    storeread:=false;
  end;
end;

// grava num temporario e troca: um crash no meio nunca corrompe o arquivo
function storewrite(const name,text:string):boolean;
var
  f:TextFile;
  tmp:string;
begin
  storewrite:=false;
  tmp:=storepath(name)+'.tmp';
  try
    AssignFile(f,tmp);
    Rewrite(f);
    try
      WRITE(f,text);
    finally
      CloseFile(f);
    end;
    if FileExists(storepath(name)) then DeleteFile(storepath(name));
    storewrite:=RenameFile(tmp,storepath(name));
  except
    storewrite:=false;
  end;
end;

procedure storedelete(const name:string);
begin
  if FileExists(storepath(name)) then DeleteFile(storepath(name));
end;
{$ENDIF}

procedure markwon;
begin
  storewrite(WONFILE,'The Crystal Rose was found.'+#10);
end;

// divide uma linha em palavras separadas por espacos
function splitwords(const s:string):TWords;
var
  i,n:integer;
  w:string;
  r:TWords;
begin
  n:=0;
  w:='';
  SetLength(r,0);
  for i:=1 to length(s)+1 do
    if (i>length(s)) or (s[i]=' ') or (s[i]=#9) or (s[i]=#13) then
    begin
      if w<>'' then
      begin
        n:=n+1;
        SetLength(r,n);
        r[n-1]:=w;
        w:='';
      end;
    end
    else
      w:=w+s[i];
  splitwords:=r;
end;

function Contains(const s,sub:string):boolean;
begin
  Contains:=Pos(sub,s)>0;
end;

procedure drawtimer;
begin
  gotoXY(72,10);
  TextColor(White);
  WRITE(Format('%.2d:%.2d',[lastsec div 60,lastsec mod 60]));
end;

// Leitura de linha nao-bloqueante: o relogio e as plantas continuam
// andando enquanto o jogador digita (readln congelava o tempo).
function readinput:string;
var
  sx,sy:integer;
  c:char;
  s:string;
begin
  s:='';
  sx:=WhereX; sy:=WhereY;
  TextColor(White);
  while true do
  begin
    if KeyPressed then
    begin
      c:=ReadKey;
      case c of
        #0: ReadKey;                      // tecla estendida (setas etc.)
        #13,#10: break;
        #8,#127: if length(s)>0 then
                 begin
                   SetLength(s,length(s)-1);
                   gotoXY(sx+length(s),sy); WRITE(' ');
                 end;
        #32..#126: if length(s)<40 then
                   begin
                     s:=s+c;
                     gotoXY(sx+length(s)-1,sy); WRITE(c);
                   end;
      end;
    end
    else
    begin
      timecount;
      if gamewon then
      begin
        s:='';                            // a Crystal Rose ficou pronta:
        break;                            // volta pro loop principal
      end;
      TextColor(White);
      gotoXY(sx+length(s),sy);
      Delay(20);                          // evita 100% de CPU
    end;
  end;
  gotoXY(1,sy+1);
  readinput:=s;
end;

// Le "x,y" (ou "x y") com x,y em 1..3
function parsecoords(input:string; out x,y:integer):boolean;
begin
  parsecoords:=false;
  x:=0; y:=0;
  input:=StringReplace(Trim(input),' ',',',[rfReplaceAll]);
  if (length(input)<>3) or not (input[2] in [',',';','.']) then exit;
  if not (input[1] in ['1'..'3']) or not (input[3] in ['1'..'3']) then exit;
  x:=ord(input[1])-ord('0');
  y:=ord(input[3])-ord('0');
  parsecoords:=true;
end;
procedure draw;
begin
  ClrScr();
  LowVideo();
  TextColor(DarkGray);
  TextBackground(Black);
  for i:=1 to 3 do
  begin
    WRITELN(' _________  _________  _________');
    WRITELN('|         ||         ||         |');
    WRITELN('|         ||         ||         |');
    WRITELN('|         ||         ||         |');
    WRITELN('|_________||_________||_________|');
  end;
  textcolor(White);
  gotoxy(40,9);
  WRITELN(' _____________________________________');
  gotoxy(40,10);
  WRITELN('|                                     |');
  gotoxy(40,11);
  WRITELN('|_____________________________________|');
  gotoXY(40,1);
  WRITE('Welcome to the Farm Game!');
  gotoXY(40,3);
  WRITE('Type "Plant" to plant a plant in your plentyful plantation');
  gotoXY(40,4);
  WRITE('Type "Harvest" to harvest one or all of your crops');
  gotoXY(40,5);
  WRITE('Type "Sell" to sell your crops');
  gotoXY(40,6);
  WRITE('Type "Buy" to enter the shop');
  gotoxy(40,7);
  WRITE('Type "Quit" to leave the farm');
  gotoxy(40,8);
  WRITE('Items                             Gold: ');
  TextColor(Yellow);
  WRITE(gold);
  Textcolor(White);
  gotoXY(1,17);
  WRITELN('Type here:                            ');
  // (a tela ja foi limpa pelo ClrScr acima)
  gotoxy(40,25);
  Textcolor(Magenta);
  WRITE('There''s a rumor going around of a Crystal Rose');
  gotoxy(40,26);
  WRITE('that only the most skilled farmers manage to find...');
  Textcolor(White);
  gotoxy(1,18);


  TextBackground(Black);
end;



procedure fillbag;
var
  j:integer;
  i:integer;
begin
  j:=0;
  for i:=1 to length(itemlist) do
  begin
    if itemlist[i].quantity>0 then
    begin
        j:=j+1;
        gotoXY(40,10+j);
        Textcolor(white);
        WRITE('|                                     |');
        gotoXY(40,10+j);
        write('| ');
        textcolor(itemlist[i].color);
        write(itemlist[i].name,' x', itemlist[i].quantity);
        textcolor(white);
    end;
  end;
  gotoXY(40,11+j);
  WRITE('|_____________________________________|');
  drawtimer;
end;

procedure update;
var
  i,j:integer;
begin
  draw;
  fillbag;
  for i:=1 to 3 do
  begin
    for j:=1 to 3 do
    begin
      if garden[i,j].active=True then
      begin
           statuscheck;
		   exit;
      end;
    end;
  end;
  gotoxy(1,18);
end;

// Devolve o indice da semente (em itemlist) se o jogador tiver uma, senao 0.
// Aceita "strawberry" ou "strawberryseed".
function valid_plant(const input:string):integer;
var
  i:integer;
  name:string;
begin
  valid_plant:=0;
  name:=Lowercase(Trim(input));
  if name='' then exit;
  if not Contains(name,'seed') then name:=name+'seed';
  for i:=1 to length(itemlist) do
    if (itemlist[i].name=name) and (itemlist[i].quantity>0) then
    begin
      valid_plant:=i;
      exit;
    end;
end;


procedure planting;
var
  x,y,seed,i,crop:integer;
  input:string;
begin
  WRITELN('Insert plant name:');
  input:=readinput;
  if gamewon then exit;
  seed:=valid_plant(input);
  if seed=0 then
  begin
    TextColor(Red);
    WRITELN('Invalid name for plant, please try again!(You need seeds to plant)');
    TextColor(White);
    delay(1000);
    exit;
  end;
  // a semente itemlist[seed] corresponde ao fruto itemlist[seed-1]
  crop:=0;
  for i:=1 to length(croplist) do
    if croplist[i].name=itemlist[seed-1].name then crop:=i;
  if crop=0 then exit;

  WRITELN('Insert plant location[x,y coordinates, ex: 1,3]');
  input:=readinput;
  if gamewon then exit;
  if not parsecoords(input,x,y) then
  begin
    TextColor(Red);
    WRITELN('Invalid Input, Please try again.');
    TextColor(White);
    delay(1000);
    exit;
  end;
  if garden[x,y].active then
  begin
    textcolor(Red);
    WRITELN('This land is already filled!');
    textcolor(white);
    delay(1000);
    exit;
  end;

  itemlist[seed].quantity:=itemlist[seed].quantity-1;
  i:=crop;
           update;
           garden[x, y]:=croplist[i];
           gotoXY(6+(y-1)*11,5*x);
           TextColor(Brown);
           Write('.');
           gotoXY(1,17);
           Textcolor(DarkGray);
           Write('Planting.     ');
           delay(700);
           gotoXY(6+(y-1)*11,5*x);
           TextColor(Yellow);
           write('|');
           gotoXY(1,17);
           Textcolor(DarkGray);
           Write('Planting..');
           delay(700);
           TextColor(Green);
           gotoXY(6+(y-1)*11,5*x);
           write('V');
           gotoXY(1,17);
           Textcolor(DarkGray);
           Write('Planting...');
           gotoXY(6+(y-1)*11,5*x);
           Textcolor(White);
           gotoXY(1,17);
           garden[x, y].active:= True;
           textcolor(green);
           WRITELN('Plant planted!');
           delay(700);
           textcolor(yellow);
           gotoXY(1,17);
           WRITELN('Plant planted!');
           delay(700);
           gotoXY(1,17);
           textcolor(green);
           gotoXY(1,17);
           WRITELN('Plant planted!');
           WRITELN('                                      ');
           WRITELN('                                      ');
           WRITELN('                                      ');
           WRITELN('                                      ');
           WRITELN('                                      ');
           gotoXY(1,18);
           delay(500);
end;

procedure clear_plot(y,x:integer);
begin
  garden[y,x].active:=False;
  gotoXY(((x-1)*11)+1,y*5-4);
  Textcolor(Green);
  WRITE(' _________ ');
  gotoXY(((x-1)*11)+1,y*5-3);
  WRITE('|         |');
  gotoXY(((x-1)*11)+1,y*5-2);
  WRITE('|         |');
  gotoXY(((x-1)*11)+1,y*5-1);
  WRITE('|         |');
  gotoXY(((x-1)*11)+1,y*5);
  WRITE('|_________|');
  delay(300);
  Textcolor(DarkGray);
  gotoXY(((x-1)*11)+1,y*5-4);
  WRITE(' _________ ');
  gotoXY(((x-1)*11)+1,y*5-3);
  WRITE('|         |');
  gotoXY(((x-1)*11)+1,y*5-2);
  WRITE('|         |');
  gotoXY(((x-1)*11)+1,y*5-1);
  WRITE('|         |');
  gotoXY(((x-1)*11)+1,y*5);
  WRITE('|_________|');
   TextColor(Green);
   gotoXY(1,18);
   WRITELN('Crop harvested!');
   delay(500);
   WRITELN('                                      ');
   WRITELN('                                      ');
   WRITELN('                                      ');
   WRITELN('                                      ');
   WRITELN('                                      ');
   gotoXY(1,18);
  gotoXY(1,17);
  Textcolor(White);
end;
procedure animation(var crop_id,i,j:integer);
begin
  if crop_id=1 then
  begin
      if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
             gotoXY(6+(j-1)*11,5*i);
             Textcolor(Green);
             write('V');
             Textcolor(White);
             gotoXY(1,17);
        end
        else if (garden[i,j].timeleft < garden[i,j].growth div 2)AND(garden[i,j].timeleft>0) then
        begin
          Textcolor(Green);
          if anim=0 then
          begin
            gotoXY(6+(j-1)*11,5*i);
            Textcolor(Green);
            write('V');
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('V|V');;
          end
          else
          begin
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('V V');
          end;
          Textcolor(White);
        end
        else if (garden[i,j].timeleft=0)AND(garden[i,j].active) then
          begin
            gotoXY(6+(j-1)*11,5*i);
            Textcolor(Green);
            write('V');
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('V V');
            gotoXY(6+(j-1)*11,5*i-1);
            Textcolor(Red);
            WRITE('O');
            gotoXY(5+(j-1)*11,5*i-2);
            WRITE('OOO');
            Textcolor(White);
          end;
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
            if anim=1 then
            begin
            Textcolor(Green);
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('\ /');
            Textcolor(White);
            end
            else
            begin
              Textcolor(Green);
              gotoXY(5+(j-1)*11,5*i-1);
              WRITE('   ');
              Textcolor(White);
              end;
        end;
  end
  else if crop_id=2 then                  //ANIMATION 2
  begin
      if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
             gotoXY(6+(j-1)*11,5*i);
             Textcolor(Green);
             write('V');
             Textcolor(White);
             gotoXY(1,17);
        end
        else if (garden[i,j].timeleft < garden[i,j].growth div 2)AND(garden[i,j].timeleft>0) then
        begin
          Textcolor(Green);
          if anim=0 then
          begin
            gotoXY(5+(j-1)*11,5*i);
            Textcolor(Green);
            write('VVV');
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('|||');;
          end
          else
          begin
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('   ');
          end;
          Textcolor(White);
        end
        else if (garden[i,j].timeleft=0)AND(garden[i,j].active) then
          begin
            
            gotoXY(5+(j-1)*11,5*i);
            Textcolor(Green);
            write('VVV');
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('|||');
            
            Textcolor(Yellow);
            gotoXY(5+(j-1)*11,5*i-2);
            WRITE('000');
            Textcolor(White);
          end;
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
            if anim=1 then
            begin
            Textcolor(Green);
            gotoXY(5+(j-1)*11,5*i);
            WRITE('VVV');
            Textcolor(White);
            end
            else
            begin
              Textcolor(Green);
              gotoXY(6+(j-1)*11,5*i);
              WRITE('V');
              gotoXY(5+(j-1)*11,5*i);
              TEXTcolor(DarkGray);
              WRITE('_');
              gotoXY(7+(j-1)*11,5*i);
              WRITE('_');

              Textcolor(White);
              end;
        end;
  end
  else if crop_id=3 then                          //ANIM 3
  begin
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
             gotoXY(6+(j-1)*11,5*i);
             Textcolor(Green);
             write('V');
             Textcolor(White);
             gotoXY(1,17);
        end
        else if (garden[i,j].timeleft < garden[i,j].growth div 2)AND(garden[i,j].timeleft>0) then
        begin
          Textcolor(Green);
          if anim=0 then
          begin
            gotoXY(4+(j-1)*11,5*i);
            Textcolor(green);
            write('o&V');
          end
          else
          begin
            gotoXY(4+(j-1)*11,5*i);
            WRITE('.');

          end;
          Textcolor(White);
        end
        else if (garden[i,j].timeleft=0)AND(garden[i,j].active) then
          begin
            gotoXY(5+(j-1)*11,5*i);
            Textcolor(Green);
            write('&.&o');
            gotoXY(4+(j-1)*11,5*i);
            TextColor(LightGreen);
            WRITE('O');
            Textcolor(White);
          end;
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
            if anim=1 then
            begin
            Textcolor(Green);
            gotoXY(5+(j-1)*11,5*i);
            WRITE('&V');
            Textcolor(White);
            end
            else
            begin
              Textcolor(Green);
              gotoXY(6+(j-1)*11,5*i);
              WRITE('V');
              gotoXY(5+(j-1)*11,5*i);
              TEXTcolor(DarkGray);
              WRITE('_');
              gotoXY(7+(j-1)*11,5*i);
              WRITE('_');

              Textcolor(White);
              end;
        end;
  end
  else if crop_id=4 then                 //ANIMATION 4;
  begin
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
             gotoXY(6+(j-1)*11,5*i);
             Textcolor(Green);
             write('V');
             Textcolor(White);
             gotoXY(1,17);
        end
        else if (garden[i,j].timeleft < garden[i,j].growth div 2)AND(garden[i,j].timeleft>0) then
        begin
          Textcolor(Green);
          if anim=0 then
          begin
            gotoXY(5+(j-1)*11,5*i);
            Textcolor(brown);
            write('/V\');
            gotoXY(6+(j-1)*11,5*i-1);
            WRITE('I');;
          end
          else
          begin
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('   ');
            
          end;
          Textcolor(White);
        end
        else if (garden[i,j].timeleft=0)AND(garden[i,j].active) then
          begin
            
            gotoXY(5+(j-1)*11,5*i);
            Textcolor(Brown);
            write('/V\');
            gotoXY(6+(j-1)*11,5*i-1);
            WRITE('I');
            gotoXY(5+(j-1)*11,5*i-1);
            Textcolor(Red);
            WRITE('*');
            gotoXY(7+(j-1)*11,5*i-1);
            TextColor(Green);
            WRITE('*');
            Textcolor(Green);
            gotoXY(4+(j-1)*11,5*i-2);
            WRITE('{   }');
            Textcolor(White);
          end;
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
            if anim=1 then
            begin
            Textcolor(Green);
            gotoXY(5+(j-1)*11,5*i);
            
            WRITE('/V\');
            Textcolor(White);
            end
            else
            begin
              Textcolor(Green);
              gotoXY(6+(j-1)*11,5*i);
              WRITE('V');
              gotoXY(5+(j-1)*11,5*i);
              TEXTcolor(DarkGray);
              WRITE('_');
              gotoXY(7+(j-1)*11,5*i);
              WRITE('_');

              Textcolor(White);
              end;
        end;

  end
  else if crop_id=5 then                 //ANIMATION 5;
  begin
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
             gotoXY(6+(j-1)*11,5*i);
             Textcolor(Green);
             write('V');
             Textcolor(White);
             gotoXY(1,17);
        end
        else if (garden[i,j].timeleft < garden[i,j].growth div 2)AND(garden[i,j].timeleft>0) then
        begin
          Textcolor(Green);
          if anim=0 then
          begin
            gotoXY(5+(j-1)*11,5*i);
            Textcolor(brown);
            write('/V\');
            gotoXY(6+(j-1)*11,5*i-1);
            WRITE('|');;
          end
          else
          begin
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('   ');
          end;
          Textcolor(White);
        end
        else if (garden[i,j].timeleft=0)AND(garden[i,j].active) then
          begin
            
            gotoXY(5+(j-1)*11,5*i);
            Textcolor(Brown);
            write('/V\');
            gotoXY(6+(j-1)*11,5*i-1);
            WRITE('I');
            gotoXY(4+(j-1)*11,5*i-1);
            Textcolor(Yellow);
            WRITE('**');
            gotoXY(7+(j-1)*11,5*i-1);
            WRITE('**');
            Textcolor(Magenta);
            gotoXY(3+(j-1)*11,5*i-2);
            WRITE('{     }');
            Textcolor(White);
          end;
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
            if anim=1 then
            begin
            Textcolor(Green);
            gotoXY(5+(j-1)*11,5*i);
            WRITE('/V\');
            Textcolor(White);
            end
            else
            begin
              Textcolor(Green);
              gotoXY(6+(j-1)*11,5*i);
              
              WRITE('V');
              gotoXY(5+(j-1)*11,5*i);
              TEXTcolor(DarkGray);
              WRITE('_');
              gotoXY(7+(j-1)*11,5*i);
              WRITE('_');
              Textcolor(White);
              end;
        end;

  end
  else if crop_id=6 then                 //ANIMATION 6;
  begin
       if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
             gotoXY(6+(j-1)*11,5*i);
             Textcolor(Green);
             write('V');
             Textcolor(White);
             gotoXY(1,17);
        end
        else if (garden[i,j].timeleft < garden[i,j].growth div 2)AND(garden[i,j].timeleft>0) then
        begin
          Textcolor(Green);
          if anim=0 then
          begin
            gotoXY(6+(j-1)*11,5*i);
            Textcolor(green);
            write('V');
            Textcolor(LightMagenta);
            gotoXY(6+(j-1)*11,5*i-1);
            WRITE('|');
            Textcolor(Magenta);
            gotoXY(5+(j-1)*11,5*i-2);
            WRITE('<o>')
          end
          else
          begin
            gotoXY(5+(j-1)*11,5*i-2);
            WRITE('   ');
            
          end;
          Textcolor(White);
        end
        else if (garden[i,j].timeleft=0)AND(garden[i,j].active) then
          begin
            gamewon:=true;   // a vitoria roda no loop principal



          end;
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
            if anim=1 then
            begin
            Textcolor(Green);
            gotoXY(6+(j-1)*11,5*i);
            
            WRITE('V');
            gotoXY(6+(j-1)*11,5*i-1);
            TextColor(LightMagenta);
            WRITE('|');

            Textcolor(White);
            end
            else
            begin
              Textcolor(Green);
              gotoXY(6+(j-1)*11,5*i);
              
              WRITE('V');
              gotoXY(6+(j-1)*11,5*i-1);
              TEXTcolor(DarkGray);
              WRITE(' ');
              Textcolor(White);
              end;
        end;

  end;

end;


procedure victory;
begin
            delay(100);
            ClrScr;
            gotoXY(10,1);
            WRITELN('You found it!');
            delay(3000);
            gotoXY(1,1);
            TextColor(LightMagenta);
            delay(300);
            WRITELN('         .     .                                       ');
            delay(300);
            WRITELN('    ...  :``..":');
            TextColor(Magenta);
            delay(300);
            WRITELN('     : ````."   :"::"');
            TextColor(LightMagenta);
            delay(300);
            WRITELN('   ..:..  :     ." :');
            TextColor(Magenta);
            delay(300);
            WRITELN('``.    `:    ."     :');
            delay(300);
            WRITELN('    :    :   :        :');
            delay(300);
            WRITELN('     :   :   :         :');
            TextColor(LightMagenta);
            delay(300);
            WRITELN('     :    :   :        :');
            TextColor(Magenta);
            delay(300);
            WRITELN('      :    :   :...""``::.');
            delay(300);
            WRITELN('       : ...:.."     .""');
            delay(300);
            Textcolor(Green);
            WRITELN('       ."   ."  .::::"');
            delay(300);
            WRITELN('       ."   ."  .::::"');
            delay(300);
            WRITELN('      "         `::::');
            delay(100);
            WRITELN('                 `::.');
            delay(100);
            WRITELN('                   `::');
            delay(100);
            WRITELN('                    :::.');
            delay(100);
            TextColor(Magenta);
            WRITELN('         ..:.:.::"`. ::"`.  . : : .');
            delay(100);
            WRITELN('       .."      `:.: ::   :"       .:');
            delay(100);
            TextColor(LightMagenta);
            WRITELN('      .:        .:``:::  :       .: ::');
            TextColor(Magenta);
            delay(100);
            WRITELN('      .:    .."      :::."    :":    :');
            delay(100);
            WRITELN('       : ."          .:: : : "');
            TextColor(LightMagenta);;
            delay(100);
            WRITELN('        :          ."`::');
            Textcolor(Green);
            delay(100);
            WRITELN('                      ::');
            delay(100);
            WRITELN('                      ::');
            delay(100);
            WRITELN('                      ::');
            delay(100);
            WRITELN('                      ::');
            delay(100);
            WRITELN('                      ::');
            delay(5000);
            Textcolor(White);
            gotoxy(1,45);
            WRITELN(',---------..---.  .---.   ____   ,---.   .--.--.   .--.    .-"""-.          ________    ,-----.   .-------.            ');
            WRITELN('\          |   |  |_ _| ."  __ `.|    \  |  |  | _/  /    / _     \        |        | ."  .-,  ". |  _ _   \           ');
            WRITELN(' `--.  ,---|   |  ( " )/   "  \  |  ,  \ |  | (`" ) /    (`" )/`--"        |   .----"/ ,-.|  \ _ \| ( " )  |           ');
            WRITELN('    |   \  |   "-(_{;}_|___|  /  |  |\_ \|  |(_ ()_)    (_ o _).           |  _|____;  \  "_ /  | |(_ o _) /           ');
            WRITELN('    :_ _:  |      (_,_)   _.-`   |  _( )_\  | (_,_)   __ (_,_). ".         |_( )_   |  _`,/ \ _/  | (_,_)." __         ');
            WRITELN('    (_|_)  | _ _--.   |."   _    | (_ o _)  |  |\ \  |  .---.  \  :        (_ o._)__: (  "\_/ \   |  |\ \  |  |         ');
            WRITELN('   (_(=)_) |( " ) |   ||  _( )_  |  (_,_)\  |  | \ `"   \    `-"  |        |(_,_)    \ `"/  \  ) /|  | \ `"   /         ');
            WRITELN('    (_I_)  (_{;}_)|   |\ (_ o _) |  |    |  |  |  \    / \       /         |   |      ". \_/``"." |  |  \    /         ');
            WRITELN('    "---"  "(_,_) "---" ".(_,_).""--"    "--`--"   `"-"   `-...-"          "---"        "-----"   ""-"   `"-"          ');
            gotoxy(30,40);
            WRITELN('.-------.  .---.       ____      ____     __.-./`),---.   .--. .-_"""-.    ');
            WRITELN('\  _(`)_ \ | ,_|     ."  __ `.   \   \   /  \ .-."|    \  |  |"_( )_   \   ');
            WRITELN('| (_ o._),-./  )    /   "  \  \   \  _. /  "/ `-" |  ,  \ |  |(_ o _)|  "  ');
            WRITELN('|  (_,_) \  "_ "`)  |___|  /  |    _( )_ ."  `-"`"|  |\_ \|  . (_,_)/___|  ');
            WRITELN('|   "-.-" > (_)  )     _.-`   |___(_ o _)"   .---.|  _( )_\  |  |  .-----.');
            WRITELN('|   |    (  .  .-"  ."   _    |   |(_,_)"    |   || (_ o _)  "  \  "-   ."');
            WRITELN('|   |     `-"`-"|___|  _( )_  |   `-"  /     |   ||  (_,_)\  |\  `-"`   | ');
            WRITELN('/   )      |        \ (_ o _) /\      /      |   ||  |    |  | \        /  ');
            WRITELN('`---"      `--------`".(_,_)."  `-..-"       "---""--"    "--"  `"-...-"   ');
            while KeyPressed do ReadKey;
            while not (ReadKey in [#13,#10]) do ;   // espera o Enter
            // partida terminada: o proximo jogo comeca do zero
            storedelete(SAVEFILE);
            markwon;
            gameloop:=false;
            opening(gameloop);
end;

procedure statuscheck;
var
  i:integer;
  j,k,l:integer;
  crystal:string;
begin
  crystal:='     ';
  for i:=1 to 3 do
  begin
    for j:=1 to 3 do
    begin
      if garden[i,j].active then
      begin
        k:=i;
        l:=j;
        animation(garden[i,j].id,k,l);
      if rosefound=false then
      begin
                if garden[i,j].name='strawberry' then
        begin
          crystal[1]:='R';
        end
        else if garden[i,j].name='corn' then
        begin
          crystal[2]:='O';
        end
        else if garden[i,j].name='watermelon' then
        begin
          crystal[3]:='S';
        end
        else if garden[i,j].name='mango' then
        begin
          crystal[4]:='E';
        end
        else if garden[i,j].name='passionfruit' then
        begin
          crystal[5]:='!';
        end;
      end;
     end;
    end;
  end;
  if rosefound=false then
  begin
    if crystal='ROSE!' then
    begin
      // so marca como encontrada se houver um canteiro livre para ela
      for i:=1 to 3 do
        for j:=1 to 3 do
          if not(garden[i,j].active) then
          begin
             garden[i, j]:=croplist[6];
             garden[i,j].active:=True;
             rosefound:=True;
             exit;
          end;
    end;
  end;

end;

{ ---------- Save / Load ----------
  Formato texto simples (uma informacao por linha):
    FARMGAME-SAVE 1
    time <segundos>
    gold <ouro>
    rose <0|1>
    items <q1> ... <q12>
    plot <x> <y> <id da planta> <tempo restante>   (uma por canteiro ocupado) }

function savegame:boolean;
var
  t:string;
  i,j:integer;
begin
  t:='FARMGAME-SAVE '+IntToStr(SAVEVERSION)+#10
    +'time '+IntToStr(lastsec)+#10
    +'gold '+IntToStr(gold)+#10
    +'rose '+IntToStr(ord(rosefound))+#10
    +'items';
  for i:=1 to length(itemlist) do t:=t+' '+IntToStr(itemlist[i].quantity);
  t:=t+#10;
  for i:=1 to 3 do
    for j:=1 to 3 do
      if garden[i,j].active then
        t:=t+'plot '+IntToStr(i)+' '+IntToStr(j)+' '+IntToStr(garden[i,j].id)+' '
            +IntToStr(garden[i,j].timeleft)+#10;
  savegame:=storewrite(SAVEFILE,t);
end;

// Carrega o save. Tudo e validado antes de mexer no estado do jogo:
// se o arquivo estiver corrompido nada muda e a funcao devolve false.
function loadgame:boolean;
var
  text,line:string;
  parts:TWords;
  p:integer;
  sec,g:TBig;
  rose:boolean;
  qty:array[1..12] of LongInt;
  plots:array[1..3,1..3] of TPlotSave;
  i,j,x,y,id,left:integer;
  okheader:boolean;
begin
  loadgame:=false;
  if not storeread(SAVEFILE,text) then exit;
  sec:=0; g:=0; rose:=false; okheader:=false;
  for i:=1 to 12 do qty[i]:=itemlist[i].quantity;
  for i:=1 to 3 do for j:=1 to 3 do plots[i,j].used:=false;
  try
    begin
      while text<>'' do
      begin
        p:=Pos(#10,text);
        if p=0 then p:=length(text)+1;
        line:=Copy(text,1,p-1);
        Delete(text,1,p);
        parts:=splitwords(line);
        if length(parts)=0 then continue;
        if parts[0]='FARMGAME-SAVE' then okheader:=(length(parts)=2) and (parts[1]=IntToStr(SAVEVERSION))
        else if (parts[0]='time') and (length(parts)=2) then sec:=StrToInt64(parts[1])
        else if (parts[0]='gold') and (length(parts)=2) then g:=StrToInt64(parts[1])
        else if (parts[0]='rose') and (length(parts)=2) then rose:=parts[1]='1'
        else if (parts[0]='items') and (length(parts)=13) then
          for i:=1 to 12 do qty[i]:=StrToInt(parts[i])
        else if (parts[0]='plot') and (length(parts)=5) then
        begin
          x:=StrToInt(parts[1]); y:=StrToInt(parts[2]);
          id:=StrToInt(parts[3]); left:=StrToInt(parts[4]);
          if (x<1) or (x>3) or (y<1) or (y>3) or (id<1) or (id>6) or (left<0) then exit;
          plots[x,y].used:=true; plots[x,y].id:=id; plots[x,y].left:=left;
        end;
      end;
    end;
  except
    exit;   // arquivo ilegivel: comeca jogo novo
  end;
  if not okheader or (sec<0) or (g<0) then exit;
  for i:=1 to 12 do if qty[i]<0 then exit;

  // tudo ok: aplica
  gold:=g;
  rosefound:=rose;
  for i:=1 to 12 do itemlist[i].quantity:=qty[i];
  for i:=1 to 3 do
    for j:=1 to 3 do
      if plots[i,j].used then
      begin
        garden[i,j]:=croplist[plots[i,j].id];
        if plots[i,j].left<garden[i,j].timeleft then
          garden[i,j].timeleft:=plots[i,j].left;
        garden[i,j].active:=true;
      end
      else
        garden[i,j].active:=false;
  // o relogio continua de onde parou
  lastsec:=sec;
  lastautosave:=sec;
  starttick:=nowms-TBig(sec)*1000;
  loadgame:=true;
end;

procedure autosave;
var
  sx,sy:integer;
begin
  lastautosave:=lastsec;
  sx:=WhereX; sy:=WhereY;
  gotoXY(42,10);
  if savegame then
  begin
    TextColor(DarkGray);
    WRITE('autosaved');
  end
  else
  begin
    TextColor(Red);
    WRITE('save failed');
  end;
  TextColor(White);
  gotoXY(sx,sy);
end;

procedure timecount;
var
  i,j,sx,sy:integer;
  sec,delta:TBig;
begin
  // tempo real decorrido desde o inicio: nao depende de quantas vezes
  // a funcao e chamada nem de delays/menus no meio
  sec:=TBig(nowms-starttick) div 1000;
  if sec=lastsec then exit;
  delta:=sec-lastsec;
  lastsec:=sec;
  sx:=WhereX; sy:=WhereY;
  anim:=1-anim;
  for i:=1 to 3 do
    for j:=1 to 3 do
      if garden[i,j].active then
      begin
        if garden[i,j].timeleft>delta then
          garden[i,j].timeleft:=garden[i,j].timeleft-delta
        else
          garden[i,j].timeleft:=0;
      end;
  statuscheck;
  drawtimer;
  gotoXY(sx,sy);
  if lastsec-lastautosave>=AUTOSAVE_INTERVAL then
    autosave;
end;



procedure initialize;
var
  i,j:integer;
begin
  // Define the crops available in the game.
  anim:=0;
  rosefound:=False;
  gamewon:=False;
  gold:=0;
  starttick:=nowms;
  lastsec:=0;
  lastautosave:=0;
  for i:=1 to 3 do
    for j:=1 to 3 do
      garden[i,j].active:=False;
  croplist[1].name := 'strawberry';
  croplist[1].growth := 8;
  croplist[1].harvest_ammount := 5;
  croplist[1].timeleft:=8;
  croplist[1].active:=False;
  croplist[1].id:=1;
  croplist[2].name := 'corn';
  croplist[2].growth := 30;
  croplist[2].harvest_ammount := 3;
  croplist[2].timeleft:=30;
  croplist[2].active:=False;
  croplist[2].id:=2;
  croplist[3].name := 'watermelon';
  croplist[3].growth := 180;
  croplist[3].harvest_ammount := 1;
  croplist[3].timeleft:=180;
  croplist[3].active:=False;
  croplist[3].id:=3;
  croplist[4].name := 'mango';
  croplist[4].growth := 120;
  croplist[4].harvest_ammount := 2;
  croplist[4].timeleft:=120;
  croplist[4].active:=False;
  croplist[4].id:=4;
  croplist[5].name := 'passionfruit';
  croplist[5].growth := 300;
  croplist[5].harvest_ammount := 10;
  croplist[5].timeleft:=300;
  croplist[5].active:=False;
  croplist[5].id:=5;
  croplist[6].name := 'crystalrose';
  croplist[6].growth := 100;
  croplist[6].harvest_ammount := 1;
  croplist[6].timeleft:=100;
  croplist[6].active:=False;
  croplist[6].id:=6;

  //itemlist
  itemlist[1].name:='strawberry';
  itemlist[1].sellprice:= 5;
  itemlist[1].buyprice:=10;
  itemlist[1].quantity:=0;
  itemlist[1].color:=Red;
  itemlist[2].name:='strawberryseed';
  itemlist[2].sellprice:= 1;
  itemlist[2].buyprice:=5;
  itemlist[2].quantity:=3;
  itemlist[2].color:=LightRed;
  itemlist[3].name:='corn';
  itemlist[3].sellprice:= 20;
  itemlist[3].buyprice:=20;
  itemlist[3].quantity:=0;
  itemlist[3].color:=Yellow;
  itemlist[4].name:='cornseed';
  itemlist[4].sellprice:=1;
  itemlist[4].buyprice:=30;
  itemlist[4].quantity:=0;
  itemlist[4].color:=Yellow;
  itemlist[5].name:='watermelon';
  itemlist[5].sellprice:= 200;
  itemlist[5].buyprice:=100;
  itemlist[5].quantity:=0;
  itemlist[5].color:=LightGreen;
  itemlist[6].name:='watermelonseed';
  itemlist[6].sellprice:= 1;
  itemlist[6].buyprice:=100;
  itemlist[6].quantity:=0;
  itemlist[6].color:=Green;
  itemlist[7].name:='mango';
  itemlist[7].sellprice:= 150;
  itemlist[7].buyprice:=10;
  itemlist[7].quantity:=0;
  itemlist[7].color:=Brown;
  itemlist[8].name:='mangoseed';
  itemlist[8].sellprice:= 5;
  itemlist[8].buyprice:=500;
  itemlist[8].quantity:=0;
  itemlist[8].color:=Brown;
  itemlist[9].name:='passionfruit';
  itemlist[9].sellprice:= 500;
  itemlist[9].buyprice:=10;
  itemlist[9].quantity:=0;
  itemlist[9].color:=Magenta;
  itemlist[10].name:='passionfruitseed';
  itemlist[10].sellprice:= 500;
  itemlist[10].buyprice:=7777;
  itemlist[10].quantity:=0;
  itemlist[10].color:=Magenta;
  itemlist[11].name:='crystalrose';
  itemlist[11].sellprice:= 10000;
  itemlist[11].buyprice:=5000;
  itemlist[11].quantity:=0;
  itemlist[11].color:=LightMagenta;
  itemlist[12].name:='crystalroseseed';
  itemlist[12].sellprice:= 500;
  itemlist[12].buyprice:=99999999;
  itemlist[12].quantity:=0;
  itemlist[12].color:=LightMagenta;
end;
const
  TITLE:array[0..5] of string=(
    ' ________                                ______',
    '|_   __  |                             .'' ___  |',
    '  | |_ \_|,--.   _ .--.  _ .--..--.   / .''   \_|  ,--.   _ .--..--.  .---.',
    '  |  _|  `''_\ : [ `/''`\][ `.-. .-. |  | |   ____ `''_\ : [ `.-. .-. |/ /__\\',
    ' _| |_   // | |, | |     | | | | | |  \ `.___]  |// | |, | | | | | || \__.,',
    '|_____|  \''-;__/[___]   [___||__||__]  `._____.'' \''-;__/[___||__||__]''.__.''');
  // degrade do amarelo ao verde, usado depois de zerar o jogo
  TITLECOLOR:array[0..5] of byte=(Yellow,Yellow,LightGreen,LightGreen,Green,Green);
  PLANTROW=17;   // linha das copas; o chao fica em PLANTROW+2

procedure seg(x,y:integer; c:byte; const s:string);
begin
  gotoXY(x,y);
  TextColor(c);
  WRITE(s);
end;

// chao de cada uma das 6 plantas (fixo)
procedure drawplantground;
var
  k,x,y:integer;
begin
  y:=PLANTROW+2;
  for k:=0 to 5 do
  begin
    x:=4+k*12;
    case k of
      0,5: begin seg(x,y,DarkGray,'____'); seg(x+4,y,Green,'V'); seg(x+5,y,DarkGray,'____'); end;
      1:   begin seg(x,y,DarkGray,'___'); seg(x+3,y,Green,'VVV'); seg(x+6,y,DarkGray,'___'); end;
      2:   begin seg(x,y,DarkGray,'__'); seg(x+2,y,LightGreen,'O'); seg(x+3,y,Green,'&.&o'); seg(x+7,y,DarkGray,'__'); end;
      3,4: begin seg(x,y,DarkGray,'___'); seg(x+3,y,Brown,'/V\'); seg(x+6,y,DarkGray,'___'); end;
    end;
  end;
end;

// copas das plantas; "frame" faz elas balancarem com o vento
procedure drawplants(frame:integer);
const
  SWAY:array[0..3] of integer=(0,1,0,-1);
var
  k,x,o,y:integer;
begin
  y:=PLANTROW;
  o:=SWAY[frame mod 4];
  for k:=0 to 5 do
  begin
    x:=4+k*12;
    seg(x-1,y,Black,'           ');
    seg(x-1,y+1,Black,'           ');
    case k of
      0: begin  // strawberry
           seg(x+3+o,y,Red,'OOO');
           seg(x+3+o,y+1,Green,'V'); seg(x+4+o,y+1,Red,'O'); seg(x+5+o,y+1,Green,'V');
         end;
      1: begin  // corn
           seg(x+3+o,y,Yellow,'000');
           seg(x+3,y+1,Green,'|||');
         end;
      2: begin  // watermelon: folhas rasteiras
           if o<>0 then seg(x+4+o,y+1,Green,'&') else seg(x+3,y+1,Green,'. .');
         end;
      3: begin  // mango
           seg(x+2+o,y,Green,'{   }');
           seg(x+3+o,y+1,Red,'*'); seg(x+4+o,y+1,Brown,'I'); seg(x+5+o,y+1,Green,'*');
         end;
      4: begin  // passionfruit
           seg(x+1+o,y,Magenta,'{     }');
           seg(x+2+o,y+1,Yellow,'**'); seg(x+4+o,y+1,Brown,'I'); seg(x+5+o,y+1,Yellow,'**');
         end;
      5: begin  // crystal rose
           seg(x+3+o,y,Magenta,'<o>');
           seg(x+4,y+1,LightMagenta,'|');
         end;
    end;
  end;
  TextColor(White);
end;

procedure opening(var gamemode:boolean);
var
  k,frame:integer;
  won:boolean;
begin
  won:=storeexists(WONFILE);
  Textcolor(White);
  ClrScr;
  gotoXY(1,7);
  for k:=0 to 5 do
  begin
    if won then TextColor(TITLECOLOR[k]) else TextColor(White);
    WRITELN(TITLE[k]);
    if k<5 then delay(300) else delay(1000);
  end;
  TextColor(White);

  if gamemode then
  begin
    if won then drawplantground;
    frame:=0;
    While gameloop do
    begin
      if won then drawplants(frame);
      gotoXY(20,23);
      // pisca a cada 500 ms; o laco roda a cada 250 ms para as plantas
      if (frame div 2) mod 2=0 then Textcolor(White) else Textcolor(Black);
      WRITE('Press any key to start!');
      Textcolor(White);
      if Keypressed then
      begin
        while KeyPressed do ReadKey;   // consome a tecla
        exit;
      end;
      delay(250);
      frame:=frame+1;
    end;
    gameloop:=true;
  end
  else
  begin
    gameloop:=false;
    gotoXY(1,23);
    WRITELN('  ___                                                              _  _ ');
    delay(300);
    WRITELN(' / __| ___  ___   _  _  ___  _  _   __ _  _ _  ___  _  _  _ _   __| || |');
    delay(300);
    WRITELN(' \__ \/ -_)/ -_) | || |/ _ \| || | / _` || "_|/ _ \| || || " \ / _` ||_|');
    delay(300);
    WRITELN(' |___/\___|\___|  \_, |\___/ \_,_| \__,_||_|  \___/ \_,_||_||_|\__,_|(_)');
    delay(300);
    WRITELN('                  |__/                                                  ');
    delay(2000);



  end;



end;
procedure purchase(index:integer; ammount:TBig);
begin
     if (ammount>0) and (TBig(itemlist[index].buyprice)*ammount <= gold) then
     begin
       itemlist[index].quantity:=itemlist[index].quantity + ammount;
       gold:= gold - TBig(itemlist[index].buyprice)*ammount;
       Textcolor(Green);
       WRITELN('You purchased ',ammount,' ',itemlist[index].name,' Stonks!');
       Textcolor(White);
     end
     else
     begin
       TEXTCOLOR(red);
       WRITELN('Not enough gold :(');
       Textcolor(White);
     end;
     DELAY(1000);
end;
procedure buy;
var
  input,ammount:string;
  n,x:integer;
  y:TBig;
begin
for n:=19 to 31 do
begin
  gotoXY(1,n);
  ClrEol;
end;
gotoXY(2,20);
textcolor(White);
WRITE('Store                          ');
gotoxy(1,21);
WRITELN(' _____________________________________________________________________');
gotoxy(1,22);
WRITE('|                                                                     |');
gotoxy(3,22);
Textcolor(LightRed);
WRITE('1- Strawberry Seed');
gotoxy(25,22);
Textcolor(Yellow);
WRITE('5g');
gotoxy(1,23);
Textcolor(White);
WRITE('|                                                                     |');
Textcolor(Yellow);
gotoxy(3,23);
WRITE('2- Corn Seed          30g');
gotoxy(1,24);
Textcolor(White);
WRITE('|                                                                     |');
gotoxy(3,24);
TextColor(LightGreen);
WRITE('3- Watermelon Seed');
gotoxy(25,24);
TextColor(Yellow);
WRITE('100g');
gotoxy(1,25);
TextColor(White);
WRITELN('|                                                                     |');
gotoxy(3,25);
TextColor(Brown);
Write('4- Mango Seed');
gotoxy(25,25);
TextColor(Yellow);
WRITE('500g');
Textcolor(white);
gotoxy(1,26);
WRITELN('|                                                                     |');
gotoxy(3,26);
Textcolor(Magenta);
Write('5- Passionfruit Seed');
gotoxy(25,26);
TextColor(Yellow);
WRITE('7777g');
TextColor(White);
gotoxy(1,27);
WRITELN('|                                                                     |');
gotoxy(1,28);
WRITE('| 0- Quit                                                             |');
gotoxy(1,29);
WRITELN('|_____________________________________________________________________|');
gotoXY(1,30);


WRITEln('Insert the NUMBER of the product you wish to purchase');
input:=Trim(readinput);
if gamewon or (input='0') or (input='') then exit;
if not TryStrToInt(input,n) or (n<1) or (n>5) then
begin
  Textcolor(Red);
  WRITELN('Invalid product number');
  Textcolor(White);
  delay(1000);
  exit;
end;
x:=n*2;   // indice da semente em itemlist
WRITEln('Insert QUANTITY(type max to get the most possible)');
ammount:=Lowercase(Trim(readinput));
if gamewon then exit;
if ammount='max' then
  y:=gold div itemlist[x].buyprice
else if not TryStrToInt64(ammount,y) or (y<1) or (y>100000) then
begin
  Textcolor(Red);
  WRITELN('Invalid quantity');
  Textcolor(White);
  delay(1000);
  exit;
end;
purchase(x,y);
end;



procedure harvestplot(x,y:integer);
var
  k:integer;
begin
  for k:=1 to length(itemlist)-1 do
    if itemlist[k].name=garden[x,y].name then
    begin
      itemlist[k].quantity:=itemlist[k].quantity+garden[x,y].harvest_ammount;
      itemlist[k+1].quantity:=itemlist[k+1].quantity+1+random(3);  // sementes
      clear_plot(x,y);
      exit;
    end;
end;

procedure harvest;
var
  input:string;
  x,y,i,j,count:integer;
begin
  WRITELN('Where would you like to harvest    ex:3,2 ex:all');
  input:=Lowercase(Trim(readinput));
  if gamewon then exit;
  if input='all' then
  begin
    count:=0;
    for i:=1 to 3 do
      for j:=1 to 3 do
        if (garden[i,j].active) AND (garden[i,j].timeleft=0) then
        begin
          harvestplot(i,j);
          count:=count+1;
        end;
    if count=0 then
    begin
      TextColor(red);
      WRITELN('No plots could be harvested');
      TextColor(White);
      delay(1000);
    end;
  end
  else if parsecoords(input,x,y) then
  begin
    if (garden[x,y].active) AND (garden[x,y].timeleft=0) then
      harvestplot(x,y)
    else
    begin
      TextColor(red);
      WRITELN('You cant harvest this plot');
      TextColor(White);
      Delay(1000);
    end;
  end
  else
  begin
    TextColor(red);
    WRITELN('Invalid entry, try using a x,y format or "all"');
    TextColor(White);
    Delay(1000);
  end;
end;

procedure sell;
var
total:TBig;
i:integer;
begin
   total:=0;
   for i:=1 to length(itemlist) do
   begin
     if not Contains(itemlist[i].name,'seed') then
     begin
         total:=total + itemlist[i].quantity*itemlist[i].sellprice;
         itemlist[i].quantity:=0;
     end;
   end;
   gotoXY(1,18);
   TextColor(Green);
   WRITELN('You made ',total,'$ selling your crops!Stonks!');
   delay(1000);
   gold:=gold+total;
end;

var
  c:char;
  loaded:boolean;

procedure player_input;
var
  input:string;
begin
    textcolor(white);
    gotoXY(1,18);
    input:=Lowercase(Trim(readinput));
    if gamewon or (input='') then exit;
    if (input='plant') or (input='1') then
      planting
    else if (input='harvest') or (input='2') then
      harvest
    else if (input='sell') or (input='3') then
      sell
    else if (input='buy') or (input='4') then
      buy
    else if (input='quit') or (input='5') then
    begin
      savegame;
      gameloop:=False;
      opening(gameloop);
      exit;
    end
    else
    begin
      update;
      gotoXY(1,16);
      TextColor(Red);
      WRITE('Invalid Input, please try again');
      TextColor(White);
      exit;
    end;
    update;
end;

procedure run;
begin
  {$IFNDEF PAS2JS}
  randomize;
  {$ENDIF}
  initialize;
  CursorOff;
  gameloop:=True;
  opening(gameloop);
  starttick:=nowms;   // o relogio comeca quando a partida comeca
  lastsec:=0;
  lastautosave:=0;
  loaded:=false;
  c:='N';
  if storeexists(SAVEFILE) then
  begin
    TextColor(White);
    gotoXY(20,23);
    WRITE('Save found! Press C to continue or N for a new game');
    repeat
      c:=UpCase(ReadKey);
    until c in ['C','N'];
    if c='C' then
      loaded:=loadgame;
  end;
  update;
  if loaded then
  begin
    gotoXY(1,16);
    TextColor(Green);
    WRITE('Welcome back! Save loaded.');
    TextColor(White);
  end
  else if c='C' then
  begin
    gotoXY(1,16);
    TextColor(Red);
    WRITE('Save file is damaged, starting a new game.');
    TextColor(White);
  end;

  While gameloop do
  begin
    player_input;
    if gamewon and gameloop then
      victory;
  end;
  CursorOn;
  NormVideo;
  ClrScr;
end;

begin
  run;
end.

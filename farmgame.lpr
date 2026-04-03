program GabNab;
uses crt,sysutils,unicodedata,character,DateUtils;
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
  clock:integer;
  timenow:string;
  timer:string;
  anim,gold:integer;


procedure statuscheck; forward;
procedure opening(var gamemode:boolean); forward;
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
  WRITE('Welcome to Gab n Ab farm!');
  gotoXY(40,3);
  WRITE('Type "Plant" to plant a plant in your plentyful plantation');
  gotoXY(40,4);
  WRITE('Type "Harvest" to harvest one or all of your crops');
  gotoXY(40,5);
  WRITE('Type "Sell" to sell your crops');
  gotoXY(40,6);
  WRITE('Type "Buy" to enter the shop');
  gotoxy(40,7);
  WRITE('Type "Quit to leave the farm');
  gotoxy(40,8);
  WRITE('Itens                             Gold: ');
  TextColor(Yellow);
  WRITE(gold);
  Textcolor(White);
  gotoXY(1,17);
  WRITELN('Type here:                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  WRITELN('                                                                                                            ');
  gotoxy(40,25);
  Textcolor(Magenta);
  WRITE('Theres a rumor going around of a Crystal Rose');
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

function valid_plant(var input:string):boolean;
var
  i:integer;
begin
     valid_plant:=false;
     for i:=1 to Length(itemlist) do
     begin
       if itemlist[i].name=Lowercase(Trim(input))then
       begin
         if (itemlist[i].name.contains('seed'))AND(itemlist[i].quantity>0) then
           begin
                itemlist[i].quantity:=itemlist[i].quantity-1;
                valid_plant:=True;
                exit;
           end
           else if ((itemlist[i+1].name.contains('seed'))AND(itemlist[i+1].quantity>0)AND(itemlist[i+1].name.contains(copy(input,1,4))))then
           begin
                  itemlist[i+1].quantity:=itemlist[i+1].quantity-1;
                  valid_plant:=True;
                  exit;
           end;
       end;
     end;

end;


procedure planting;
var
  x,y:integer;
  input,coords:string;
  invalid:boolean;
 var
   i:integer;
  begin
  invalid:=True;

    while invalid do
    begin
       WRITELN('Insert plant name:');
       READLN(input);
       if valid_plant(input) then
       begin
            invalid:=False;
       end
       else
       begin
            WRITELN('Invalid name for plant, please try again!(You need seeds to plant)');
       end;
    end;
    invalid:=True;
    while Invalid do
    begin
      WRITELN('Insert plant location[x,y coordiantes, ex: 1,3]');
      readln(coords);
      IF (IsNumber(trim(coords)[1])) AND (isnumber(trim(coords)[3])) THEN
      begin
        x:=StrToInt(trim(coords)[1]);
        y:=StrToInt(trim(coords)[3]);
        invalid:=False;
        if not(((x<>1) and (x<>2) and (x<>3))OR((y<>1) AND (y<>2) AND (y<>3))) THEN
        begin
          invalid:= False;
        end;
        if garden[x,y].active then
        begin

          gotoXY(1,18);
          WRITELN('                    ');
          gotoXY(1,19);
          textcolor(Red);
          WRITELN('This land is already filled!');
          gotoXY(1,19);
          delay(500);
          textcolor(Yellow);
          WRITELN('This land is already filled!');
          gotoXY(1,19);
          delay(500);
          textcolor(Red);
          WRITELN('This land is already filled!');
          delay(200);
          textcolor(white);
          invalid:=True;
          update;
        end;
      end;
      if invalid=true then
      begin
        update;
        gotoXY(1,20);
        WRITELN('                                                   ');
        gotoXY(1,21);
        WRITELN('Invalid Input, Please try again.');
        gotoXY(1,22);
        WRITELN('                                                   ');
        gotoXY(1,23);
        WRITELN('                                                   ');
        gotoXY(1,24);
        WRITELN('                                                   ');
        gotoXY(1,25);
        WRITELN('                                                   ');

      end;
    end;

    for i:=1 to length(croplist) do
    begin
      if croplist[i].name.contains(lowercase(trim(Copy(input,1,5)))) then
      begin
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
           update;


        exit;
      end;
    end;
end;

procedure clear_plot(var y,x:integer);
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
  gotoXY(((x-1)*11)+1,y+4);
  WRITE(' _________ ');
  gotoXY(((x-1)*11)+1,y+5);
  WRITE('|         |');
  gotoXY(((x-1)*11)+1,y+6);
  WRITE('|         |');
  gotoXY(((x-1)*11)+1,y+7);
  WRITE('|         |');
  gotoXY(((x-1)*11)+1,y+8);
  WRITE('|_________|');
   update;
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
  update;
end;
procedure animation(var crop_id,i,j:integer);
begin
  if anim=0 then
  begin
    anim:=1
  end
  else
  begin
    anim:=0;
  end;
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
            delay(100);
            gotoXY(5+(j-1)*11,5*i);
            Textcolor(Green);
            write('VVV');
            gotoXY(5+(j-1)*11,5*i-1);
            WRITE('|||');
            delay(100);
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
            delay(100);
          end;
          Textcolor(White);
        end
        else if (garden[i,j].timeleft=0)AND(garden[i,j].active) then
          begin
            delay(100);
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
            delay(100);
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
            delay(100);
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
              delay(100);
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
            delay(100);
          end;
          Textcolor(White);
        end
        else if (garden[i,j].timeleft=0)AND(garden[i,j].active) then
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
            gotoxy(1,80);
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
            readln();
            gameloop:=false;
            opening(gameloop);



          end;
        if (garden[i,j].timeleft >= garden[i,j].growth div 2)then
        begin
            if anim=1 then
            begin
            Textcolor(Green);
            gotoXY(6+(j-1)*11,5*i);
            delay(100);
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
              delay(100);
              WRITE('V');
              gotoXY(6+(j-1)*11,5*i-1);
              TEXTcolor(DarkGray);
              WRITE(' ');
              Textcolor(White);
              end;
        end;

  end;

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
      rosefound:=True;
      for i:=1 to 3 do
      begin
      for j:=1 to 3 do
      begin
          if not(garden[i,j].active) then
          begin
             garden[i, j]:=croplist[6];
             garden[i,j].active:=True;
             crystal:='HHHHHH';
             exit;
          end;
          if crystal='HHHHHH' then
          begin
            exit;
          end;
      end;
      end;
    end;
  end;

end;

procedure timecount;
var
  i,j:integer;
begin
  if TimeToStr(Time)<>timenow then
  begin
       clock:= clock+1;
       for i:=1 to 3 do
        begin
          for j:=1 to 3 do
          begin
            if garden[i,j].active then
            begin
              if garden[i,j].timeleft<>0 then
              begin
                garden[i,j].timeleft:=garden[i,j].timeleft-1;
                statuscheck;
              end;

            end;
          end;
        end;
       timenow:=TimetoStr(Time);
  end;
  if clock>9 then
  begin
    timer[4]:=inttostr(clock)[1];
    timer[5]:=inttostr(clock)[2]
  end
  else
  begin
    timer[4]:='0';
    timer[5]:=inttostr(clock)[1];
  end;
  gotoXY(72,10);
  WRITE(timer);
  if clock=60 then
  begin
    clock:=0;
    timer[2]:=chr(ord(timer[2])+1);
    if timer[2]='9' then
    begin
      timer[2]:='0';
      timer[1]:=chr(ord(timer[1])+1);
    end;

  end;

end;



procedure initialize;
begin
  // Define the crops available in the game.
  anim:=0;
  rosefound:=False;
  clock:=0;
  gold:=0;
  timer:='00:00';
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

  timecount;
end;
procedure opening(var gamemode:boolean);
begin
  Textcolor(White);
  ClrScr;
  gotoXY(1,5);
  WRITELN('   ______          __                 _        _       __   ');
  delay(300);
  WRITELN(' ." ___  |        [  |               | |      / \     [  |        ');
  delay(300);
  WRITELN('/ ."   \_|  ,--.   | |.--.     _ .--.\_|     / _ \     | |.--.   ');
  delay(300);
  WRITELN('| |   ____ `"_\ :  | "/"`\ \  [ `.-. |      / ___ \    | "/"`\ \ ');
  delay(300);
  WRITELN('\ `.___]  |// | |, |  \__/ |   | | | |    _/ /   \ \_  |  \__/ | ');
  delay(300);
  WRITELN(' `._____." \"-;__/[__;.__."   [___||__]  |____| |____|[__;.__."  ');
  delay(1000);

  WRITELN('             ________                                             ');
  WRITELN('            |_   __  |                                            ');
  WRITELN('              | |_ \_|,--.   _ .--.  _ .--..--.                   ');
  WRITELN('              |  _|  `"_\ : [ `/"`\][ `.-. .-. |                  ');
  WRITELN('             _| |_   // | |, | |     | | | | | | ');
  WRITELN('            |_____|  \"-;__/[___]   [___||__||__]                 ');
  delay(1000);

  if gamemode then
  begin
    While gameloop do
    begin
      Textcolor(White);
      gotoXY(20,23);
      WRITE('Press any key to start!');
      if Keypressed then
      begin
        exit;
      end;
      delay(500);
      Textcolor(black);
      gotoXY(20,23);
      WRITE('Press any key to start!');
      delay(500);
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
procedure purchase(var index,ammount:integer);
begin
     if itemlist[index].buyprice*ammount <= gold then
     begin
       itemlist[index].quantity:=itemlist[index].quantity + ammount;
       gold:= gold - itemlist[index].buyprice*ammount;
       WRITELN('You purchased ',ammount,' ',itemlist[index].name,' Stonks!');
     end
     else
     begin
       TEXTCOLOR(red);
       WRITELN('Not enough gold :(');
       Textcolor(White);
     end;
     DELAY(1000);
     update;
end;
procedure buy;
var
  input,ammount:string;
  x,y:integer;
begin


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
gotoxy(23,22);
Textcolor(Yellow);
WRITE('5g');
gotoxy(1,23);
Textcolor(White);
WRITE('|                                                                     |');
Textcolor(Yellow);
gotoxy(3,23);
WRITE('2- Corn Seed        30g');
gotoxy(1,24);
Textcolor(White);
WRITE('|                                                                     |');
gotoxy(3,24);
TextColor(LightGreen);
WRITE('3- Watermelon Seed');
gotoxy(23,24);
TextColor(Yellow);
WRITE('100g');
gotoxy(1,25);
TextColor(White);
WRITELN('|                                                                     |');
gotoxy(3,25);
TextColor(Brown);
Write('4- Mango Seed');
gotoxy(23,25);
TextColor(Yellow);
WRITE('500g');
Textcolor(white);
gotoxy(1,26);
WRITELN('|                                                                     |');
gotoxy(3,26);
Textcolor(Magenta);
Write('5- Passionfruit Seed');
gotoxy(23,26);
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
readln(input);
gotoXY(1,28);
if input<>'0' then
begin
WRITEln('Insert QUANTITY(type max to get the most possible)');
WRITELN();
readln(ammount);
x:=strtoint(input)*2;
end;
if input='0' then
begin
  update;
end
else if ammount='max' then
begin
     y:=gold div itemlist[x].buyprice;
     purchase(x,y);
end
else
begin
     y:=strtoint(ammount);
     purchase(x,y);
end;

end;



procedure harvest;
var
input:string;
x,y,i,j,k,l:integer;
invalid:boolean;
begin
  invalid:=True;
  while Invalid do
  begin

    WRITELN('Where would you like to harvest    ex:3,2 ex:all');
    readln(input);
    update;
    if input='all' then
    begin
      Invalid:= False;
      l:=9;
      for i:=1 to 3 do
      begin
        for j:=1 to 3 do
        begin
          if (garden[i,j].active) AND (garden[i,j].timeleft=0) then
          begin
           for k:=1 to length(itemlist) do
           begin
             if itemlist[k].name=garden[i,j].name then
             begin
               itemlist[k].quantity:=itemlist[k].quantity+garden[i,j].harvest_ammount;
               randomize;
               x:=i;
               y:=j;
               itemlist[k+1].quantity:=itemlist[k+1].quantity+random(3);
               clear_plot(x,y);
               l:=l-1;

             end;
           end;
          end;
          end;
        end;
       if l=0 then
          begin
           WRITELN('No plots could be harvested');
           Invalid:=False;
           end;
    end
    else
    begin
      x:=StrToInt(trim(input)[1]);
      y:=StrToInt(trim(input)[3]);
      if not(((x<>1) and (x<>2) and (x<>3))OR((y<>1) AND (y<>2) AND (y<>3))) THEN
      begin
      if (garden[x,y].active) AND (garden[x,y].timeleft=0) then
      begin
         for i:=1 to length(itemlist) do
         begin
           if itemlist[i].name=garden[x,y].name then
           begin
             itemlist[i].quantity:=itemlist[i].quantity+garden[x,y].harvest_ammount;
             randomize;
             itemlist[i+1].quantity:=itemlist[i+1].quantity+1+random(3);
             clear_plot(x,y);
             invalid:= False;
           end;
         end;
      end
      else
      begin
        TextColor(red);
        WRITELN('You cant harvest this plot');
        Delay(1000);
        invalid:= False;
        update;
        exit;
      end;
    end
    else
       begin
         WRITELN('Invalid entry, try using a x,y format or "all"');
        end;
     end;
  end;
end;

procedure sell;
var
total:integer;
begin
   total:=0;
   for i:=1 to length(itemlist) do
   begin
     if not(itemlist[i].name.Contains('seed')) then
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
   update;
end;

procedure player_input;
var
  input:string;
  invalid:boolean;
begin
    timecount;
    textcolor(white);
    invalid:=True;
    gotoXY(1,18);
    while invalid do
    begin
      readln(input);
      if (Lowercase(Trim(input))='plant')OR(input=Lowercase(Trim('1'))) then
      begin
        planting;
        invalid:=False;
      end
        else if (Lowercase(Trim(input))='harvest')OR(input=Lowercase(Trim('2'))) then
        begin
         harvest;
        invalid:=False;
        end
          else if (Lowercase(Trim(input))='sell')OR(input=Lowercase(Trim('3'))) then
          begin
           sell;
          invalid:=False;
          end
          else if (Lowercase(Trim(input))='buy')OR(input=Lowercase(Trim('4'))) then
          begin
               buy;
          end
            else if (Lowercase(Trim(input))='quit')OR(input=Lowercase(Trim('5'))) then
            begin
             gameloop:=False;
             opening(gameloop);
             invalid:=False;
            end
              else
              begin
                gotoXY(1,16);
                WRITELN('Invalid Input, please try again');
                gotoXY(1,18);
                gotoXY(1,18);
                invalid:=False;
              end;
		update;
    end;
end;








begin
  initialize;
  CursorOff;
  gameloop:=True;
  opening(gameloop);
  update;

  While gameloop do
  begin
    timecount;
    gotoXY(1,18);
    if keypressed then
    begin
    player_input;
    end;
  end;
end.


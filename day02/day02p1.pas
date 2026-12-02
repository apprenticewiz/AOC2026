PROGRAM DAY02P1;

{$mode objfpc}{$H+}

USES
    SysUtils;

TYPE
    Color = (Red, Orange, Yellow, Green, Blue, Violet);

CONST
    NumColors = Ord(High(Color)) + 1;

PROCEDURE Usage;
BEGIN
    WriteLn(StdErr, 'usage: ', ParamStr(0), ' <input file>');
    Halt(1)
END;

PROCEDURE Error(Msg : String);
BEGIN
    WriteLn(StdErr, 'error: ', Msg);
    Halt(1)
END;

PROCEDURE Warn(Msg : String);
BEGIN
    WriteLn(StdErr, 'warning: ', Msg)
END;

{ Forward steps from CurrPos to NextPos; the same colour is a full turn. }
FUNCTION ComputeDistance(CurrPos, NextPos : Color) : Integer;
BEGIN
    Result := Ord(NextPos) - Ord(CurrPos);
    IF Result < 1 THEN
        Inc(Result, NumColors)
END;

FUNCTION CharToColor(Ch : Char; OUT ColorVal : Color) : Boolean;
BEGIN
    Result := True;
    CASE Ch OF
        'r' : ColorVal := Red;
        'o' : ColorVal := Orange;
        'y' : ColorVal := Yellow;
        'g' : ColorVal := Green;
        'b' : ColorVal := Blue;
        'v' : ColorVal := Violet
    ELSE
        Result := False
    END
END;

FUNCTION ProcessFile(CONST Path : String) : Int64;
VAR
    Prog                    : String;
    Ch                      : Char;
    CurrPos, NextPos        : Color;
    Infile                  : TextFile;

BEGIN
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    TRY
        ReadLn(Infile, Prog)
    FINALLY
        CloseFile(Infile)
    END;
    Result := 0;
    CurrPos := Red;
    FOR Ch IN Trim(Prog) DO
        IF CharToColor(Ch, NextPos) THEN
        BEGIN
            Inc(Result, ComputeDistance(CurrPos, NextPos));
            CurrPos := NextPos
        END
        ELSE
            Warn('ignoring unexpected character in input: ' + Ch)
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    WriteLn('Answer = ', ProcessFile(ParamStr(1)))
END.

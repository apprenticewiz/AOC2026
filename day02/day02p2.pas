PROGRAM DAY02P2;

{$mode objfpc}{$H+}

USES
    SysUtils;

TYPE
    Color = (Red, Orange, Yellow, Green, Blue, Violet);
    Counter = ARRAY [Color] OF Integer;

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

FUNCTION ComputeHistogram(CONST Prog : String; OUT Histogram : Counter) : Integer;
VAR
    Ch : Char;
    C  : Color;

BEGIN
    Result := 0;
    FOR C := Low(Color) TO High(Color) DO
        Histogram[C] := 0;
    FOR Ch IN Prog DO
        IF CharToColor(Ch, C) THEN
        BEGIN
            Inc(Histogram[C]);
            Inc(Result)
        END
        ELSE
            Warn('ignoring unexpected character in input: ' + Ch)
END;

FUNCTION BestDestination(FromColor : Color; CONST Histogram : Counter) : Color;
VAR
    K : Integer;

BEGIN
    FOR K := 0 TO NumColors - 1 DO
    BEGIN
        Result := Color((Ord(FromColor) - K + NumColors) MOD NumColors);
        IF Histogram[Result] > 0 THEN
            EXIT
    END;
    Error('no instructions left')
END;

FUNCTION ProcessFile(CONST Path : String) : Int64;
VAR
    Prog                    : String;
    I, NumInstructions      : Integer;
    CurrPos, NextPos        : Color;
    Infile                  : TextFile;
    Histogram               : Counter;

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
    NumInstructions := ComputeHistogram(Trim(Prog), Histogram);
    Result := 0;
    CurrPos := Red;
    FOR I := 1 TO NumInstructions DO
    BEGIN
        NextPos := BestDestination(CurrPos, Histogram);
        Dec(Histogram[NextPos]);
        Inc(Result, ComputeDistance(CurrPos, NextPos));
        CurrPos := NextPos
    END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    WriteLn('Answer = ', ProcessFile(ParamStr(1)))
END.

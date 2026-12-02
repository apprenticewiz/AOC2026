PROGRAM DAY01P2;

{$mode objfpc}{$H+}

USES
    SysUtils;

CONST
    MaxValue = 999;

TYPE
    Counter = ARRAY [0..MaxValue] OF LongInt;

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

FUNCTION ReadWholeFile(CONST Path : String) : String;
VAR
    Infile : FILE;

BEGIN
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile, 1);
    TRY
        SetLength(Result, FileSize(Infile));
        IF Length(Result) > 0 THEN
            BlockRead(Infile, Result[1], Length(Result))
    FINALLY
        CloseFile(Infile)
    END
END;

PROCEDURE CountNumbers(CONST Text : String; OUT Counts : Counter);
VAR
    I, N, LineNum   : LongInt;
    HaveDigits, Bad : Boolean;
    Ch              : Char;

BEGIN
    FillChar(Counts, SizeOf(Counts), 0);
    N := 0;
    LineNum := 1;
    HaveDigits := False;
    Bad := False;
    FOR I := 1 TO Length(Text) + 1 DO
    BEGIN
        IF I <= Length(Text) THEN
            Ch := Text[I]
        ELSE
            Ch := #10;
        CASE Ch OF
            '0'..'9' :
                IF N <= MaxValue THEN
                BEGIN
                    N := (N SHL 3) + (N SHL 1) + (Ord(Ch) - Ord('0'));   { N * 10 without a multiply }
                    HaveDigits := True
                END;
            #10 :
            BEGIN
                IF Bad OR (N > MaxValue) THEN
                    Warn('ignoring invalid number on line ' + IntToStr(LineNum))
                ELSE IF HaveDigits THEN
                    Inc(Counts[N]);
                N := 0;
                HaveDigits := False;
                Bad := False;
                Inc(LineNum)
            END;
            #9, #13, ' ' : ;
        ELSE
            Bad := True
        END
    END
END;

FUNCTION BottomThreeProduct(CONST Counts : Counter) : Int64;
VAR
    BestKey, BestCount  : ARRAY [1..3] OF LongInt;
    N, J, Found         : LongInt;

BEGIN
    Found := 0;
    FOR J := 1 TO 3 DO
    BEGIN
        BestKey[J] := 0;
        BestCount[J] := High(LongInt)
    END;
    FOR N := 0 TO MaxValue DO
        IF (Counts[N] > 0) AND (Counts[N] < BestCount[3]) THEN
        BEGIN
            J := 3;
            WHILE (J > 1) AND (Counts[N] < BestCount[J - 1]) DO
            BEGIN
                BestKey[J] := BestKey[J - 1];
                BestCount[J] := BestCount[J - 1];
                Dec(J)
            END;
            BestKey[J] := N;
            BestCount[J] := Counts[N];
            IF Found < 3 THEN
                Inc(Found)
        END;
    Result := 1;
    FOR J := 1 TO Found DO
        Result := Result * BestKey[J]
END;

VAR
    Counts : Counter;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    CountNumbers(ReadWholeFile(ParamStr(1)), Counts);
    WriteLn('Answer = ', BottomThreeProduct(Counts))
END.

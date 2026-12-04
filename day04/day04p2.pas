PROGRAM DAY04P2;

{$mode objfpc}{$H+}

USES
    SysUtils;

VAR
    Codes       : ARRAY OF String;
    InstCount   : UInt64;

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

FUNCTION MinInstructions(CONST Code : String) : UInt64;
VAR
    First       : ARRAY OF Char;
    N, P, I, R  : Integer;
    Ok          : Boolean;

BEGIN
    N := Length(Code);
    FOR P := 1 TO N DO
    BEGIN
        First := Nil;
        SetLength(First, P);
        FillChar(First[0], P, '?');
        Ok := True;
        R := 0;
        FOR I := 1 TO N DO
        BEGIN
            IF Code[I] <> '?' THEN
                IF First[R] = '?' THEN
                    First[R] := Code[I]
                ELSE IF First[R] <> Code[I] THEN
                BEGIN
                    Ok := False;
                    BREAK
                END;
            Inc(R);
            IF R = P THEN
                R := 0
        END;
        IF Ok THEN
            EXIT(P)
    END;
    Result := N
END;

FUNCTION ProcessFile(Path : String) : UInt64;
VAR
    Infile      : TextFile;
    Line, Code  : String;

BEGIN
    Code := '';
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    TRY
        AssignFile(Infile, Path);
        Reset(Infile);
        WHILE NOT Eof(Infile) DO
        BEGIN
            ReadLn(Infile, Line);
            Line := Trim(Line);
            AppendStr(Code, Line)
        END;
        Result := MinInstructions(Code)
    FINALLY
        CloseFile(Infile)
    END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    InstCount := ProcessFile(ParamStr(1));
    WriteLn('Answer = ', InstCount)
END.

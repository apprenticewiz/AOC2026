PROGRAM DAY08P2;

{$mode objfpc}{$H+}

USES
    RegExpr, StrUtils, SysUtils;

TYPE
    PasswordParams = RECORD
        Seed    : String;
        Start   : Int64;
        Length  : LongInt
    END;

VAR
    P           : PasswordParams;
    I           : LongInt;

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

FUNCTION ReadParameters(CONST Path : String) : PasswordParams;
VAR
    Infile                              : TextFile;
    SeedRegex, StartRegex, LengthRegex  : TRegExpr;
    Line                                : String;

BEGIN
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    SeedRegex := TRegExpr.Create('Seed: ([a-z]+)');
    StartRegex := TRegExpr.Create('Password start: (\d+)');
    LengthRegex := TRegExpr.Create('Password length: (\d+)');
    TRY
        ReadLn(Infile, Line);
        IF NOT SeedRegex.Exec(Line) THEN
            Error('malformed input: expected line starting with "Seed:"')
        ELSE
            Result.Seed := SeedRegex.Match[1];
        ReadLn(Infile, Line);
        IF NOT StartRegex.Exec(Line) THEN
            Error('malformed input: expected line starting with "Password start:"')
        ELSE
            Result.Start := StrToUInt(StartRegex.Match[1]);
        ReadLn(Infile, Line);
        IF NOT LengthRegex.Exec(Line) THEN
            Error('malformed input: expected line starting with "Password length:"')
        ELSE
            Result.Length := StrToUInt(LengthRegex.Match[1])
    FINALLY
        CloseFile(Infile)
    END
END;

FUNCTION LetterAt(CONST Seed: String; P : Int64) : Char;
VAR
    L0, Lo, Hi, Mid, N, K   : Int64;

BEGIN
    L0 := Seed.Length;
    WHILE P > L0 DO
    BEGIN
        Lo := 1;
        Hi := 1 SHL 26;
        WHILE Lo < Hi DO
        BEGIN
            Mid := (Lo + Hi) DIV 2;
            IF L0 + Mid * (Mid + 1) DIV 2 >= P THEN
                Hi := Mid
            ELSE
                Lo := Mid + 1
        END;
        N := Lo;
        K := P - (L0 + (N - 1) * N DIV 2);
        P := 2 * N - K
    END;
    Result := Seed[P]
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    P := ReadParameters(ParamStr(1));
    Write('Answer = ');
    FOR I := 0 TO P.Length - 1 DO
        Write(LetterAt(P.Seed, P.Start + I + 100000000000000));
    WriteLn
END.

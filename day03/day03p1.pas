PROGRAM DAY03P1;

{$mode objfpc}{$H+}

USES
    Generics.Collections, SysUtils;

TYPE
    Position = RECORD
        Row, Col    : Word;
    END;

    PositionSet = SPECIALIZE THashSet<Position>;
    ColList     = SPECIALIZE TList<Word>;
    ColLists    = ARRAY OF ColList;

VAR
    Trees   : PositionSet;
    Count   : LongWord;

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

FUNCTION ReadFile(CONST Path : String) : PositionSet;
VAR
    Infile      : TextFile;
    Line        : String;
    Row, Col    : Word;
    Tree        : Position;

BEGIN
    Row := 0;
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    Result := PositionSet.Create;
    TRY
        WHILE NOT Eof(Infile) DO
        BEGIN
            ReadLn(Infile, Line);
            IF Line = '' THEN
                CONTINUE;
            FOR Col := 0 TO Length(Line) - 1 DO
                IF Line[Col + 1] = '#' THEN
                BEGIN
                    Tree.Row := Row;
                    Tree.Col := Col;
                    Result.Add(Tree)
                END
                ELSE IF Line[Col + 1] <> '.' THEN
                    Warn('ignoring unexpected character in input file');
            Inc(Row)
        END
    FINALLY
        CloseFile(Infile)
    END
END;

FUNCTION CountSquares(CONST Trees : PositionSet) : LongWord;
VAR
    Tree                : Position;
    MaxRow              : Word;
    Rows                : ColLists;
    Cols                : ColList;
    Row, I, J           : Integer;
    Corner              : Position;

BEGIN
    Result := 0;
    IF Trees.Count = 0 THEN
        EXIT;

    MaxRow := 0;
    FOR Tree IN Trees DO
        IF Tree.Row > MaxRow THEN
            MaxRow := Tree.Row;

    Rows := Nil;
    SetLength(Rows, MaxRow + 1);
    FOR Row := 0 TO MaxRow DO
        Rows[Row] := ColList.Create;
    TRY
        FOR Tree IN Trees DO
            Rows[Tree.Row].Add(Tree.Col);

        FOR Row := 0 TO MaxRow DO
        BEGIN
            Cols := Rows[Row];
            Cols.Sort;
            FOR I := 0 TO Cols.Count - 2 DO
                FOR J := I + 1 TO Cols.Count - 1 DO
                BEGIN
                    Corner.Row := Row + (Cols[J] - Cols[I]);
                    IF Corner.Row > MaxRow THEN
                        BREAK;
                    Corner.Col := Cols[I];
                    IF NOT Trees.Contains(Corner) THEN
                        CONTINUE;
                    Corner.Col := Cols[J];
                    IF Trees.Contains(Corner) THEN
                        Inc(Result)
                END
        END
    FINALLY
        FOR Row := 0 TO MaxRow DO
            Rows[Row].Free
    END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    Trees := ReadFile(ParamStr(1));
    TRY
        Count := CountSquares(Trees);
        WriteLn('Answer = ', Count)
    FINALLY
        Trees.Free
    END
END.

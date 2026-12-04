PROGRAM DAY03P2;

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
    Tree                    : Position;
    MaxRow                  : Word;
    Rows                    : ColLists;
    ULCols, URCols          : ColList;
    ULRow, URRow, LastURRow : Integer;
    I, J, JStart            : Integer;
    ULCol, URCol            : Integer;
    DR, DC                  : Integer;
    Corner                  : Position;

BEGIN
    Result := 0;
    IF Trees.Count = 0 THEN
        EXIT;

    MaxRow := 0;
    FOR Tree IN Trees DO
        IF Tree.Row > MaxRow THEN
            MaxRow := Tree.Row;

    Rows := NIL;
    SetLength(Rows, MaxRow + 1);
    FOR ULRow := 0 TO MaxRow DO
        Rows[ULRow] := ColList.Create;
    TRY
        FOR Tree IN Trees DO
            Rows[Tree.Row].Add(Tree.Col);
        FOR ULRow := 0 TO MaxRow DO
            Rows[ULRow].Sort;

        FOR ULRow := 0 TO MaxRow - 1 DO
        BEGIN
            ULCols := Rows[ULRow];
            FOR I := 0 TO ULCols.Count - 1 DO
            BEGIN
                ULCol := ULCols[I];
                LastURRow := ULRow + ULCol;
                IF LastURRow > MaxRow - 1 THEN
                    LastURRow := MaxRow - 1;
                FOR URRow := ULRow TO LastURRow DO
                BEGIN
                    DR := URRow - ULRow;
                    URCols := Rows[URRow];
                    IF DR = 0 THEN
                        JStart := I + 1
                    ELSE
                        JStart := 0;
                    FOR J := JStart TO URCols.Count - 1 DO
                    BEGIN
                        URCol := URCols[J];
                        IF URCol <= ULCol THEN
                            CONTINUE;
                        DC := URCol - ULCol;
                        IF URRow + DC > MaxRow THEN
                            BREAK;
                        Corner.Row := ULRow + DC;
                        Corner.Col := ULCol - DR;
                        IF NOT Trees.Contains(Corner) THEN
                            CONTINUE;
                        Corner.Row := URRow + DC;
                        Corner.Col := URCol - DR;
                        IF Trees.Contains(Corner) THEN
                            Inc(Result)
                    END
                END
            END
        END
    FINALLY
        FOR ULRow := 0 TO MaxRow DO
            Rows[ULRow].Free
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

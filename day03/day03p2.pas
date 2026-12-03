PROGRAM DAY03P2;

{$mode objfpc}{$H+}

USES
    SysUtils;

TYPE
    GridType = ARRAY OF ARRAY OF Boolean;

VAR
    Grid    : GridType;
    Count   : Word;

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

FUNCTION ReadFile(CONST Path : String) : GridType;
VAR
    Infile              : TextFile;
    Line                : String;
    Row, Col, NumCols   : Word;

BEGIN
    Row := 0;
    Result := Nil;
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    TRY
        WHILE NOT Eof(Infile) DO
        BEGIN
            ReadLn(Infile, Line);
            IF Line = '' THEN
                CONTINUE;
            NumCols := Length(Line);
            SetLength(Result, Row + 1);
            SetLength(Result[Row], NumCols);
            FOR Col := 0 TO NumCols - 1 DO
                IF Line[Col + 1] = '#' THEN
                    Result[Row][Col] := True
                ELSE IF Line[Col + 1] = '.' THEN
                    Result[Row][Col] := False
                ELSE
                    Warn('ignoring unexpected character in input file');
            Inc(Row);
        END
    FINALLY
        CloseFile(Infile)
    END
END;

FUNCTION ScanGrid(CONST Grid : GridType) : Word;
VAR
    LastRow, LastCol    : Word;
    ULRow, ULCol        : Word;
    URRow, URCol        : Word;
    LRRow, LRCol        : Integer;
    LLRow, LLCol        : Integer;
    RDelta, CDelta      : Word;

BEGIN
    Result := 0;
    LastRow := Length(Grid) - 1;
    LastCol := Length(Grid[0]) - 1;
    FOR ULRow := 0 TO LastRow - 1 DO
        FOR ULCol := 0 TO LastCol - 1 DO
            IF Grid[ULRow][ULCol] THEN
                FOR URRow := ULRow TO LastRow DO
                    FOR URCol := ULCol + 1 TO LastCol DO
                        IF Grid[URRow][URCol] THEN
                        BEGIN
                            RDelta := URRow - ULRow;
                            CDelta := URCol - ULCol;
                            LRRow := URRow + CDelta;
                            LRCol := URCol - RDelta;
                            LLRow := LRRow - RDelta;
                            LLCol := LRCol - CDelta;
                            IF (LRRow >= 0) AND (LRRow <= LastRow) AND
                                (LRCol >= 0) AND (LRCol <= LastCol) AND
                                (LLRow >= 0) AND (LLRow <= LastRow) AND
                                (LLCol >= 0) AND (LLCol <= LastCol) AND
                                Grid[LRRow][LRCol] AND Grid[LLRow][LLCol] THEN
                                    Inc(Result);
                        END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    Grid := ReadFile(ParamStr(1));
    Count := ScanGrid(Grid);
    WriteLn('Answer = ', Count)
END.

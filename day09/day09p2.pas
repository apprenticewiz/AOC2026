PROGRAM DAY09P2;

{$mode objfpc}{$H+}
{$PACKENUM 1}

USES
    SysUtils;

TYPE
    Direction       = (Up, Down, Left, Right);
    DirectionSet    = SET OF Direction;
    Shape           = 1..6;
    LinkState       = (Unknown, Yes, No);
    CellLinks       = ARRAY[Direction] OF LinkState;

    LinkGrid        = ARRAY OF ARRAY OF CellLinks;
    StringArray     = ARRAY OF String;

CONST
    Symbols     : ARRAY[Shape] OF Char = ('|', '-', 'F', '7', 'L', 'J');
    Weight      : ARRAY[Shape] OF Integer = (2, 3, 5, 7, 11, 13);
    Ends        : ARRAY[Shape] OF DirectionSet = (
        [Up, Down], [Left, Right], [Down, Right],
        [Down, Left], [Up, Right], [Up, Left]
    );
    DeltaRow    : ARRAY[Direction] OF Integer = (-1, 1, 0, 0);
    DeltaCol    : ARRAY[Direction] OF Integer = (0, 0, -1, 1);
    Back        : ARRAY[Direction] OF Direction = (Down, Up, Right, Left);

VAR
    Lines               : StringArray;
    NumRows, NumCols    : Integer;
    Links               : LinkGrid;
    Partner             : ARRAY OF LongInt;
    NumCells, NumLinks  : LongInt;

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

FUNCTION ReadFile(CONST Path : String) : StringArray;
VAR
    Infile      : TextFile;

BEGIN
    Result := Nil;
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    TRY
        WHILE NOT Eof(Infile) DO
        BEGIN
            SetLength(Result, Length(Result) + 1);
            ReadLn(Infile, Result[High(Result)])
        END;
        NumRows := Length(Result);
        NumCols := Length(Result[0])
    FINALLY
        CloseFile(Infile)
    END
END;

FUNCTION IsTrace(Row, Col : Integer) : Boolean;
BEGIN
    Result := (Row >= 0) AND (Row <= NumRows - 1) AND
        (Col >= 0) AND (Col <= NumCols - 1) AND (Lines[Row][Col + 1] <> '#')
END;

PROCEDURE JoinChains(A, B : LongInt);
VAR
    EndA, EndB  : LongInt;

BEGIN
    EndA := Partner[A];
    EndB := Partner[B];
    IF EndA = B THEN
    BEGIN
        IF NumLinks + 1 <> NumCells THEN
            Error('loop closed early');
    END
    ELSE
    BEGIN
        Partner[EndA] := EndB;
        Partner[EndB] := EndA
    END;
    Inc(NumLinks)
END;

PROCEDURE SetLink(VAR Links : LinkGrid; Row, Col : Integer; Dir : Direction;
    State : LinkState);
BEGIN
    IF Links[Row][Col][Dir] = State THEN
        EXIT;
    IF Links[Row][Col][Dir] <> Unknown THEN
        Error('contradiction at ' + IntToStr(Row) + ',' + IntToStr(Col));
    IF State = Yes THEN
        JoinChains(Row * NumCols + Col,
            (Row + DeltaRow[Dir]) * NumCols + Col + DeltaCol[Dir]);
    Links[Row][Col][Dir] := State;
    IF IsTrace(Row + DeltaRow[Dir], Col + DeltaCol[Dir]) THEN
        Links[Row + DeltaRow[Dir]][Col + DeltaCol[Dir]][Back[Dir]] := State
END;

FUNCTION GenerateLinks(CONST Lines : StringArray) : LinkGrid;
VAR
    Row, Col    : Integer;
    Dir         : Direction;
    Sh          : Shape;

BEGIN
    Result := Nil;
    SetLength(Result, NumRows, NumCols);
    SetLength(Partner, NumRows * NumCols);
    FOR Row := 0 TO NumRows * NumCols - 1 DO
        Partner[Row] := Row;
    NumCells := 0;
    NumLinks := 0;
    FOR Row := 0 TO NumRows - 1 DO
        FOR Col := 0 TO NumCols - 1 DO
            IF IsTrace(Row, Col) THEN
                Inc(NumCells);
    FOR Row := 0 TO NumRows - 1 DO
        FOR Col := 0 TO NumCols - 1 DO
            FOR Dir := Low(Direction) TO High(Direction) DO
                Result[Row][Col][Dir] := Unknown;
    FOR Row := 0 TO NumRows - 1 DO
        FOR Col := 0 TO NumCols - 1 DO
            IF IsTrace(Row, Col) THEN
                FOR Dir := Low(Direction) TO High(Direction) DO
                BEGIN
                    IF NOT IsTrace(Row + DeltaRow[Dir], Col + DeltaCol[Dir]) THEN
                        SetLink(Result, Row, Col, Dir, No);
                    FOR Sh := Low(Shape) TO High(Shape) DO
                        IF Symbols[Sh] = Lines[Row][Col + 1] THEN
                            IF Dir IN Ends[Sh] THEN
                                SetLink(Result, Row, Col, Dir, Yes)
                            ELSE
                                SetLink(Result, Row, Col, Dir, No)
                END
END;

PROCEDURE ReduceLinks(VAR Links : LinkGrid);
VAR
    Row, Col, NumYes, NumUnknown    : Integer;
    Changed                         : Boolean;
    Dir                             : Direction;
    Fill                            : LinkState;

BEGIN
    REPEAT
        Changed := False;
        FOR Row := 0 TO NumRows - 1 DO
            FOR Col := 0 TO NumCols - 1 DO
                IF IsTrace(Row, Col) THEN
                BEGIN
                    NumYes := 0;
                    NumUnknown := 0;
                    FOR Dir := Low(Direction) TO High(Direction) DO
                        CASE Links[Row][Col][Dir] OF
                            Yes     : Inc(NumYes);
                            Unknown : Inc(NumUnknown);
                            No      : ;
                        END;
                    IF (NumYes > 2) OR (NumYes + NumUnknown < 2) THEN
                        Error('contradiction at ' + IntToStr(Row) + ',' +
                            IntToStr(Col));
                    IF NumUnknown = 0 THEN
                        CONTINUE;
                    IF NumYes = 2 THEN
                        Fill := No
                    ELSE IF NumYes + NumUnknown = 2 THEN
                        Fill := Yes
                    ELSE
                    BEGIN
                        IF NumLinks + 1 < NumCells THEN
                            FOR Dir := Low(Direction) TO High(Direction) DO
                                IF (Links[Row][Col][Dir] = Unknown) AND
                                    (Partner[Row * NumCols + Col] =
                                    (Row + DeltaRow[Dir]) * NumCols +
                                    Col + DeltaCol[Dir]) THEN
                                BEGIN
                                    SetLink(Links, Row, Col, Dir, No);
                                    Changed := True
                                END;
                        Continue
                    END;
                    FOR Dir := Low(Direction) TO High(Direction) DO
                        IF Links[Row][Col][Dir] = Unknown THEN
                            SetLink(Links, Row, Col, Dir, Fill);
                    Changed := True
                END
    UNTIL NOT Changed
END;

FUNCTION CalcTime(CONST Links : LinkGrid) : UInt64;
VAR
    Row, Col    : Integer;
    Dir         : Direction;
    Sh          : Shape;
    LinkedDirs  : DirectionSet;

BEGIN
    Result := 0;
    FOR Row := 0 TO NumRows - 1 DO
        FOR Col := 0 TO NumCols - 1 DO
        BEGIN
            LinkedDirs := [];
            FOR Dir := Low(Direction) TO High(Direction) DO
                IF Links[Row][Col][Dir] = Yes THEN
                    Include(LinkedDirs, Dir);
            FOR Sh := Low(Shape) TO High(Shape) DO
                IF Ends[Sh] = LinkedDirs THEN
                    Inc(Result, UInt64(Weight[Sh]) *
                        UInt64(1 + Row + Col * 1000))
        END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    Lines := ReadFile(ParamStr(1));
    Links := GenerateLinks(Lines);
    ReduceLinks(Links);
    IF NumLinks <> NumCells THEN
        Error('stuck with ' + IntToStr(NumCells - NumLinks) +
            ' links undecided');
    WriteLn('Answer = ', CalcTime(Links))
END.

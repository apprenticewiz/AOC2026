PROGRAM DAY10P1;

{$mode objfpc}{$H+}

USES
    Generics.Collections, SysUtils;

TYPE
    Position = RECORD
        Row, Col    : Integer
    END;

    PositionSet = SPECIALIZE THashSet<Position>;

    Graph = SPECIALIZE TObjectDictionary<Position, PositionSet>;

    Region = RECORD
        Grid        : Graph;
        Robots      : ARRAY OF Position;
        Shelters    : ARRAY OF Position
    END;

    RegionArray  = ARRAY OF Region;

    StringArray = ARRAY OF String;
    StringRegionArray = ARRAY OF StringArray;

    DistanceMap = SPECIALIZE TDictionary<Position, Integer>;
    PositionQueue = SPECIALIZE TQueue<Position>;

CONST
    Unreachable = 99999;

    Dirs : ARRAY OF Position = (
        (Row: 0; Col: -1), (Row: 0; Col: 1),
        (Row: -1; Col: 0), (Row: 1; Col: 0)
    );

VAR
    StringRegions   : StringRegionArray;
    Regions         : RegionArray;
    I               : Integer;
    Answer          : UInt64;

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

FUNCTION ReadFile(CONST Path : String) : StringRegionArray;
VAR
    Infile          : TextFile;
    CurrStrRegion   : StringArray;
    Line            : String;

BEGIN
    Result := Nil;
    CurrStrRegion := Nil;
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    TRY
        WHILE NOT Eof(Infile) DO
        BEGIN
            ReadLn(Infile, Line);
            IF Line <> '' THEN
            BEGIN
                SetLength(CurrStrRegion, Length(CurrStrRegion) + 1);
                CurrStrRegion[High(CurrStrRegion)] := Line
            END
            ELSE
            BEGIN
                SetLength(Result, Length(Result) + 1);
                Result[High(Result)] := CurrStrRegion;
                CurrStrRegion := Nil
            END
        END;
        IF CurrStrRegion <> Nil THEN
        BEGIN
            SetLength(Result, Length(Result) + 1);
            Result[High(Result)] := CurrStrRegion
        END
    FINALLY
        CloseFile(Infile)
    END
END;

FUNCTION ParseRegions(CONST StringRegions : StringRegionArray) : RegionArray;
VAR
    RegionNum, Row, Col         : Integer;
    NumRows, NumCols            : Integer;
    CurrRegion                  : Region;
    CurrPos, AdjPos, DeltaPos   : Position;
    Ch, Ch2                     : Char;

    FUNCTION InBounds(Row, Col : Integer) : Boolean;
    BEGIN
        Result := (Row >= 0) AND (Row <= (NumRows - 1)) AND
            (Col >= 1) AND (Col <= NumCols)
    END;

BEGIN
    Result := Nil;
    FOR RegionNum := 0 TO High(StringRegions) DO
    BEGIN
        CurrRegion.Grid := Graph.Create([doOwnsValues]);
        CurrRegion.Robots := Nil;
        CurrRegion.Shelters := Nil;
        NumRows := Length(StringRegions[RegionNum]);
        NumCols := Length(StringRegions[RegionNum][0]);
        FOR Row := 0 TO NumRows - 1 DO
            FOR Col := 1 TO NumCols DO
            BEGIN
                CurrPos.Row := Row;
                CurrPos.Col := Col - 1;
                Ch := StringRegions[RegionNum][Row][Col];
                IF Ch IN ['.', '@', 'S'] THEN
                BEGIN
                    FOR DeltaPos IN Dirs DO
                    BEGIN
                        AdjPos.Row := Row + DeltaPos.Row;
                        AdjPos.Col := Col + DeltaPos.Col - 1;
                        IF InBounds(AdjPos.Row, AdjPos.Col + 1) THEN
                        BEGIN
                            Ch2 := StringRegions[RegionNum][AdjPos.Row][AdjPos.Col + 1];
                            IF Ch2 IN ['.', '@', 'S'] THEN
                            BEGIN
                                IF NOT CurrRegion.Grid.ContainsKey(CurrPos) THEN
                                    CurrRegion.Grid.Add(CurrPos, PositionSet.Create);
                                CurrRegion.Grid[CurrPos].Add(AdjPos)
                            END
                        END
                    END;
                    IF Ch = '@' THEN
                    BEGIN
                        SetLength(CurrRegion.Robots, Length(CurrRegion.Robots) + 1);
                        CurrRegion.Robots[High(CurrRegion.Robots)] := CurrPos
                    END;
                    IF Ch = 'S' THEN
                    BEGIN
                        SetLength(CurrRegion.Shelters, Length(CurrRegion.Shelters) + 1);
                        CurrRegion.Shelters[High(CurrRegion.Shelters)] := CurrPos
                    END
                END
            END;
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := CurrRegion
    END
END;

FUNCTION FindDistances(CONST Grid : Graph; CONST Start : Position) : DistanceMap;
VAR
    Queue       : PositionQueue;
    Curr, Next  : Position;

BEGIN
    Result := DistanceMap.Create;
    Queue := PositionQueue.Create;
    TRY
        Result.Add(Start, 0);
        Queue.Enqueue(Start);
        WHILE Queue.Count > 0 DO
        BEGIN
            Curr := Queue.Dequeue;
            IF Grid.ContainsKey(Curr) THEN
                FOR Next IN Grid[Curr] DO
                    IF NOT Result.ContainsKey(Next) THEN
                    BEGIN
                        Result.Add(Next, Result[Curr] + 1);
                        Queue.Enqueue(Next);
                    END
        END
    FINALLY
        Queue.Free
    END
END;

FUNCTION FindMinMoves(CONST CurrRegion : Region) : Integer;
VAR
    NumRobots           : Integer;
    Best                : Integer;
    Robot, Shelter      : Integer;
    Distances           : DistanceMap;
    ShelterDistances    : ARRAY OF ARRAY OF Integer;
    Used                : ARRAY OF Boolean;

    PROCEDURE AssignShelter(Robot, SoFar : Integer);
    VAR
        Shelter         : Integer;
    
    BEGIN
        IF SoFar >= Best THEN
            EXIT;
        IF Robot = NumRobots THEN
        BEGIN
            Best := SoFar;
            EXIT
        END;
        FOR Shelter := 0 TO NumRobots - 1 DO
            IF NOT Used[Shelter] THEN
            BEGIN
                Used[Shelter] := True;
                AssignShelter(Robot + 1, SoFar + ShelterDistances[Robot][Shelter]);
                Used[Shelter] := False;
            END
    END;

BEGIN
    NumRobots := Length(CurrRegion.Robots);
    IF Length(CurrRegion.Shelters) <> NumRobots THEN
        Error('robot and shelter counts are different');
    SetLength(ShelterDistances, NumRobots, NumRobots);
    FOR Robot := 0 TO NumRobots - 1 DO
    BEGIN
        Distances := FindDistances(CurrRegion.Grid, CurrRegion.Robots[Robot]);
        TRY
            FOR Shelter := 0 TO NumRobots - 1 DO
                IF NOT Distances.TryGetValue(CurrRegion.Shelters[Shelter],
                                             ShelterDistances[Robot][Shelter]) THEN
                    ShelterDistances[Robot][Shelter] := Unreachable
        FINALLY
            Distances.Free
        END
    END;

    SetLength(Used, NumRobots);

    FOR Shelter := 0 TO NumRobots - 1 DO
        Used[Shelter] := False;
    Best := Unreachable;
    AssignShelter(0, 0);
    IF Best >= Unreachable THEN
        Error('a robot cannot reach any free shelter');
    Result := Best
END;

PROCEDURE FreeRegions(CONST Regions : RegionArray);
VAR
    I   : Integer;

BEGIN
    FOR I := 0 TO High(Regions) DO
        Regions[I].Grid.Free
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    StringRegions := ReadFile(ParamStr(1));
    Regions := ParseRegions(StringRegions);
    Answer := 1;
    FOR I := 0 TO High(Regions) DO
        Answer := Answer * FindMinMoves(Regions[I]);
    WriteLn('Answer = ', Answer);
    FreeRegions(Regions)
END.

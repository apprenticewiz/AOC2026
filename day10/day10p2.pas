PROGRAM DAY10P2;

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

    StateQueue = SPECIALIZE TQueue<String>;
    StateCosts = SPECIALIZE TDictionary<String, Integer>;
    DistanceMap = SPECIALIZE TDictionary<Position, Integer>;
    PositionQueue = SPECIALIZE TQueue<Position>;

CONST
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

FUNCTION ShelterDistances(CONST CurrRegion : Region) : DistanceMap;
VAR
    Queue       : PositionQueue;
    Curr, Next  : Position;

BEGIN
    Result := DistanceMap.Create;
    Queue := PositionQueue.Create;
    TRY
        FOR Curr IN CurrRegion.Shelters DO
        BEGIN
            Result.Add(Curr, 0);
            Queue.Enqueue(Curr)
        END;
        WHILE Queue.Count > 0 DO
        BEGIN
            Curr := Queue.Dequeue;
            IF CurrRegion.Grid.ContainsKey(Curr) THEN
                FOR Next IN CurrRegion.Grid[Curr] DO
                    IF NOT Result.ContainsKey(Next) THEN
                    BEGIN
                        Result.Add(Next, Result[Curr] + 1);
                        Queue.Enqueue(Next)
                    END
        END
    FINALLY
        Queue.Free
    END
END;

FUNCTION FindMinMoves(CONST CurrRegion : Region) : Integer;
VAR
    NumRobots           : Integer;
    ToShelter           : DistanceMap;
    Cost                : StateCosts;
    Buckets             : ARRAY OF StateQueue;
    State, NextState    : String;
    F, G, OldG, Robot   : Integer;
    Pos, Target, Delta  : Position;

    FUNCTION Encode(CONST Pos : Position) : String;
    BEGIN
        Result := Chr(Pos.Row) + Chr(Pos.Col)
    END;

    FUNCTION RobotAt(CONST State : String; Robot : Integer) : Position;
    BEGIN
        Result.Row := Ord(State[2 * Robot + 1]);
        Result.Col := Ord(State[2 * Robot + 2])
    END;

    FUNCTION Bound(CONST State : String) : Integer;
    VAR
        Robot, D    : Integer;
    BEGIN
        Result := 0;
        FOR Robot := 0 TO NumRobots - 1 DO
        BEGIN
            IF NOT ToShelter.TryGetValue(RobotAt(State, Robot), D) THEN
                Error('a robot cannot reach any shelter');
            IF D > Result THEN
                Result := D
        END
    END;

    PROCEDURE CheckCollision(CONST State : String);
    VAR
        I, J    : Integer;
    BEGIN
        FOR I := 0 TO NumRobots - 1 DO
            FOR J := I + 1 TO NumRobots - 1 DO
                IF Copy(State, 2 * I + 1, 2) = Copy(State, 2 * J + 1, 2) THEN
                    Error('two robots in the same cell')
    END;

    PROCEDURE Push(CONST State : String; F : Integer);
    VAR
        I   : Integer;
    BEGIN
        IF F > High(Buckets) THEN
        BEGIN
            I := Length(Buckets);
            SetLength(Buckets, F + 1);
            FOR I := I TO F DO
                Buckets[I] := StateQueue.Create
        END;
        Buckets[F].Enqueue(State)
    END;

BEGIN
    NumRobots := Length(CurrRegion.Robots);
    ToShelter := ShelterDistances(CurrRegion);
    Cost := StateCosts.Create;
    Buckets := Nil;
    TRY
        State := '';
        FOR Pos IN CurrRegion.Robots DO
            State := State + Encode(Pos);
        Cost.Add(State, 0);
        Push(State, Bound(State));
        F := 0;
        WHILE F <= High(Buckets) DO
        BEGIN
            WHILE Buckets[F].Count > 0 DO
            BEGIN
                State := Buckets[F].Dequeue;
                G := Cost[State];
                IF G + Bound(State) <> F THEN
                    CONTINUE;
                IF Bound(State) = 0 THEN
                    EXIT(G);
                FOR Delta IN Dirs DO
                BEGIN
                    NextState := '';
                    FOR Robot := 0 TO NumRobots - 1 DO
                    BEGIN
                        Pos := RobotAt(State, Robot);
                        Target.Row := Pos.Row + Delta.Row;
                        Target.Col := Pos.Col + Delta.Col;
                        IF CurrRegion.Grid.ContainsKey(Pos) AND
                            CurrRegion.Grid[Pos].Contains(Target) THEN
                            Pos := Target;
                        NextState := NextState + Encode(Pos)
                    END;
                    CheckCollision(NextState);
                    IF NOT Cost.TryGetValue(NextState, OldG) OR
                        (G + 1 < OldG) THEN
                    BEGIN
                        Cost.AddOrSetValue(NextState, G + 1);
                        Push(NextState, G + 1 + Bound(NextState))
                    END
                END
            END;
            Inc(F)
        END;
        Error('the robots can never all be sheltered')
    FINALLY
        FOR F := 0 TO High(Buckets) DO
            Buckets[F].Free;
        Cost.Free;
        ToShelter.Free
    END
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

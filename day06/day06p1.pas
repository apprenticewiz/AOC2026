PROGRAM DAY06P1;

{$mode objfpc}{$H+}

USES
    Generics.Collections, SysUtils;

TYPE
    NumSet = SPECIALIZE THashSet<LongInt>;

    Graph = SPECIALIZE TObjectDictionary<LongInt, NumSet>;

VAR
    Grid    : Graph;
    Center  : LongInt;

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

FUNCTION BuildGraph(Path : String) : Graph;
VAR
    Infile      : TextFile;
    Line, Num   : String;
    Parts, Nums : TStringArray;
    K, V        : LongInt;

BEGIN
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    TRY
        Result := Graph.Create([doOwnsValues]);
        WHILE NOT Eof(Infile) DO
        BEGIN
            ReadLn(Infile, Line);
            Parts := Line.Split(['-']);
            K  := StrToUInt(Parts[0]);
            IF NOT Result.ContainsKey(K) THEN
                Result.Add(K, NumSet.Create);
            Nums := Parts[1].Split([',']);
            FOR Num IN Nums DO
            BEGIN
                V := StrToUInt(Num);
                Result[K].Add(V);
                IF NOT Result.ContainsKey(V) THEN
                    Result.Add(V, NumSet.Create);
                Result[V].Add(K);
            END
        END
    FINALLY
        CloseFile(Infile)
    END
END;

FUNCTION DropNode(VAR Grid : Graph; Node : LongInt) : Boolean;
VAR
    N       : LongInt;

BEGIN
    Result := True;
    IF NOT Grid.ContainsKey(Node) THEN
        Result := False
    ELSE
    BEGIN
        FOR N IN Grid[Node] DO
            Grid[N].Remove(Node);
        Grid.Remove(Node);
    END
END;

FUNCTION PeelGrid(VAR Grid : Graph) : LongInt;
VAR
    K       : LongInt;
    Outer   : ARRAY OF LongInt;
BEGIN
    IF Grid.Count = 1 THEN
        Result := Grid.Keys.ToArray[0]
    ELSE
    BEGIN
        Outer := Nil;
        FOR K IN Grid.Keys DO
            IF Grid[K].Count IN [2, 3] THEN
            BEGIN
                SetLength(Outer, Length(Outer) + 1);
                Outer[High(Outer)] := K
            END
            ELSE IF Grid[K].Count <> 4 THEN
                Error('malformed grid');
        FOR K IN Outer DO
            DropNode(Grid, K);
        Result := PeelGrid(Grid)
    END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    Grid := BuildGraph(ParamStr(1));
    Center := PeelGrid(Grid);
    WriteLn('Answer = ', Center);
    Grid.Free
END.

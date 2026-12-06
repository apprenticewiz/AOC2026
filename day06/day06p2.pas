PROGRAM DAY06P2;

{$mode objfpc}{$H+}

USES
    Generics.Collections, SysUtils;

TYPE
    Position = RECORD
        X, Y    : LongInt;
    END;

    Vector = RECORD
        DX, DY  : LongInt;
    END;

    NumSet = SPECIALIZE THashSet<LongInt>;

    Graph = SPECIALIZE TObjectDictionary<LongInt, NumSet>;

    PositionTable = SPECIALIZE TDictionary<LongInt, Position>;

CONST
    T1 : Position = (X: 47; Y: 30);
    T2 : Position = (X: 29; Y: 59);
    T3 : Position = (X: 56; Y: 35);

VAR
    Grid                            : Graph;
    BasePositions, RealPositions    : PositionTable;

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

FUNCTION MakePosition(X, Y : LongInt) : Position;
BEGIN
    Result.X := X;
    Result.Y := Y
END;

FUNCTION CalcBasePositions(CONST Grid : Graph) : PositionTable;
VAR
    FirstCorner, Neighbor, Node : LongInt;
    K, N                        : LongInt;
    X, Y                        : LongInt;
    CurrRow                     : ARRAY OF LongInt = NIL;

BEGIN
    Result := PositionTable.Create;
    FOR K IN Grid.Keys DO
        IF Grid[K].Count = 2 THEN
        BEGIN
            FirstCorner := K;
            BREAK
        END;
    SetLength(CurrRow, Length(CurrRow) + 1);
    CurrRow[High(CurrRow)] := FirstCorner;
    Result.Add(FirstCorner, MakePosition(0, 0));
    Node := FirstCorner;
    REPEAT
        FOR Neighbor IN Grid[Node] DO
            IF (NOT Result.ContainsKey(Neighbor)) AND
                (Grid[Neighbor].Count <> 4) THEN
                BREAK;
        SetLength(CurrRow, Length(CurrRow) + 1);
        CurrRow[High(CurrRow)] := Neighbor;
        Result.Add(Neighbor, MakePosition(High(CurrRow), 0));
        Node := Neighbor
    UNTIL Grid[Node].Count = 2;
    N := Length(CurrRow);
    FOR Y := 1 TO N - 1 DO
    BEGIN
        FOR X := 0 TO N - 1 DO
        BEGIN
            Node := CurrRow[X];
            FOR Neighbor IN Grid[Node] DO
                IF NOT Result.ContainsKey(Neighbor) THEN
                    BREAK;
            Result.Add(Neighbor, MakePosition(X, Y));
            CurrRow[X] := Neighbor                
        END;
    END;
END;

FUNCTION CalcRealPositions(CONST BasePositions : PositionTable) : PositionTable;
VAR
    A, B, C, D, Det : LongInt;
    K               : LongInt;
    Dx, Dy          : LongInt;
    L1, L2, L3, P   : Position;
    RealPos         : Position;
    U, V            : Vector;

BEGIN
    Result := PositionTable.Create;
    L1 := BasePositions[1];
    L2 := BasePositions[2];
    L3 := BasePositions[3];
    A := L2.X - L1.X;
    B := L2.Y - L1.Y;
    C := L3.X - L1.X;
    D := L3.Y - L1.Y;
    Det := A * D - B * C;
    U.DX := (D * (T2.X - T1.X) - B * (T3.X - T1.X)) DIV Det;
    U.DY := (D * (T2.Y - T1.Y) - B * (T3.Y - T1.Y)) DIV Det;
    V.DX := (A * (T3.X - T1.X) - C * (T2.X - T1.X)) DIV Det;
    V.DY := (A * (T3.Y - T1.Y) - C * (T2.Y - T1.Y)) DIV Det;
    FOR K IN BasePositions.Keys DO
    BEGIN
        P := BasePositions[K];
        Dx := P.X - L1.X;
        Dy := P.Y - L1.Y;
        RealPos.X := T1.X + Dx * U.DX + Dy * V.DX;
        RealPos.Y := T1.Y + Dx * U.DY + Dy * V.DY;
        Result.Add(K, RealPos)
    END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    Grid := BuildGraph(ParamStr(1));
    BasePositions := CalcBasePositions(Grid);
    RealPositions := CalcRealPositions(BasePositions);
    WriteLn('Answer = ', RealPositions[2026].X, ',', RealPositions[2026].Y);
    RealPositions.Free;
    BasePositions.Free;
    Grid.Free
END.

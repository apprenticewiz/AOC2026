PROGRAM DAY07P1;

{$mode objfpc}{$H+}

USES
    Generics.Collections, RegExpr, SysUtils;

CONST
    Origin      = 0;
    OriginName  = '*ORIGIN*';
    Eps         = 1.0E-9;

TYPE
    Position = RECORD
        X, Y : LongInt
    END;

    InstructionKind = (AbsoluteLoc, RelativeLoc, BetweenLoc);

    Instruction = RECORD
        CASE Kind : InstructionKind OF
            AbsoluteLoc : (Pos : Position);
            RelativeLoc : (Delta : Position; FromPoint : String[32]);
            BetweenLoc  : (Point1, Point2 : String[32]);
    END;

    InstructionList = SPECIALIZE TList<Instruction>;

    InstructionTable = SPECIALIZE TObjectDictionary<String, InstructionList>;

    NameTable = SPECIALIZE TDictionary<String, Integer>;

    GroupTable = RECORD
        Parent  : ARRAY OF Integer;
        Offset  : ARRAY OF Position
    END;

    Equation = RECORD
        Cols        : ARRAY OF Integer;
        Coefs       : ARRAY OF Double;
        RhsX, RhsY  : Double
    END;

    EquationArray = ARRAY OF Equation;

VAR
    Instructions    : InstructionTable;
    Nodes           : NameTable;
    Groups          : GroupTable;
    Eqs             : EquationArray;
    Answer          : Position;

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

FUNCTION MakePosition(X, Y : LongInt) : Position;
BEGIN
    Result.X := X;
    Result.Y := Y
END;

FUNCTION ReadInstructions(Path : String) : InstructionTable;
VAR
    Infile                                  : TextFile;
    AbsLocRegex, RelLocRegex, BetLocRegex   : TRegExpr;
    Line, Loc                               : String;
    X, Y                                    : LongInt;
    Inst                                    : Instruction;

BEGIN
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    AbsLocRegex := TRegExpr.Create('([A-Z]+) is at (-?\d+),(-?\d+)');
    RelLocRegex := TRegExpr.Create('([A-Z]+) is ([+-]\d+),([+-]\d+) from ([A-Z]+)');
    BetLocRegex := TRegExpr.Create('([A-Z]+) is between ([A-Z]+) and ([A-Z]+)');
    TRY
        Result := InstructionTable.Create([doOwnsValues]);
        WHILE NOT Eof(Infile) DO
        BEGIN
            ReadLn(Infile, Line);
            IF AbsLocRegex.Exec(Line) THEN
            BEGIN
                Loc := AbsLocRegex.Match[1];
                X := StrToInt(AbsLocRegex.Match[2]);
                Y := StrToInt(AbsLocRegex.Match[3]);
                Inst.Kind := AbsoluteLoc;
                Inst.Pos := MakePosition(X, Y);
                IF NOT Result.ContainsKey(Loc) THEN
                    Result.Add(Loc, InstructionList.Create);
                Result[Loc].Add(Inst)
            END
            ELSE IF RelLocRegex.Exec(Line) THEN
            BEGIN
                Loc := RelLocRegex.Match[1];
                X := StrToInt(RelLocRegex.Match[2]);
                Y := StrToInt(RelLocRegex.Match[3]);
                Inst.Kind := RelativeLoc;
                Inst.Delta := MakePosition(X, Y);
                Inst.FromPoint := RelLocRegex.Match[4];
                IF NOT Result.ContainsKey(Loc) THEN
                    Result.Add(Loc, InstructionList.Create);
                Result[Loc].Add(Inst)
            END
            ELSE IF BetLocRegex.Exec(Line) THEN
            BEGIN
                Loc := BetLocRegex.Match[1];
                Inst.Kind := BetweenLoc;
                Inst.Point1 := BetLocRegex.Match[2];
                Inst.Point2 := BetLocRegex.Match[3];
                IF NOT Result.ContainsKey(Loc) THEN
                    Result.Add(Loc, InstructionList.Create);
                Result[Loc].Add(Inst)
            END
            ELSE
                Warn('ignoring unexpected input in file')
        END
    FINALLY
        BetLocRegex.Free;
        RelLocRegex.Free;
        AbsLocRegex.Free;
        CloseFile(Infile)
    END
END;

FUNCTION NumberNames(CONST Instructions : InstructionTable) : NameTable;
VAR
    Names   : NameTable;
    Loc     : String;
    Inst    : Instruction;

    PROCEDURE AddName(CONST Name : String);
    BEGIN
        IF NOT Names.ContainsKey(Name) THEN
            Names.Add(Name, Names.Count)
    END;

BEGIN
    Names := NameTable.Create;
    AddName(OriginName);
    FOR Loc IN Instructions.Keys DO
    BEGIN
        AddName(Loc);
        FOR Inst IN Instructions[Loc] DO
            CASE Inst.Kind OF
                AbsoluteLoc : ;
                RelativeLoc : AddName(Inst.FromPoint);
                BetweenLoc  :
                    BEGIN
                        AddName(Inst.Point1);
                        AddName(Inst.Point2)
                    END
            END
    END;
    Result := Names
END;

FUNCTION FindGroup(VAR Groups : GroupTable; Node : Integer) : Integer;
VAR
    Root, Next      : Integer;
    Total, StepVal  : Position;

BEGIN
    Root := Node;
    Total := MakePosition(0, 0);
    WHILE Groups.Parent[Root] <> Root DO
    BEGIN
        Total.X := Total.X + Groups.Offset[Root].X;
        Total.Y := Total.Y + Groups.Offset[Root].Y;
        Root := Groups.Parent[Root]
    END;
    { then point every node on the path straight at the root }
    WHILE Node <> Root DO
    BEGIN
        Next := Groups.Parent[Node];
        StepVal := Groups.Offset[Node];
        Groups.Parent[Node] := Root;
        Groups.Offset[Node] := Total;
        Total.X := Total.X - StepVal.X;
        Total.Y := Total.Y - StepVal.Y;
        Node := Next
    END;
    Result := Root
END;

FUNCTION JoinGroups(VAR Groups : GroupTable; A, B : Integer; Delta : Position) : Boolean;
VAR
    RootA, RootB    : Integer;
    Shift           : Position;

BEGIN
    RootA := FindGroup(Groups, A);
    RootB := FindGroup(Groups, B);
    Shift.X := Groups.Offset[B].X + Delta.X - Groups.Offset[A].X;
    Shift.Y := Groups.Offset[B].Y + Delta.Y - Groups.Offset[A].Y;
    Result := True;
    IF RootA = RootB THEN
        Result := (Shift.X = 0) AND (Shift.Y = 0)
    ELSE IF RootA = Origin THEN
    BEGIN
        { keep the origin at the root of its group }
        Groups.Parent[RootB] := RootA;
        Groups.Offset[RootB] := MakePosition(-Shift.X, -Shift.Y)
    END
    ELSE
    BEGIN
        Groups.Parent[RootA] := RootB;
        Groups.Offset[RootA] := Shift
    END
END;

FUNCTION BuildGroups(CONST Instructions : InstructionTable;
                     CONST Nodes        : NameTable) : GroupTable;
VAR
    G       : GroupTable;
    Loc     : String;
    Inst    : Instruction;
    I       : Integer;
    Ok      : Boolean;

BEGIN
    G.Parent := NIL;
    G.Offset := NIL;
    SetLength(G.Parent, Nodes.Count);
    SetLength(G.Offset, Nodes.Count);
    FOR I := 0 TO Nodes.Count - 1 DO
    BEGIN
        G.Parent[I] := I;
        G.Offset[I] := MakePosition(0, 0)
    END;
    FOR Loc IN Instructions.Keys DO
        FOR Inst IN Instructions[Loc] DO
        BEGIN
            CASE Inst.Kind OF
                AbsoluteLoc : Ok := JoinGroups(G, Nodes[Loc], Origin, Inst.Pos);
                RelativeLoc : Ok := JoinGroups(G, Nodes[Loc], Nodes[Inst.FromPoint], Inst.Delta);
                BetweenLoc  : Ok := True        { these become equations instead }
            END;
            IF NOT Ok THEN
                Warn('conflicting instructions for ' + Loc)
        END;
    Result := G
END;

PROCEDURE AddTerm(VAR E : Equation; Col : Integer; Coef : Double);
VAR
    I, Last : Integer;

BEGIN
    I := 0;
    WHILE (I < Length(E.Cols)) AND (E.Cols[I] <> Col) DO
        Inc(I);
    IF I = Length(E.Cols) THEN
    BEGIN
        SetLength(E.Cols, I + 1);
        SetLength(E.Coefs, I + 1);
        E.Cols[I] := Col;
        E.Coefs[I] := Coef
    END
    ELSE
        E.Coefs[I] := E.Coefs[I] + Coef;
    IF Abs(E.Coefs[I]) < Eps THEN
    BEGIN
        { move the last term into this one's place }
        Last := High(E.Cols);
        E.Cols[I] := E.Cols[Last];
        E.Coefs[I] := E.Coefs[Last];
        SetLength(E.Cols, Last);
        SetLength(E.Coefs, Last)
    END
END;

FUNCTION Coefficient(CONST E : Equation; Col : Integer) : Double;
VAR
    I   : Integer;

BEGIN
    Result := 0;
    FOR I := 0 TO High(E.Cols) DO
        IF E.Cols[I] = Col THEN
        BEGIN
            Result := E.Coefs[I];
            BREAK
        END
END;

FUNCTION BuildEquations(CONST Instructions : InstructionTable;
                        CONST Nodes        : NameTable;
                        VAR Groups         : GroupTable) : EquationArray;
VAR
    Loc     : String;
    Inst    : Instruction;
    E       : Equation;

    PROCEDURE AddPoint(CONST Name : String; Coef : Double);
    VAR
        Node, Root  : Integer;
    BEGIN
        Node := Nodes[Name];
        Root := FindGroup(Groups, Node);
        E.RhsX := E.RhsX - Coef * Groups.Offset[Node].X;
        E.RhsY := E.RhsY - Coef * Groups.Offset[Node].Y;
        IF Root <> Origin THEN
            AddTerm(E, Root, Coef)
    END;

BEGIN
    Result := NIL;
    FOR Loc IN Instructions.Keys DO
        FOR Inst IN Instructions[Loc] DO
            IF Inst.Kind = BetweenLoc THEN
            BEGIN
                E.Cols := NIL;
                E.Coefs := NIL;
                E.RhsX := 0;
                E.RhsY := 0;
                AddPoint(Loc, 2);
                AddPoint(Inst.Point1, -1);
                AddPoint(Inst.Point2, -1);
                IF Length(E.Cols) > 0 THEN
                BEGIN
                    SetLength(Result, Length(Result) + 1);
                    Result[High(Result)] := E
                END
                ELSE IF (Abs(E.RhsX) > 1) OR (Abs(E.RhsY) > 1) THEN
                    Warn('conflicting instructions for ' + Loc)
            END
END;

PROCEDURE Eliminate(VAR Eqs : EquationArray);
VAR
    Used                : ARRAY OF Boolean;
    Pass, I, J, K, Best : Integer;
    PivotCol            : Integer;
    Pivot, Factor       : Double;

BEGIN
    Used := NIL;
    SetLength(Used, Length(Eqs));
    FOR I := 0 TO High(Used) DO
        Used[I] := False;
    FOR Pass := 1 TO Length(Eqs) DO
    BEGIN
        Best := -1;
        FOR I := 0 TO High(Eqs) DO
            IF (NOT Used[I]) AND (Length(Eqs[I].Cols) > 0) AND
                ((Best < 0) OR (Length(Eqs[I].Cols) < Length(Eqs[Best].Cols))) THEN
                Best := I;
        IF Best < 0 THEN
            BREAK;
        Used[Best] := True;
        K := 0;
        FOR J := 1 TO High(Eqs[Best].Cols) DO
            IF Abs(Eqs[Best].Coefs[J]) > Abs(Eqs[Best].Coefs[K]) THEN
                K := J;
        PivotCol := Eqs[Best].Cols[K];
        Pivot := Eqs[Best].Coefs[K];
        FOR J := 0 TO High(Eqs[Best].Cols) DO
            Eqs[Best].Coefs[J] := Eqs[Best].Coefs[J] / Pivot;
        Eqs[Best].RhsX := Eqs[Best].RhsX / Pivot;
        Eqs[Best].RhsY := Eqs[Best].RhsY / Pivot;
        FOR I := 0 TO High(Eqs) DO
            IF I <> Best THEN
            BEGIN
                Factor := Coefficient(Eqs[I], PivotCol);
                IF Factor <> 0 THEN
                BEGIN
                    FOR J := 0 TO High(Eqs[Best].Cols) DO
                        AddTerm(Eqs[I], Eqs[Best].Cols[J], -Factor * Eqs[Best].Coefs[J]);
                    Eqs[I].RhsX := Eqs[I].RhsX - Factor * Eqs[Best].RhsX;
                    Eqs[I].RhsY := Eqs[I].RhsY - Factor * Eqs[Best].RhsY
                END
            END
    END
END;

FUNCTION WholeNumber(V : Double) : LongInt;
BEGIN
    Result := Round(V);
    IF Abs(V - Result) > 0.001 THEN
        Warn('coordinate ' + FloatToStr(V) + ' is not a whole number')
END;

FUNCTION LocatePoint(CONST Name     : String;
                     CONST Nodes    : NameTable;
                     VAR Groups     : GroupTable;
                     CONST Eqs      : EquationArray;
                     OUT Found      : Position) : Boolean;
VAR
    Node, Root, I   : Integer;

BEGIN
    Result := False;
    IF NOT Nodes.ContainsKey(Name) THEN
        EXIT;
    Node := Nodes[Name];
    Root := FindGroup(Groups, Node);
    IF Root = Origin THEN
    BEGIN
        Found := Groups.Offset[Node];
        Result := True
    END
    ELSE
        FOR I := 0 TO High(Eqs) DO
            IF (Length(Eqs[I].Cols) = 1) AND (Eqs[I].Cols[0] = Root) THEN
            BEGIN
                Found.X := WholeNumber(Eqs[I].RhsX / Eqs[I].Coefs[0]) + Groups.Offset[Node].X;
                Found.Y := WholeNumber(Eqs[I].RhsY / Eqs[I].Coefs[0]) + Groups.Offset[Node].Y;
                Result := True;
                BREAK
            END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    Instructions := ReadInstructions(ParamStr(1));
    Nodes := NumberNames(Instructions);
    Groups := BuildGroups(Instructions, Nodes);
    Eqs := BuildEquations(Instructions, Nodes, Groups);
    Eliminate(Eqs);
    IF NOT LocatePoint('SHOVEL', Nodes, Groups, Eqs, Answer) THEN
        Error('the instructions do not pin down SHOVEL');
    WriteLn('Answer = ', Answer.X, ',', Answer.Y);
    Nodes.Free;
    Instructions.Free
END.

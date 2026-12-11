PROGRAM DAY11P2;

{$mode objfpc}{$H+}

USES
    Math, RegExpr, SysUtils;

TYPE
    OperatorType    = (UncondAdd, UncondSub, CondAdd, CondSub);
    ConditionalType = (None, LessThan, GreaterThan);

    Instruction = RECORD
        Operand     : Int64;
        CASE Op : OperatorType OF
            CondAdd, CondSub : (Cond        : ConditionalType;
                                CondOperand : Int64);
    END;

    ProgramType = ARRAY OF Instruction;

    Segment = RECORD
        Lo, Hi, Count   : Int64
    END;

    SegmentArray = ARRAY OF Segment;

CONST
    Infinity = Int64(1) SHL 62;

VAR
    Code            : ProgramType;
    Answer          : Int64;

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

FUNCTION ReadProgram(Path : String) : ProgramType;
VAR
    Infile      : TextFile;
    Line        : String;
    InstRegex   : TRegExpr;
    Inst        : Instruction;

BEGIN
    Result := Nil;
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    InstRegex := TRegExpr.Create('acc = (((acc \+ (-?\d+))|((-?\d+) - acc))( if acc (<|>) (-?\d+))?)');
    TRY
        WHILE NOT Eof(Infile) DO
        BEGIN
            ReadLn(Infile, Line);
            IF InstRegex.Exec(Line) THEN
            BEGIN
                SetLength(Result, Length(Result) + 1);
                IF InstRegex.Match[3] <> '' THEN
                BEGIN
                    Inst.Operand := StrToInt64(InstRegex.Match[4]);
                    IF InstRegex.Match[7] <> '' THEN
                    BEGIN
                        Inst.Op := CondAdd;
                        IF InstRegex.Match[8] = '<' THEN
                            Inst.Cond := LessThan
                        ELSE
                            Inst.Cond := GreaterThan;
                        Inst.CondOperand := StrToInt64(InstRegex.Match[9])
                    END
                    ELSE
                        Inst.Op := UncondAdd
                END
                ELSE
                    BEGIN
                        Inst.Operand := StrToInt64(InstRegex.Match[6]);
                        IF InstRegex.Match[7] <> '' THEN
                        BEGIN
                            Inst.Op := CondSub;
                            IF InstRegex.Match[8] = '<' THEN
                                Inst.Cond := LessThan
                            ELSE
                                Inst.Cond := GreaterThan;
                            Inst.CondOperand := StrToInt64(InstRegex.Match[9])
                        END
                        ELSE
                            Inst.Op := UncondSub
                    END;
                Result[High(Result)] := Inst
            END
            ELSE
                Warn('malformed line in input file, ignoring')
        END
    FINALLY
        InstRegex.Free;
        CloseFile(Infile)
    END
END;

PROCEDURE AddSegment(VAR Segs : SegmentArray; Lo, Hi, Count : Int64);
BEGIN
    IF Lo > Hi THEN
        EXIT;
    SetLength(Segs, Length(Segs) + 1);
    Segs[High(Segs)].Lo := Lo;
    Segs[High(Segs)].Hi := Hi;
    Segs[High(Segs)].Count := Count
END;

FUNCTION Clamp(X : Int64) : Int64;
BEGIN
    IF X > Infinity THEN
        Result := Infinity
    ELSE IF X < -Infinity THEN
        Result := -Infinity
    ELSE
        Result := X
END;

PROCEDURE Transform(CONST Inst : Instruction; VAR Lo, Hi : Int64);
VAR
    OldLo   : Int64;

BEGIN
    IF Inst.Op IN [UncondAdd, CondAdd] THEN
    BEGIN
        Lo := Clamp(Lo + Inst.Operand);
        Hi := Clamp(Hi + Inst.Operand)
    END
    ELSE
    BEGIN
        OldLo := Lo;
        Lo := Clamp(Inst.Operand - Hi);
        Hi := Clamp(Inst.Operand - OldLo)
    END
END;

FUNCTION Normalize(CONST Segs : SegmentArray) : SegmentArray;
TYPE
    Event = RECORD
        At, Delta   : Int64
    END;

VAR
    Events      : ARRAY OF Event;
    Tmp         : Event;
    I, J, N     : Integer;
    Running     : Int64;

BEGIN
    Result := Nil;
    N := 2 * Length(Segs);
    SetLength(Events, N);
    FOR I := 0 TO High(Segs) DO
    BEGIN
        Events[2 * I].At := Segs[I].Lo;
        Events[2 * I].Delta := Segs[I].Count;
        Events[2 * I + 1].At := Segs[I].Hi + 1;
        Events[2 * I + 1].Delta := -Segs[I].Count
    END;
    FOR I := 1 TO N - 1 DO
    BEGIN
        Tmp := Events[I];
        J := I - 1;
        WHILE (J >= 0) AND (Events[J].At > Tmp.At) DO
        BEGIN
            Events[J + 1] := Events[J];
            Dec(J)
        END;
        Events[J + 1] := Tmp
    END;
    Running := 0;
    I := 0;
    WHILE I < N DO
    BEGIN
        J := I;
        WHILE (J < N) AND (Events[J].At = Events[I].At) DO
        BEGIN
            Inc(Running, Events[J].Delta);
            Inc(J)
        END;
        IF (Running > 0) AND (J < N) THEN
        BEGIN
            IF (Length(Result) > 0) AND
                (Result[High(Result)].Hi = Events[I].At - 1) AND
                (Result[High(Result)].Count = Running) THEN
                Result[High(Result)].Hi := Events[J].At - 1  { extend }
            ELSE
                AddSegment(Result, Events[I].At, Events[J].At - 1, Running)
        END;
        I := J
    END
END;


FUNCTION Step(CONST Segs : SegmentArray; CONST Inst : Instruction) : SegmentArray;
VAR
    Seg                         : Segment;
    YesLo, YesHi, NoLo, NoHi    : Int64;

BEGIN
    Result := Nil;
    FOR Seg IN Segs DO
    BEGIN
        IF Inst.Op IN [UncondAdd, UncondSub] THEN
        BEGIN
            YesLo := Seg.Lo;
            YesHi := Seg.Hi;
            NoLo := 1;
            NoHi := 0
        END
        ELSE IF Inst.Cond = LessThan THEN
        BEGIN
            YesLo := Seg.Lo;                    { acc < P }
            YesHi := Min(Seg.Hi, Inst.CondOperand - 1);
            NoLo := Max(Seg.Lo, Inst.CondOperand);
            NoHi := Seg.Hi
        END
        ELSE
        BEGIN
            YesLo := Max(Seg.Lo, Inst.CondOperand + 1);  { acc > P }
            YesHi := Seg.Hi;
            NoLo := Seg.Lo;
            NoHi := Min(Seg.Hi, Inst.CondOperand)
        END;
        IF YesLo <= YesHi THEN
        BEGIN
            Transform(Inst, YesLo, YesHi);
            AddSegment(Result, YesLo, YesHi, Seg.Count)
        END;
        AddSegment(Result, NoLo, NoHi, Seg.Count)
    END;
    Result := Normalize(Result)
END;

FUNCTION CountInputs(CONST Code : ProgramType; Target : Int64) : Int64;
VAR
    Segs    : SegmentArray;
    Inst    : Instruction;
    Seg     : Segment;

BEGIN
    Segs := Nil;
    AddSegment(Segs, -Infinity, Infinity, 1);
    FOR Inst IN Code DO
        Segs := Step(Segs, Inst);
    Result := 0;
    FOR Seg IN Segs DO
        IF (Seg.Lo <= Target) AND (Target <= Seg.Hi) THEN
            Inc(Result, Seg.Count)
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    Code := ReadProgram(ParamStr(1));
    Answer := CountInputs(Code, 2026);
    WriteLn('Answer = ', Answer)
END.

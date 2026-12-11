PROGRAM DAY11P1;

{$mode objfpc}{$H+}

USES
    RegExpr, SysUtils;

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

VAR
    Code    : ProgramType;
    Answer  : Int64;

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

FUNCTION RunProgram(CONST Code : ProgramType; Item : Int64) : Int64;
VAR
    CurrInst    : Instruction;

BEGIN
    Result := Item;
    FOR CurrInst IN Code DO
    BEGIN
        CASE CurrInst.Op OF
            UncondAdd : Inc(Result, CurrInst.Operand);
            UncondSub : Result := CurrInst.Operand - Result;
            CondAdd :
                CASE CurrInst.Cond OF
                    LessThan :
                        IF Result < CurrInst.CondOperand THEN
                            Inc(Result, CurrInst.Operand);
                    GreaterThan :
                        IF Result > CurrInst.CondOperand THEN
                            Inc(Result, CurrInst.Operand)
                END;
            CondSub :
                CASE CurrInst.Cond OF
                    LessThan :
                        IF Result < CurrInst.CondOperand THEN
                            Result := CurrInst.Operand - Result;
                    GreaterThan :
                        IF Result > CurrInst.CondOperand THEN
                            Result := CurrInst.Operand - Result;
                END
        END
    END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    Code := ReadProgram(ParamStr(1));
    Answer := RunProgram(Code, 2026);
    WriteLn('Answer = ', Answer)
END.

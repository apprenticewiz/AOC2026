PROGRAM DAY05P2;

{$mode objfpc}{$H+}

USES
    Generics.Collections, RegExpr, SysUtils;

TYPE
    Button = INTERFACE
        FUNCTION Apply(X : UInt64) : UInt64;
    END;

    AppendButton = CLASS(TInterfacedObject, Button)
    PRIVATE
        N   : UInt64;
    PUBLIC
        CONSTRUCTOR Create(Digit : UInt64);
        FUNCTION Apply(X : UInt64) : UInt64;
    END;

    MultButton = CLASS(TInterfacedObject, Button)
    PRIVATE
        N   : UInt64;
    PUBLIC
        CONSTRUCTOR Create(Amount : UInt64);
        FUNCTION Apply(X : UInt64) : UInt64;
    END;

    DivButton = CLASS(TInterfacedObject, Button)
    PRIVATE
        N   : UInt64;
    PUBLIC
        CONSTRUCTOR Create(Amount : UInt64);
        FUNCTION Apply(X : UInt64) : UInt64;
    END;

    TransformButton = CLASS(TInterfacedObject, Button)
    PRIVATE
        A, B : UInt64;
    PUBLIC
        CONSTRUCTOR Create(FromVal, ToVal : UInt64);
        FUNCTION Apply(X : UInt64) : UInt64;
    END;

    OctalButton = CLASS(TInterfacedObject, Button)
    PUBLIC
        FUNCTION Apply(X : UInt64) : UInt64;
    END;

    BackspaceButton = CLASS(TInterfacedObject, Button)
    PUBLIC
        FUNCTION Apply(X : UInt64) : UInt64;
    END;

    ButtonArray = ARRAY OF Button;

    NumberSet = SPECIALIZE THashSet<UInt64>;

    NumberQueue = SPECIALIZE TQueue<UInt64>;

VAR
    ButtonString    : String;
    Buttons         : ButtonArray;

CONSTRUCTOR AppendButton.Create(Digit : UInt64);
BEGIN
    INHERITED Create;
    N := Digit
END;

CONSTRUCTOR MultButton.Create(Amount : UInt64);
BEGIN
    INHERITED Create;
    N := Amount
END;

CONSTRUCTOR DivButton.Create(Amount : UInt64);
BEGIN
    INHERITED Create;
    N := Amount
END;

CONSTRUCTOR TransformButton.Create(FromVal, ToVal : UInt64);
BEGIN
    INHERITED Create;
    A := FromVal;
    B := ToVal
END;

FUNCTION AppendButton.Apply(X : UInt64) : UInt64;
BEGIN
    Result := X * 10 + N
END;

FUNCTION MultButton.Apply(X : UInt64) : UInt64;
BEGIN
    Result := X * N
END;

FUNCTION DivButton.Apply(X : UInt64) : UInt64;
BEGIN
    Result := X DIV N
END;

FUNCTION TransformButton.Apply(X : UInt64) : UInt64;
VAR
    StringX, ResultStr  : String;
    Ch                  : Char;

BEGIN
    StringX := IntToStr(X);
    ResultStr := '';
    FOR Ch IN StringX DO
        IF (Ord(Ch) - Ord('0')) = A THEN
            ResultStr := ResultStr + Chr(Ord('0') + B)
        ELSE
            ResultStr := ResultStr + Ch;
    Result := StrToQWord(ResultStr)
END;

FUNCTION OctalButton.Apply(X : UInt64) : UInt64;
VAR
    OctalX  : String;

BEGIN
    OctalX := OctStr(X, 22);
    Result := StrToQWord(OctalX)
END;

FUNCTION BackspaceButton.Apply(X : UInt64) : UInt64;
BEGIN
    Result := X DIV 10
END;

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

FUNCTION ReadInput(Path : String) : String;
VAR
    Infile      : TextFile;

BEGIN
    IF NOT FileExists(Path) THEN
        Error('input file not found: ' + Path);
    AssignFile(Infile, Path);
    Reset(Infile);
    TRY
        ReadLn(Infile, Result);
    FINALLY
        CloseFile(Infile)
    END
END;

FUNCTION ParseButtons(CONST ButtonString : String) : ButtonArray;
VAR
    Re      : TRegExpr;
    B       : Button;
    Matched : Integer;          { characters covered by buttons }
BEGIN
    Result := NIL;
    Matched := 0;
    Re := TRegExpr.Create(
        '\[(?:(\d)|\*(\d)|/(\d)|(\d)->(\d)|(oct)|(bksp))\]');
    TRY
        IF Re.Exec(ButtonString) THEN
            REPEAT
                IF Re.Match[1] <> '' THEN
                    B := AppendButton.Create(StrToInt(Re.Match[1]))
                ELSE IF Re.Match[2] <> '' THEN
                    B := MultButton.Create(StrToInt(Re.Match[2]))
                ELSE IF Re.Match[3] <> '' THEN
                    B := DivButton.Create(StrToInt(Re.Match[3]))
                ELSE IF Re.Match[4] <> '' THEN
                    B := TransformButton.Create(StrToInt(Re.Match[4]),
                                                StrToInt(Re.Match[5]))
                ELSE IF Re.Match[6] <> '' THEN
                    B := OctalButton.Create
                ELSE
                    B := BackspaceButton.Create;
                SetLength(Result, Length(Result) + 1);
                Result[High(Result)] := B;
                Inc(Matched, Re.MatchLen[0])
            UNTIL NOT Re.ExecNext
    FINALLY
        Re.Free
    END;
    IF Matched + Length(ButtonString)
            - Length(StringReplace(ButtonString, ' ', '', [rfReplaceAll]))
            <> Length(ButtonString) THEN
        Error('unrecognised text in input')
END;

FUNCTION CalcAllPossible(CONST Buttons : ButtonArray) : UInt64;
VAR
    Numbers     : NumberSet;
    Q           : NumberQueue;
    B           : Button;
    X, Y        : UInt64;

BEGIN
    Result := 0;
    Numbers := NumberSet.Create;
    Numbers.Add(0);
    Q := NumberQueue.Create;
    Q.Enqueue(0);
    TRY
        WHILE Q.Count > 0 DO
        BEGIN
            X := Q.Dequeue;
            FOR B IN Buttons DO
            BEGIN
                Y := B.Apply(X);
                IF (Y <= 9999) AND NOT Numbers.Contains(Y) THEN
                BEGIN
                    Numbers.Add(Y);
                    Q.Enqueue(Y);
                    Inc(Result, Y)
                END
            END
        END
    FINALLY
        IF Numbers <> Nil THEN
            Numbers.Free;
        IF Q <> Nil THEN
            Q.Free
    END
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    ButtonString := ReadInput(ParamStr(1));
    Buttons := ParseButtons(ButtonString);
    WriteLn('Answer = ', CalcAllPossible(Buttons))
END.

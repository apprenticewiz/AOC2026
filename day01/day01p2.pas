PROGRAM DAY01P2;

USES
    Generics.Collections, Generics.Defaults, Math, SysUtils;

TYPE
    Counter = SPECIALIZE TDictionary<Int64, Int64>;
    PairArray = ARRAY OF Counter.TDictionaryPair;
    PairComparer = SPECIALIZE TComparer<Counter.TDictionaryPair>;
    PairArrayHelper = SPECIALIZE TArrayHelper<Counter.TDictionaryPair>;

VAR
    InfilePath          : String;
    Buckets             : Counter;
    TopThree            : PairArray;
    Item                : Counter.TDictionaryPair;
    Answer              : Int64;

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

FUNCTION ProcessFile(InfilePath : String) : Counter;
VAR
    Line                : String;
    N                   : Int64;
    Infile              : TextFile;
    Buckets             : Counter;

BEGIN
    IF NOT FileExists(InfilePath) THEN
        Error('input file not found: ' + InfilePath);
    AssignFile(Infile, InfilePath);
    Reset(Infile);
    Buckets := Counter.Create;
    TRY
        WHILE NOT EOF(Infile) DO
        BEGIN
            ReadLn(InFile, Line);
            Line := Trim(Line);
            IF Line = '' THEN
                CONTINUE
            ELSE
            BEGIN
                IF NOT TryStrToInt64(Line, N) THEN
                    Warn('invalid number found in file: ' + Line)
                ELSE IF NOT Buckets.ContainsKey(N) THEN
                    Buckets.Add(N, 1)
                ELSE
                    Buckets[N] := Buckets[N] + 1
            END
        END
    FINALLY
        CloseFile(InFile)
    END;
    Result := Buckets
END;

FUNCTION CompareKeys(CONSTREF Left, Right : Counter.TDictionaryPair) : Integer;
BEGIN
    Result := CompareValue(Left.Value, Right.Value);
END;

FUNCTION GetTopThree(Buckets : Counter) : PairArray;
VAR
    AllPairs        : PairArray;
    CountToReturn   : SizeInt;

BEGIN
    AllPairs := Buckets.ToArray;
    PairArrayHelper.Sort(AllPairs, PairComparer.Construct(@CompareKeys));
    CountToReturn := Min(3, Length(AllPairs));
    Result := Copy(AllPairs, 0, CountToReturn)
END;

BEGIN
    IF ParamCount < 1 THEN
        Usage;
    InfilePath := ParamStr(1);
    Buckets := ProcessFile(InfilePath);
    TopThree := GetTopThree(Buckets);
    Answer := 1;
    FOR Item IN TopThree DO
        Answer := Answer * Item.Key;
    WriteLn('Answer = ', Answer);
    Buckets.Free
END.

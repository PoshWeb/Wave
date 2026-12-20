<#
.SYNOPSIS
    Wave Melody Class Definition
.DESCRIPTION
    Defines the type for a Wave Melody.

    A melody is a series of instructions we call notes.

    These instructions _may_ be `Wave.Note`s.
    
    If they are, we wil play them when requested.

    If the notes do not have a `Time`, they will play in order.

    If the notes have a `Time`, they will play when instructed.
.NOTES

.EXAMPLE
    $time = [TimeSpan]'00:00:00.42'

    $notes = foreach ($note in $c3, $a3, $f3, $e3) {
        [Wave.Note]::New($Note, $time)
    }

    $melody = [Wave.Melody]::New($notes)
    wave -Samples $melody playsync

    $melody = [Wave.Melody]::New($notes)
        @(
            $time = [TimeSpan]'00:00:00.42'        
            foreach ($note in $c3, $a3, $f3, $e3) {
                [Wave.Note]::New($Note, $time)
            }
        )
    )
    wave -Samples $melody playsync
.EXAMPLE
    # Unscheduled notes.
    # Without providing a time, 
    # each note will occur after the last
    [Wave.Melody]::New(@(        
        [Wave.Note]::New($a4, '00:00:00.42')
        [Wave.Note]::New($a4.Sharp, '-00:00:00.21')
        [Wave.Note]::New($b4, '00:00:00.42')
        [Wave.Note]::New($b4.Sharp, '-00:00:00.21')
    )) -as [double[]] | wave playsync

.EXAMPLE
    # Scheduled Notes
    # When we provide a time, notes are scheduled
    # this allows them to overlap and "bleed" 
    # together with different durations
    $m = [Wave.Melody]::New(@(
        [Wave.Note]::New(@{
            F = $a3
            D = '00:00:02'
            T = '00:00:00'
        })
        [Wave.Note]::New(@{
            F = $a3.Sharpen(2)
            D = '00:00:01.5'
            T = '00:00:00.5'
        })
        [Wave.Note]::New(@{
            F = $a3.Sharpen(4)
            D = '00:00:01'
            T = '00:00:01'
        })
        [Wave.Note]::New(@{
            F = $a3.Sharpen(6)
            D = '00:00:00.5'
            T = '00:00:01.5' 
        })        
    ))
    # Cast the melody to samples,
    ([double[]]$m) * 6 | # repeat four times, 
        # then play 
        wave playsync
.EXAMPLE
    # Make a scale into a set of notes into a melody
    [Wave.Melody]::New(@(        
        foreach ($note in $a3.PentatonicBlues) {
            [Wave.Note]::New($note, '00:00:00.42')
            [Wave.Note]::New($note.Sharp, '-00:00:00.21')
            [Wave.Note]::New($note, '00:00:00.42')
            [Wave.Note]::New($note.Flat, '-00:00:00.21')
        }
    )) -as [double[]] | wave play
.EXAMPLE
    # Make a melody by scheduling notes in a scale
    [Wave.Melody]::New(@(
        $totalTime = [TimeSpan]::FromSeconds(0) 
        $noteTime = [TimeSpan]'00:00:00.21'        
        $halfInvert = $noteTime * -0.5
        foreach ($note in @($a4.PentatonicBluesDescending; $b3.PentatonicBlues)) {
            [Wave.Note]::New(@{
                f = $note
                d = $noteTime * 4
                t = $totalTime
            })
            [Wave.Note]::New(@{
                f = $note.Sharpen(2)
                d = $noteTime * 3
                t = $totalTime + $noteTime
            })
            [Wave.Note]::New(@{
                f = $note.Sharpen(4)
                d = $noteTime * 2
                t = $totalTime + ($noteTime * 2)
            })                
            [Wave.Note]::New(@{
                f = $note.Sharpen(6)
                d = $noteTime
                t = $totalTime + ($noteTime * 3)
            })
            $totalTime += ($noteTime * 4)
        }        
    )) -as [double[]] | wave play
#>
param(
# The name of the class
[string]
$ClassName = 'Melody',

# The namespace the class is in.
[string]
$Namespace = 'Wave',

# The namespaces we will use.
[string[]]
$Using = @(
    'System'
    'System.Collections'    
    'System.Collections.Generic'
    'System.Collections.ObjectModel'
    'System.Collections.Specialized'    
    'System.Management.Automation'
    'System.Text'
    'System.Timers'
    'System.Text.RegularExpressions'
),

# The class type (in case we suddenly want to make it a `struct` instead)
[string]
$ClassType = 'class',

# Any modifiers on the class.  By default the class will be public
[string[]]
$Modifier = 'public',

# Any constructors.
[string[]]$Constructor = @(
    "public $ClassName() { }"

@"
    public $ClassName(params object[] notes) { this.Notes = notes; }
"@

@"
    public $ClassName(params Note[] notes) { this.Notes = notes; }
"@

@"    
    public $ClassName(IDictionary dictionary) { this.Parameters = dictionary; }    
"@

@"
    public $ClassName(PSObject psObject) {
        if (psObject == null) { return; }
        OrderedDictionary toSet = new OrderedDictionary(StringComparer.OrdinalIgnoreCase);
        foreach (var psProperty in psObject.Properties) {            
            toSet[psProperty.Name] = psProperty.Value;            
        }        
        this.Parameters = toSet;
    }
"@
),

# Any properties
[string[]]$Property = @(    

    function parameter(
        [string]$Name, 
        [string]$Type = 'string', 
        [string]$Get, 
        [string]$Set, 
        [string[]]$Alias, 
        [string]$Default,
        [string[]]$Invalidate,
        [string]$FieldName,
        [string]$Summary
    ) {

$inner = 
    if ($FieldName) {
        $FieldName
    } else {
        '_' + 
            $name.Substring(0,1).ToLower() +
                $name.Substring(1)
    }

$Body = @(
    if (-not $Get) { "get { return $inner; }"}
    else { "get { $get }" }

    if (-not $set) {
        "set { $inner = value; $(
            if ($Invalidate) {foreach ($invalid in $invalidate) {
                "$invalid = null;"
            }}
        ) }"
    }
    else {"set { $Set }"}
)

@(
if ($Summary) {
    '/// ' +(@(
        "<summary>"
        $Summary
        "</summary>"
    ) -split '(?>\r\n|\n)' -join (
        [Environment]::NewLine + '/// '
    ))
}
"$Type $inner$(if ($Default) { " = $Default"});"
"[Parameter(ValueFromPipelineByPropertyName=true)]"
if ($Alias) { "[Alias(`"$($alias -join '", "')`")]"}
"public $Type $Name { $Body }"
) -join [Environment]::NewLine
    }


    $dirty = @{Invalidate='_samples'}

    parameter Notes object[] @dirty -Alias 'N', 'Note' -Summary @'
The notes in the melody
'@

    parameter Metadata IDictionary -Alias 'M' -Default (
        'new OrderedDictionary(StringComparer.OrdinalIgnoreCase)'
    ) -Summary @'
Any metadata
'@

@"

double[] _samples = null;

[Parameter(ValueFromPipelineByPropertyName=true)]
[Alias("S", "Sound", "Sample")]
public double[] Samples {
    get { 
        if (_samples == null) {
            List<double> samples = new List<double>(
                this.GetSamples()
            );
            _samples = samples.ToArray();
            return _samples;
        }
        return _samples;
    } set {
        _samples = value; 
    }
}
"@

@"
public IDictionary Parameters {
    get {
        OrderedDictionary myParameters = new OrderedDictionary(StringComparer.OrdinalIgnoreCase);
        
        foreach (var property in this.GetType().GetProperties()) {
            if (! property.CanWrite || ! property.CanWrite) { continue; }
            bool shouldInclude = false;
            foreach (var attribute in property.GetCustomAttributes(false)) {
                if (attribute is ParameterAttribute) {
                    shouldInclude = true;
                    break;
                }
            }

            if (! shouldInclude) { continue;}            
            var propertyValue = property.GetValue(this);

            if (propertyValue != null) {
                myParameters[property.Name] = propertyValue;
            }
        }

        return myParameters;
    }
    set {
        IDictionary dictionary = value;
        foreach (var property in this.GetType().GetProperties()) {
            if (! property.CanWrite) { continue; }
                        
            var key = property.Name;
            if (dictionary.Contains(key)) {
                var converted = LanguagePrimitives.ConvertTo(
                    dictionary[key], property.PropertyType
                );
                property.SetValue(this, converted);
            }

            foreach (var attribute in property.GetCustomAttributes(true)) {
                if (attribute is AliasAttribute) {
                    foreach (string alias in 
                        ((AliasAttribute)attribute).AliasNames
                    ) {                        
                        if (dictionary.Contains(alias)) {
                            var converted = LanguagePrimitives.ConvertTo(
                                dictionary[alias], property.PropertyType
                            );
                            property.SetValue(this, converted);
                        }
                    }
                }
            }
        };
    }
}
"@
),

# Any operators
[string[]]
$Operators = @(
    function operator {
        param([string]$Signature, [string]$Operator, [string[]]$Operands, [string]$Body, [string]$Summary)
        @(
            if ($summary) {
                "/// <summary>"
                "/// $(
                    $summary -split '(?>\r\n|\n)' -join (
                        [Environment]::NewLine + '/// '                    
                    )
                )"
                "/// </summary>"
            }
            "$Signature operator $operator($($Operands -join ', ')) $body"
        ) -join [Environment]::NewLine
    }

    $implicit = @{Signature = "public static implicit"}
    $explicit = @{Signature = "public static explicit"}

    # Implicit and Explicit conversions
    operator @explicit -Operator "double[]" -Operands @(
        "$ClassName other"
    ) -Body @"
    {        
        return other.Samples;
    }
"@  -Summary 'A Note as a `double[]` is it''s samples'

    operator @explicit -Operator "object[]" -Operands @(
        "$ClassName other"
    ) -Body @"
    {        
        return new object[] { other };
    }
"@  -Summary 'A Note as an `object[]` is it''s self in an array'

    $addition = @{Operator='+';Signature="public static $className"} 
    # $subtraction = @{Operator='-';Signature="public static $className"} 
    
    operator @addition -Operands @(
        "$ClassName left", "$ClassName right"
    ) -Body "{
        List<object> notes = new List<object>();
        notes.AddRange(left.Notes);
        notes.AddRange(right.Notes);        
        return new $ClassName(notes);
    }" -Summary 'Adding two melodies together creates a combined melody'

    operator @addition -Operands @(
        "$ClassName left", "Note right"
    ) -Body "{
        List<object> notes = new List<object>();
        notes.AddRange(left.Notes);
        notes.Add(right);
        left.Notes = notes.ToArray();
        return left;        
    }" -Summary 'Adding a note to a melody is just that easy'
    
    operator @addition -Operands @(
        "$ClassName left", "object[] right"
    ) -Body "{
        List<object> notes = new List<object>();
        notes.AddRange(left.Notes);
        notes.AddRange(right);
        left.Notes = notes.ToArray();
        return left;        
    }" -Summary 'A melody can contain more than just notes'

    operator @addition -Operands @(
        "$ClassName left", "object right"
    ) -Body "{
        List<object> notes = new List<object>();
        notes.AddRange(left.Notes);
        notes.Add(right);
        left.Notes = notes.ToArray();
        return left;        
    }" -Summary 'A melody can contain more than just notes'
),

[Collections.IDictionary]
$Interfaces = [Ordered]@{},

[string[]]
$Members = @(
        # Overriding Equals
@'
        public bool Equals(double other) { return false; }
'@

        # Addition
@"
"@
        
        # Custom stringification
@'
        public override string ToString () {
            StringBuilder builder = new StringBuilder();
            // Older C# StringBuilder lacks AppendJoin
            int index = 0;            
            for (; index < this.Notes.Length - 1; index++) {
                builder.Append(this.Notes[index]);
                builder.Append(Environment.NewLine);
            }
            if (this.Notes.Length > index) {
                builder.Append(this.Notes[index]);
            }            
            return builder.ToString();
        }        

        public OrderedDictionary ByTime() {
            OrderedDictionary byTime = new OrderedDictionary(StringComparer.OrdinalIgnoreCase);
            foreach (var obj in this.Notes) {
                if (! (obj is Note)) { continue; }
                Note n = (Note)obj;
                if (n.Time == null) { continue; }
                TimeSpan time = (TimeSpan)((Note)obj).Time;
                if (byTime.Contains(time)) {
                    if (byTime[time] is IList) {
                        ((IList)byTime[time]).Add(obj);
                    }
                    else {
                        List<object> bucket = new List<object>();
                        bucket.Add(byTime[time]);
                        bucket.Add(obj);
                        byTime[time] = bucket;
                    }
                } else {
                    byTime[time] = obj;
                }
            }
            return byTime;
        }

        public IEnumerable<double> GetSamples() {
            List<double> samples = new List<double>();
            Dictionary<TimeSpan, List<Note>> scheduledNotes = new Dictionary<TimeSpan, List<Note>>();
            foreach (object maybeNote in this.Notes) {
                if (! (maybeNote is Note)) { continue; }
                Note n = (Note)maybeNote;
                
                if (n.Time != null && ((TimeSpan)n.Time).TotalSeconds != 0) {
                    TimeSpan t = (TimeSpan)n.Time;
                    if (! scheduledNotes.ContainsKey(t)) {
                        scheduledNotes[t] = new List<Note>();
                    }
                    scheduledNotes[t].Add(n);
                    continue;
                }
                samples.AddRange(n.Samples);
            }

            foreach (TimeSpan time in scheduledNotes.Keys) {
                foreach (Note note in scheduledNotes[time]) {
                    double start = Math.Abs(Math.Floor(time.TotalSeconds * note.SampleRate));
                    double end = start + Math.Abs(Math.Floor(note.Duration.TotalSeconds * note.SampleRate));
                    while (end > samples.Count) {
                        samples.Add(0);
                    }
                    
                    double[] noteSamples = note.Samples;
                    for (double index = start ; index < end; index++) {
                        samples[(int)Math.Floor(index)] += noteSamples[(int)Math.Floor(index - start)];
                    }
                }
            }
                
            foreach (double sample in samples) {
                yield return sample;
            }            
        }
'@

)
)




@(
@"
#line 1 "$($MyInvocation.MyCommand.Source | Split-Path -Leaf)"
"@
if ($namespace) {
    "namespace $namespace {"
}

$using -replace '^', 'using ' -replace '\;?$', ';' -join [Environment]::NewLine

[Environment]::NewLine

"$($Modifier -join ' ') $ClassType $ClassName $(
    if ($Interfaces.Count) { ':' +($Interfaces.Keys -join ', ')}
) {"
    $Constructor
    $Property
    $operators
    $Interfaces.Values
    $Members
"}"

if ($namespace) {
    "}"
}

) -join ( [Environment]::NewLine * 2)

return
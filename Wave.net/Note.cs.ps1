<#
.SYNOPSIS
    Wave Note Class Definition
.DESCRIPTION
    Defines the type for Wave notes.
.NOTES

#>
param(
# The name of the class
[string]
$ClassName = 'Note',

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
    'System.Timers'
    'System.Text'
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
    public $ClassName(Frequency frequency) {
        this.Frequency = new Frequency[] { frequency };
        this.Duration = TimeSpan.FromSeconds($ClassName.DefaultTempo.TotalSeconds);
        this.Volume = $ClassName.DefaultVolume;
    }
"@

@"
    public $ClassName(Frequency[] frequency) {
        this.Frequency = frequency;
        this.Duration = TimeSpan.FromSeconds($ClassName.DefaultTempo.TotalSeconds);
        this.Volume = $ClassName.DefaultVolume;
    }
"@

@"
    public $ClassName(Frequency[] frequency, TimeSpan duration) {
        this.Frequency = frequency;
        this.Duration = duration;
    }
"@

@"
    public $ClassName(Frequency[] frequency, TimeSpan duration, TimeSpan time) {
        this.Frequency = frequency;
        this.Duration = duration;
        this.Time = time;
    }
"@

@"
    public $ClassName(Frequency[] frequency, TimeSpan duration, double volume = 0.42) {
        this.Frequency = frequency;
        this.Duration = duration;
        this.Volume = volume;
    }
"@

@"
    public $ClassName(Frequency[] frequency, TimeSpan duration, TimeSpan time, double volume = 0.42) {
        this.Frequency = frequency;
        this.Duration = duration;
        this.Time = time;
        this.Volume = volume;
    }
"@

@"    
    public $ClassName(IDictionary dictionary) {        
        this.Parameters = dictionary;
    }
"@

@"
    public $ClassName(PSObject psObject) {
        if (psObject == null) { return; }
        OrderedDictionary toSet = new OrderedDictionary(StringComparer.OrdinalIgnoreCase);
        foreach (var metadata in $ClassName.ParameterMetadata) {
            if (psObject.Properties[metadata.Name] != null) {
                toSet[metadata.Name] = psObject.Properties[metadata.Name].Value;
            }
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
        [string]$Summary
    ) {

$inner = '_' + 
    $name.Substring(0,1).ToLower() +
    $name.Substring(1);

$Body = @(
    if (-not $Get) { "get { return $inner; }"}
    else {"get { $get }"}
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

    parameter Frequency Frequency[] @dirty -Alias 'F' -Default 'new Frequency[] { new Frequency(0.0) }' -Summary @'
The fundemental Frequency for the Note.
'@
    parameter Duration TimeSpan @dirty -Alias 'D' -Default (
        'TimeSpan.FromSeconds(0.42)'
    ) -Summary @'
The expected duration of the Note.
'@
    
    parameter Time TimeSpan? -Alias 'T' -Summary @'
The time the note will start.  

If not provided, the note will start after the previous note.
'@

    parameter Volume double @dirty -Alias 'V' -Default ('0.42') -Summary @'
The volume for the note
'@

    parameter Chords double[] @dirty -Alias 'C' -Summary @'
The chords for the note.  These are ratios to other frequencies
'@

    parameter Weights double[] @dirty -Alias 'W' -Summary @'
The weights for each chord.

These are the volumes applied to additional frequencies.  
'@

    parameter Envelope double[] @dirty -Alias 'E' -Summary @'
The envelope.  This shapes the sound by multiplying samples.
'@

    parameter Instrument string @dirty -Alias 'I' -Summary @'
The instrument
'@ -Default '"sine"'

    parameter Function 'Func<object, double[]>' -Alias 'FU','Func' @dirty

    parameter SampleRate double @dirty -Alias 'SR' -Default (
        '44100'
    ) -Summary @'
The sample rate.

This is required in order to generate a note correctly.

It defaults to 44100 (CD quality audio)
'@

    parameter ChannelCount UInt16 @dirty -Alias 'CC' -Default (
        '1'
    ) -Summary @'
The channel count.

This is required in order to generate multi-channel audio correctly.

It defaults to 1 (mono)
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
            List<double> samples = new List<double>(this.GetSamples());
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

@"
public static List<ParameterMetadata> ParameterMetadata {
    get {
        List<ParameterMetadata> parameters = new List<ParameterMetadata>();
        Type t = typeof($ClassName);
        foreach (var property in t.GetProperties()) {                
            bool shouldInclude = false;
            ParameterMetadata param = new ParameterMetadata(
                property.Name, property.PropertyType
            );
            foreach (var attribute in property.GetCustomAttributes(true)) {
                if (attribute is ParameterAttribute) {
                    shouldInclude = true;                        
                }
                if (attribute is AliasAttribute) {
                    foreach (string alias in ((AliasAttribute)attribute).AliasNames) {
                        param.Aliases.Add(alias);
                    }                        
                }
            }
            if (shouldInclude) {
                parameters.Add(param);
            }
        }
        
        return parameters;
    }
}
    
public static RuntimeDefinedParameterDictionary DynamicParameters {
    get {
        List<ParameterMetadata> parameters = $ClassName.ParameterMetadata;

        RuntimeDefinedParameterDictionary dynamicParams = new RuntimeDefinedParameterDictionary();

        int count =0;
        foreach (var parameter in parameters) {
            Collection<Attribute> attributes = new Collection<Attribute>();
            ParameterAttribute paramAttribute = new ParameterAttribute();
            paramAttribute.ParameterSetName = "__AllParameterSets";                                        
            attributes.Add(paramAttribute);
            if (parameter.Aliases.Count > 0) {
                List<string> aliases = new List<string>(parameter.Aliases);
                attributes.Add(
                    (new AliasAttribute(aliases.ToArray()))
                );
            }
            dynamicParams[parameter.Name] = new RuntimeDefinedParameter(
                parameter.Name, 
                parameter.ParameterType, 
                attributes
            );
            count++;
        }

        return dynamicParams;
    }            
}
"@


@"
static TimeSpan _defaultTempo = TimeSpan.FromSeconds((double)60.0/(double)128.0);

/// <summary>
/// Shared Default Tempo.
/// This serves as the default setting when creating notes from frequencies.
/// </summary>
public static TimeSpan DefaultTempo {
    get {        
        return _defaultTempo;
    }
    set {
        _defaultTempo = value;
    }
}
"@

@"
static double _defaultVolume = 0.42;

/// <summary>
/// Shared Default Volume.
/// This serves as the default volume setting when creating notes.
/// </summary>
public static double DefaultVolume {
    get {        
        return _defaultVolume;
    }
    set {
        _defaultVolume = value;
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
"@  -Summary 'A note as a `double[]` is it''s samples'
    
    operator @explicit -Operator "TimeSpan" -Operands @(
        "$ClassName other"
    ) -Body "{
        return other.Duration;
    }" -Summary 'A Note as a `TimeSpan` is the duration'    

    operator @explicit -Operator "Frequency" -Operands @(
        "$ClassName other"
    ) -Body "{
        return other.Frequency[0];
    }" -Summary 'A Note as a `Frequency` is the first frequency'

    operator @explicit -Operator "Frequency[]" -Operands @(
        "$ClassName other"
    ) -Body "{
        return other.Frequency;
    }" -Summary 'A Note as a `Frequency[]` is all the frequencies'
    

    operator @explicit -Operator "OrderedDictionary" -Operands @(
        "$ClassName other"
    ) -Body "{
        return (OrderedDictionary)other.Parameters;
    }" -Summary "A Note as a OrderedDictionary is the Parameters."

    operator @explicit -Operator "Hashtable" -Operands @(
        "$ClassName other"
    ) -Body @"
    {
        Hashtable hashtable = new Hashtable(StringComparer.OrdinalIgnoreCase);
        var parameters = other.Parameters;
        foreach (var key in parameters.Keys) {
            hashtable[key] = parameters[key];
        }
        return hashtable;
    }
"@ -Summary "A Note as a Hashtable is the Parameters."
),

[Collections.IDictionary]
$Interfaces = [Ordered]@{},

[string[]]
$Members = @(
        # Overriding Equals
@'
        public bool Equals(double other) { return false; }        
'@

        # Custom stringification
@'
        public override string ToString () {            
            StringBuilder sb = new StringBuilder();            
            for (int n = 0; n < this.Frequency.Length; n++) {
                sb.Append(this.Frequency[n].Letter);
                if (n != (this.Frequency.Length - 1)) {
                    sb.Append(",");
                }
            }                        
            sb.Append(" @ ");

            if (this.Time != null) {
                sb.Append(this.Time.ToString());
                sb.Append(" --> ");
                sb.Append(
                    (this.Time + this.Duration).ToString()
                );
            } else {
                sb.Append(this.Duration.TotalSeconds); 
            }
            
            return sb.ToString();
        }
'@


foreach ($waveType in 'Sine', 'Triangle', 'Square', 'Sawtooth') {    
@"
    public IEnumerable<double> $WaveType() {
        if (this.Duration.TotalSeconds == 0) { yield break; }
        if (this.SampleRate == 0) { yield break; }        
        if (this.ChannelCount == 0) { yield break; }
        List<double[]> allSamples = new List<double[]>();
        if (
            this.Chords != null &&
            this.Chords.Length > 0
        ) {                        
            
            foreach (Frequency frequency in this.Frequency) {                
                allSamples.Add(                 
                    (new List<double>(
                        frequency.$waveType(
                            this.Duration,
                            this.SampleRate,
                            this.Chords,
                            this.Weights
                        )
                    )).ToArray()
                );
            }

            List<double> samples = new List<double>(
                WaveMath.Add(allSamples.ToArray())
            );            

            int sampleNumber = 0;
            if (this.Envelope != null && this.Envelope.Length > 0) {
                
                foreach (double sample in samples) {
                    yield return sample * (
                        this.Envelope[sampleNumber % this.Envelope.Length]
                    ) * this.Volume; 
                    sampleNumber++;
                }
            } 
            else {                
                double ft = (double)1/(double)samples.Count;
                foreach (double sample in samples) {                    
                    yield return sample * (1.0 - ft*sampleNumber) * this.Volume;
                    sampleNumber++; 
                }
            }
            
            yield break;
        }
        if (this.Envelope != null && 
            this.Envelope.Length > 0
        ) {
            foreach (Frequency frequency in this.Frequency) {                                    
                allSamples.Add(
                    (new List<double>(
                        frequency.$waveType(this.Duration, this.SampleRate, this.Volume, this.Envelope)
                    )).ToArray()
                );
            }

            foreach (double sample in WaveMath.Add(allSamples.ToArray())) {
                yield return sample;
            }
        } else {
            foreach (Frequency frequency in this.Frequency) {
                allSamples.Add(
                    (new List<double>(
                        frequency.$waveType(this.Duration, this.SampleRate, this.Volume, 1)
                    )).ToArray()
                );
            }
             
            foreach (double sample in WaveMath.Add(allSamples.ToArray())) {
                yield return sample;
            }
        }
        
    }
"@    
}

@"

        /// Synchronizes the note and its samples     
        public IEnumerable<double> GetSamples() {
            if (this.Function != null) {
                foreach (double sample in this.Function(this)) {
                    yield return sample;
                }
                yield break;
            }

            // Got no instrument or envelope?
            if (this.Instrument == null && 
                ( 
                    this.Envelope == null ||
                    this.Envelope.Length == 0
                )
            ) {
                List<double[]> allSamples = new List<double[]>();
                foreach (Frequency frequency in this.Frequency) {
                    allSamples.Add(
                        (new List<double>(
                            frequency.$waveType(this.Duration, this.SampleRate, this.Volume, 1)
                        )).ToArray()
                    );
                }
                
                foreach (double sample in WaveMath.Add(allSamples.ToArray())) {
                    yield return sample;
                }                
                yield break;
            }
            $(
                @(foreach ($waveType in 'Sine', 'Sawtooth', 'Square', 'Triangle') {
@"
            if (String.Compare(this.Instrument, "$($waveType)", true) == 0) {
                foreach (double sample in this.$waveType()) { yield return sample; }
                yield break;
            }
"@        
                }) -join [Environment]::NewLine    
            )            
        }
"@
)
)

@(
# A little preprocessor directive changes the line and file name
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
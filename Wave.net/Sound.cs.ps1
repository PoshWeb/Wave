<#
.SYNOPSIS
    `Wave.Sound` Type Definition    
.DESCRIPTION
    Defines the `Wave.Sound` type.
    
    An instance of this type represents a sound,
    which is just a sequence of `[double[]]$Samples`
    
    This type also defines a number of static methods
    that are useful for generating and manipulating sounds.
.NOTES
    A `Wave.Sound` is a strongly typed representation of a sound.
    
    An instance of this type is a sound.

    Static members assist in manipulating sounds.
.EXAMPLE
    # One second of A4 returns exactly one second of samples    
    @([Wave.Sound]::Sine(440, 1)).Length
.EXAMPLE
    wave -Samples (
        [Wave.Sound]::Sine(440, 1)
    )
.EXAMPLE
    wave -Samples @(
        [Wave.Sound]::Function(
            [Wave.Sound]::Sine(440, 1, 0.42),
            {
                param([double[]]$Samples)
                $ft = 1/$samples.Count
                $n = 0
                foreach ($sample in $samples) {
                    $sample * (1 - $n*$ft)
                    $n++
                }
            }
        )
    ) playsync
.EXAMPLE
    @(  
        [Wave.Sound]::Sine(220, 0.5, 0.42, 1)
        [Wave.Sound]::Sine(440, 0.5, 0.42, 1)

        [Wave.Sound]::Sine(440, 0.5, 0.42, 1, [Math]::PI/4, 2)
        [Wave.Sound]::Sine(220, 0.5, 0.42, 1, [Math]::PI/4, 2)

    ) | wave play

.EXAMPLE
    @(
        $envelope = {
            param([double[]]$Samples)
            $ft = 1/$samples.Count
            $n = 0
            foreach ($sample in $samples) {
                $sample * (1 - $n*$ft)
                $n++
            }
        }
        [Wave.Sound]::Function(
            [Wave.Sound]::Sine(440, 0.5, 0.42),
            $envelope
        )                

        [Wave.Sound]::Function(
            [Wave.Sound]::Sine(440, 0.5, 0.42),
            $envelope
        )
    ) | wave play
.EXAMPLE
    $stereo = [Wave.Sound]::new(
        [double[][]]@(
            [Wave.Note]::New($a4, '00:00:01')
            [Wave.Note]::New($a4+1, '00:00:01')
        )
    )

    [double[]]$Stereo | wave -ChannelCount 2 play
.EXAMPLE
    $stereo = [Wave.Sound]::new(
        [double[][]]@(
            [Wave.Note]::New($a4, '-00:00:01')
            [Wave.Note]::New($a4+1, '00:00:01')
        )
    )

    [double[]]$Stereo | wave -ChannelCount 2 play
.EXAMPLE
    $tune = @($c4, $a4, $f4, $e4)
    $duration = [TimeSpan]::FromSeconds(-0.42)
    $stereo = [Wave.Sound]::new(
        [double[][]]@(
            ,[double[]]@(
                foreach ($note in $tune) {
                    [double[]][Wave.Note]::New($note, $duration, 0.1)
                }                
            )
            ,[double[]]@(
                foreach ($note in $tune) {
                    [double[]][Wave.Note]::New($note+1, $duration, 0.42)
                }                
            )            
        )
    )

    [double[]]$Stereo | wave -ChannelCount 2 play
.EXAMPLE
    $tune = @($c4, $a4, $f4, $e4)
    $duration = [TimeSpan]'00:00:00.42'
    [double[]]$right = @(
        foreach ($note in $tune) {
            [double[]][Wave.Note]::New($note, $duration * -1)
        }
    )
    [double[]]$Left = @(
        foreach ($note in $tune) {
            [double[]][Wave.Note]::New($note, $duration * -1)
        }
    )
    
    [double[]][Wave.Sound]::new(
        [double[][]]@(
            ,$right     
            ,$left                       
        )
    ) | wave -ChannelCount 2 play
#>

param(
# The name of the class
[string]
$ClassName = 'Sound',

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
    'System.IO',
    'System.Text'
),

# The class type (in case we suddenly want to make it a `struct` instead)
[string]
$ClassType = 'class',

# Any modifiers on the class.  By default the class will be public
[string[]]
$Modifier = 'public',

# A list of things to inherit
[string[]]
$Inherit = @(
    # 'IContentWriter', 'IContentReader'
),

# Any constructors.
[string[]]$Constructor = @(
    "    
    public $ClassName() {
        // Because our parameters have good defaults,
        // our default constructor is empty.
    }
    "

@"
    public $ClassName(IDictionary parameters) {
        this.Parameters = parameters;
    }
"@

@"
    /// <summary>
    /// Mono Sound Constructor
    /// Creates a single channel sound from an array of samples
    /// </summary>
    public $ClassName(double[] samples, uint sampleRate = 44100) {
        this.SampleRate = sampleRate;
        this.Samples = samples;
    }
"@

@"
    /// <summary>
    /// Stereo Sound Constructor
    /// Creates a single channel sound from an array of arrays of samples
    /// </summary>
    public $ClassName(double[][] channels, uint sampleRate = 44100) {        
        this.SampleRate = sampleRate;
        if (channels == null) { return; }
        if (channels.Length == 0) { return; }
        
        this.ChannelCount = (UInt16)channels.Length;
        List<double> samples = new List<double>();
        int total = channels[0].Length;
        for (int n = 0; n < total; n++) {
            for (int c = 0; c < this.ChannelCount; c++) {
                if (channels[c].Length > n) {
                    samples.Add(channels[c][n]);
                } else {
                    samples.Add(0); 
                }
            }
        }
        this.Samples = samples.ToArray();
    }
"@

    "public $ClassName(
        UInt16 audioFormat = 3,
        UInt16 channelCount = 1,
        uint sampleRate = 44100 ,
        uint bytesPerSecond = 44100 * 4,
        UInt16 blockSize = 4,
        UInt16 bitsPerSample = 32,
        byte[] pcm = null
    ) {
        this.AudioFormat = audioFormat;    
        this.ChannelCount = channelCount;
        this.SampleRate = sampleRate;
        this.BytesPerSecond = bytesPerSecond;
        this.BlockSize = blockSize;
        this.BitsPerSample = bitsPerSample;
        if (pcm != null) {
            this.PCM = pcm;
        }
    }"

    "public $ClassName(
        UInt16 audioFormat = 3,
        UInt16 channelCount = 1,
        uint sampleRate = 44100 ,
        uint bytesPerSecond = 44100 * 4,
        UInt16 blockSize = 4,
        UInt16 bitsPerSample = 32,
        double[] samples = null
    ) {
        this.AudioFormat = audioFormat;
        this.ChannelCount = channelCount;
        this.SampleRate = sampleRate;
        this.BytesPerSecond = bytesPerSecond;
        this.BlockSize = blockSize;
        this.BitsPerSample = bitsPerSample;
        if (samples != null) {
            this.Samples = samples;
        }
    }"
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

    parameter AudioFormat UInt16 -Alias 'AF' @dirty -Summary @'
The Audio Format.
Must be 1 (fixed point) or 3 (floating point).
'@ -Default '3'

    parameter ChannelCount UInt16 -Alias 'CC', 'Channels' -Summary @'
The Channel Count
'@ -Default '1'

    parameter SampleRate UInt32 -Alias 'SR','Rate' -Summary @'
The Sample Rate
'@ -Default '44100'

    parameter BytesPerSecond UInt32 -Summary @'
The Number of Bytes Per Second
'@ -Default '44100 * 4'

    parameter BlockSize UInt16 -Alias 'BS' -Summary @'
The Block Size.

This is the number of bytes containing each sample.
'@ -Default '4'

    parameter BitsPerSample UInt16 -Alias 'BPS' -Summary @'
The Bits Per Sample.

This must be a power of 2.
'@ -Default '32'


@"
public double PlayRate { 
    get {
        if (this.SampleRate == 0 || this.BlockSize == 0) {
            return 0;
        }
        return (double)this.BytesPerSecond / (
            (double)this.SampleRate * 
            (double)this.BlockSize * 
            (double)this.ChannelCount
        );
    }
}
"@

    parameter Metadata IDictionary -Alias 'M' -Default (
        'new OrderedDictionary(StringComparer.OrdinalIgnoreCase)'
    ) -Summary @'
Any metadata
'@   
   
    parameter PCM byte[] -Alias 'Data' -Summary @'
The raw PCM bytes
'@ -FieldName '_pcm' -Set @"
        _pcm = value;
        _samples = Decode(_pcm);
"@

    parameter Samples double[] -Alias 'S', 'Sound', 'Sample' -Summary @'
The samples
'@ -Set @"
        _samples = value;
        _pcm = Encode(_samples);
"@

@"
    public TimeSpan Duration {
        get {
            if (this.BytesPerSecond == 0 || 
                this.PCM == null || 
                this.PCM.Length == 0
            ) {
                return TimeSpan.FromSeconds(0);
            }
                
            return TimeSpan.FromSeconds(
                (double)this.PCM.Length / (double)this.BytesPerSecond
            );
        }                        
    }
"@

@"
    public double this[long index] { 
        get {
            return this.GetSample(index);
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
),

# Any operators
[string[]]
$Operators = @(
    function operator {
        param([string]$Signature, [string]$Operator, [string[]]$Operands, [string]$Body)
        "$Signature operator $operator($($Operands -join ', ')) $body"
    }

    $implicit = @{Signature = "public static implicit"}
    $explicit = @{Signature = "public static explicit"}
    
    # Conversions to/from this type
    operator @implicit -Operator "double[]" -Operands @(
        "$ClassName other"
    ) -Body "{ return other.Samples; }"    

    operator @implicit -Operator "TimeSpan" -Operands @(
        "$ClassName other"
    ) -Body "{ return other.Duration; }"    

    operator @implicit -Operator "byte[]" -Operands @(
        "$ClassName other"
    ) -Body "{ return other.ToArray(); }"    
),


[string[]]
$Body = @(    

@"
    public byte[] FormatChunk() {
        MemoryStream formatStream = new MemoryStream();
        BinaryWriter writer = new BinaryWriter(formatStream);
        writer.Write(Encoding.ASCII.GetBytes("fmt "));
        writer.Write((uint)16);
        writer.Write(this.AudioFormat);
        writer.Write(this.ChannelCount);
        writer.Write(this.SampleRate);
        writer.Write(this.BytesPerSecond);
        writer.Write(this.BlockSize);
        writer.Write(this.BitsPerSample);
        byte[] output = formatStream.ToArray();
        formatStream.Close();
        formatStream.Dispose();
        return output;
    }

    public byte[] DataChunk() {
        MemoryStream dataStream = new MemoryStream();
        BinaryWriter writer = new BinaryWriter(dataStream);
        writer.Write(Encoding.ASCII.GetBytes("data"));
        writer.Write(this.PCM.Length);
        if (this.PCM.Length > 0) {
            writer.Write(this.PCM);
        }
        byte[] output = dataStream.ToArray();
        dataStream.Close();
        dataStream.Dispose();
        return output;
    }    

    public byte[] ToArray() {
        MemoryStream waveStream = new MemoryStream();
        BinaryWriter writer = new BinaryWriter(waveStream);
        writer.Write(Encoding.ASCII.GetBytes("RIFF"));

        // First gather our chunks and calculate our total length
        uint totalLength = 0;
        byte[] formatChunk = this.FormatChunk();
        totalLength += (uint)formatChunk.Length;
        byte[] dataChunk = this.DataChunk();
        totalLength += (uint)dataChunk.Length;

        // Then write the length
        // minus 8 ( the header)
        // and plus 4 ("WAVE" ) 
        writer.Write((totalLength - 8) + 4);
        // write our header
        writer.Write(Encoding.ASCII.GetBytes("WAVE"));
        // and each chunk in order
        writer.Write(formatChunk);
        writer.Write(dataChunk);
        
        // make the output into an array
        byte[] output = waveStream.ToArray();
        waveStream.Close();
        waveStream.Dispose();
        return output;
    }
"@

@"
    public static IEnumerable<double> DecodeByte (
        byte[] samples
    ) {
        if (samples == null) { yield break; }
        foreach (byte sample in samples) {
            yield return ( ((double)sample)/255.0 ) - 0.5;
        }
    }
    

    public static IEnumerable<double> DecodeInt16 (
        byte[] samples
    ) {
        if (samples == null) { yield break; }
        for (int n = 0; n < samples.Length; n += 2) {
            Int16 iSample = BitConverter.ToInt16(samples, n);
            yield return ((double)iSample/Int16.MaxValue);
        }
    }

    public static IEnumerable<double> DecodeInt32 (
        byte[] samples
    ) {
        if (samples == null) { yield break; }
        for (int n = 0; n < samples.Length; n += 4) {
            Int32 iSample = BitConverter.ToInt32(samples, n);
            yield return ((double)iSample/Int32.MaxValue);
        }
    }

    public static IEnumerable<double> DecodeFloat (
        byte[] samples
    ) {
        if (samples == null) { yield break; }
        for (int n = 0; n < samples.Length; n += 4) {
            float iSample = BitConverter.ToSingle(samples, n);
            yield return ((double)iSample);
        }                
    }    
"@

@"
    public double[] Decode(byte[] pcm) {
        if (this.BitsPerSample == 0) { return null; }
        if (this.AudioFormat != 1 && this.AudioFormat != 3) { return null; }
        List<double> samples = new List<double>();
        if (this.AudioFormat == 3) {            
            foreach (double d in DecodeFloat(pcm)) {
                samples.Add(d);
            } 
        }
        else if (this.AudioFormat == 1) {
            if (this.BitsPerSample == 8) {
                foreach (double d in DecodeByte(pcm)) {
                    samples.Add(d);
                }
            }

            if (this.BitsPerSample == 16) {
                foreach (double d in DecodeInt16(pcm)) {
                    samples.Add(d);
                }
            }

            if (this.BitsPerSample == 32) {
                foreach (double d in DecodeInt32(pcm)) {
                    samples.Add(d);
                }
            }
        }
        return samples.ToArray();
    }    

    public double GetSample(long index) {
        if (this.PCM == null) { return 0; }            
        if (this.BlockSize == 0) { return 0;}

        int blockCount = this.PCM.Length / this.BlockSize;
        double remainder = (double)index % blockCount;

        // If we had a negative remainder
        if (remainder < 0) {
            // make it a positive offset
            remainder = (1.0 - remainder);
        }

        // Get this point in time
        int offset = (int)Math.Floor(remainder * this.BlockSize);            

        if (this.AudioFormat != 3 && this.AudioFormat != 1) {
            return 0;
        }
        // If we are floating point
        if (this.AudioFormat == 3) {
            // convert that sample
            return (double)BitConverter.ToSingle(this.PCM, offset);
        }
        else if (this.AudioFormat == 1) {
            // If we are fixed point bytes
            if (this.BitsPerSample == 1) {
                // convert the sample
                byte sample = this.PCM[offset];
                return (double)sample/255.0 - 0.5;
            }
            // If we are fixed point Int16
            else if (this.BitsPerSample == 2) {
                // convert the sample.
                Int16 sample16 = BitConverter.ToInt16(this.PCM, offset);
                return ((double)sample16/Int16.MaxValue);
            }                    
            else if (this.BitsPerSample == 4) {
                // If we are are Int32
                // Convert the sample
                int sample32 = BitConverter.ToInt32(this.PCM, offset);
                return ((double)sample32/Int32.MaxValue);
            }
            else {
                // otherwise, return 0
                return 0;
            }
        } else {
            // 
            return 0; 
        }
    }
"@


$encoders = [Ordered]@{
    Byte = '(byte)Math.Floor(127 + s * 127)'
    Int16 = 'BitConverter.GetBytes((Int16)Math.Round(sample * Int16.MaxValue))'
    Int32 = 'BitConverter.GetBytes((Int32)Math.Round(sample * Int32.MaxValue))'
    Float = 'BitConverter.GetBytes((float)sample)'
}

@"
    public byte[] Encode(IEnumerable<double> samples) {
        if (this.BitsPerSample == 0) { return null; }
        if (this.AudioFormat != 1 && this.AudioFormat != 3) { return null; }
        List<byte> bytes = new List<byte>();
        if (this.AudioFormat == 3) {            
            foreach (byte b in EncodeFloat(samples)) {
                bytes.Add(b);
            } 
        }
        if (this.AudioFormat == 1) {
            if (this.BitsPerSample == 8) {
                foreach (byte b in EncodeByte(samples)) {
                    bytes.Add(b);
                }   
            }
            if (this.BitsPerSample == 16) {
                foreach (byte b in EncodeInt16(samples)) {
                    bytes.Add(b);
                }
            }
            if (this.BitsPerSample == 32) {
                foreach (byte b in EncodeInt32(samples)) {
                    bytes.Add(b);
                }
            }
        }
        return bytes.ToArray(); 
    }
"@

foreach ($encoder in $encoders.Keys) {
@"
    public static IEnumerable<byte> Encode$Encoder (
         IEnumerable<double> samples
    ) {
        if (samples == null) { yield break; }
        foreach (double sample in samples) {
            double s = sample;$(
            if ($encoder -ne 'Float') {
            "
            if (s > 1) { s = 1; }
            if (s < -1) { s = -1; }
            "
            }
            )
            $(
            if ($encoder -eq 'Byte') {
                "yield return $($encoders[$encoder]);"
            } else {
                "
                byte[] bytes = $($encoders[$encoder]);
                foreach (byte encoded in bytes) {
                    yield return encoded;
                }
                "
            }
            )            

        }
        yield break;        
    }
"@
}


#region Wave Ops
foreach ($method in 'Add','Subtract', 'Multiply', 'Divide') {
    $operator = switch ($method) {
        'Add' { '+' }
        'Subtract' { '-' }
        'Multiply' { '*' }
        'Divide' { '/' }
    }

@"
    /// <summary>
    /// ${method}s a set of numbers at a specific offset.
    /// </summary>
    /// <param name='current'>The current set of samples</param>
    /// <param name='offset'>The offset</param>
    /// <param name='samples'>A list of samples to $Method</param>
    /// <returns>The $method of each number.</returns>
    public static IEnumerable<double> $Method(
        IList<double> current, 
        int offset,
        IList<double> samples   
    ) {
        int index = 0;
        if (current.Count > offset) {
            for (index = 0; index < offset; index++) {
                yield return current[index]; //get the samples until the offset
            }
        } else {
            // Otherwise, include the current samples
            foreach (double sample in current) {
                yield return sample;
            }
            
            // and pad the remainder of the time until start with silence
            int deltaSamples = offset - current.Count;
            for (int i = 0; i < deltaSamples; i++) {
                yield return 0;
            }
        }
                    
        for (index = 0; index < samples.Count; index++) {
            // If we are still within the current timeframe
            if (current.Count > (index + offset)) {
                // Add samples in at that point
                yield return current[index + offset] $operator samples[index];
            } else {
                // Otherwise, simply include the new sample
                yield return samples[index]$( if ($operator -eq '-') { '* -1'});
            }
        }

        yield break;
    }
"@


}

@"
    /// <summary>
    /// Averages two waves at a specific offset.
    /// </summary>
    /// <param name='current'>The current set of samples</param>
    /// <param name='offset'>The offset</param>
    /// <param name='samples'>A list of samples to average</param>
    /// <returns>The average wave</returns>
    public static IEnumerable<double> Average(
        IList<double> current, 
        int offset,
        IList<double> samples
    ) {
        int index = 0;
        if (current.Count > offset) {
            for (index = 0; index < offset; index++) {
                yield return current[index]; //get the samples until the offset
            }
        } else {
            // Otherwise, include the current samples
            foreach (double sample in current) {
                yield return sample;
            }
            
            // and pad the remainder of the time until start with silence
            int deltaSamples = offset - current.Count;
            for (int i = 0; i < deltaSamples; i++) {
                yield return 0;
            }
        }
                    
        for (index = 0; index < samples.Count; index++) {
            // If we are still within the current timeframe
            if (current.Count > (index + offset)) {
                // Add samples in at that point
                yield return (current[index + offset] + samples[index])/2;
            } else {
                // Otherwise, simply include the new sample
                yield return samples[index];
            }
        }
    }
"@

@"

    /// <summary>
    /// Simplified Wave Gain.
    /// </summary>
    /// <param name='samples'>The current set of samples</param>
    /// <param name='gain'>The gain.  Negative gains will be in decibels.</param>
    /// <returns>The wave with a gain applied</returns>
    public static IEnumerable<double> Gain(IEnumerable<double> samples,double gain) {
        if (gain < 0) {
            gain = -1 / gain;
        }
        
        foreach (double sample in samples) {
            yield return sample * gain;
        }
    }
"@

@"
    /// <summary>
    /// Simplified Wave Sampler.
    /// </summary>
    /// <param name='samples'>The current set of samples</param>
    /// <param name='start'>The start sample index</param>    
    /// <param name='end'>The end sample index</param>    
    /// <returns>The samples between these portions of time</returns>
    public static IEnumerable<double> Sample(
        IList<double> samples,
        int start,
        int end        
    ) {        
        if (start == end) { yield break; }
        if (start < end) {
            for (int index = start; index <= end ; index++) {
                if (samples.Count > index) {
                    yield return samples[index];
                } else {
                    yield return 0; 
                }
            }
        } else {
            for (int index = end; index >= start ; index--) {
                if (samples.Count > index) {
                    yield return samples[index];
                } else {
                    yield return 0; 
                }
            }
        }
    }    
"@

@"   
    /// <summary>
    /// Wave Speed.
    /// </summary>
    /// <param name='samples'>The current set of samples</param>
    /// <param name='speed'>The speed used to read samples</param>        
    /// <returns>The samples at this speed</returns>
    public static IEnumerable<double> Speed(
        IList<double> samples,
        double speed = 1
    ) {
        if (samples == null) { yield break; }
        if (speed == 0) { yield break; }
        if (Math.Abs(speed) < 1.0/16.0) {
            throw new Exception("Will not slow beneath 1/16");
        }

        double start;
        double end;

        double newCount = Math.Abs(samples.Count / speed);
        double increment = Math.Abs(speed)/speed;

        if (speed < 0) {
            start = newCount - 1;
            end = 0.0;
        } else {
            start = 0.0;
            end = newCount - 1; 
        }
        
        for (
            double index = start;
            (index >= 0) && (index < newCount);
            index += increment
        ) {
            double oldTime = index/newCount * samples.Count;
            if (oldTime < samples.Count) {            
                double remainder = oldTime % 1;
                double lastSample = samples[(int)Math.Floor(oldTime)];
                double nextSample;
                if (Math.Ceiling(oldTime) == samples.Count) {
                    nextSample = 0;
                } else {
                    nextSample = samples[(int)Math.Ceiling(oldTime)];
                }                
                
                double delta = (nextSample - lastSample);

                if (delta == 0) {
                    yield return lastSample;
                } else {
                    yield return (
                        lastSample + (delta * remainder)
                    );
                }                                                        
            } else {
                yield return 0; 
            }
        }        
    }
"@

@"
    /// <summary>
    /// Wave Resampler.
    /// </summary>
    /// <param name='samples'>The current set of samples</param>
    /// <param name='oldRate'>The original sample rate</param>        
    /// <param name='newRate'>The new sample rate</param>
    /// <returns>The samples at this speed</returns>
    public static IEnumerable<double> Resample(
        IList<double> samples,
        double oldRate = 44100,
        double newRate = 22050
    ) {
        if (
            samples == null |
            samples.Count == 0 |
            newRate == 0 |
            oldRate == 0
        ) { yield break; }
                
        double start;
        double end;

        double oldCount = Math.Abs(samples.Count / oldRate);
        double speed = oldRate/newRate;
        double newCount = Math.Abs(samples.Count / speed);
        double increment = Math.Abs(speed)/speed;

        if (newRate < 0) {
            start = newCount - 1;
            end = 0.0;
        } else {
            start = 0.0;
            end = newCount - 1; 
        }
        
        for (
            double index = start;
            (index >= 0) && (index < newCount);
            index += increment
        ) {
            double oldTime = index/newCount * samples.Count;
            if (oldTime < samples.Count) {                            
                yield return samples[(int)Math.Floor(oldTime)];                                                                        
            } else {
                yield return 0; 
            }
        }        
    }
"@
#endregion Wave Ops

#region Envelopes
$envelopes = [Ordered]@{
    "Attack" = "n / total"    
    "FadeIn" = "n / total"
    "FadeOut" = "1.0 - (n/total)"    
    "Decay" = "1.0 - (n/total/2)"
    "Sustain" = "0.5"
    "Release" = "0.5 - (n/total/2)"
    "SinFadeIn" = "Math.Sin(n/total * (Math.PI/2))"
    "SinFadeOut" = "Math.Sin((1.0 - (n/total)) * (Math.PI/2))"
    "SinhFadeIn" = "Math.Sinh(n/total * (Math.PI/4))"
    "SinhFadeOut" = "Math.Sinh((1.0 - (n/total)) * (Math.PI/4))"    
}

foreach ($envelope in $envelopes.Keys) {
@"
    public static IEnumerable<double> $envelope (int Length) {
        if (Length == 0) { yield break; }
        double sign = Math.Abs(Length)/Length;
        double total = Math.Abs(Length);
        for (double n = 0; n < total; n++) {
            yield return (
                $($envelopes[$envelope])
            ) * sign;
        }        
    }

    public static IEnumerable<double> $envelope(
        double frequency,
        double sampleRate = 44100.0
    ) {
        double step = sampleRate/frequency;
        double sign = Math.Abs(step)/step;
        
        double total = Math.Abs(step);
        for (double n = 0; n < total; n++) {
            yield return (
                $($envelopes[$envelope])
            ) * sign;
        }
    }

    public static IEnumerable<double> $envelope(
        List<double> samples,
        double volume = (1 / (Math.PI * 2))
    ) {
        double n = 0;        
        double total = (double)samples.Count;
        
        foreach (double sample in samples) {
            yield return sample * ($((
                $($envelopes[$envelope])
            ))) * volume;
            n++;
        }
    }
"@
}



@"
    public static IEnumerable<double> Envelope(
        List<double> samples,
        List<double> envelope = null,
        double volume = (1 / (Math.PI * 2))
    ) {
        if (envelope == null) {
            envelope = new List<double>();
            envelope.AddRange(FadeOut(samples.Count));
        }
        int n = 0;
        foreach (double sample in samples) {
            yield return sample * envelope[n % envelope.Count] * volume;
            n++;
        }        
    }
"@

@"
    public static IEnumerable<double> Envelope(
        IEnumerable<double> samples,
        Func<double, double> function
    ) {
        if (function == null) { yield break; }    
        foreach (double sample in samples) {
            yield return function.Invoke(sample);
        }
    }

    public static IEnumerable<double> Function(
        double[] samples,
        Func<double[], double[]> function
    ) {
        if (function == null) { yield break; }
        foreach (double output in function.Invoke(samples)) {
            yield return output;
        }
    }

    public static IEnumerable<double> Function(
        object instance,
        double[] samples,        
        Func<object, double[], double[]> function
    ) {
        if (function == null) { yield break; }
        foreach (double output in function.Invoke(instance,samples)) {
            yield return output;
        }
    }
"@

#endregion Envelopes

@"
    /// <summary>
    /// Sweep generator.  At a small enough timeframe, everything is a sweep.
    /// </summary>
    /// <param name='frequency'>
    /// A sequence of double[] representing the frequencies to sweep
    /// Each frequency is a single sample, or the Sin of the time.
    /// </param>
    /// <param name='phase'>
    /// The offset from a pure sine wave.    
    /// </param>
    /// <returns>
    /// An `IEnumerable<double>` of samples.
    /// This is the raw unattenuated waveform.
    /// </returns>
    /// </exception>
    public static IEnumerable<double> Sweep (
        IEnumerable<double> frequency,
        double phase = 0,
        double sampleRate = 44100
    ) {
        double c = phase;
        double step = 1;
        if (sampleRate == 0) { yield break; }
        if (phase < 0) { step = -1; }
        // For each sample we want to generate
        foreach (double freq in frequency) {
            // Yield our sample, letting iteration continue.
            double moment = (Math.PI * 2 * freq) / sampleRate;
            yield return Math.Sin(c * freq);
            c+=step;
        }
        
        // When we have reached the end of our time
        // take a break.
        yield break;
    }
"@

$waveForms = [Ordered]@{
    "Sine" = "
sample += Math.Sin(t * f) * w;
"
    "Cosine" = "
sample += Math.Cos(t * f) * w;
"
    "Triangle" = "
sample += Math.Asin(Math.Sin(t * f)) * w;
"
    "CosineTriangle" = "
sample += Math.Acos(Math.Cos(t * f)) * w;
"
    "Sawtooth" = "
sample += Math.Atan(Math.Tan(t/2 * f)) * w;
"
    "CosineSawtooth" = "
sample += Math.Atan(Math.Tan(t/2 * f)) * w * -1.0;
"
    "CosineSquare" = "
double sine = Math.Cos(t * f);
if (sine > 0) {
    sample += 1.0 * w;
}
else if (sine < 0) {
    sample += -1.0 * w;
}
"
    "Square" = "
double sine = Math.Sin(t * f);
if (sine > 0) {
    sample += 1.0 * w;
}
else if (sine < 0) {
    sample += -1.0 * w;
}
"
    "CircleSquare" = "
double sine = Math.Sin(t * f);
if (sine > 0) {
    sample += sine * w;
}
else if (sine < 0) {
    sample += -1.0 * w;
}
"
    "SquareCircle" = "
double sine = Math.Sin(t * f);        
if (sine > 0) {
    sample += 1.0 * w;
}
else if (sine < 0) {
    sample += sine * w;
}
"
    "TriangleCircle" = "
double sine = Math.Sin(t * f);
if (sine > 0) {
    sample += Math.Asin(sine) * w;
}
else if (sine < 0) {
    sample += sine * w;
}
"
    "CircleTriangle" = "
double sine = Math.Sin(t * f);
if (sine > 0) {
    sample += sine * w;
}
else if (sine < 0) {
    sample += Math.Asin(sine) * w;
}
    "
}

<#

For each of our waveforms we want to generate multiple overloads:

* A simple monophonic generator that generates a frequency over time
  * `[double]`frequency, `[double]`time, `[double]`weight, `[uint32]`sampleRate
* A sweeping monophonic generator that accepts a list of frequencies over time.
  * `[double]`time, `[double[]]`frequency, `[double[]]`weight, `[uint32]`sampleRate  
* A simple polyphonic generator that accepts a time, list frequencies, list of weights, and sample rate
  * `[double]time, [double[]]frequency, [double[]]weight, [uint32]sampleRate`
* A complex polyphonic generator that accepts a list of times, frequencies, and weights
  * `[double[]]time, [double[]]frequency, [double[]]weight`

Aside from the weight scale, each wave should be unattenuated.

It should be put into an appropriate envelope.

#>
foreach ($waveType in $waveForms.Keys) {

    #region Simple Monophonic
@"
    /// <summary>
    /// ${wavetype} generator.
    /// </summary>
    /// <param name='frequency'>
    /// A sequence of double[] representing the time.
    /// Each whole number should be a sample.</param>
    /// <param name='frequency'>
    /// A sequence of frequencies.
    /// The combined wave is the sum of all frequencies.
    /// </param>
    /// <returns>
    /// An `IEnumerable<double>` of samples.
    /// This is the raw unattenuated waveform.
    /// </returns>        
    public static IEnumerable<double> $WaveType (
        double frequency,
        double time = 60.0/128.0,
        double weight = 0.5,
        double velocity = 0,
        double phase = 0,
        double step = 1,
        double sampleRate = 44100
    ) {
        if (sampleRate == 0) { yield break; }
        int sampleCount = (int)Math.Round((time * sampleRate));
        
        double f = (Math.PI * 2 * frequency)/sampleRate;
        double w = weight;
        
        if (step == 0) {step = 1;}
        
        if (phase < 0) {step *= -1;}

        double total = ((double)sampleCount + phase) * step;
        double ft;
        for (double sampleNumber = phase; 
            Math.Abs(sampleNumber) < Math.Abs(total);
            sampleNumber+=step
        ) {
            double sample = 0;
            double t = sampleNumber;
            ft = (sampleNumber - phase)/total; 
            $(
                $waveForms[$waveType] -split '(?>\r\n|\n)' -ne '' -join "$(
                    ([Environment]::NewLine) +(' ' * 12)
                )"
            )
            
            if (velocity == 0) {
                yield return sample;
            } else {
                double e = 1.0 - (t * velocity/total);
                if (e < 0) { e = 0; }
                if (e > 2) { e = 2; }                
                yield return sample * w * e;
            }            
        }
        yield break;
    }
"@
    #endregion Simple Monophonic

    #region Sweeping Monophonic    
@"
    /// <summary>
    /// ${wavetype} generator.
    /// </summary>
    /// <param name='frequency'>
    /// A sequence of double[] representing the time.
    /// Each whole number should be a sample.</param>
    /// <param name='time'>
    /// The number of seconds to generate    
    /// </param>
    /// <param name='weight'>
    /// The weight applied to each sample.  This scales the volume.    
    /// </param>
    /// <param name='sampleRate'>
    /// The sample rate.
    /// Multi-channel audio has an effective sample rate of SampleRate*ChannelCount     
    /// </param>
    /// <returns>
    /// An `IEnumerable<double>` of samples.
    /// This is the raw unattenuated waveform.
    /// </returns>        
    public static IEnumerable<double> $WaveType (
        List<double> frequency,
        double time = 60.0/128.0,
        double weight = 0.5,
        uint sampleRate = (uint)44100
    ) {
        if (frequency.Count == 0) { yield break; }
        if (frequency.Count == 1) {
            foreach (double sample in $WaveType(frequency[0], time,weight,sampleRate)) {
                yield return sample;
            }
            yield break;
        }

        int sampleCount = (int)Math.Round((double)time * (double)sampleRate);

        double w = weight;
        double frequencyStepLength = (double)sampleCount/(double)frequency.Count;
        for (int sampleNumber = 0; sampleNumber < sampleCount;sampleNumber++) {
            double sample = 0;
            double t = (double)sampleNumber;
            double ft = (
                (double)sampleNumber/(double)sampleCount
            );
             
            double fromFrequency = frequency[(int)Math.Floor(ft * (frequency.Count - 1))];            
            double toFrequency =  frequency[(int)Math.Ceiling(ft * (frequency.Count - 1))];
            double momentFrequency = fromFrequency + (
                (toFrequency - fromFrequency) * ((ft * (frequency.Count - 1)) % 1)
            );
            double f = (Math.PI * 2 * momentFrequency)/sampleRate;
            $(
                $waveForms[$waveType] -split '(?>\r\n|\n)' -ne '' -join "$(
                    ([Environment]::NewLine) +(' ' * 12)
                )"
            )
            yield return sample;
        }
        yield break;
    }
"@
    #endregion Sweeping Monophonic

    #region Simple Polyphonic
@"
    /// <summary>
    /// ${wavetype} generator.
    /// </summary>
    /// <param name='time'>
    /// A sequence of double[] representing the time.
    /// Each whole number should be a sample.</param>
    /// <param name='frequency'>
    /// A sequence of frequencies.
    /// The combined wave is the sum of all frequencies.
    /// </param>
    /// <returns>
    /// An `IEnumerable<double>` of samples.
    /// This is the raw unattenuated waveform.
    /// </returns>    
    /// </exception>
    public static IEnumerable<double> $WaveType (
        double time,
        IEnumerable<double> frequency,
        double[] weight = null,
        uint sampleRate = (uint)44100
    ) {
        int sampleCount = (int)Math.Round((time * (double)sampleRate));
        if (weight == null) {
            weight = new double[1];
            weight[0] = 1;            
        }
        // If the weight is zero, make it 1
        if (weight.Length == 1 && weight[0] == 0) {
            weight[0] = 1;
        }
        for (int sampleNumber = 0; sampleNumber < sampleCount;sampleNumber++) {
            double t = (double)sampleNumber;        
            // If the frequency was null, return silence
            if (frequency == null) {
                yield return 0.0;
            } else {
                // Otherwise, we want to sum multiple waveforms
                // so start our frequency count at zero
                int freqNumber = 0;
                // and our sample at 0.0
                double sample = 0.0;                
                // Then set the weight to the first item in the list.
                double w = weight[0];
                // Then generate the wave for each frequency 
                foreach (double freq in frequency) {
                    double f = (freq * Math.PI * 2)/(double)sampleRate; 
                    // adding each of our outputs to the sample.
                    $(
                        $waveForms[$waveType] -split '(?>\r\n|\n)' -ne '' -join "$(
                            ([Environment]::NewLine) + (' ' * 20)
                        )"
                    )
                    // Move onto the next frequency
                    freqNumber++;
                    // If we have any more weights
                    if (freqNumber < weight.Length) {
                        // Make the next frequency that weight.
                        w = weight[freqNumber];
                    } else {
                        // Otherwise, half the weight
                        w /= 2; 
                    }
                }
                // Yield our sample, letting iteration continue.
                yield return sample;
            }
        }
        
        // When we have reached the end of our time
        // take a break.
        yield break;
    }
"@    
    #endregion Simple Polyphonic

    #region Complex Polyphonic
@"
    /// <summary>
    /// ${wavetype} generator.
    /// </summary>
    /// <param name='time'>
    /// A sequence of double[] representing the time.
    /// Each whole number should be a sample.</param>
    /// <param name='frequency'>
    /// A sequence of frequencies.
    /// The combined wave is the sum of all frequencies.
    /// </param>
    /// <returns>
    /// An `IEnumerable<double>` of samples.
    /// This is the raw unattenuated waveform.
    /// </returns>    
    /// </exception>
    public static IEnumerable<double> $WaveType (
        IEnumerable<double> time,
        IEnumerable<double> frequency,
        double[] weight
    ) {
        // If there is no time, break
        if (time == null) { yield break; }
        // If there is no weight, break
        if (weight == null) {
            yield break;
        }
        // If the weight is zero, make it 1
        if (weight.Length == 1 && weight[0] == 0) {
            weight[0] = 1;
        }
        // For each sample we want to generate
        foreach (double t in time) {
            // If the frequency was null, return silence
            if (frequency == null) {
                yield return 0.0;
            } else {
                // Otherwise, we want to sum multiple waveforms
                // so start our frequency count at zero
                int freqNumber = 0;
                // and our sample at 0.0
                double sample = 0.0;                
                // Then set the weight to the first item in the list.
                double w = weight[0];               
                // Then generate the wave for each frequency 
                foreach (double f in frequency) {
                    // adding each of our outputs to the sample.
                    $(
                        $waveForms[$waveType] -split '(?>\r\n|\n)' -ne '' -join "$(
                            ([Environment]::NewLine) +(' ' * 20)
                        )"
                    )
                    // Move onto the next frequency
                    freqNumber++;
                    // If we have any more weights
                    if (freqNumber < weight.Length) {
                        // Make the next frequency that weight.
                        w = weight[freqNumber];
                    } else {
                        // Otherwise, half the weight                        
                        w /= 2; 
                    }
                }
                // Yield our sample, letting iteration continue.
                yield return sample;
            }
        }
        
        // When we have reached the end of our time
        // take a break.        
        yield break;
    }
"@
    #endregion Complex Polyphonic    
}

)
)



<#

#>

$MyHelp  = $null

if ($MyInvocation.MyCommand.ScriptBlock) {
    $function:MySelf = $MyInvocation.MyCommand.ScriptBlock
    $MyHelp = Get-Help MySelf
    Remove-Item 'function:MySelf'
    
}


@(
@"
#line 1 "$($MyInvocation.MyCommand.Source | Split-Path -Leaf)"
"@
if ($myHelp.alertset.alert.text) {
    $myNotes = $myHelp.alertset.alert.text
    '/// ' + (
        @(
            "<summary>"
            $myNotes
            "</summary>"
        ) -split '(?>\r\n|\n)' -join (
            [Environment]::Newline + '/// '
        )
    )    
}
foreach ($example in $myHelp.examples.example) {
    '/// ' + (
        @(
            "<example>"
            if ($example.Remarks) {
                $example.Remarks.text -ne ''
            }
            if ($example.Code) {
                "<code>"
                $example.Code
                "</code>"
            }                        
            "</example>"
        ) -split '(?>\r\n|\n)' -join (
            [Environment]::Newline + '/// '
        )
    )
}
if ($namespace) {
    "namespace $namespace {"
}

$using -replace 
    '^', 'using ' -replace 
    '\;?$', ';' -join 
        [Environment]::NewLine


@"
$($Modifier -join ' ') $ClassType $ClassName $(
    if ($Inherit) {':' + ($Inherit -join ', ')}
) {
    $(@(
    $Constructor
    $Property
    $operators
    $Interfaces.Values
    $body
    ) -join [Environment]::NewLine)
}
"@

"}"



) -join [Environment]::NewLine
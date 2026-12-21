<#
.SYNOPSIS
    Wave Frequency Class Definition
.DESCRIPTION
    This defines the source code for very flexible frequency class.
.NOTES
    Wave Frequency is a rich class describing a frequency.
.EXAMPLE
    # Pure sine wave of $a4 @ 44100 at 0.42 volume, with normal velocity
    wave -Samples @(
        $a4[[TimeSpan]"00:00:00.42", 44100, 0.42, 1]
    ) play
.EXAMPLE
    # The shortest coherent sweep of a keyboard
    wave -Samples @(
        foreach ($frequency in [Wave.Frequency]::Keyboard) {
            $frequency[[TimeSpan]$frequency, 44100, 0.42, 1]
        }
    ) play
.EXAMPLE
    # Repeating each step of the sweep twice
    wave -Samples @(
        foreach ($frequency in [Wave.Frequency]::Keyboard) {
            $frequency[[TimeSpan]$frequency, 44100, 0.42, 1] * 2
        }
    ) play
#>
param(
# The name of the class
[string]
$ClassName = 'Frequency',

# The namespace the class is in.
[string]
$Namespace = 'Wave',

# The namespaces we will use.
[string[]]
$Using = @(
    'System'
    'System.Collections.Generic'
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
    "
    public $ClassName() { this.Hertz = 0; }
"   
    "
    public $ClassName(double hertz) { this.Hertz = hertz; }    
"

@"
    public $ClassName(string hertz) {        
        string lowerHertz = hertz.ToLower();
        Match startsWithLetter = Regex.Match(lowerHertz,"^[a-g]");        
        if (startsWithLetter.Success) {
            Regex sharps = new Regex("[#♯]");
            char letter = startsWithLetter.Value[0];
            int distanceFromA = ((int)letter - (int)'a'); 
            lowerHertz = sharps.Replace(lowerHertz, "s");
            foreach ($ClassName f in $ClassName.Keyboard) {
                if (lowerHertz == f.Letter.ToLower()) {
                    this.Hertz = f.Hertz;
                    return;
                }
            }
        }

        if (Regex.IsMatch(lowerHertz, "hz$")) {
            Regex dropLetters = new Regex("\\p{L}");
            string noLetters = dropLetters.Replace(hertz, String.Empty);
            double parsed;
            if (double.TryParse(noLetters, out parsed)) {
                this.Hertz = parsed;        
            }    
        }        
    }
"@
),

# Any properties
[string[]]$Property = @(    
@"    
    public double Hertz { get; set; }
"@

@"
    public double MidiNumber {
        get {                        
            double midiNumber = 69.0 + 12.0 * Math.Log(Math.Abs(this.Hertz) / 440,2);
            
            return midiNumber;
        }
        set {
            if (value > 0) {
                this.Hertz = 440.0 * Math.Pow(2,((value - 69)/12));
            } else if (value < 0 ) {
                this.Hertz = -440.0 * Math.Pow(2,((Math.Abs(value) - 69)/12));
            }
        }
    }
"@

@"
    public string Letter {
        get {
            // If the hertz is zero,
            // we think of the frequency as a rest
            // (not as C with an infinite octave)
            if (this.Hertz == 0) { return "~"; }

            // If it's non zero, get our midi number
            double midiNumber = this.MidiNumber;
            // and determine it's remainder from 12
            double remainder = (midiNumber - 12) % 12;
            // If it is within our range
            if (midiNumber < 12 && midiNumber >= 0) {
                // return the letter and the octave
                return $ClassName.Letters[
                    (int)Math.Round(midiNumber)
                ] + this.Octave.ToString();                                     
            }                            
            
            // Negative midi numbers are effectively LFOs
            // but the letter scaling gets a little weird.
            // C-1 is MIDI 0, so we wrap at this point
            if (midiNumber < 0) {
                remainder = (midiNumber % 12);
            }
                
            // If our remainder was negative, wrap at the opposite end
            if (remainder < 0) {
                remainder = 12 + remainder;
            }

            // At this point we should have an accurate remainder
            // and all we need to do is make it an index
            int letterNumber = (int)Math.Round(remainder);
            
            // If the index is our total
            if (letterNumber == $ClassName.Letters.Length) {
                // congratulations, it's a `C`
                return "C" + this.Octave.ToString();
            }
            
            // Otherwise get the letter at that index.
            return $ClassName.Letters[letterNumber] + this.Octave.ToString();
        }
    }            
"@

@"

    public $ClassName Flat {
        get {
            return new $ClassName(this.Hertz * Math.Pow(2, -1.0/12));
        }
    }

    public $ClassName Sharp {
        get {
            return new $ClassName(this.Hertz / Math.Pow(2, -1.0/12));
        }
    }
"@

@"
    public double Octave {
        get {
            return Math.Floor(
                Math.Log(
                    Math.Abs(this.Hertz), 2
                ) - 4.0
            );            
        }
    }
"@

@"
    public double ArcLength {
        get { return this.Hertz * Math.PI * 2; }
        set { this.Hertz = value / (Math.PI * 2); }
    }
"@

@"
    public IEnumerable<object> this[string input] {
        get {            
            foreach (var prop in this.GetType().GetProperties()) {
                if (! prop.CanRead) { continue; }
                if (String.Compare(prop.Name,"Item",true) == 0) { continue; }
                if (String.Compare(prop.Name, input, true) != 0) { continue; }

                object propertyValue = null;
                Exception exception = null;
                try {
                    propertyValue = prop.GetValue(this);
                } catch (Exception ex) {
                    exception = ex;
                }
                if (exception != null) {
                    yield return exception;
                }
                else if (propertyValue != null) {
                    yield return propertyValue;
                }            
            }
        }        
    }
"@

function indexer(
    [string]$ReturnType,    
    [string[]]$Parameter,
    [string]$Get,
    [string]$Set,
    [string[]]$Modifier = 'public',
    [string]$Summary
) {
    @(
        # help
        if ($Summary) {
            '/// ' + (
                @(
                "<summary>"
                $Summary
                "<summary>"
                ) -split '(?>\r\n|\n)' -join (
                    [Environment]::NewLine + '/// '
                )
            )
        }
        # declaration
        @(
            $Modifier
            $ReturnType
            'this['
            $Parameter -join ', '
            ']'
            '{'
        ) -join ' '

        # body    
        if ($get) {
            "    get {", $Get,"    }" -join [Environment]::NewLine
            [Environment]::NewLine
        } else {
            "get;"
        }
        if ($Set) {
            "    set {", $set,"    }" -join [Environment]::NewLine
        } elseif ($set -eq ';') {
            [Environment]::NewLine
            "set;"
        }

        '}'
    )
}

    indexer double "double time" -Get @"
        if (time == 0 || this.Hertz == 0) { return 0; }
        return Math.Sin(time * (Math.PI * 2)/this.Hertz);
"@ -Summary @"
Gets the expected value at a time.

This is relative to a single cycle of the frequency.
"@

    indexer double "double time", "double rate" -Get @"
        if (time == 0 || rate == 0) { return 0; }    
        return Math.Sin(time * ((this.Hertz * Math.PI * 2)/rate));
"@ -Summary @"
Gets the expected value at a time and sample rate.

This is the unscaled frequency at any moment in time
"@


    indexer double "double time", "double rate", "double volume" -Get @"
        if (time == 0 || rate == 0) { return 0; }    
        return Math.Sin(time * ((this.Hertz * Math.PI * 2)/rate)) * volume;
"@ -Summary @"
Gets the expected value at a time, sample rate, and volume.

This is the scaled frequency at any moment in time.
"@

    indexer "IEnumerable<double>" "TimeSpan duration", "double rate" -Get @"
            if (duration.TotalSeconds == 0) { yield break; }
            if (rate == 0) { yield break; }

            double sampleCount = Math.Round(duration.TotalSeconds * rate);

            double increment = Math.Abs(sampleCount)/sampleCount;            
            
            double f = (Math.PI * 2 * this.Hertz) / rate;            
            for (double sampleNumber = 0;
                Math.Abs(sampleNumber) <= Math.Abs(sampleCount);
                sampleNumber+=increment
            ) {    
                yield return Math.Sin(sampleNumber * f);
            }
"@ -Summary @"
Gets the values over a timespan, at a sample rate.

This is the unscaled sine waveform.
"@

    indexer "IEnumerable<double>" "TimeSpan duration", "double rate", "double volume" -Get @"
            foreach (double sample in this[duration, rate]) {
                yield return sample * volume;
            }
"@ -Summary @"
Gets the values over a timespan, at a sample rate, at a volume.

This is the scaled sine waveform.
"@

    indexer "IEnumerable<double>" "TimeSpan duration", "double rate", "double volume", "double velocity = 1" -Get @"        
            double total = Math.Abs(duration.TotalSeconds * rate);
            if (total == 0) { yield break; }
            double c = 0;
            foreach (double sample in this[duration, rate]) {
                double envelope = 1.0 - (c * velocity/total);
                if (envelope < 0) { envelope = 0; }
                if (envelope > 2) { envelope = 2; }                
                c++;
                yield return sample * volume * envelope;
            }    
"@ -Summary @"
Gets the values over a timespan, at a sample rate, at a volume, at a velocity.

This is the sine waveform in a basic fading envelope.
"@

    
    indexer "IEnumerable<double>" @(
        "TimeSpan duration", "double rate", "double volume", "double[] envelope"
    ) -Get @"
        double total = Math.Abs(duration.TotalSeconds * rate);
        if (total == 0) { yield break; }
        int c = 0;        
        foreach (double sample in this[duration, rate]) {
            double e = 1;
            if (envelope != null && envelope.Length > 0) {
                e = envelope[c % envelope.Length];
            }
            c++;
            yield return sample * volume * e;
        }
"@

$Scales = [Ordered]@{
    'Major' = 0, 2, 4, 5, 7, 9, 11, 12
	'MajorDescending' = 0, -1, -3, -5, -7, -8, -10, -12
    'Minor' = 0, 2, 3, 5, 7, 8, 10, 12
	'MinorDescending' = 0, -2, -4, -5, -7, -9, -10, -12
    'Augmented' = 0, 3, 4, 7, 8, 11, 12
	'AugmentedDescending' = 0, -1, -4, -5, -8, -9, -12
    'HarmonicMinor' = 0, 2, 3, 5, 7, 8, 11, 12
	'HarmonicMinorDescending' = 0, -1, -4, -5, -7, -9, -10, -12
    'MelodicMinor' = 0, 2, 3, 5, 7, 9, 11, 12
    'PentatonicMajor' = 0, 2, 4, 7, 9, 12
    'PentatonicMajorDescending' = 0, -3, -5, -8, -10, -12
    'PentatonicMinor' = 0, 3, 5, 7, 10, 12    
    'PentatonicMinorDescending' = 0, -2, -5, -7, -9, -12
    'PentatonicBlues' = 0, 3, 5, 6, 7, 10, 12
    'PentatonicBluesDescending' = 0, -2, -5, -6, -7, -9, -12
    'Octatonic' = 0, 2, 3, 5, 6, 8, 9, 11, 12
    'OctatonicDescending' = 0, -1, -3, -4, -6, -7, -9, -10, -12
    'WholeTone' = 0, 2, 4, 6, 8, 10, 12
    'WholeToneDescending' = 0, -2, -4, -6, -8, -10, -12
}

foreach ($scale in $scales.Keys) {
@"
    /// <summary>
    /// $scale scale generator
    /// </summary>    
    /// <returns>
    /// The $Scale scale of this frequency.    
    /// </returns> 
    public IList<$ClassName> $Scale {
        get {
            double[] distances = new double[] { $($scales[$scale] -join ', ')};
            return this.Transpose(distances);            
        }
    }
"@
}

@"
    public static string[] Letters {
        get {
            return new string[] {"C","Cs","D","Ds","E","F","Fs","G","Gs","A","As","B"};
        }
    }
            
    public static List<$ClassName> Keyboard {
        get {
            $ClassName a0 = new $ClassName(27.5);
            List<$ClassName> keyboard = new List<$ClassName>();
            for (double n = 0; n < 88; n++) { keyboard.Add(a0.Sharpen(n)); }
            return keyboard;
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

    $StaticOperators = @('+','-','/','*', '==', '!=', '>', '>=', '<', '<=')

    foreach ($operator in $StaticOperators) {        
        $operatorFormat = @{Operator=$operator}
        if ($operator -in '==', '!=', '>', '>=', '<', '<=') {            
            
            $operatorFormat.Signature="public static bool"

            operator @operatorFormat -Operands @(
                "$ClassName left", "$ClassName right"
            ) -Body "{ return left.Hertz $operator right.Hertz; }"

            operator @operatorFormat -Operands @(
                "$ClassName left", "double right"
            ) -Body "{ return left.Hertz $operator right; }"
        }
        else {

            $operatorFormat.Signature = "public static $className"

            operator @operatorFormat -Operands @(
                "$ClassName left", "$ClassName right"
            ) -Body "{ return new $ClassName(left.Hertz $operator right.Hertz); }"
            
            operator @operatorFormat -Operands @(
                "$ClassName left", "double right"
            ) -Body "{ return new $ClassName(left.Hertz $operator right); }"

        }            
    }


        # Older versions of PowerShell don't support bitwise operators in this format
        # so we can only `-shr`/`-shl` a frequency on PowerShell Core.

        # (we can always use the `Sharpen` and `Flatten` methods to do this on Windows PowerShell)
        
        if ($psVersionTable.PSVersion.Major -ge 6) {
            $operatorFormat = @{Signature="public static $ClassName"}

            operator @operatorFormat -Operator '>>' -Operands @(
                "$ClassName left", "double right"
            ) -Body "{ return new $ClassName(left.Hertz / Math.Pow(2, (right * -1.0)/12)); }"

            operator @operatorFormat -Operator '>>' -Operands @(
                "$ClassName left", "$ClassName right"
            ) -Body "{ return new $ClassName(left.Hertz / Math.Pow(2, (right.Hertz * -1.0)/12)); }"

            operator @operatorFormat -Operator '<<' -Operands @(
                "$ClassName left", "double right"
            ) -Body "{ return new $ClassName(left.Hertz * Math.Pow(2, (right * -1.0)/12)); }"

            operator @operatorFormat -Operator '<<' -Operands @(
                "$ClassName left", "$ClassName right"
            ) -Body "{ return new $ClassName(left.Hertz * Math.Pow(2, (right.Hertz * -1.0)/12)); }"    
        }
        
        $implicit = @{Signature = "public static implicit"}
        $explicit = @{Signature = "public static explicit"}
        
        # Implicit and Explicit conversions to/from double and TimeSpan
        operator @implicit -Operator "double" -Operands @(
            "$ClassName other"
        ) -Body "{ return other.Hertz; }"        

        operator @explicit -Operator "$ClassName" -Operands @(
            "double other"
        ) -Body "{ return new $ClassName(other);}"

        operator @implicit -Operator 'TimeSpan' -Operands @(
            "$ClassName other"
        ) -Body "{
            if (other.Hertz == 0) {
                return TimeSpan.FromSeconds(0);
            }
            else {
                return TimeSpan.FromSeconds(1/other.Hertz);
            }
        }"

        operator @explicit -Operator "$ClassName" -Operands @(
            "TimeSpan other"
        ) -Body "{
            if (other.TotalSeconds == 0) {
                return new $ClassName(0.0);
            }
            else {
                return new $ClassName(1/other.TotalSeconds);
            }
        }"

        operator @implicit -Operator "Note" -Operands @(
            "$ClassName other"
        ) -Body "{ return new Note(other); }"
),

[Collections.IDictionary]
$Interfaces = [Ordered]@{
    IComparable = "
        #region IComparable
        public Int32 CompareTo(object other) {
            double a = this.Hertz;
            double b = 0;
            if (other is $ClassName) {
                b = (($ClassName)other).Hertz;
            }            
            
            if (other is double) {
                b = (double)other;
            }
            if (a > b) {
                return 1;
            }
            if (a < b) {
                return -1;
            }
            return 0;
        }
        #endregion IComparable
    "    
},

[string[]]
$Members = @(

        # Overriding Equals
@"
        public bool Equals(double other) { return this.Hertz.Equals(other); }

        public override bool Equals(object other) {
            if (other == null) { return false; }
            if (other is $ClassName) { return (($ClassName)other).Hertz == this.Hertz; }      
            if (other is double) { return (double)other == this.Hertz; }
            if (other is int) { return (double)(int)other == this.Hertz; }  
            if (other is uint) { return (double)(uint)other == this.Hertz; }
            return false;
        }
"@

        # Custom stringification
@'
        public override string ToString () { return this.Hertz.ToString() + "hz"; }
'@

@'                
        public override int GetHashCode() { return this.Hertz.GetHashCode(); }        
'@

        # Frequency Movement
@"
    
        public $ClassName Sharpen(double distance) {
            return new $ClassName(this.Hertz / Math.Pow(2, ((distance * -1.0)/12)));
        }

        public $ClassName Flatten(double distance) {
            return new $ClassName(this.Hertz * Math.Pow(2, ((distance * -1.0)/12)));
        }
            
        public $ClassName Shift(double octave = 0, double semitone = 0, double cent = 0) {
            double shifted = this.Hertz / Math.Pow(2, octave * -1.0);
            shifted /= Math.Pow(2, semitone * -1.0/12);
            shifted /= Math.Pow(2, cent * -1.0/1200);            
            return new $ClassName(shifted);
        }

        public $ClassName ShiftOctave(double distance) {
            return new $ClassName(this.Hertz / Math.Pow(2, distance * -1.0));
        }

        public $ClassName ShiftSemitone(double distance) {
            return new $ClassName(this.Hertz / Math.Pow(2, ((distance * -1.0)/12)));
        }
            
        public $ClassName ShiftCent(double distance) {
            return new $ClassName(this.Hertz / Math.Pow(2, ((distance * -1.0)/1200)));
        }        

        public $ClassName Detune(double distance) {
            return new $ClassName(this.Hertz / Math.Pow(2, ((distance * -1.0)/1200)));
        }        
"@


@"
"@

@"
    public IEnumerable<$ClassName> Run(int steps = 0) {
        yield return this;
        if (steps > 0) {
            for (int step = 1; step <= steps; step++) {
                yield return this.Sharpen((double)step);
            }
        } else if (steps < 0) {
            for (int step = -1; step >= steps; step--) {
                yield return this.Sharpen((double)step);
            }
        }
    }
"@


@"
    public IEnumerable<$ClassName> StepComplex(int steps = 1, double octave = 0, double semitone = 2, double cent = 0) {
        $ClassName current = this;
        if (steps > 0) {            
            for (int step = 0; step <= steps; step++) {
                yield return current;
                current = current.Shift(octave, semitone, cent);
            }
        } else if (steps < 0) {
            for (int step = 0; step >= steps; step--) {
                yield return current;
                current = current.Shift(octave * -1, semitone * -1, cent * -1);
            }
        }
    }
"@

@"    
    public IList<$ClassName> Transpose(IEnumerable<double> distance) {
        List<$ClassName> transposed = new List<$ClassName>();
        foreach (double d in distance) {
            transposed.Add(this.Sharpen(d));
        }
        return transposed;
    }
"@

@"

    public IList<$ClassName> Turn(double distance = 1) {
        List<$ClassName> steps = new List<$ClassName>();
        steps.Add(this.Sharpen(distance));
        steps.Add(this);
        steps.Add(this.Sharpen(distance * -1));
        steps.Add(this);
        return steps;
    }

"@

@"
    public IList<$ClassName> Glide(double distance = 1, int steps = 4) {
        if (steps == 0) { return null; }        
        int absSteps = (int)Math.Abs(steps);        
        int increment = absSteps/steps;
        double stepDistance = distance;
        if (absSteps > 1) {
            stepDistance /= ( absSteps - 1);
        }
        
        List<$ClassName> glide = new List<$ClassName>();
        for (int step = 0; Math.Abs(step) < absSteps; step+=increment) {
            glide.Add(this.Sharpen(step * stepDistance));
        }
        return glide;
    }
"@

@"    
"@


@"
    public IEnumerable<$ClassName> Harmonize(IEnumerable<double> chords) {
        foreach (double chord in chords) {
            yield return new $ClassName(this.Hertz * chord);
        }
    }
"@

$waveTypes = [Ordered]@{
    'Sine' = 'Math.Sin(t * f)'
    'Triangle' = 'Math.Asin(Math.Sin(t * f))'
    'Square' = 'Math.Sign(Math.Sin(t * f))'
    'Sawtooth' = 'Math.Atan(Math.Tan(t/2 * f))'
}

foreach ($waveType in $waveTypes.Keys) {
@"
    public double $WaveType(double time, double rate) {        
        if (rate == 0) { return 0; }
        double t = time;
        double f = (Math.PI * 2 * this.Hertz) / rate;
        return $($waveTypes[$waveType]);
    }    
"@

@"
    public IEnumerable<double> $waveType(TimeSpan duration, double rate) {
        if (duration.TotalSeconds == 0) { yield break; }
        if (rate == 0) { yield break; }

        double sampleCount = Math.Round(duration.TotalSeconds * rate);

        double increment = Math.Abs(sampleCount)/sampleCount;            
        
        double f = (Math.PI * 2 * this.Hertz) / rate;            
        for (double t = 0;
            Math.Abs(t) <= Math.Abs(sampleCount);
            t+=increment
        ) {
            yield return $($waveTypes[$waveType]);
        }
    }
"@
  
@"
    public IEnumerable<double> $waveType(TimeSpan duration, double rate, double volume) {
        foreach (double sample in this.$WaveType(duration, rate)) {
            yield return sample * volume;
        }
    }
"@

@"
    public IEnumerable<double> $waveType(TimeSpan duration, double rate, double volume, double velocity) {
        double total = Math.Abs(duration.TotalSeconds * rate);
        if (total == 0) { yield break; }
        double c = 0;
        foreach (double sample in this.$WaveType(duration, rate)) {
            double envelope = 1.0 - (c * velocity/total);
            if (envelope < 0) { envelope = 0; }
            if (envelope > 1) { envelope = 1; }
            c++;
            yield return sample * volume * envelope;
        }
    }

    public IEnumerable<double> $waveType(TimeSpan duration, double rate, double volume, double[] envelope) {
        double total = Math.Abs(duration.TotalSeconds * rate);
        if (total == 0) { yield break; }
        int c = 0;        
        foreach (double sample in this.$WaveType(duration, rate)) {
            double e = 1;
            if (envelope != null && envelope.Length > 0) {
                e = envelope[c % envelope.Length];
            }
            c++;
            yield return sample * volume * e;
        }
    }    
"@    

@"
    public IEnumerable<double> $waveType(TimeSpan duration, double rate, double[] chords) {
        if (duration.TotalSeconds == 0) { yield break; }
        if (rate == 0) { yield break; }
        double sampleCount = Math.Round(duration.TotalSeconds * rate);

        double increment = Math.Abs(sampleCount)/sampleCount;
        
        double fundemantal = this.Hertz;
        double f = (Math.PI * 2 * this.Hertz) / rate;
        
        for (double t = 0;
            Math.Abs(t) <= Math.Abs(sampleCount);
            t+=increment
        ) {
            double sample = $($waveTypes[$waveType]);            
            
            foreach (double chord in chords) {                
                f = (Math.PI * 2 * this.Hertz * chord) / rate;                
                sample += $($waveTypes[$waveType]);                
            }
            if (chords != null && chords.Length > 0) {            
                yield return sample / ( (1 + chords.Length) * 2);
            } else {
                yield return sample; 
            }
            
        }
    }
"@

@"
    public IEnumerable<double> $waveType(TimeSpan duration, double rate, double[] chords, double[] weights) {
        if (duration.TotalSeconds == 0) { yield break; }
        if (rate == 0) { yield break; }

        if (weights == null || weights.Length == 0) {
            weights = new double[] { 1 };
        }

        double sampleCount = Math.Round(duration.TotalSeconds * rate);

        double increment = Math.Abs(sampleCount)/sampleCount;
        
        double fundemantal = this.Hertz;
        double f = (Math.PI * 2 * this.Hertz) / rate;
        
        for (double t = 0;
            Math.Abs(t) <= Math.Abs(sampleCount);
            t+=increment
        ) {
            double sample = $($waveTypes[$waveType]);
            int chordNumber = 0;
            double totalWeight = 1;
            double w = weights[0];
            foreach (double chord in chords) {                
                f = (Math.PI * 2 * this.Hertz * chord) / rate;
                totalWeight += w;
                // If we have any more weights
                if (chordNumber < weights.Length) {
                    // Make the next frequency that weight.
                    w = weights[chordNumber];
                } else {
                    // Otherwise, half the weight
                    w /= 2; 
                }
                sample += $($waveTypes[$waveType]);                
                chordNumber++;                
            }
            yield return sample / (totalWeight * 2);
        }
    }
"@
}

$Envelopes = [Ordered]@{
    "Attack" = "t / total"
    "AttackSquared" = "2.0 - Math.Pow( 2, (1.0 - t/total) )"
    "AttackCubed" = "(Math.Pow( 3, (t/total) ) - 1.0) / 2"
    "Release" = "1.0 - (t/total)"
    "ReleaseSquared" = "2.0 - Math.Pow( 2, (t/total) )"
    "ReleaseCubed" = "(Math.Pow( 3, (1.0 - t/total) ) - 1.0) / 2"    
}

foreach ($envelope in $Envelopes.Keys) {
@"
    public IList<double> $envelope(double rate) {
        double total = Math.Round(Math.Abs(1/this.Hertz * rate));
        List<double> envelope = new List<double>();
        if (total == 0) { return envelope; }        
        double increment = Math.Abs(total)/total;        
        for (double t = 0;
            Math.Abs(t) < Math.Abs(total);
            t+=increment
        ) {
            double e = $($envelopes[$envelope]);
            envelope.Add(e);
        }
        return envelope;
    }                    
"@        
}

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

<#
.SYNOPSIS
    Cosine Sawtooth tone Generator
.DESCRIPTION
    Generates a cosine sawtooth tone of a `-Frequency`, for `-Duration`, at `-Volume`
.NOTES
    A sawtooth wave is calculated given at a given angle using:

    ~~~PowerShell
    [Math]::atan([Math]::Tan($angle/2))
    ~~~

    A tangent is always relative to a sine wave.

    Luckily, 
    the opposite value of that tangent is it's point along a cosine wave.

    To make a cosine sawtooth wave, we need to simply negate the value

    ~~~PowerShell
    [Math]::atan([Math]::Tan($angle/-2))
    ~~~

    Cosine based waves are the opposite of a sine based wave.

    They often sound very similar to a sine based wave, 
    but seem like they are coming from below, not above.
.LINK
    https://en.wikipedia.org/wiki/Sawtooth_wave
#>
[OutputType('Wave')]
param(
# The frequency.
# Defaults to A4 (440hz)
[Alias('Hz')]
$Frequency = 440,

# The amount of time to generate.
# If a BPM has been provided, will use that
# Otherwise, will use the default tempo.
[Timespan]$Duration = $(
    if ($this.BPM -is [TimeSpan]) {$this.BPM} 
    else {[Wave.Note]::DefaultTempo}
),

# The volume.
# If the current wave has set a `volume`, 
# will use that volume.
# Otherwise, will default to the default volume
[double]$Volume = $(
    if ($this.Volume) { $this.Volume }
    else { [Wave.Note]::DefaultVolume }
),

# The start time
$Time,

# The weights for each frequency.
# If multiple frequencies are played, 
# each wave will be scaled by the weight.
# If fewered weights are provided than frequencies, 
# all remaining frequencies will be half of the previous weight.
[double[]]$Weights = @(1.0),

# The sample rate.
# Will default to the `.SampleRate` of `$this` wave.
# If there is no `$this` wave, will default to 44100
[uint32]$SampleRate = $(
    if ($this.SampleRate) { $this.SampleRate } else { 44100 }
),

# The channel count.
# Will default to the `.ChannelCount` of `$this` wave.
# If there is no `$this` wave, will default to 1 (mono).
[uint16]$channelCount = $(
    if ($this.ChannelCount) { $this.ChannelCount } else { 1 }
)
)

# This is the new wave.
$newWave = $this
if (-not $newWave) { $newWave = wave }

# If we don't have the time, add to the end.
if (-not $time) { $time = $newWave.Duration }

# We want to use WaveSound for performance.
# This output a continous stream of samples,
# but only when we invoke the wave method.

$WaveForm = [Wave.Sound]::CosineSawtooth

# This means:
# 1. We can have a _very_ fast audio object pipeline
# 2. We can generate and add our sample in one expression chain
# 3. We write it inline "outside in"

# We're adding to the new wave;
return $newWave.Add(
    [double[]]@(
        # a fading enveloping
        [Wave.Sound]::FadeOut(
            # containing our wave
            $WaveForm.Invoke(
                $Duration.TotalSeconds, # for our duration,
                ($Frequency -as [double[]]), # at our frequencies,
                $Weights, # with our weights,                
                [uint32](
                    $SampleRate * $channelCount # at our samples per second.                    
                )
            ),
        $volume # We scale the whole thing to our volume
        )
    ), $time # and add it at the specified time.
)



<#
.SYNOPSIS
    Tone Generator
.DESCRIPTION
    Generates a Tone of a `-Frequency`, for `-Duration`, at `-Volume`
.NOTES
    A tone is simply a pure sine wave, with a simple fading envelope.

    We can generate an unattenuated sine wave using the formula:

    ~~~PowerShell
    [Math]::Sin(
        $time * 
        ([Math]::PI * 2 * $frequency)/($sampleRate * $ChannelCount)
    )
    ~~~

    We put the wave in an envelope and fade it out over time.
#>
[OutputType('Wave')]
param(
# The frequency
[Alias('Hz')]
$Frequency = 440.0,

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

# The start time.
$Time,

# The weights for each frequency.
# If multiple frequencies are played, 
# each wave will be scaled by the weight.
# If fewered weights are provided than frequencies, 
# all remaining frequencies will be half of the previous weight.
[double[]]$Weights = @(1.0),

# Custom Envelope
# We can customize the output with an envelope
# This multiplies every sample by a sequence of numbers,
# allowing us to change the amplitude and the frequency.
[double[]]$Envelope = @(1.0),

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

$WaveForm = [Wave.Sound]::Sine

# This means:
# 1. We can have a _very_ fast audio object pipeline
# 2. We can generate and add our sample in one expression chain
# 3. We write it inline "outside in"

# We're adding to the new wave;
return $newWave.Add(
    [double[]]@(
        # a fading enveloping
        [Wave.Sound]::FadeOut(
            [Wave.Sound]::Envelope(
                # containing our wave
                $WaveForm.Invoke(
                    $Duration.TotalSeconds, # for our duration,
                    ($Frequency -as [double[]]), # at our frequencies,
                    $Weights, # with our weights,                
                    [uint32](
                        $SampleRate * $channelCount # at our samples per second.
                    )
                ),
                $Envelope,
                1
            ),
        $volume # We scale the whole thing to our volume
        )
    ), $time # and add it at the specified time.
)



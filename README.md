# Wave
## Make Waves with PowerShell

## Installing and Importing

You can install Wave from the [PowerShell gallery](https://powershellgallery.com/)

~~~PowerShell
Install-Module Wave -Scope CurrentUser -Force
~~~

Once installed, you can import the module with:

~~~PowerShell
Import-Module Wave -PassThru
~~~


You can also clone the repo and import the module locally:

~~~PowerShell
git clone https://github.com/PoshWeb/Wave
cd ./Wave
Import-Module ./ -PassThru
~~~

## Making Waves with PowerShell

Wave is a wonderful module that lets you make music in PowerShell.

Wave lets us encode, decode, generate, and manipulate raw wave data (`.wav` files).

This give us a rich audio sandbox in our terminals, and hopefully helps us all understand how sound works.

This module is a modernized reference implementation for wave files and how to work with them.

If anything does not make sense or is not clearly explained, please reach out and file an issue.

If there's anything else you'd like this module to do, please file an issue or consider contributing.

Wave is cross platform: it works on Windows, MacOS, and Linux; you can even make waves on a Raspberry Pi.

### Wave Basics

You might have heard that sound is just waves.  That's true!

`.wav` files are also just waves.

They contain a minimal 44 byte header, and then the rest is all waves.

If you want to get into the nitty gritty, 
see the [Wave File Format](/Help/Wave-File-Format.md) breakdown.

`.wav` data is just a series of these amplitudes, or the amount that moves up or down.

Each reading is called a sample.

We collect samples at a given rate per second.  This is called the `SampleRate`.

CD quality audio has 44100 samples per second, or 44100 variations in amplitude.

### Making Waves

We can make waves in PowerShell, using nothing but notes.

~~~PowerShell
wave note cafe play
~~~

By default, we play in octave 3.

We can be more specific by using letters and octaves:

~~~PowerShell
wave note c3a3f3e3 play
~~~

We can use uppercase to play in octave 4

~~~PowerShell
wave note CAFE play
~~~

We can take a rest with a `~`

~~~PowerShell
wave note c~a~f~e~ play
~~~

We can easily belt out pretty recognizable tunes:

~~~PowerShell
wave note D4E4C4C3G3 play
~~~

By default we play at a pretty low volume.

Let's make it louder:

~~~PowerShell
wave volume 0.5 note D4E4C4C3G3 play
~~~

Let's play it backwards:

~~~PowerShell
wave volume 0.5 note D4E4C4C3G3 backmask play
~~~

We can play with different instruments

~~~PowerShell
wave volume 0.5 instrument @('supersaw') note D4E4C4C3G3 play
~~~

We can alternate instruments by providing more than one

~~~PowerShell
wave volume 0.5 instrument @(
    'saw', 'saw', 'saw'
    'supersaw', 'supersaw'
) note D4E4C4C3G3 play
~~~

PowerShell can repeat lists and strings by multiplying, 
and combine them with addition

So we can repeat the phrase with a response:

~~~PowerShell
wave volume 0.5 instrument @(
    @('saw') * 3
    @('supersaw') * 2
    'silence'

    @('square') * 3
    @('supersquare') * 2
    'silence'
) note @(
    ('D4E4C4C3G3' + '~') * 2
) play
~~~

Wave has a plethora of possibilities for working with waves.

Please explore and share your examples.

## Raw Waves

So far, we've shown the "easy" way to make waves.

Wave can get a lot more advanced.

We can pass raw -Samples to Wave.

Let's construct a mono wave from scratch:

~~~PowerShell
# Let's define a frequency
$frequency = 440
# and a volume.
$Volume = 0.42

# Next let's calculate the arc length of that frequency
# this is how many points are in it's cycle
$cycle = 2 * [Math]::PI * $Frequency

# We need a sample rate to make the sound
$sampleRate = 44100

# Pick a random duration (between 0.25 and 1.5 seconds)
$Duration = $SampleRate * (Get-Random -Min 0.25 -Max 1.5)

# Divide now so we can multiply later.
# Each step of the cycle changes the curve by this much
$step = $cycle/$sampleRate
# And each step gets just a little bit quieter
$envelopeStep = 1/$duration

# Now make a wave
wave -Samples @( 
    # moment by moment
    foreach ($n in 0..($Duration - 1)) {
        # our sound is our sine
        [Math]::Sin($n * $step) * # scaled by our volume
            $Volume * (
                # and put into an envelope
                1 - ($n * $envelopeStep)
            )
    }
) play
~~~

If we want, we can make _any_ Wave this way.

We can even do it in -Stereo

~~~PowerShell
# Let's define a frequency
$frequency = 440
# and a volume.
$Volume = 0.42

# Next let's calculate the arc length of that frequency
# this is how many points are in it's cycle
$cycle = 2 * [Math]::PI * $Frequency

# We need a sample rate to make the sound
$sampleRate = 44100

# Pick a random duration (between 0.25 and 1.5 seconds)
$Duration = $SampleRate * (Get-Random -Min 0.25 -Max 1.5)

# Divide now so we can multiply later.
# Each step of the cycle changes the curve by this much
$step = $cycle/$sampleRate
# And each step gets just a little bit quieter
$envelopeStep = 1/$duration

[double[]]$Mono = @(
    foreach ($n in 0..($Duration - 1)) {
        # our sound is our sine
        [Math]::Sin($n * $step) * # scaled by our volume
            $Volume * (
                # and put into an envelope
                1 - ($n * $envelopeStep)
            )
    }
)

# Now make a wave
wave -Stereo @( 
    # First Channel    
    ,$Mono
    # Second Channel    
    ,$Mono
) play
~~~

Manipulating raw samples is _incredibly_ powerful.

We can do an infinite number of things to Waves this way.

Most of the easy ways to work with Waves are setting samples under the hood.

Wave includes a number of types to make this easier:

* `Wave.Frequency` represents a frequency
* `Wave.Note` represents a note
* `Wave.Melody` represents a series of steps
* `Wave.Sound` represents a sound

These types are rich and designed to be used interactively,
and they let us do amazing things.

Let's start with Frequency.

### Wave.Frequency

Wave Includes Variables for the standard MIDI keyboard frequencies

For example `$a4` is a `[Wave.Frequency]` with a value of 440 hertz 

~~~PowerShell
$a4
~~~

If we want to get a4's Sharp, it's just a property:

~~~PowerShell
$a4.Sharp
~~~

This is the same as:

~~~PowerShell
$a4.Sharpen(1)
~~~

We can use this trick to construct a whole keyboard:

~~~PowerShell
$a0 = [Wave.Frequency]::New(27.5)
foreach ($n in 0..87) {
    $a0.Sharpen($n)
}
~~~

We can also just ask for the static property Keyboard

~~~PowerShell
[Wave.Frequency]::Keyboard
~~~

We can peek into a moment of time for a frequency

With only one value, this peeks into fractions of itself

~~~PowerShell
# 0/4's of a4 is ~0
[Math]::Round($a4[$a4.Hertz * 0/4])

# 1/4's of a4 is exactly 1 (it's peak)
$a4[$a4.Hertz * 1/4]

# 2/4's of a4 is ~0
[Math]::Round($a4[$a4.Hertz * 2/4])

# 3/4's of a4 is exactly -1 (it's trough)
$a4[$a4.Hertz * 3/4]

# 4/4's of a4 is ~-0
[Math]::Round($a4[$a4.Hertz * 4/4])
~~~

With a second value, we can get the exact unscaled wave

~~~PowerShell
# The first moment of A4 @ 44100
$a4[1,44100] 
~~~

With a third value, we can a scaled value

~~~PowerShell
$a4[1,44100, 0.42] 
~~~

We can also peek into a `[TimeSpan]`, and sample rate giving us a number of samples

~~~PowerShell
$oneBitOfA4 = $a4[[TimeSpan]'00:00:00.1', 44100]
~~~

We can provide a volume and a velocity, which will fade us out over time

~~~PowerShell
wave -Samples (
    $a4[[TimeSpan]'00:00:01', 44100, 0.42, 1]
) play
~~~


Frequencies are also a unit of time.

This allows us to mathematically construct the world's smallest violin.

~~~PowerShell
# The world's smallest violin, playing a4.
$a4[[TimeSpan]$a4, 44100, 0.42]
~~~

Since it's only 1/440th of a second, it won't sound like much

We can multiply spans in PowerShell

~~~PowerShell
wave -Samples (
    $a4[[TimeSpan]$a4, 44100, 0.42] * 100
) play
~~~

Because this starts and ends around zero, it is "coherent"

So we can have a bit of fun by constructing the world's smallest coherent sweep

~~~PowerShell
wave -Samples @(
    foreach ($note in [Wave.Frequency]::Keyboard) {
        $note[[TimeSpan]$note, 44100, 0.42]
    }    
) play
~~~


Let's make it a little longer:

~~~PowerShell
wave -Samples @(
    foreach ($note in [Wave.Frequency]::Keyboard) {
        $note[[TimeSpan]$note, 44100, 0.42] * 4
    }    
) play
~~~

Let's only play octaves 3-5

~~~PowerShell
wave -Samples @(
    foreach ($note in [Wave.Frequency]::Keyboard) {        
        if ($note.Octave -lt 3) { continue }
        if ($note.Octave -gt 5) { continue }
        $note[[TimeSpan]$note, 44100, 0.42] * 4
    }    
) play
~~~

Let's only play notes between a4 and a5.

~~~PowerShell
# This may sound a little bit like a Space Invader
wave -Samples @(
    foreach ($note in [Wave.Frequency]::Keyboard) {
        if ($note -lt $a4) { continue }
        if ($note -gt $a5) { continue }
        $note[[TimeSpan]$note, 44100, 0.42] * 8
    }    
) play
~~~

Frequencies can do quite a bit more.

~~~PowerShell
$a4 | Get-Member # Use Get-Member to explore objects
~~~


Frequencies form the mathematical foundation of our waves,
and we could spend all day on Frequencies, but let's move onto Notes.

### Wave.Note

A note is a message.

Most often, a note is message that says: 
"Play this frequency, for this time"

~~~PowerShell
[Wave.Note]::new($a4, '00:00:00.42')
~~~

Notes can be cast to a `[double[]]` and become samples.

~~~PowerShell
wave -Samples (
    [Wave.Note]::new($a4, '00:00:00.42')
) play
~~~

We can use this to script a raw tune 

~~~PowerShell
wave -Samples @(
    [double[]][Wave.Note]::new($d4, '00:00:00.42')
    [double[]][Wave.Note]::new($e4, '00:00:00.42')
    [double[]][Wave.Note]::new($c4, '00:00:00.42')
    [double[]][Wave.Note]::new($c3, '00:00:00.42')
    [double[]][Wave.Note]::new($g3, '00:00:00.42')
) play
~~~

We can stack notes by providing multiple frequencies

~~~PowerShell
wave -Samples @(
    [double[]][Wave.Note]::new(
        ($d4,$d3), '00:00:00.42'
    )
    [double[]][Wave.Note]::new(
        ($e4,$e3), '00:00:00.42'
    )
    [double[]][Wave.Note]::new(
        ($c4,$c3), '00:00:00.42'
    )
    [double[]][Wave.Note]::new(
        ($c3,$c2), '00:00:00.42'
    )
    [double[]][Wave.Note]::new(
        ($g3,$g2), '00:00:00.42'
    )    
) play
~~~

Notes are pretty useful on their own.

If we want to work with more than one note,
it helps to have a melody.

### Wave.Melody

A melody is a sequence of stuff.  Hopefully it is harmonic.  Hopefully it has notes.

We can construct a melody from a list of notes.

~~~PowerShell
wave -Samples (
    [Wave.Melody]::new(
        [Wave.Note[]]@(
            $c3, $a3, $f3, $e3
        )
    )
) play
~~~

We can cast a list of notes to a Melody.

~~~PowerShell
wave -Samples (
    [Wave.Melody][Wave.Note[]]@($c3, $a3, $f3, $e3)    
) play
~~~

By default, notes in a melody play in order.

We can provide a `Time` when constructing the note.

~~~PowerShell
# Scheduled Notes
# When we provide a time, notes are scheduled
# this allows them to overlap and "bleed" together
wave -Samples (
    [Wave.Melody][Wave.Note[]]@(
        [Wave.Note]::New($a3, [TimeSpan]'00:00:01', [TimeSpan]'00:00:00')
        [Wave.Note]::New($a3.Sharpen(2), [TimeSpan]'00:00:01', [TimeSpan]'00:00:00.5')
        [Wave.Note]::New($a3.Sharpen(4), [TimeSpan]'00:00:01', [TimeSpan]'00:00:01')
        [Wave.Note]::New($a3.Sharpen(2), [TimeSpan]'-00:00:01', [TimeSpan]'00:00:01.5')
        [Wave.Note]::New($a3, [TimeSpan]'-00:00:01', [TimeSpan]'00:00:02')
    )
) playsync
~~~

Let's make this more variable and play a scale of bleeding notes

~~~PowerShell
wave -Samples (
    [Wave.Melody][Wave.Note[]]@(
        $d = [TimeSpan]::FromSeconds(1)
        $t = [TimeSpan]::FromSeconds(0)
        foreach ($note in $a3.Major) {
            [Wave.Note]::New($note, $d, $t)    
            $t = $t + ($d / 2)
        }        
    )
) playsync
~~~

Since we can use anything in PowerShell to help make our notes
let's `Get-Random`

Let's start with a random note:

~~~PowerShell
$randomNote = 
    [Wave.Frequency]::Keyboard | 
        ? Octave -in 3, 4 | 
            Get-Random

wave -Samples (
    [Wave.Melody][Wave.Note[]]@(
        $d = [TimeSpan]::FromSeconds(1)
        $t = [TimeSpan]::FromSeconds(0)
        foreach ($note in $randomNote.Major) {
            [Wave.Note]::New($note, $d, $t)
            $t = $t + ($d / 2)
        }        
    )
) playsync            
~~~

Now let's randomize our scale, too

~~~PowerShell
$randomNote = 
    [Wave.Frequency]::Keyboard | 
        ? Octave -in 3, 4 | 
            Get-Random

$randomScale = 
    'Major', 'Minor', 'PentatonicMajor','PentatonicMinor' | 
        Get-Random

$randomMelody = 
    [Wave.Melody][Wave.Note[]]@(
        $d = [TimeSpan]::FromSeconds(1)
        $t = [TimeSpan]::FromSeconds(0)
        foreach ($note in $randomNote.$RandomScale) {
            [Wave.Note]::New($note, $d, $t)
            $t = $t + ($d / 2)
        }        
    )
wave -Samples $randomMelody playsync
~~~

Let's randomize our durations

~~~PowerShell
$randomNote = 
    [Wave.Frequency]::Keyboard | 
        ? Octave -in 3, 4 | 
            Get-Random

$randomScale = 
    'Major', 'Minor', 'PentatonicMajor','PentatonicMinor' | 
        Get-Random

$randomMelody = 
    [Wave.Melody][Wave.Note[]]@(        
        $t = [TimeSpan]::FromSeconds(0)
        foreach ($note in $randomNote.$RandomScale) {
            $d = [TimeSpan]::FromSeconds(
                (Get-Random -Min 0.42 -Max 1.42)
            )
            [Wave.Note]::New($note, $d, $t)
            $t = $t + ($d / 2)
        }        
    )
wave -Samples $randomMelody playsync
~~~

Melodies are objects.

Even though we just randomly generated the melody, we can see what it was

~~~PowerShell
$RandomMelody
~~~

Melodies are a pretty powerful way to make sounds.

Let's see what we can do with a `[Wave.Sound]`

### Wave.Sound

Wave.Sound is a class that works with sound.

An instance of Wave.Sound is a sound.

The static members of Wave.Sound help us make and manipulate sounds.

Let's start simple, with a sine wave:

~~~PowerShell
wave -Samples ( [Wave.Sound]::Sine($a4) ) play
~~~

Let's play a melody (without a melody)

~~~PowerShell
wave -Samples @( 
    [Wave.Sound]::Sine($c4)
    [Wave.Sound]::Sine($a4)
    [Wave.Sound]::Sine($f4)
    [Wave.Sound]::Sine($e4)
) play
~~~

Let's hear that in Sawtooth

~~~PowerShell
wave -Samples @( 
    [Wave.Sound]::Sawtooth($c4)
    [Wave.Sound]::Sawtooth($a4)
    [Wave.Sound]::Sawtooth($f4)
    [Wave.Sound]::Sawtooth($e4)
) play
~~~

Let's alternate instruments:

~~~PowerShell
wave -Samples @( 
    [Wave.Sound]::Sine($c4)
    [Wave.Sound]::Triangle($a4)
    [Wave.Sound]::Square($f4)
    [Wave.Sound]::Sawtooth($e4)
) play
~~~

If we pass a list of frequencies, we will sweep

~~~PowerShell
wave -Samples (
    @( 
        [Wave.Sound]::Sine(@($c4,$c3))
        [Wave.Sound]::Sine(@($a3,$a4))
        [Wave.Sound]::Sine(@($f4,$f3))
        [Wave.Sound]::Sine(@($e3,$e4))
    )
) play
~~~

This can sound dramatically different with different instruments

~~~PowerShell
wave -Samples (
    @( 
        [Wave.Sound]::Sine(@($c4,$c3))
        [Wave.Sound]::Triangle(@($a3,$a4))
        [Wave.Sound]::Square(@($f4,$f3))
        [Wave.Sound]::Sawtooth(@($e3,$e4))
    )
) play
~~~

We can do a lot more with sounds

~~~PowerShell
[Wave.Sound] | Get-Member -Static 
~~~


We can also construct an instance of a sound

~~~PowerShell
$mySound = [Wave.Sound]::New()
$mySound.Samples = @(
    [Wave.Sound]::Sine($c3)
    [Wave.Sound]::Triangle($a3)
    [Wave.Sound]::Square($f3)
    [Wave.Sound]::Sawtooth($e3)
)

$mySound.Samples += @(
    [Wave.Sound]::Sine($c4)
    [Wave.Sound]::Triangle($a4)
    [Wave.Sound]::Square($f4)
    [Wave.Sound]::Sawtooth($e4)
)
wave -Samples $mySound play
~~~

We can do this in stereo

~~~PowerShell
$channels = @(
    ,[double[]][Wave.Sound]::New(@(
        [Wave.Sound]::Sine($c3)
        [Wave.Sound]::Triangle($a3)
        [Wave.Sound]::Square($f3)
        [Wave.Sound]::Sawtooth($e3)

        [Wave.Sound]::Sine($c4)
        [Wave.Sound]::Triangle($a4)
        [Wave.Sound]::Square($f4)
        [Wave.Sound]::Sawtooth($e4)
    ))
    ,[double[]][Wave.Sound]::New(@(
        [Wave.Sound]::Sine($c4)
        [Wave.Sound]::Triangle($a4)
        [Wave.Sound]::Square($f4)
        [Wave.Sound]::Sawtooth($e4)

        [Wave.Sound]::Sine($c3)
        [Wave.Sound]::Triangle($a3)
        [Wave.Sound]::Square($f3)
        [Wave.Sound]::Sawtooth($e3)
    ))
)

wave -Stereo $channels play
~~~

As you can see and hear, you can do quite a lot with `Wave`.

Please, play around!  Experiment.  Make some Waves.  Enjoy!

---


---

### Roadmap

To quote Jeffrey Snover:  "To Ship is to Choose".

We are not done making waves, we are just "done enough" to release.

Wave will have more changes coming when time afford it.

The high level roadmap is:

* Support for SoundFont and DLS files
* Support for MIDI file conversion
* Improving sampling and sequencing
* Improving compiled surface area
* More filters and fun
* Additional interactivity

Please star this repo to stay up to date, and look forward to new tools in the new year.

---

### Awesome AV Projects

There are a lot of awesome open source audio visual projects out there.

We'd love to highlight a few of them:

|Name|Description|Website|Repository|
|-|-|-|-|
|CSound|Sound and Music Computing|https://csound.com/|https://github.com/csound/csound|
|Cycletron|Live coding for music, built on Rust|https://cycletron.naderlabs.io/play|https://github.com/nukleas/cycletron|
|ffmpeg|Overpowered media multitool|https://ffmpeg.org|https://github.com/FFmpeg/FFmpeg|
|FluidSynth|Supremly powerful synthizer|https://www.fluidsynth.org/|https://github.com/FluidSynth/fluidsynth/|
|RoughDraft|PowerShell Media Multitool|https://roughdraft.start-automating.com/|https://github.com/StartAutomating/RoughDraft|
|Strudel|JavaScript Musical Terminal|https://strudel.cc|https://codeberg.org/uzu/strudel|
|Turtle|Turtle Graphics in a PowerShell|https://psturtle.com/|https://github.com/PoshWeb/Turtle

---

#### CSound

[CSound](https://csound.com/) is an amazing audio engine.  

It can do much more than we could briefly describe, and works with a simple XML orchestration file.

Wave can generate sounds using `csound` with `wave csound` (if csound is installed).

#### Cycletron

[Cycletron](https://github.com/nukleas/cycletron) is a cool project that brings Strudel syntax to Rust and WASM.

It's a live coding envrionment for music.  Play with it [here](https://cycletron.naderlabs.io/play)

#### FFMpeg

[ffmpeg](https://ffmpeg.org) is a swiss army knife for media manipulation.

It can easily convert audio formats to and from `.wav`, and provides a number of audio filters that Wave does not yet support.

#### FluidSynth

[FluidSynth](https://www.fluidsynth.org/) is the synthesizer living underneath almost every audio app.

It is used as a library and terminal application and can synthesize waves any way you want it.

#### RoughDraft

FFMpeg can be a little hard to work with, so we made it easier with PowerShell.
[RoughDraft](https://github.com/StartAutomating/RoughDraft)

RoughDraft can help you convert waves, add additional effects, and visualize the waveform.

#### Strudel

[Strudel](https://strudel.cc) is an interactive music web REPL.

It allows you to experiment with audio in a browser and is an incredibly flexible interactive synthesizer.

You can export anything you make in Strudel to a `.wav` file, and work with it in Wave.


#### Turtle

[Turtle](https://github.com/PoshWeb/Turtle) is an old language for vector graphics, 
made new with PowerShell.

It uses a similar syntax as Wave to generate graphics and animations.

Between Turtle and Wave, we can generate audio and video to our heart's content.

Because Turtle and Wave both output HTML compatible types, 
this pair of modules lets us create hypermedia that works in any browser.

Because both Turtle and Wave can be trigger on events, 
this provides the primary parts to a cross platform engine.

---

### Adknowledgements 

Wave was inspired by many people and projects.

#### Inspiring People

Wave owes a debt of thanks to a small handful of people for knowledge and input

> Jeffrey Snover

Thank you for imagining PowerShell in the first place!

This project would not be possible without an interactive sandbox for everything!

You have inspired many people with PowerShell,
and you helped me understand the history of musical languages.

Our world and my life would not be the same without your influence,
and I could never say "Thank You" enough.

Thanks Jeffrey!

> Bruce Payette

Thank you for building PowerShell!

This project would not be possible without such an amazing language!

You have inspired us all with PowerShell, and have relentlessly encouraged rich object design.

Wave would not be possible without your wisdom, insight, and deeds.

PowerShell is so potent because of your amazing acumen.

Thanks Bruce!

> Steven Bailey

Thank you being a PowerShell programmer with a masters in music theory!

You have been incredibly helpful in understanding the music theory that makes Wave work, 
and have patiently helped me understand enough to make this project possible.

Thanks Steven!

> Steven Judd

Thank you for being the encouraging dad jokester of PowerShell, 
and for sharing your love of music with me.

Thanks for the endless useful videos and links explaining musical concepts and for your feedback!

Thank you for all the dad jokes and insight!

Thanks Steven!

### Dedications

This module is for the creator in all of us.

I believe everyone should be able to make music, even if you can't afford an instrument.

There are four specific family members I'd like to dedicate this to:

> To My Father

You are the source of my engineering acumen and much of the wisdom I have accumulated.

Your love, support, patience, and insight have made so much of life possible.

> To My Mother

You have filled my world with music for as long as I can remember.

You are the source of my creativity and compassion.

Your love, support, kindness, and hope have made so much of life possible.

> To My Nieces

Your curiosity brightens my world.

Your desire to explore and educate yourselves has inspired me to make many educational tools and toys.

I hope you have fun exploring the musical universe, and enjoy your new <s>noisemaker</s> toy.

---

Have Fun & Hope this helps,

James

<#
.SYNOPSIS
    Arduino Tune Generator
.DESCRIPTION
    Arudino tunes are designed to play on microdevices.

    There's a wonderful repository full of them here:

    https://github.com/robsoncouto/arduino-songs

    Arduino tunes are written like:

    NOTE_C3, 2, NOTE_A3_, 2, NOTE_F3, 2, NOTE_E3, 2

    This converts this tune format into notes.  
.EXAMPLE
    $MerryChristmas = 
        wave arduino 'https://raw.githubusercontent.com/robsoncouto/arduino-songs/refs/heads/master/merrychristmas/merrychristmas.ino'
.EXAMPLE
    $Got =
        wave arduino 'https://github.com/robsoncouto/arduino-songs/blob/master/gameofthrones/gameofthrones.ino'
.EXAMPLE
    $miiChannel =
        wave arduino 'https://raw.githubusercontent.com/robsoncouto/arduino-songs/refs/heads/master/miichannel/miichannel.ino'
.EXAMPLE
    $cantinaBand = 
        wave arduino https://github.com/robsoncouto/arduino-songs/blob/master/cantinaband/cantinaband.ino
.EXAMPLE
    $zeldaTheme =
        wave arduino https://github.com/robsoncouto/arduino-songs/blob/master/zeldatheme/zeldatheme.ino
.EXAMPLE
    $starTrek = 
        wave arduino https://github.com/robsoncouto/arduino-songs/blob/master/startrekintro/startrekintro.ino @('SuperSquare', 'SuperSaw')
.EXAMPLE
    $theGodfather =
        wave arduino https://github.com/robsoncouto/arduino-songs/blob/master/thegodfather/thegodfather.ino
#>
param(
# The arudino sequence, or the URL containing the sequence    
[string]
$Sequence,

# The instrument to play
[string[]]
$Instrument = @('Triangle'),

# The BPM.
# This will normally be provided in the sequence, but can be provided here as a fallback.
[TimeSpan]
$BPM = $(
    if ($this.BPM) {
        $this.BPM
    } else {
        [TimeSpan]::FromSeconds(
            [Wave.Note]::DefaultTempo.TotalSeconds/4
        )
    }
)
)

if ($sequence -match 'https?://' -and 
    ($sequence -as [uri])
) {
    if (-not $script:UrlCache) {
        $script:UrlCache = [Ordered]@{}
    }
    if ($sequence -match '^https://github.com/') {

        Write-Verbose "Fixing GitHub Url $Sequence"
        $Sequence =
            $Sequence -replace '/blob/', '/refs/heads/' -replace 
                '^https://github.com/','https://raw.githubusercontent.com/'
        
        Write-Verbose "Fixed GitHub Url $Sequence"
    }
    if (-not $script:UrlCache[$sequence]) {
        $sequence = $script:UrlCache[$sequence] = Invoke-RestMethod -Uri $sequence
    }
    else {
        $sequence = $script:UrlCache[$sequence]
    }    
}


Write-Verbose $Sequence

if ($sequence -match 'tempo.{0,}=\D{0,}(?<t>[\d\.]+)') {
    $bpm = [TimeSpan]::FromSeconds(60/( ($matches.t -as [double]) / 4) )
}

if ($Sequence -match "melody\[\].{0,}\{(?<m>[\s\S]+?)\}") {
    $sequence = $matches.m
}

$oldForm = $sequence -split # to make this objects, split by newlines
    '(?>\r\n|\n)' -replace  # then replace
    '//.+?$' -join # any single-line comments
    [Environment]::NewLine # and join by newlines.


# To handle the notted note format, we'll replace numbers after commas 
$newForm = [Regex]::Replace($oldForm, ',\s{0,}-?\d+',{
    param($match)
    # The denominator is the number portion
    $denominator = $match -replace '\D' -as [int]
    # If it is not negative
    if ($match -notmatch '-') {        
        "@$(1/$denominator)" # put it in @ format.
    } else {
        # If it is negative, 
        "@$(
            # it's @ (1/$n + 1/$2n)
            (1/$denominator) + (1/($denominator*2))
        )"
    }    
    
}) -replace # After we've replaced our time
    'NOTE_' -replace # we just have to drop the NOTE_
    'REST', '~' -replace # and replace their RESTs with our own
    ',', ' ' # and put spaces in between, because commas would try to combine.

$newWave = $this
if (-not $newWave) {
    $newWave = wave
}

# return $newForm
$arduinoWave = $newWave | wave instrument $Instrument bpm $bpm note $newForm 
if (-not $arduinoWave.Duration.TotalSeconds) {
    Write-Warning "Unable to translate sequence"
    Write-Warning "$sequence "
}
return $arduinoWave

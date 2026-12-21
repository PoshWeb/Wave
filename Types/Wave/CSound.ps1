<#
.SYNOPSIS
    Wave csound
.DESCRIPTION
    csound is an incredible cross platform engine for sound.
    
    Wave works with csound if installed.

    When we call `wave csound`, we call `csound` and output the created Wave.
.EXAMPLE
    wave csound '
    <CsoundSynthesizer>
    <CsOptions>
    -odac
    </CsOptions>
    <CsInstruments>
    sr = 44100
    ksmps = 32
    nchnls = 1
    0dbfs = 1

    instr 1
        a1 oscili 0.2, 440
        out a1
    endin
    instr 2
        a1 oscili 0.2, 220
        out a1
    endin
    instr 3
        a1 oscili 0.2, 110
        out a1
    endin
    </CsInstruments>
    <CsScore>
    i 1 0 3
    i 2 1 2
    i 3 2 1
    </CsScore>
    </CsoundSynthesizer>
    ' play
.LINK
    https://csound.com/
.LINK
    https://github.com/csound/csound
#>
param(
$Orchestration,

[string[]]
$CsoundArguments
)

if (-not $Orchestration) {
    Write-Warning "No Orchestration (nothing to do)"
    return
}

# Check for CSound
$csound = $ExecutionContext.SessionState.InvokeCommand.GetCommand('csound','Application')

# Error if it is not present
if (-not $csound) {
    Write-Error "Csound not installed or in path"
    return
}



# Generate our wave path
$rng = Get-Random
$wavePath = Join-Path ([Environment]::GetfolderPath('LocalApplicationData')) 'Wave'
$cSoundOut = "$(Join-Path $wavePath "csound.$rng.wav")"
# and the arguments we will use to create it
$cSoundArgs = @(
    '--wave'
    '-o'
    $cSoundOut
    # any additional arguments provided should be supplied to csound.
    if ($CsoundArguments) {
        $CsoundArguments
    }    
)

# If the orchestration path exists
if (Test-Path $Orchestration) {
    # use it
    $cSoundArgs += $Orchestration
} else{
    # Otherwise, cast to xml
    if ($Orchestration -isnot [xml]) {
        $Orchestration = $Orchestration -as [xml]
    }

    # and error out if the root node is incorrect.
    if (-not $Orchestration.CsoundSynthesizer) {
        Write-Error "No CsoundSynthesizer defined"
        return
    }
    # Then get the orchestration path
    $OrchestrationPath = "$(Join-Path $wavePath "csound.$rng.orc")" 
    # save the xml
    $Orchestration.Save($OrchestrationPath)
    # and add the arguments.
    $cSoundArgs += $OrchestrationPath
}

# Call CSound and collect its output
$cSoundOutput = & $csound @cSoundArgs *>&1
# If the expected file exists
if (Test-Path $cSoundOut) {
    # open it and return it
    return wave -Path $cSoundOut
} else {
    # Otherwise, write a warning and include our output.
    Write-Warning "$CSoundOut not found"
    Write-Warning "$cSoundOutput"
}
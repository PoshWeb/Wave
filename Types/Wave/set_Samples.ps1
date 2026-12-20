<#
.SYNOPSIS
    Sets Wave Samples
.DESCRIPTION
    Sets the samples in the Wave.

    This changes the wave.
#>
param(
# The new samples
[double[]]
$Samples
)

$baseProperty = if ($this.GetType) {
    $this.GetType().GetProperty("Samples")
}

if ($baseProperty.CanWrite) {
    return ,$this.GetType().GetProperty("Samples").SetValue(
        $this, $Samples
    )
}

$BitsPerSample =
    if ($this.BitsPerSample) { $this.BitsPerSample } 
    else { 32 }

$audioFormat = 
    if ($this.AudioFormat) { $this.AudioFormat } 
    else { 3 }

[byte[]]$NewData = @(
    if ($audioFormat -eq 1) {
        switch ($BitsPerSample) {
            8 {[Wave.Sound]::EncodeByte($samples)}
            16 {[Wave.Sound]::EncodeInt16($samples)}
            32 {[Wave.Sound]::EncodeInt32($samples)}
        }
    }
    elseif ($audioFormat -eq 3) {
        [Wave.Sound]::EncodeFloat($samples)
    }       
)

# Set our new data
$This.Data = $newData
# This will invalidate our samples, 
# so cache the sample data we just passed.
$this | 
    Add-Member NoteProperty '#Samples' $samples -Force

return $this




<#
.SYNOPSIS
    Gets the closest note
.DESCRIPTION
    Gets the closest letter for a Note's fundamental frequency.
    
    Notes can be played _many_ ways, but this provides a simple identifier for each note.

#>
if ($this.Frequency -is 'Wave.Frequency') {
    return $this.Frequency.Letter
} else {
    $frequency = @($this.Frequency)[0]

    if ($frequency -and $frequency.pstypenames -notcontains 'Frequency') {
        $frequency.pstypenames.Add('Frequency')        
    }

    $frequency.Letter
}
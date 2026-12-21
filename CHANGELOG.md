# Wave Changes

## Wave 0.2

### Make waves with PowerShell!

We can make and manipulate raw audio in PowerShell!

~~~PowerShell
# We can just play notes
wave note CAFE play
~~~

~~~PowerShell
# We can just play notes in a lower octave
wave note cafe play
~~~

~~~PowerShell
# We can play notes in letter number format
wave note D4E4C4C3G3 play
~~~

~~~PowerShell
# We can play notes on an instrument in letter number format
wave instrument @('supersaw') note D4 E4 C4 C3 G3 play
~~~


~~~PowerShell
# We can sweep
wave -Samples (
    [Wave.Sound]::Sine(($a4,$a5), 0.42)
) play
~~~

~~~PowerShell
# We can play in stereo
wave -Stereo @(
    ,(wave note CaFe).Samples
    ,(wave note cAfE).Samples
) play
~~~

~~~PowerShell
# We can sweep in stereo
wave -Stereo @(
    ,[double[]][Wave.Sound]::Sine(($a4,$a5), 0.42)
    ,[double[]][Wave.Sound]::Sine(($a5,$a4), 0.42)
) play
~~~

We can use PowerShell events to trigger sounds.

This lets us construct custom sound effects we can trigger whenever we want,
and allows us to easily construct an audio vocabulary.

~~~PowerShell
# Let's make a bleep
$subscribe = Register-EngineEvent -SourceIdentifier Bleep -Action {
    wave -Samples (
        [Wave.Sound]::Sine(($a4,$a5), 0.42)
    ) play
}
New-Event -SourceIdentifier Bleep
Get-EventSubscriber -SourceIdentifier Bleep | Unregister-Event
~~~

~~~PowerShell
# Let's make a bloop
$subscribe = Register-EngineEvent -SourceIdentifier Bloop -Action {
    wave -Samples (
        [Wave.Sound]::Sine(($a5,$a4), 0.42)
    ) play
}
New-Event -SourceIdentifier Bloop
Get-EventSubscriber -SourceIdentifier Bloop | Unregister-Event
~~~

~~~PowerShell
# This sweep may sound like "what"
$subscribe = Register-EngineEvent -SourceIdentifier What -Action {
    wave -Samples (
        [Wave.Sound]::Sawtooth(($e3,$e4), 0.42)
    ) play
}
New-Event -SourceIdentifier What
Get-EventSubscriber -SourceIdentifier What | Unregister-Event
~~~

~~~PowerShell
# This sweep may sound like "what the"
$subscribe = Register-EngineEvent -SourceIdentifier WhatThe -Action {
    wave -Samples @(
        [Wave.Sound]::Sawtooth(($e3,$e4), 0.42)
        [Wave.Sound]::Sawtooth(($e4,$e3), 0.3)
    ) play
}
New-Event -SourceIdentifier WhatThe
Get-EventSubscriber -SourceIdentifier WhatThe | Unregister-Event
~~~

~~~PowerShell
# This sweep may sound like "wtf"
$subscribe = Register-EngineEvent -SourceIdentifier WTF -Action {
    wave -Samples @(
        [Wave.Sound]::Sawtooth(($e3,$e4), 0.42)
        [Wave.Sound]::Sawtooth(($e4,$e3), 0.3)
        [Wave.Sound]::Sawtooth(($a4,($a4 - 10)), 0.42)
    ) play
}
New-Event -SourceIdentifier WTF
Get-EventSubscriber -SourceIdentifier WTF | Unregister-Event
~~~

We can now make waves with PowerShell!

Have fun!
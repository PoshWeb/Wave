<#
.SYNOPSIS
    Jingle Bells
.DESCRIPTION
    Jingle Bells
.NOTES
    Written in DECPS, played with Wave.
#>


$e = [char]27

$jingleBellsTune = @(
    "$e[3;8;12;12,~"
    "$e[3;16;12,~"
    "$e[3;8;12;12,~"
    "$e[3;16;12,~"
    "$e[3;8;12;15,~"
    "$e[3;12;8,~"
    "$e[3;4;10,~"
    "$e[3;24;12,~"
    "$e[3;8;0;13;13,~"
    "$e[3;12;13,~"
    "$e[3;4;13,~"
    "$e[3;8;13;12;12,~"
    "$e[3;4;12;12,~"
    "$e[3;8;15;15;13;10,~"
    "$e[3;24;8,~"
    "$e[3;8;0,~"
)

wave title "Jingle Bells" decps $jingleBellsTune
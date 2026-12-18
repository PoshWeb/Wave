Write-FormatView -TypeName Wave.Melody -Property Notes -Wrap -VirtualProperty @{
    "Notes" =  {$_.Notes -join [Environment]::NewLine}
}

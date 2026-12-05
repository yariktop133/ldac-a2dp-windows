# Isolated command mocks: never reads or modifies a real certificate store.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\certificate.ps1"
& {
    $script:exists = $true
    $script:corrupt = $false
    $script:removed = @()
    $script:fingerprint = '0123456789ABCDEF0123456789ABCDEF01234567'
    function Test-Path { param($LiteralPath) return $script:exists }
    function New-Object {
        param($TypeName, $ArgumentList)
        if ($script:corrupt) { throw 'Invalid DER' }
        return [pscustomobject]@{Thumbprint=$script:fingerprint; Subject='CN=LdacA2dp Test'}
    }
    function Remove-Item { param($LiteralPath, $ErrorAction) $script:removed += $LiteralPath }
    function Assert($Condition, $Message) { if (-not $Condition) { throw $Message } }
    $WarningPreference = 'SilentlyContinue'
    Remove-LdacPackageCertificate 'package.cer'
    Assert ($script:removed.Count -eq 2) 'Unexpected removal count'
    Assert ($script:removed[0] -ceq "Cert:\LocalMachine\Root\$script:fingerprint") 'Root removal is not exact'
    Assert ($script:removed[1] -ceq "Cert:\LocalMachine\TrustedPublisher\$script:fingerprint") 'Publisher removal is not exact'
    $script:removed = @(); $script:exists = $false
    Remove-LdacPackageCertificate 'missing.cer'
    Assert ($script:removed.Count -eq 0) 'Missing certificate removed trust'
    $script:exists = $true; $script:corrupt = $true
    Remove-LdacPackageCertificate 'corrupt.cer'
    Assert ($script:removed.Count -eq 0) 'Corrupt certificate removed trust'
    $script:corrupt = $false; $script:fingerprint = '..\*'
    Remove-LdacPackageCertificate 'unexpected.cer'
    Assert ($script:removed.Count -eq 0) 'Invalid fingerprint removed trust'
}
Write-Host 'Package certificate removal boundary tests passed; no real stores accessed.'

# Only remove trust for the certificate actually shipped with this installation.
function Remove-LdacPackageCertificate([string]$CertificateFile) {
    if (-not (Test-Path -LiteralPath $CertificateFile)) {
        Write-Warning 'Package certificate missing; leaving certificate stores unchanged.'
        return
    }
    try {
        $certificate = New-Object Security.Cryptography.X509Certificates.X509Certificate2 -ArgumentList $CertificateFile
        $thumbprint = $certificate.Thumbprint
        if ($thumbprint -notmatch '^[0-9A-Fa-f]{40}$') { throw 'Unexpected certificate thumbprint.' }
    } catch {
        Write-Warning 'Cannot read package certificate; leaving certificate stores unchanged.'
        return
    }
    foreach ($store in 'Root', 'TrustedPublisher') {
        Remove-Item -LiteralPath "Cert:\LocalMachine\$store\$thumbprint" -ErrorAction SilentlyContinue
    }
}

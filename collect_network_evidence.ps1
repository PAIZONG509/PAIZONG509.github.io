<#
.SYNOPSIS
    Collect the network-analysis evidence for CSI205TC question 2.

.DESCRIPTION
    Runs the four text-based tests required by the coursework (DNS, latency,
    route, HTTP/TLS timing) against the deployed site, prints the output and
    saves it to a timestamped .txt file. Paste the numbers into sections
    3.4-3.7 of the report, or screenshot the console for the appendix.

    The script is deliberately defensive: CDN edges frequently rate-limit or
    drop ICMP, so a failing `ping` is recorded as a result ("ICMP filtered")
    rather than treated as an error, and a TCP-connect timing plus curl's
    per-phase breakdown are measured as fallbacks that always work.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\collect_network_evidence.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\collect_network_evidence.ps1 -Domain paizong509.github.io
#>

param(
    [string]$Domain = "paizong509.github.io",
    [string]$OutDir = (Join-Path $PSScriptRoot "network_evidence")
)

$ErrorActionPreference = "Continue"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$log = Join-Path $OutDir "network_evidence_$stamp.txt"

function Write-Section([string]$title) {
    $bar = "=" * 78
    "" | Tee-Object -FilePath $log -Append | Out-Host
    $bar | Tee-Object -FilePath $log -Append | Out-Host
    $title | Tee-Object -FilePath $log -Append | Out-Host
    $bar | Tee-Object -FilePath $log -Append | Out-Host
}

function Write-Line([string]$text) {
    $text | Tee-Object -FilePath $log -Append | Out-Host
}

Write-Section "CSI205TC question 2 - network evidence"
Write-Line ("domain     : " + $Domain)
Write-Line ("generated  : " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss"))
Write-Line ("computer   : " + $env:COMPUTERNAME)
Write-Line ("windows    : " + (Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue).Caption)

# ---------------------------------------------------------------- 1. DNS
Write-Section "1a. nslookup (default resolver)"
(nslookup $Domain 2>&1 | Out-String).TrimEnd() | Tee-Object -FilePath $log -Append | Out-Host

Write-Section "1b. nslookup (public resolver 8.8.8.8)"
(nslookup $Domain 8.8.8.8 2>&1 | Out-String).TrimEnd() | Tee-Object -FilePath $log -Append | Out-Host

Write-Section "1c. nslookup AAAA (IPv6)"
(nslookup -type=AAAA $Domain 2>&1 | Out-String).TrimEnd() | Tee-Object -FilePath $log -Append | Out-Host

Write-Section "1d. Resolve-DnsName (structured, shows TTL)"
try {
    (Resolve-DnsName $Domain -ErrorAction Stop | Format-Table -AutoSize | Out-String).TrimEnd() |
        Tee-Object -FilePath $log -Append | Out-Host
} catch {
    ("Resolve-DnsName failed: " + $_.Exception.Message) | Tee-Object -FilePath $log -Append | Out-Host
}

# ---------------------------------------------------------------- 2. latency
Write-Section "2a. ping -n 10 (ICMP echo)"
$pingOut = & ping -n 10 $Domain 2>&1 | Out-String
$pingOut.TrimEnd() | Tee-Object -FilePath $log -Append | Out-Host
if ($pingOut -match "100% loss" -or $pingOut -match "100% ") {
    Write-Line ""
    Write-Line "RESULT: no ICMP reply. That is normal for a CDN edge and is itself a"
    Write-Line "        finding for the report (section 3.5): reachability at the network"
    Write-Line "        layer and at the application layer are different questions."
    Write-Line "        Quote the TCP RTT from test 2b as the latency instead."
}

Write-Section "2b. TCP connect time to port 443, five attempts (always works)"
$tcpTimes = @()
for ($i = 1; $i -le 5; $i++) {
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $watch = [System.Diagnostics.Stopwatch]::StartNew()
        $client.Connect($Domain, 443)
        $watch.Stop()
        $ms = [math]::Round($watch.Elapsed.TotalMilliseconds, 1)
        $client.Close()
        $tcpTimes += $ms
        Write-Line ("  attempt " + $i + " : " + $ms + " ms")
        Start-Sleep -Milliseconds 250
    }
    catch {
        Write-Line ("  attempt " + $i + " : failed - " + $_.Exception.Message)
    }
}
if ($tcpTimes.Count -gt 0) {
    $stats = $tcpTimes | Measure-Object -Minimum -Maximum -Average
    Write-Line ""
    Write-Line ("  TCP connect min / avg / max : " + $stats.Minimum + " / " +
                [math]::Round($stats.Average, 1) + " / " + $stats.Maximum + " ms")
    Write-Line "  One TCP connect costs one round trip, so RTT ~= the average above."
    # Measure-Object -StandardDeviation only exists in PowerShell 7, so the
    # standard deviation is computed by hand for Windows PowerShell 5.1.
    $avg = ($tcpTimes | Measure-Object -Average).Average
    $jitter = 0
    if ($tcpTimes.Count -gt 1) {
        $variance = ($tcpTimes | ForEach-Object { [math]::Pow($_ - $avg, 2) } |
                     Measure-Object -Average).Average
        $jitter = [math]::Round([math]::Sqrt($variance), 1)
    }
    Write-Line ("  jitter (standard deviation) : " + $jitter + " ms")
}

Write-Section "2c. HTTPS phase breakdown with curl (DNS / TCP / TLS / TTFB / total)"
$curl = Get-Command curl.exe -ErrorAction SilentlyContinue
if ($curl) {
    for ($i = 1; $i -le 3; $i++) {
        $fmt = "  run " + $i + " : dns=%{time_namelookup}s tcp=%{time_connect}s tls=%{time_appconnect}s ttfb=%{time_starttransfer}s total=%{time_total}s http=%{http_code}`n"
        (curl.exe -s -o NUL -w $fmt ("https://" + $Domain + "/") 2>&1) |
            Tee-Object -FilePath $log -Append | Out-Host
        Start-Sleep -Milliseconds 300
    }
    Write-Line ""
    Write-Line "  tls - tcp   = TLS handshake cost (1 RTT on TLS 1.3, 2 on TLS 1.2)"
    Write-Line "  ttfb - tls  = HTTP request + server think time"
    Write-Line "  Compare with the DevTools waterfall: the phases should match."
} else {
    Write-Line "curl.exe not found - use the DevTools waterfall for the phase breakdown."
}

Write-Section "2d. Test-NetConnection port 443 (connection succeeds?)"
try {
    (Test-NetConnection -ComputerName $Domain -Port 443 -InformationLevel Detailed -ErrorAction Stop |
        Out-String).TrimEnd() | Tee-Object -FilePath $log -Append | Out-Host
} catch {
    ("Test-NetConnection failed: " + $_.Exception.Message) | Tee-Object -FilePath $log -Append | Out-Host
}

# ---------------------------------------------------------------- 3. route
Write-Section "3a. tracert -d -4 (no reverse DNS, IPv4, max 20 hops)"
$traceOut = & tracert -d -4 -h 20 -w 800 $Domain 2>&1 | Out-String
$traceOut.TrimEnd() | Tee-Object -FilePath $log -Append | Out-Host
$stars = ([regex]::Matches($traceOut, "\*\s+\*\s+\*")).Count
if ($stars -gt 0) {
    Write-Line ""
    Write-Line ("RESULT: " + $stars + " hop(s) did not answer. A '*' on an intermediate hop")
    Write-Line "        usually means the router does not send ICMP time-exceeded; the path"
    Write-Line "        is still fine if later hops answer (see section 3.6)."
}

# ---------------------------------------------------------------- 4. summary
Write-Section "4. numbers to quote in sections 3.4-3.7"
$ips = @()
try {
    $ips = @(Resolve-DnsName $Domain -Type A -ErrorAction Stop |
             Where-Object { $_.IPAddress } |
             ForEach-Object { $_.IPAddress })
} catch { }

Write-Line ("  domain            : " + $Domain)
if ($ips.Count -gt 0) {
    Write-Line ("  A records (" + $ips.Count + ")     : " + ($ips -join ", "))
    Write-Line ("  first edge        : " + $ips[0])
} else {
    Write-Line "  A records         : resolution failed - is the site deployed yet?"
}
if ($tcpTimes.Count -gt 0) {
    Write-Line ("  TCP RTT (avg)     : " + [math]::Round(($tcpTimes | Measure-Object -Average).Average, 1) + " ms")
}
Write-Line ""
Write-Line ("log saved to : " + $log)
Write-Line ""
Write-Line "Next: capture with Wireshark using the checklist in report appendix C,"
Write-Line "      then paste these numbers into sections 3.4-3.7."

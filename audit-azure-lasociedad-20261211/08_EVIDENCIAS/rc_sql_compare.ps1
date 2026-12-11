$ErrorActionPreference = 'Continue'
function Out-Line([string]$k, [string]$v) { Write-Output ("{0}={1}" -f $k, (($v -replace "[\r\n]+"," ") -replace "\s+"," ").Trim()) }
Out-Line 'HOST' $env:COMPUTERNAME
Out-Line 'CONHOZ' (Test-Path 'C:\Windows\Temp\conhoz.exe')
$names = @('tcp all','deny tcp 445','deny tcp 139','tcpall')
$rules = @(Get-NetFirewallRule -PolicyStore PersistentStore -ErrorAction SilentlyContinue | Where-Object { $names -contains $_.DisplayName })
Out-Line 'RULES' (($rules | ForEach-Object { $_.DisplayName }) -join ',')
Get-NetConnectionProfile | ForEach-Object { Out-Line 'NET' ("{0};{1}" -f $_.InterfaceAlias, $_.NetworkCategory) }
Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object { $_.ServerAddresses } | ForEach-Object { Out-Line 'DNS' ($_.ServerAddresses -join ',') }
Get-NetFirewallProfile | ForEach-Object { Out-Line 'FW' ("{0};{1}" -f $_.Name, $_.Enabled) }
Out-Line 'DONE' 'sql'

$ErrorActionPreference = 'Continue'
function Out-Line([string]$k, [string]$v) { Write-Output ("{0}={1}" -f $k, (($v -replace "[\r\n]+"," ") -replace "\s+"," ")) }
Out-Line 'NOW' (Get-Date).ToString('o')
Out-Line 'TZ' ([TimeZoneInfo]::Local.Id)
Out-Line 'UTCNOW' (Get-Date).ToUniversalTime().ToString('o')
Get-NetFirewallProfile | ForEach-Object { Out-Line 'FWPROFILE' ("{0};Enabled={1};In={2};Out={3}" -f $_.Name, $_.Enabled, $_.DefaultInboundAction, $_.DefaultOutboundAction) }
Get-NetConnectionProfile | ForEach-Object { Out-Line 'NETPROFILE' ("{0};{1};{2};v4={3};v6={4}" -f $_.InterfaceAlias, $_.Name, $_.NetworkCategory, $_.IPv4Connectivity, $_.IPv6Connectivity) }
Get-DnsClientServerAddress | Where-Object { $_.ServerAddresses } | ForEach-Object { Out-Line 'DNS' ("{0};{1};{2}" -f $_.InterfaceAlias, $_.AddressFamily, ($_.ServerAddresses -join ',')) }
$want = @('tcp all','deny tcp 445','deny tcp 139','tcpall')
Get-NetFirewallRule -PolicyStore PersistentStore -ErrorAction SilentlyContinue | Where-Object { $want -contains $_.DisplayName -or $want -contains $_.Name } | ForEach-Object {
  $port = $_ | Get-NetFirewallPortFilter
  $addr = $_ | Get-NetFirewallAddressFilter
  Out-Line 'RULE' ("{0};Name={1};Enabled={2};Dir={3};Action={4};Profile={5};Proto={6};LPort={7};RPort={8};LAddr={9};RAddr={10}" -f $_.DisplayName, $_.Name, $_.Enabled, $_.Direction, $_.Action, $_.Profile, $port.Protocol, ($port.LocalPort -join ','), ($port.RemotePort -join ','), ($addr.LocalAddress -join ','), ($addr.RemoteAddress -join ','))
}
Get-ScheduledTask -ErrorAction SilentlyContinue | ForEach-Object {
  $acts = @($_.Actions)
  $txt = ($acts | ForEach-Object { "{0} {1}" -f $_.Execute, $_.Arguments }) -join ' || '
  if ($txt -match 'netsh|deny tcp 445|tcp all|tcpall') {
    $info = $_ | Get-ScheduledTaskInfo -ErrorAction SilentlyContinue
    $last = ''; $next=''; $res=''
    if ($info) { $last=$info.LastRunTime.ToString('o'); $next=$info.NextRunTime.ToString('o'); $res=$info.LastTaskResult }
    Out-Line 'TASK' ("{0}{1};State={2};Author={3};Last={4};Result={5};Next={6};Cmd={7}" -f $_.TaskPath, $_.TaskName, $_.State, $_.Author, $last, $res, $next, $txt)
  }
}
Out-Line 'AUDIT_PROCESS' (auditpol /get /subcategory:"Process Creation" | Out-String)
Out-Line 'DONE' 'rc1'

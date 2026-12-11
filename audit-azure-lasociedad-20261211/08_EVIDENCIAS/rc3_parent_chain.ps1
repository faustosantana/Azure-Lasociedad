$ErrorActionPreference = 'Continue'
function Out-Line([string]$k, [string]$v) { Write-Output ("{0}={1}" -f $k, (($v -replace "[\r\n]+"," ") -replace "\s+"," ").Trim()) }
try {
  $xpath = "*[System[(EventID=4688) and TimeCreated[timediff(@SystemTime) <= 43200000]] and EventData[Data[@Name='NewProcessName']='C:\Windows\SysWOW64\netsh.exe']]"
  $evs = @(Get-WinEvent -LogName Security -FilterXPath $xpath -ErrorAction Stop)
  Out-Line 'NETSH_N' $evs.Count
  foreach ($e in $evs) {
    $x=[xml]$e.ToXml(); $map=@{}; foreach($d in $x.Event.EventData.Data){$map[$d.Name]=[string]$d.'#text'}
    Out-Line 'NETSH' ("{0};Parent={1};PPid={2}" -f $e.TimeCreated.ToString('HH:mm:ss'), $map['ParentProcessName'], $map['ProcessId'])
  }
} catch { Out-Line 'NETSH_ERR' $_.Exception.Message }
try {
  $xpath = "*[System[(EventID=4688) and TimeCreated[timediff(@SystemTime) <= 43200000]] and EventData[Data[@Name='NewProcessName']='C:\Windows\SysWOW64\cmd.exe']]"
  $evs = @(Get-WinEvent -LogName Security -FilterXPath $xpath -ErrorAction Stop)
  Out-Line 'CMD_N' $evs.Count
  foreach ($e in ($evs | Select-Object -First 20)) {
    $x=[xml]$e.ToXml(); $map=@{}; foreach($d in $x.Event.EventData.Data){$map[$d.Name]=[string]$d.'#text'}
    Out-Line 'CMD' ("{0};Parent={1};NewPid={2};Cmd={3}" -f $e.TimeCreated.ToString('HH:mm:ss'), $map['ParentProcessName'], $map['NewProcessId'], $map['CommandLine'])
  }
} catch { Out-Line 'CMD_ERR' $_.Exception.Message }
$fwlog = Get-WinEvent -ListLog 'Microsoft-Windows-Windows Firewall With Advanced Security/Firewall'
Out-Line 'FWLOG' ("records={0};enabled={1}" -f $fwlog.RecordCount, $fwlog.IsEnabled)
$oldest = Get-WinEvent -LogName 'Microsoft-Windows-Windows Firewall With Advanced Security/Firewall' -MaxEvents 1 -Oldest -ErrorAction SilentlyContinue
if ($oldest) { Out-Line 'FWLOG_OLDEST' ("{0};Id={1}" -f $oldest.TimeCreated.ToString('o'), $oldest.Id) }
$nplog = Get-WinEvent -ListLog 'Microsoft-Windows-NetworkProfile/Operational'
Out-Line 'NPLOG' ("records={0}" -f $nplog.RecordCount)
$npold = Get-WinEvent -LogName 'Microsoft-Windows-NetworkProfile/Operational' -MaxEvents 1 -Oldest -ErrorAction SilentlyContinue
if ($npold) { Out-Line 'NPLOG_OLDEST' ("{0};Id={1};Msg={2}" -f $npold.TimeCreated.ToString('o'), $npold.Id, $npold.Message.Substring(0,[Math]::Min(160,$npold.Message.Length))) }
Out-Line 'DONE' 'rc3'

$ErrorActionPreference = 'Continue'
function Out-Line([string]$k, [string]$v) { Write-Output ("{0}={1}" -f $k, (($v -replace "[\r\n]+"," ") -replace "\s+"," ").Trim()) }
$since = (Get-Date).AddHours(-10)
try {
  $xpath = "*[System[(EventID=4688) and TimeCreated[timediff(@SystemTime) <= 36000000]] and EventData[Data[@Name='NewProcessName']='C:\Windows\SysWOW64\netsh.exe']]"
  $evs = @(Get-WinEvent -LogName Security -FilterXPath $xpath -ErrorAction Stop)
  Out-Line 'NETSH4688_COUNT' $evs.Count
  foreach ($e in ($evs | Select-Object -First 12)) {
    $x = [xml]$e.ToXml()
    $map = @{}
    foreach ($d in $x.Event.EventData.Data) { $map[$d.Name] = [string]$d.'#text' }
    Out-Line 'NETSH4688' ("{0};Parent={1};Cmd={2};User={3};Pid={4};PPid={5}" -f $e.TimeCreated.ToString('o'), $map['ParentProcessName'], $map['CommandLine'], $map['SubjectUserName'], $map['NewProcessId'], $map['ProcessId'])
  }
} catch { Out-Line 'NETSH4688_ERR' $_.Exception.Message }
try {
  $fe = @(Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-Windows Firewall With Advanced Security/Firewall'; StartTime=$since; Id=2003,2004,2005,2006,2008,2009,2010} -ErrorAction Stop)
  Out-Line 'FWEV_COUNT' $fe.Count
  foreach ($e in ($fe | Select-Object -First 25)) {
    $x = [xml]$e.ToXml()
    $map = @{}
    foreach ($d in $x.Event.EventData.Data) { if ($d.Name) { $map[$d.Name] = [string]$d.'#text' } }
    $rule = $map['RuleName']; if (-not $rule) { $rule = $map['RuleId'] }
    $app = $map['ModifyingApplication']; if (-not $app) { $app = $map['ApplicationPath'] }
    $user = $map['ModifyingUser']
    if ($rule -match '445|139|tcp all|tcpall|TCP' -or $e.Id -in 2003,2008,2009,2010) {
      Out-Line 'FWEV' ("{0};Id={1};Rule={2};App={3};User={4}" -f $e.TimeCreated.ToString('o'), $e.Id, $rule, $app, $user)
    }
  }
} catch { Out-Line 'FWEV_ERR' $_.Exception.Message }
try {
  $ne = @(Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-NetworkProfile/Operational'; StartTime=$since} -ErrorAction Stop | Select-Object -First 15)
  foreach ($e in $ne) {
    Out-Line 'NPEV' ("{0};Id={1};Msg={2}" -f $e.TimeCreated.ToString('o'), $e.Id, $e.Message.Substring(0, [Math]::Min(220, $e.Message.Length)))
  }
} catch { Out-Line 'NPEV_ERR' $_.Exception.Message }
Out-Line 'DONE' 'rc2'

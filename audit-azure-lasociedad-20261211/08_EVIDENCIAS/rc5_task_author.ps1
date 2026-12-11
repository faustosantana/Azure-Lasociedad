$ErrorActionPreference = 'Continue'
function Out-Line([string]$k, [string]$v) { Write-Output ("{0}={1}" -f $k, (($v -replace "[\r\n]+"," ") -replace "\s+"," ").Trim()) }
$xml = Export-ScheduledTask -TaskName 'MyTaska' -ErrorAction SilentlyContinue
if ($xml) {
  $doc = [xml]$xml
  $reg = $doc.Task.RegistrationInfo
  $prin = $doc.Task.Principals.Principal
  $trig = $doc.Task.Triggers.InnerXml
  Out-Line 'TASK_AUTHOR' $reg.Author
  Out-Line 'TASK_DATE' $reg.Date
  Out-Line 'TASK_DESC' $reg.Description
  Out-Line 'TASK_URI' $reg.URI
  Out-Line 'TASK_USER' $prin.UserId
  Out-Line 'TASK_RUNLEVEL' $prin.RunLevel
  Out-Line 'TASK_LOGON' $prin.LogonType
  Out-Line 'TASK_TRIGGER' ($trig.Substring(0, [Math]::Min(500, $trig.Length)))
  $exec = $doc.Task.Actions.Exec
  Out-Line 'TASK_EXEC' ("{0} {1}" -f $exec.Command, $exec.Arguments)
}
$p = Get-CimInstance Win32_Process -Filter "ProcessId=2256" -ErrorAction SilentlyContinue
if ($p) { Out-Line 'PID2256' ("Name={0};PPid={1};Cmd={2}" -f $p.Name, $p.ParentProcessId, $p.CommandLine) } else { Out-Line 'PID2256' 'not-running' }
try {
  $xpath = "*[System[(EventID=4688) and TimeCreated[@SystemTime>='2026-12-10T23:05:00.000Z' and @SystemTime<='2026-12-10T23:20:00.000Z']] and EventData[Data[@Name='NewProcessName']='C:\Windows\Temp\conhoz.exe']]"
  $evs = @(Get-WinEvent -LogName Security -FilterXPath $xpath -ErrorAction Stop)
  Out-Line 'INSTALL_N' $evs.Count
  foreach ($e in $evs) {
    $x=[xml]$e.ToXml(); $map=@{}; foreach($d in $x.Event.EventData.Data){$map[$d.Name]=[string]$d.'#text'}
    Out-Line 'INSTALL4688' ("{0};Parent={1};User={2}" -f $e.TimeCreated.ToString('o'), $map['ParentProcessName'], $map['SubjectUserName'])
  }
} catch { Out-Line 'INSTALL4688_ERR' $_.Exception.Message }
try {
  $evs = @(Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-TaskScheduler/Operational'; Id=106,140,141; StartTime=(Get-Date '2026-12-10 18:00'); EndTime=(Get-Date '2026-12-10 20:30')} -ErrorAction Stop)
  Out-Line 'TSCHED_N' $evs.Count
  foreach ($e in ($evs | Select-Object -First 15)) {
    Out-Line 'TSCHED' ("{0};Id={1};Msg={2}" -f $e.TimeCreated.ToString('o'), $e.Id, $e.Message.Substring(0,[Math]::Min(240,$e.Message.Length)))
  }
} catch { Out-Line 'TSCHED_ERR' $_.Exception.Message }
try {
  $evs = @(Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4698; StartTime=(Get-Date '2026-12-10 18:00'); EndTime=(Get-Date '2026-12-10 20:30')} -ErrorAction Stop)
  Out-Line 'E4698_N' $evs.Count
  foreach ($e in ($evs | Select-Object -First 8)) { Out-Line 'E4698' ("{0};{1}" -f $e.TimeCreated.ToString('o'), $e.Message.Substring(0,[Math]::Min(240,$e.Message.Length))) }
} catch { Out-Line 'E4698_ERR' $_.Exception.Message }
Out-Line 'DONE' 'rc5'

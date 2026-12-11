$ErrorActionPreference = 'Continue'
function Out-Line([string]$k, [string]$v) { Write-Output ("{0}={1}" -f $k, (($v -replace "[\r\n]+"," ") -replace "\s+"," ").Trim()) }
$xpath = "*[System[(EventID=4688) and TimeCreated[@SystemTime>='2026-12-10T23:10:35.000Z' and @SystemTime<='2026-12-10T23:10:55.000Z']] and EventData[Data[@Name='NewProcessName']='C:\Windows\SysWOW64\cmd.exe']]"
try {
  $evs = @(Get-WinEvent -LogName Security -FilterXPath $xpath -ErrorAction Stop)
  Out-Line 'CMDN' $evs.Count
  foreach ($e in $evs) {
    $xml=[xml]$e.ToXml(); $map=@{}; foreach($d in $xml.Event.EventData.Data){$map[$d.Name]=[string]$d.'#text'}
    Out-Line 'CMD' ("{0};Parent={1};User={2}" -f $e.TimeCreated.ToString('HH:mm:ss'), $map['ParentProcessName'], $map['SubjectUserName'])
  }
} catch { Out-Line 'CMD_ERR' $_.Exception.Message }
foreach ($n in @('ok','Mysa1','Mysa2')) {
  $t = Get-ScheduledTask -TaskName $n
  $a = @($t.Actions)[0]
  Out-Line 'ARGS' ("{0};{1};{2}" -f $n, $a.Execute, $a.Arguments)
}
Out-Line 'DONE' 'rc7'

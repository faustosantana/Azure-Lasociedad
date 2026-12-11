$ErrorActionPreference = 'Continue'
function Out-Line([string]$k, [string]$v) { Write-Output ("{0}={1}" -f $k, (($v -replace "[\r\n]+"," ") -replace "\s+"," ").Trim()) }
$x = [xml](Export-ScheduledTask -TaskName 'MyTaska')
Out-Line 'AUTHOR' $x.Task.RegistrationInfo.Author
Out-Line 'DATE' $x.Task.RegistrationInfo.Date
foreach ($n in @('oka','ok','Mysa1','Mysa2')) {
  $t = Get-ScheduledTask -TaskName $n -ErrorAction SilentlyContinue
  if (-not $t) { Out-Line 'OTHERTASK' "$n missing"; continue }
  $exec = (@($t.Actions) | ForEach-Object { $_.Execute }) -join ','
  Out-Line 'OTHERTASK' ("{0};State={1};Exec={2}" -f $n, $t.State, $exec)
}
try {
  $xpath = "*[System[(EventID=4688) and TimeCreated[@SystemTime>='2026-12-10T23:10:20.000Z' and @SystemTime<='2026-12-10T23:11:20.000Z']]]"
  $evs = @(Get-WinEvent -LogName Security -FilterXPath $xpath -ErrorAction Stop)
  $hit = $evs | Where-Object { $_.Message -match 'schtasks\.exe|Appefs|conhoz\.exe' }
  Out-Line 'WIN_N' $evs.Count
  foreach ($e in ($hit | Select-Object -First 8)) {
    $xml=[xml]$e.ToXml(); $map=@{}; foreach($d in $xml.Event.EventData.Data){$map[$d.Name]=[string]$d.'#text'}
    Out-Line 'HIT' ("{0};New={1};Parent={2};User={3}" -f $e.TimeCreated.ToString('HH:mm:ss'), $map['NewProcessName'], $map['ParentProcessName'], $map['SubjectUserName'])
  }
} catch { Out-Line 'HIT_ERR' $_.Exception.Message }
Out-Line 'DONE' 'rc6'

$ErrorActionPreference = 'Continue'
function Out-Line([string]$k, [string]$v) { Write-Output ("{0}={1}" -f $k, (($v -replace "[\r\n]+"," ") -replace "\s+"," ").Trim()) }
$p = 'C:\Windows\Temp\conhoz.exe'
Out-Line 'EXISTS' (Test-Path $p)
if (Test-Path $p) {
  $i = Get-Item $p
  Out-Line 'FILE' ("Len={0};Created={1};Modified={2};Accessed={3}" -f $i.Length, $i.CreationTime.ToString('o'), $i.LastWriteTime.ToString('o'), $i.LastAccessTime.ToString('o'))
  $acl = Get-Acl $p
  Out-Line 'OWNER' $acl.Owner
  $h = Get-FileHash $p -Algorithm SHA256
  Out-Line 'SHA256' $h.Hash
  $sig = Get-AuthenticodeSignature $p
  Out-Line 'SIG' ("Status={0};Signer={1}" -f $sig.Status, $sig.SignerCertificate.Subject)
  $vi = $i.VersionInfo
  Out-Line 'VER' ("File={0};Product={1};Company={2};Desc={3};Orig={4}" -f $vi.FileVersion, $vi.ProductName, $vi.CompanyName, $vi.FileDescription, $vi.OriginalFilename)
}
Get-ChildItem 'C:\Windows\Temp\conhoz*' -ErrorAction SilentlyContinue | ForEach-Object { Out-Line 'TEMPMATCH' ("{0};Len={1};Created={2};Modified={3}" -f $_.FullName, $_.Length, $_.CreationTime.ToString('o'), $_.LastWriteTime.ToString('o')) }
try {
  $xpath = "*[System[(EventID=4688) and TimeCreated[timediff(@SystemTime) <= 43200000]] and EventData[Data[@Name='NewProcessName']='C:\Windows\Temp\conhoz.exe']]"
  $evs = @(Get-WinEvent -LogName Security -FilterXPath $xpath -ErrorAction Stop)
  Out-Line 'CONHOZ_N' $evs.Count
  foreach ($e in ($evs | Select-Object -First 8)) {
    $x=[xml]$e.ToXml(); $map=@{}; foreach($d in $x.Event.EventData.Data){$map[$d.Name]=[string]$d.'#text'}
    Out-Line 'CONHOZ' ("{0};Parent={1};User={2};Pid={3}" -f $e.TimeCreated.ToString('HH:mm:ss'), $map['ParentProcessName'], $map['SubjectUserName'], $map['NewProcessId'])
  }
} catch { Out-Line 'CONHOZ_ERR' $_.Exception.Message }
Get-ScheduledTask -ErrorAction SilentlyContinue | ForEach-Object {
  $txt = (@($_.Actions) | ForEach-Object { "{0} {1}" -f $_.Execute, $_.Arguments }) -join ' || '
  if ($txt -match 'conhoz') { Out-Line 'TASK' ("{0}{1};State={2};{3}" -f $_.TaskPath, $_.TaskName, $_.State, $txt) }
}
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'conhoz.exe' -or $_.ExecutablePath -eq $p } | ForEach-Object { Out-Line 'LIVE' ("Pid={0};PPid={1};Cmd={2}" -f $_.ProcessId, $_.ParentProcessId, $_.CommandLine) }
Out-Line 'DONE' 'rc4'

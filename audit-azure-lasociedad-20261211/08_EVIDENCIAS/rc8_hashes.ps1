$ErrorActionPreference = 'Continue'
$paths = @(
  'C:\Windows\System\upsupx3.exe',
  'C:\Windows\inf\aspnet\lsma22.exe',
  'C:\Windows\debug\ok.dat',
  'C:\Windows\debug\item.dat',
  'C:\Windows\Temp\conhoz.exe'
)
foreach ($p in $paths) {
  if (-not (Test-Path $p)) { Write-Output ("MISSING={0}" -f $p); continue }
  $i = Get-Item $p
  $h = Get-FileHash $p -Algorithm SHA256
  $s = Get-AuthenticodeSignature $p
  Write-Output ("FILE={0};Len={1};Created={2};SHA256={3};Sig={4}" -f $p, $i.Length, $i.CreationTime.ToString('o'), $h.Hash, $s.Status)
}
Write-Output 'DONE=rc8'

param([ValidateSet('Setup','Start','Session','Cleanup','Recover','Features','Analyze')][string]$Action,[switch]$CheckOnly,[switch]$SessionWorker,[string]$MonitorLogPrefix)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Install-Common.ps1')
if($SessionWorker){
 $env:AC8_MONITOR_LOG_PREFIX=$MonitorLogPrefix
 $utf8=[Text.UTF8Encoding]::new($false)
 $sinks=@{}
 $status=[pscustomobject]@{ExitCode=0}
 try{
  foreach($suffix in @('.log','.error.log')){
   $stream=[IO.File]::Open($MonitorLogPrefix+$suffix,'Append','Write','Read')
   $sinks[$suffix]=[pscustomobject]@{File=$stream;Full=$false}
  }
  & {
   try{& (Join-Path $PSScriptRoot 'Start-ModSession.ps1')}
   catch{$status.ExitCode=1;Show-AC8Problem $_ $PSScriptRoot $Action}
  } 6>&1 5>&1 4>&1 3>&1 2>&1 | ForEach-Object {
   $sink=if($_ -is [Management.Automation.ErrorRecord]){$sinks['.error.log']}else{$sinks['.log']}
   if(!$sink.Full){
    $line=[string]$_
    if($line.Length -gt 8192){$line=$line.Substring(0,8192)}
    $bytes=$utf8.GetBytes($line+[Environment]::NewLine)
    if($sink.File.Length+$bytes.Length -gt 1MB-128){
     $sink.Full=$true
     $bytes=$utf8.GetBytes("Log size limit reached. Session monitoring continues.`r`n")
    }
    $sink.File.Write($bytes,0,$bytes.Length)
    $sink.File.Flush()
   }
  }
 }finally{foreach($sink in $sinks.Values){$sink.File.Dispose()}}
 exit $status.ExitCode
}
# The session monitor must outlive the visible Steam bridge console.
if($Action -eq 'Session' -and !$CheckOnly -and !$SessionWorker){
 $logs=Join-Path $PSScriptRoot 'diagnostics'
 New-Item -ItemType Directory -Path $logs -Force | Out-Null
 $prefix=Join-Path $logs ('session-monitor-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
 $arguments='-NoProfile -ExecutionPolicy Bypass -File "'+$PSCommandPath+'" -Action Session -SessionWorker -MonitorLogPrefix "'+$prefix+'"'
 foreach($suffix in @('.log','.error.log')){[IO.File]::Create($prefix+$suffix).Dispose()}
 $worker=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arguments -WindowStyle Hidden -PassThru
 Write-Host 'MOD 会话监控已启动，下面实时显示启动与退出日志。'
 Write-Host ('日志位置：'+$prefix+'.log')
 $readers=New-Object Collections.Generic.List[IO.StreamReader]
 try{
  foreach($path in @(($prefix+'.log'),($prefix+'.error.log'))){
   $stream=New-Object IO.FileStream($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
   $readers.Add((New-Object IO.StreamReader($stream,[Text.Encoding]::UTF8,$true)))
  }
  do{
   $finished=$worker.WaitForExit(200)
   foreach($reader in $readers){while(!$reader.EndOfStream){Write-Host $reader.ReadLine()}}
  }while(!$finished)
  # Flush redirected output after process termination before the final drain.
  $worker.WaitForExit()
  foreach($reader in $readers){while(!$reader.EndOfStream){Write-Host $reader.ReadLine()}}
 }finally{foreach($reader in $readers){$reader.Dispose()}}
 exit $worker.ExitCode
}

try {
 if($CheckOnly -and $Action -ne 'Session'){throw 'CheckOnly is supported only for Session.'}
 switch($Action){
  'Setup' {& (Join-Path $PSScriptRoot 'Setup.ps1')}
  'Start' {& (Join-Path $PSScriptRoot 'Launch-AC8-via-Steam.ps1')}
  'Session' {& (Join-Path $PSScriptRoot 'Start-ModSession.ps1') -CheckOnly:$CheckOnly}
  'Cleanup' {& (Join-Path $PSScriptRoot 'Launch-Offline.ps1') -CleanupOnly}
  'Recover' {& (Join-Path $PSScriptRoot 'Recover-Cleanup.ps1') -Interactive}
  'Features' {& (Join-Path $PSScriptRoot 'Choose-Features.ps1')}
  'Analyze' {& (Join-Path $PSScriptRoot 'Analyze-Latest.ps1')}
 }
 exit 0
}catch{if($CheckOnly){Write-Host ('CHECK FAILED: '+$_.Exception.Message)}else{Show-AC8Problem $_ $PSScriptRoot $Action};exit 1}

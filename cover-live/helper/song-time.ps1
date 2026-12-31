# Reads the song position from Windows and shares it with the wallpaper
# only on this PC (http://localhost:8974). Close the window to stop it.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$type = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
$task = $asTask.MakeGenericMethod($type).Invoke($null, @($type::RequestAsync()))
$task.Wait() | Out-Null
$manager = $task.Result

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add('http://localhost:8974/')
$listener.Start()
Write-Host 'Running. Keep this window open (you can minimize it).'

while ($listener.IsListening) {
    $context = $listener.GetContext()
    try {
        $data = @{ position = 0; duration = 0; playing = $false }
        $session = $manager.GetCurrentSession()
        if ($session) {
            $line = $session.GetTimelineProperties()
            $playing = "$($session.GetPlaybackInfo().PlaybackStatus)" -eq 'Playing'
            $position = $line.Position.TotalSeconds
            if ($playing) { $position += ([DateTimeOffset]::Now - $line.LastUpdatedTime).TotalSeconds }
            $duration = ($line.EndTime - $line.StartTime).TotalSeconds
            $data = @{ position = [math]::Min($position, $duration); duration = $duration; playing = $playing }
        }
        $bytes = [Text.Encoding]::UTF8.GetBytes(($data | ConvertTo-Json -Compress))
        $context.Response.Headers.Add('Access-Control-Allow-Origin', '*')
        $context.Response.ContentType = 'application/json'
        $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    } catch {
        Write-Host $_.Exception.Message
    } finally {
        try { $context.Response.Close() } catch {}
    }
}

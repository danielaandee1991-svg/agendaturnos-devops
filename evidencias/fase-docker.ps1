param(
  [Parameter(Mandatory=$true)][ValidateSet('arranque','carga','estabilidad','cierre')][string]$Fase,
  [Parameter(Mandatory=$true)][string]$Titulo,
  [Parameter(Mandatory=$true)][string]$Marca
)

$docker = 'C:\Program Files\Docker\Docker\resources\bin\docker.exe'
$proyecto = 'C:\Users\danie\Desktop\agendaturnos-devops'
$ev = Join-Path $proyecto 'evidencias'
$c = 'agendaturnos-web'
Set-Location $proyecto
$Host.UI.RawUI.WindowTitle = $Titulo
try {
  $raw = $Host.UI.RawUI
  $buf = $raw.BufferSize; $buf.Width = 140; $buf.Height = 3000; $raw.BufferSize = $buf
  $win = $raw.WindowSize; $win.Width = 140; $win.Height = 58; $raw.WindowSize = $win
} catch { }
Clear-Host

function Hora { (Get-Date).ToString('HH:mm:ss') }
function Comando([string]$texto) { Write-Host ("PS> " + $texto) -ForegroundColor Cyan }
function CodigoHttp([string]$url) { (& curl.exe -s -o NUL -w '%{http_code}' $url) }
function EsperarSano {
  for ($i = 0; $i -lt 30; $i++) {
    $s = & $docker inspect -f '{{.State.Health.Status}}' $c 2>$null
    if ($s -eq 'healthy') { return $true }
    Start-Sleep -Seconds 2
  }
  return $false
}

Start-Transcript -Path (Join-Path $ev ("salida-" + $Fase + ".txt")) -Force | Out-Null
Write-Host ('Fase: ' + $Fase + ' | inicio ' + (Hora)) -ForegroundColor Yellow
Write-Host ''

switch ($Fase) {
  'arranque' {
    Comando 'docker compose down'
    & $docker compose down
    Write-Host ''
    Comando 'docker compose up -d --build'
    & $docker compose up -d --build
    Write-Host ''
    $sano = EsperarSano
    Write-Host ('Estado healthy alcanzado: ' + $sano + ' (' + (Hora) + ')')
    Write-Host ''
    Comando 'docker compose ps'
    & $docker compose ps | Out-Host
    Write-Host ''
    Comando 'docker stats --no-stream   # medicion 1: servicio recien iniciado'
    Write-Host ('Hora de la medicion: ' + (Hora))
    & $docker stats --no-stream | Out-Host
    Write-Host ''
    Comando 'curl -s -o NUL -w "%{http_code}" http://localhost:8080/verificacion.html'
    Write-Host ('HTTP ' + (CodigoHttp 'http://localhost:8080/verificacion.html'))
    Comando 'curl -s http://localhost:8080/verificacion.html  (linea con el estado)'
    (& curl.exe -s http://localhost:8080/verificacion.html) | Select-String -Pattern 'Servicio operativo' | ForEach-Object { $_.Line.Trim() }
  }
  'carga' {
    Comando 'solicitudes controladas: 20 x / y 20 x /verificacion.html'
    $ok1 = 0; $ok2 = 0
    for ($i = 0; $i -lt 20; $i++) { if ((CodigoHttp 'http://localhost:8080/') -eq '200') { $ok1++ } }
    for ($i = 0; $i -lt 20; $i++) { if ((CodigoHttp 'http://localhost:8080/verificacion.html') -eq '200') { $ok2++ } }
    Write-Host ('Respuestas 200 a /: ' + $ok1 + ' de 20')
    Write-Host ('Respuestas 200 a /verificacion.html: ' + $ok2 + ' de 20')
    Write-Host ('Fin de la carga: ' + (Hora))
    Write-Host ''
    Comando 'docker stats --no-stream   # medicion 2: tras 40 solicitudes'
    & $docker stats --no-stream | Out-Host
    Write-Host ('Hora: ' + (Hora))
    Write-Host ''
    Write-Host 'Periodo sin solicitudes de usuario: 120 s ...'
    Start-Sleep -Seconds 120
    Comando 'docker stats --no-stream   # medicion 3: tras 120 s sin solicitudes'
    & $docker stats --no-stream | Out-Host
    Write-Host ('Hora: ' + (Hora))
    Write-Host ''
    Comando 'docker logs --tail 45 agendaturnos-web'
    & $docker logs --tail 45 $c
  }
  'estabilidad' {
    Comando 'accesos controlados: 5 x /, 5 x /verificacion.html, 3 x /ruta-inexistente'
    for ($i = 0; $i -lt 5; $i++) { CodigoHttp 'http://localhost:8080/' | Out-Null }
    for ($i = 0; $i -lt 5; $i++) { CodigoHttp 'http://localhost:8080/verificacion.html' | Out-Null }
    for ($i = 0; $i -lt 3; $i++) { CodigoHttp 'http://localhost:8080/ruta-inexistente' | Out-Null }
    Write-Host ('Accesos realizados: ' + (Hora))
    Write-Host ''
    Comando 'docker logs --tail 30 agendaturnos-web'
    & $docker logs --tail 30 $c
    Write-Host ''
    Comando 'docker logs agendaturnos-web > evidencias/logs-completos.txt'
    & $docker logs $c > (Join-Path $ev 'logs-completos.txt') 2>&1
    Write-Host ('Lineas en el log completo: ' + ((Get-Content (Join-Path $ev 'logs-completos.txt')).Count))
  }
  'cierre' {
    Comando 'docker compose down'
    & $docker compose down
    Write-Host ''
    Comando 'docker compose ps'
    & $docker compose ps
    Write-Host ''
    Comando 'docker ps -a --filter name=agendaturnos'
    & $docker ps -a --filter name=agendaturnos
  }
}

Write-Host ''
Write-Host ('Fin de la fase: ' + (Hora)) -ForegroundColor Green
Stop-Transcript | Out-Null
New-Item -ItemType File -Path (Join-Path $ev ('.marca-' + $Marca)) -Force | Out-Null


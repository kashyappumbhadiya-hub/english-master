# English Master — PowerShell Local Server
# Windows na koi bhi PC par run thay — extra install nahi joiye!
# Run: Right-click → "Run with PowerShell" ya terminal ma: powershell -File serve.ps1

$port = 8080
$root = $PSScriptRoot

# Get local IP
$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notmatch 'Loopback' -and $_.IPAddress -ne '127.0.0.1' } | Select-Object -First 1).IPAddress

Write-Host ""
Write-Host "  ╔═══════════════════════════════════════════════╗" -ForegroundColor Magenta
Write-Host "  ║      📖 English Master — Server Ready!        ║" -ForegroundColor Magenta
Write-Host "  ╠═══════════════════════════════════════════════╣" -ForegroundColor Magenta
Write-Host "  ║                                               ║" -ForegroundColor Magenta
Write-Host "  ║  PC:   http://localhost:$port                  ║" -ForegroundColor Cyan
if ($ip) {
Write-Host "  ║  📱:   http://${ip}:$port               ║" -ForegroundColor Yellow
}
Write-Host "  ║                                               ║" -ForegroundColor Magenta
Write-Host "  ╠═══════════════════════════════════════════════╣" -ForegroundColor Magenta
Write-Host "  ║  Phone ma app install karva:                  ║" -ForegroundColor Magenta
Write-Host "  ║  1. PC ane phone same WiFi par rakhvo         ║" -ForegroundColor White
Write-Host "  ║  2. Phone browser ma upar nu URL type karo    ║" -ForegroundColor White
Write-Host "  ║  3. Menu ma 'Add to Home Screen' tap karo     ║" -ForegroundColor White
Write-Host "  ║                                               ║" -ForegroundColor Magenta
Write-Host "  ║  Server bandh karva: Ctrl+C                   ║" -ForegroundColor Gray
Write-Host "  ╚═══════════════════════════════════════════════╝" -ForegroundColor Magenta
Write-Host ""

# Open browser
Start-Process "http://localhost:$port"

# MIME types
$mimeTypes = @{
    '.html' = 'text/html; charset=utf-8'
    '.js'   = 'application/javascript; charset=utf-8'
    '.json' = 'application/json; charset=utf-8'
    '.png'  = 'image/png'
    '.jpg'  = 'image/jpeg'
    '.svg'  = 'image/svg+xml'
    '.ico'  = 'image/x-icon'
    '.css'  = 'text/css; charset=utf-8'
    '.txt'  = 'text/plain; charset=utf-8'
    '.webmanifest' = 'application/manifest+json'
}

# Create HTTP listener
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://+:$port/")

try {
    $listener.Start()
} catch {
    Write-Host "  ⚠️  Port $port blocked! Trying with localhost only..." -ForegroundColor Yellow
    $listener = New-Object System.Net.HttpListener
    $listener.Prefixes.Add("http://localhost:$port/")
    $listener.Start()
}

Write-Host "  ✅ Server running! Waiting for requests..." -ForegroundColor Green
Write-Host ""

try {
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response
        
        $urlPath = $request.Url.LocalPath
        if ($urlPath -eq '/') { $urlPath = '/index.html' }
        
        $filePath = Join-Path $root $urlPath.TrimStart('/')
        
        if (Test-Path $filePath -PathType Leaf) {
            $ext = [System.IO.Path]::GetExtension($filePath).ToLower()
            $contentType = if ($mimeTypes.ContainsKey($ext)) { $mimeTypes[$ext] } else { 'application/octet-stream' }
            
            $bytes = [System.IO.File]::ReadAllBytes($filePath)
            $response.ContentType = $contentType
            $response.ContentLength64 = $bytes.Length
            $response.StatusCode = 200
            
            # Add headers for PWA
            $response.Headers.Add("Access-Control-Allow-Origin", "*")
            $response.Headers.Add("Cache-Control", "no-cache")
            $response.Headers.Add("Service-Worker-Allowed", "/")
            
            $response.OutputStream.Write($bytes, 0, $bytes.Length)
            
            $timestamp = Get-Date -Format "HH:mm:ss"
            Write-Host "  [$timestamp] 200 $urlPath" -ForegroundColor Green
        } else {
            # SPA fallback - serve index.html
            $indexPath = Join-Path $root 'index.html'
            if (Test-Path $indexPath) {
                $bytes = [System.IO.File]::ReadAllBytes($indexPath)
                $response.ContentType = 'text/html; charset=utf-8'
                $response.ContentLength64 = $bytes.Length
                $response.StatusCode = 200
                $response.OutputStream.Write($bytes, 0, $bytes.Length)
                
                $timestamp = Get-Date -Format "HH:mm:ss"
                Write-Host "  [$timestamp] 200 $urlPath (fallback)" -ForegroundColor Yellow
            } else {
                $response.StatusCode = 404
                $msg = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found")
                $response.OutputStream.Write($msg, 0, $msg.Length)
                
                $timestamp = Get-Date -Format "HH:mm:ss"
                Write-Host "  [$timestamp] 404 $urlPath" -ForegroundColor Red
            }
        }
        
        $response.Close()
    }
} finally {
    $listener.Stop()
    Write-Host "`n  👋 Server stopped." -ForegroundColor Gray
}

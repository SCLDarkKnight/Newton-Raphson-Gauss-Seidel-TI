# Regenera "Flujo de Potencia.tns" a partir de "Flujo de Potencia.lua".
#
# Uso (desde cualquier carpeta):
#   powershell -ExecutionPolicy Bypass -File herramientas\construir_tns.ps1
#
# Si luna.exe no esta en esta carpeta, lo compila desde el codigo fuente
# oficial (https://github.com/ndless-nspire/Luna). Para eso hacen falta
# git y gcc con zlib (por ejemplo los que trae Strawberry Perl).

$ErrorActionPreference = "Stop"

$aqui  = Split-Path -Parent $MyInvocation.MyCommand.Path
$raiz  = Split-Path -Parent $aqui
$luna  = Join-Path $aqui "luna.exe"
$lua   = Join-Path $raiz "Flujo de Potencia.lua"
$tns   = Join-Path $raiz "Flujo de Potencia.tns"

if (-not (Test-Path $lua)) { throw "No se encontro '$lua'" }

if (-not (Test-Path $luna)) {
    Write-Host "luna.exe no esta; compilando desde el codigo fuente..."
    $tmp = Join-Path $env:TEMP ("luna-" + [guid]::NewGuid().ToString("N"))
    git clone --depth 1 https://github.com/ndless-nspire/Luna.git $tmp
    Push-Location $tmp
    try {
        & gcc -O2 -Wall -DNOCRYPT -DUSE_FILE32API -Wno-unused-parameter `
              -Iminizip-1.1 -o luna.exe `
              luna.c minizip-1.1/zip.c minizip-1.1/ioapi.c DES.c -lz
        if ($LASTEXITCODE -ne 0) { throw "Fallo la compilacion de Luna" }
        Copy-Item (Join-Path $tmp "luna.exe") $luna
    } finally {
        Pop-Location
        Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
    }
}

& $luna $lua $tns
if ($LASTEXITCODE -ne 0) { throw "Luna devolvio el codigo $LASTEXITCODE" }

$kb = [math]::Round((Get-Item $tns).Length / 1KB, 1)
Write-Host "Listo: '$tns' ($kb KB)"

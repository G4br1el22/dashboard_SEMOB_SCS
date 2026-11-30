# Sobe a API e abre o painel no navegador padrao.
#
# Uso, na pasta do projeto:
#   .\abrir-semob            dados reais (precisa do arquivo backend\.env)
#   .\abrir-semob -demo      dados ficticios, sem banco
#   .\abrir-semob -rede      libera o acesso de outros aparelhos da mesma rede (TV, celular)
#   .\abrir-semob -parar     encerra os servidores
param([switch]$Demo, [switch]$Rede, [switch]$Parar, [switch]$Reiniciar, [switch]$SemNavegador)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $raiz
$python = Join-Path $raiz '.venv\Scripts\python.exe'
$pastaLocal = Join-Path $raiz 'backend\local'

function Stop-ComAviso([string[]]$Linhas) {
    Write-Host ''
    foreach ($linha in $Linhas) { Write-Host "  $linha" }
    Write-Host ''
    exit 1
}

# So encerra o processo se ele for mesmo a API deste projeto.
function Stop-Servidor([string]$ArquivoDeEstado) {
    if (!(Test-Path -LiteralPath $ArquivoDeEstado)) { return }
    $estado = Get-Content -LiteralPath $ArquivoDeEstado -Raw | ConvertFrom-Json
    $processo = Get-CimInstance Win32_Process -Filter "ProcessId = $($estado.pid)"
    if ($processo -and $processo.ExecutablePath -like (Join-Path $raiz '.venv\*') -and $processo.CommandLine -like '*backend.main:app*') {
        Stop-Process -Id $estado.pid -Force
        for ($tentativa = 0; $tentativa -lt 30; $tentativa++) {
            if (!(Get-NetTCPConnection -LocalPort $estado.port -State Listen -ErrorAction SilentlyContinue)) { break }
            Start-Sleep -Milliseconds 100
        }
    }
    Remove-Item -LiteralPath $ArquivoDeEstado -Force
}

function Test-Servidor([string]$Url, [string]$Fonte) {
    try {
        $saude = Invoke-RestMethod "$Url/api/health" -TimeoutSec 2
        return ($saude.status -eq 'ok' -and $saude.fonte -eq $Fonte)
    } catch { return $false }
}

if ($Parar) {
    if (Test-Path -LiteralPath $pastaLocal) {
        foreach ($arquivo in Get-ChildItem -LiteralPath $pastaLocal -Filter 'server-*.json') { Stop-Servidor $arquivo.FullName }
    }
    Write-Host '  Servidores SEMOB encerrados.'
    exit
}

# ---------------------------------------------------------------- conferencias
if (!(Test-Path -LiteralPath $python) -or !(Test-Path -LiteralPath (Join-Path $raiz 'frontend\build\web\index.html'))) {
    Stop-ComAviso 'O projeto ainda nao foi preparado nesta maquina.', 'Rode primeiro:  .\instalar'
}
if (!$Demo) {
    $arquivoEnv = Join-Path $raiz 'backend\.env'
    if (!(Test-Path -LiteralPath $arquivoEnv)) {
        Stop-ComAviso 'Nao achei o arquivo backend\.env, que tem a conexao com o banco.',
                      'Coloque o arquivo .env recebido do grupo dentro da pasta backend e rode de novo.',
                      'Para abrir sem o banco, com dados ficticios:  .\abrir-semob -demo'
    }
    $uri = Select-String -LiteralPath $arquivoEnv -Pattern '^\s*MONGODB_URI\s*=\s*(\S+)' | Select-Object -First 1
    if (!$uri -or $uri.Line -like '*USUARIO:SENHA*') {
        Stop-ComAviso 'O arquivo backend\.env esta sem o endereco do banco (MONGODB_URI).',
                      'Substitua pelo arquivo .env recebido do grupo e rode de novo.'
    }
}

New-Item -ItemType Directory -Path $pastaLocal -Force | Out-Null
if ($Demo) { $porta = 8766; $fonte = 'demo'; $rotulo = 'dados ficticios' }
else { $porta = 8765; $fonte = 'mongo'; $rotulo = 'dados reais' }
$url = "http://127.0.0.1:$porta"
$arquivoDeEstado = Join-Path $pastaLocal "server-$fonte.json"

# Reinicia quando pedido ou quando o servidor em pe esta em outro modo de rede.
$noAr = Test-Servidor $url $fonte
if ($noAr -and (Test-Path -LiteralPath $arquivoDeEstado)) {
    $estado = Get-Content -LiteralPath $arquivoDeEstado -Raw | ConvertFrom-Json
    if ($Reiniciar -or ([bool]$estado.rede -ne [bool]$Rede)) {
        Stop-Servidor $arquivoDeEstado
        $noAr = $false
    }
}

if (!$noAr) {
    if (Get-NetTCPConnection -LocalPort $porta -State Listen -ErrorAction SilentlyContinue) {
        Stop-ComAviso "A porta $porta ja esta em uso por outro programa.", 'Feche esse programa (ou rode .\abrir-semob -parar) e tente de novo.'
    }
    if (!$Demo) {
        Write-Host '  Conferindo a conexao com o banco...'
        $antes = $ErrorActionPreference
        $ErrorActionPreference = 'SilentlyContinue'
        & $python -c "from backend.config.database import Settings, connect; connect(Settings.load()).admin.command('ping')" *> $null
        $conectou = ($LASTEXITCODE -eq 0)
        $ErrorActionPreference = $antes
        if (!$conectou) {
            Stop-ComAviso 'Nao foi possivel conectar ao banco. As causas mais comuns:',
                          '  - o IP desta rede nao esta liberado no MongoDB Atlas (quem administra o banco precisa liberar);',
                          '  - o computador esta sem internet;',
                          '  - o arquivo backend\.env esta incompleto ou desatualizado.',
                          'Para abrir com dados ficticios enquanto isso:  .\abrir-semob -demo'
        }
    }
    $env:SEMOB_SOURCE = $fonte
    if ($Rede) { $escuta = '0.0.0.0'; $env:SEMOB_HOSTS = '*' }
    else { $escuta = '127.0.0.1'; Remove-Item Env:SEMOB_HOSTS -ErrorAction SilentlyContinue }
    $processo = Start-Process -FilePath $python -ArgumentList @('-m', 'uvicorn', 'backend.main:app', '--host', $escuta, '--port', "$porta") `
        -WorkingDirectory $raiz -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $pastaLocal "server-$fonte.log") -RedirectStandardError (Join-Path $pastaLocal "server-$fonte-error.log")
    @{ pid = $processo.Id; port = $porta; source = $fonte; url = $url; rede = [bool]$Rede } | ConvertTo-Json | Set-Content -LiteralPath $arquivoDeEstado
    for ($tentativa = 0; $tentativa -lt 60; $tentativa++) {
        Start-Sleep -Milliseconds 250
        if (Test-Servidor $url $fonte) { $noAr = $true; break }
    }
    if (!$noAr) {
        Stop-ComAviso 'A API nao subiu.', "Veja o motivo em backend\local\server-$fonte-error.log"
    }
}

Write-Host ''
Write-Host "  SEMOB aberto em $url ($rotulo)" -ForegroundColor Green
if ($Rede) {
    $ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.PrefixOrigin -in 'Dhcp', 'Manual' -and $_.IPAddress -notlike '169.*' } | Select-Object -First 1).IPAddress
    if ($ip) { Write-Host "  Em outros aparelhos da mesma rede: http://${ip}:$porta" }
}
Write-Host '  Para encerrar:  .\abrir-semob -parar'
Write-Host ''
if (!$SemNavegador) { Start-Process $url }

# Prepara o projeto depois do clone: Python, ambiente virtual, dependencias,
# Flutter, compilacao do aplicativo e testes. Tudo fica dentro da pasta do projeto;
# a unica coisa instalada na maquina, se faltar, e o proprio Python.
#
# Uso, na pasta do projeto:
#   .\instalar              prepara tudo
#   .\instalar -SemTestes   pula a etapa de testes
param([string]$FlutterSdk, [switch]$SemTestes)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $raiz

$VersaoPython = '3.13'
$VersaoFlutter = '3.47.9'
$InstaladorPython = 'https://www.python.org/ftp/python/3.13.5/python-3.13.5-amd64.exe'
$venvPython = Join-Path $raiz '.venv\Scripts\python.exe'
$FlutterLocal = Join-Path $raiz '.tools\flutter'
$MarcaFlutter = Join-Path $raiz '.tools\flutter-baixado.txt'
$inicio = Get-Date

$etapas = @(
    [pscustomobject]@{ Nome = "Python $VersaoPython"; Estado = 'pendente'; Nota = '' },
    [pscustomobject]@{ Nome = 'Ambiente virtual (.venv)'; Estado = 'pendente'; Nota = '' },
    [pscustomobject]@{ Nome = 'Dependencias da API'; Estado = 'pendente'; Nota = '' },
    [pscustomobject]@{ Nome = "Flutter $VersaoFlutter"; Estado = 'pendente'; Nota = '' },
    [pscustomobject]@{ Nome = 'Aplicativo compilado'; Estado = 'pendente'; Nota = '' },
    [pscustomobject]@{ Nome = 'Testes'; Estado = 'pendente'; Nota = '' }
)

function Show-Painel([switch]$Limpar) {
    if ($Limpar) { try { Clear-Host } catch {} }
    Write-Host ''
    Write-Host '  SEMOB - Painel de Operacao do Transporte' -ForegroundColor Cyan
    Write-Host "  Instalacao em $raiz"
    Write-Host ''
    $numero = 0
    foreach ($etapa in $etapas) {
        $numero++
        switch ($etapa.Estado) {
            'ok'        { $marca = '[ ok ]'; $cor = 'Green' }
            'andamento' { $marca = '[ .. ]'; $cor = 'Yellow' }
            'erro'      { $marca = '[erro]'; $cor = 'Red' }
            'pulou'     { $marca = '[ -- ]'; $cor = 'DarkGray' }
            default     { $marca = '[    ]'; $cor = 'DarkGray' }
        }
        Write-Host "  $marca " -ForegroundColor $cor -NoNewline
        Write-Host ('{0}. {1,-26} {2}' -f $numero, $etapa.Nome, $etapa.Nota)
    }
    Write-Host ''
}

# Roda uma etapa, atualiza o painel e para a instalacao se ela falhar.
# A etapa escreve em $script:Nota o que deve aparecer ao lado do nome.
function Invoke-Etapa([int]$Indice, [scriptblock]$Acao) {
    $etapa = $etapas[$Indice]
    $etapa.Estado = 'andamento'
    $script:Nota = ''
    $script:Pulou = $false
    Show-Painel -Limpar
    try {
        & $Acao | Out-Host
        if ($script:Pulou) { $etapa.Estado = 'pulou' } else { $etapa.Estado = 'ok' }
        $etapa.Nota = $script:Nota
    } catch {
        $etapa.Estado = 'erro'
        $etapa.Nota = $_.Exception.Message
        Show-Painel
        Write-Host "  A instalacao parou na etapa $($Indice + 1). Veja a mensagem acima, corrija e rode .\instalar de novo." -ForegroundColor Red
        Write-Host '  O que ja foi feito e reaproveitado.'
        Write-Host ''
        exit 1
    }
}

function Assert-Saida([string]$Oque) {
    if ($LASTEXITCODE -ne 0) { throw "Falha em: $Oque" }
}

# ---------------------------------------------------------------- Python
function Get-VersaoPython([string]$Exe) {
    $antes = $ErrorActionPreference
    $ErrorActionPreference = 'SilentlyContinue'
    $versao = $null
    try { $versao = & $Exe -c "import sys; print('%d.%d' % sys.version_info[:2])" 2>$null } catch {}
    $ErrorActionPreference = $antes
    if (!$versao) { return $null }
    return "$versao".Trim()
}

function Find-Python {
    $candidatos = @()
    $antes = $ErrorActionPreference
    $ErrorActionPreference = 'SilentlyContinue'
    if (Get-Command py -ErrorAction SilentlyContinue) {
        try { $doLancador = & py "-$VersaoPython" -c "import sys; print(sys.executable)" 2>$null } catch {}
        if ($doLancador) { $candidatos += "$doLancador".Trim() }
    }
    $ErrorActionPreference = $antes
    $noPath = Get-Command python -ErrorAction SilentlyContinue
    if ($noPath) { $candidatos += $noPath.Source }
    $pasta = 'Python' + $VersaoPython.Replace('.', '')
    $candidatos += (Join-Path $env:LOCALAPPDATA "Programs\Python\$pasta\python.exe")
    $candidatos += (Join-Path $env:ProgramFiles "$pasta\python.exe")
    foreach ($candidato in $candidatos) {
        if ($candidato -and (Test-Path -LiteralPath $candidato) -and ((Get-VersaoPython $candidato) -eq $VersaoPython)) {
            return $candidato
        }
    }
    return $null
}

function Install-Python {
    Write-Host "  O Python $VersaoPython nao foi encontrado nesta maquina."
    Write-Host '  Ele e necessario para criar o ambiente do projeto e sera instalado so para o seu usuario.'
    $resposta = Read-Host '  Instalar agora? [S/n]'
    if ($resposta -and $resposta.Trim().ToLower().StartsWith('n')) {
        throw "Instale o Python $VersaoPython (python.org) e rode .\instalar de novo."
    }
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        & winget install --exact --id "Python.Python.$VersaoPython" --scope user --silent --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -eq 0) { return }
        Write-Host '  O winget nao concluiu. Tentando o instalador do python.org...'
    }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $destino = Join-Path $raiz '.tools\python-instalador.exe'
    New-Item -ItemType Directory -Path (Split-Path -Parent $destino) -Force | Out-Null
    Invoke-WebRequest -Uri $InstaladorPython -OutFile $destino -UseBasicParsing
    $assinatura = Get-AuthenticodeSignature -LiteralPath $destino
    if ($assinatura.Status -ne 'Valid' -or $assinatura.SignerCertificate.Subject -notlike '*Python Software Foundation*') {
        Remove-Item -LiteralPath $destino -Force
        throw 'O instalador baixado nao tem a assinatura da Python Software Foundation.'
    }
    $processo = Start-Process -FilePath $destino -ArgumentList '/passive', 'InstallAllUsers=0', 'PrependPath=0', 'Include_launcher=1', 'Include_test=0' -Wait -PassThru
    Remove-Item -LiteralPath $destino -Force
    if ($processo.ExitCode -ne 0) { throw 'O instalador do Python nao concluiu.' }
}

# ---------------------------------------------------------------- Flutter
function Find-Flutter {
    $lista = @()
    if ($FlutterSdk) { $lista += $FlutterSdk }
    $anotado = Join-Path $raiz 'backend\local\flutter-sdk.txt'
    if (Test-Path -LiteralPath $anotado) { $lista += (Get-Content -LiteralPath $anotado -Raw).Trim() }
    foreach ($sdk in $lista) {
        if ($sdk -and (Test-Path -LiteralPath (Join-Path $sdk 'bin\flutter.bat'))) { return $sdk }
    }
    # O Flutter baixado pelo instalador so vale se o download terminou (arquivo de marca).
    if ((Test-Path -LiteralPath $MarcaFlutter) -and ((Get-Content -LiteralPath $MarcaFlutter -Raw).Trim() -eq $VersaoFlutter) -and
        (Test-Path -LiteralPath (Join-Path $FlutterLocal 'bin\flutter.bat'))) { return $FlutterLocal }
    # Um Flutter ja instalado na maquina so serve se for da mesma versao.
    $noPath = Get-Command flutter -ErrorAction SilentlyContinue
    if ($noPath) {
        $sdk = Split-Path -Parent (Split-Path -Parent $noPath.Source)
        $arquivo = Join-Path $sdk 'bin\cache\flutter.version.json'
        if (Test-Path -LiteralPath $arquivo) {
            $versao = (Get-Content -LiteralPath $arquivo -Raw | ConvertFrom-Json).frameworkVersion
            if ($versao -eq $VersaoFlutter) { return $sdk }
        }
    }
    return $null
}

function Test-CompilacaoAtual {
    $saida = Join-Path $raiz 'frontend\build\web\main.dart.js'
    if (!(Test-Path -LiteralPath $saida) -or !(Test-Path -LiteralPath (Join-Path $raiz 'frontend\build\web\index.html'))) { return $false }
    $feito = (Get-Item -LiteralPath $saida).LastWriteTimeUtc
    $fontes = @(Get-Item -LiteralPath (Join-Path $raiz 'frontend\pubspec.yaml'), (Join-Path $raiz 'frontend\pubspec.lock'))
    foreach ($pasta in 'frontend\lib', 'frontend\web') {
        $caminho = Join-Path $raiz $pasta
        if (Test-Path -LiteralPath $caminho) { $fontes += @(Get-ChildItem -LiteralPath $caminho -Recurse -File) }
    }
    return -not ($fontes | Where-Object { $_.LastWriteTimeUtc -gt $feito })
}

# ================================================================ etapas
Invoke-Etapa 0 {
    $script:Python = Find-Python
    if (!$script:Python) {
        Install-Python
        $script:Python = Find-Python
        if (!$script:Python) { throw "O Python $VersaoPython foi instalado, mas nao foi localizado. Feche este terminal, abra outro e rode .\instalar de novo." }
    }
    $script:Nota = $script:Python
}

Invoke-Etapa 1 {
    if ((Test-Path -LiteralPath $venvPython) -and ((Get-VersaoPython $venvPython) -eq $VersaoPython)) {
        $script:Nota = 'ja existia'
        return
    }
    if (Test-Path -LiteralPath (Join-Path $raiz '.venv')) {
        Write-Host '  O .venv existente nao serve (outra versao do Python ou pasta movida). Criando de novo...'
        try { Remove-Item -LiteralPath (Join-Path $raiz '.venv') -Recurse -Force }
        catch { throw 'Nao foi possivel apagar o .venv antigo. Rode .\abrir-semob -parar e tente de novo.' }
    }
    & $script:Python -m venv (Join-Path $raiz '.venv')
    Assert-Saida 'criacao do ambiente virtual'
    $script:Nota = 'criado'
}

Invoke-Etapa 2 {
    $travado = Join-Path $raiz 'backend\requirements-lock.txt'
    $basico = Join-Path $raiz 'backend\requirements.txt'
    if (!(Test-Path -LiteralPath $travado) -and !(Test-Path -LiteralPath $basico)) {
        Write-Host '  backend\requirements.txt nao existe. Criando com as dependencias do projeto...'
        @('fastapi==0.121.0', 'uvicorn==0.38.0', 'pymongo==4.15.4', 'PyJWT==2.10.1', 'python-dotenv==1.2.1', 'lxml==6.0.2',
          'httpx==0.28.1', 'pytest==8.4.2', 'reportlab==4.4.4', 'openpyxl==3.1.5') | Set-Content -LiteralPath $basico -Encoding ASCII
    }
    $arquivo = $travado
    if (!(Test-Path -LiteralPath $arquivo)) { $arquivo = $basico }
    & $venvPython -m pip install --disable-pip-version-check -r $arquivo
    Assert-Saida 'instalacao das dependencias'
    if (!(Test-Path -LiteralPath $travado)) {
        & $venvPython -m pip freeze --disable-pip-version-check | Set-Content -LiteralPath $travado -Encoding ASCII
    }
    $script:Nota = 'dentro do .venv'
}

Invoke-Etapa 3 {
    $script:Flutter = Find-Flutter
    if ($script:Flutter) {
        $script:Nota = $script:Flutter
        return
    }
    if (!(Get-Command git -ErrorAction SilentlyContinue)) { throw 'O Git e necessario para baixar o Flutter. Instale o Git e rode .\instalar de novo.' }
    # Sobra de um download interrompido. O cmd apaga caminhos longos que o PowerShell 5.1 nao consegue.
    if (Test-Path -LiteralPath $FlutterLocal) { & cmd /c rd /s /q "\\?\$FlutterLocal" }
    if (Test-Path -LiteralPath $MarcaFlutter) { Remove-Item -LiteralPath $MarcaFlutter -Force }
    if ($raiz.Length -gt 90) {
        Write-Host '  Aviso: a pasta do projeto esta em um caminho comprido. Se o Flutter falhar, clone o projeto' -ForegroundColor Yellow
        Write-Host '  em um caminho curto (por exemplo C:\semob) e rode .\instalar de novo.' -ForegroundColor Yellow
    }
    Write-Host "  Baixando o Flutter $VersaoFlutter para a pasta .tools do projeto. Sao mais de 1 GB; pode levar varios minutos."
    # O repositorio do Flutter tem caminhos maiores que o limite antigo do Windows.
    & git clone -c core.longpaths=true --depth 1 --branch $VersaoFlutter https://github.com/flutter/flutter.git $FlutterLocal
    Assert-Saida "download do Flutter $VersaoFlutter"
    New-Item -ItemType Directory -Path (Split-Path -Parent $MarcaFlutter) -Force | Out-Null
    Set-Content -LiteralPath $MarcaFlutter -Value $VersaoFlutter -Encoding ASCII
    $script:Flutter = $FlutterLocal
    $script:Nota = $FlutterLocal
}

# O cache de pacotes do Dart tambem fica dentro do projeto.
$env:PUB_CACHE = Join-Path $raiz '.tools\pub-cache'
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$flutter = Join-Path $script:Flutter 'bin\flutter.bat'

Invoke-Etapa 4 {
    Push-Location (Join-Path $raiz 'frontend')
    try {
        & $flutter pub get --enforce-lockfile
        Assert-Saida 'pacotes do aplicativo'
        if (Test-CompilacaoAtual) {
            $script:Nota = 'ja estava atualizado'
            return
        }
        & $flutter build web --release --no-web-resources-cdn --dart-define=USE_MOCK=false
        Assert-Saida 'compilacao do aplicativo'
        $script:Nota = 'frontend\build\web'
    } finally { Pop-Location }
}

Invoke-Etapa 5 {
    if ($SemTestes) {
        $script:Pulou = $true
        $script:Nota = 'pulados (-SemTestes)'
        return
    }
    Push-Location (Join-Path $raiz 'frontend')
    try {
        & $flutter analyze
        Assert-Saida 'analise do aplicativo'
        & $flutter test
        Assert-Saida 'testes do aplicativo'
    } finally { Pop-Location }
    & $venvPython -m pytest -q
    Assert-Saida 'testes da API'
    & $venvPython -m unittest discover -s backend/tools -p test_import_semob.py
    Assert-Saida 'testes do importador'
    $script:Nota = 'todos passaram'
}

Show-Painel -Limpar
$minutos = [math]::Round(((Get-Date) - $inicio).TotalMinutes, 1)
Write-Host "  Instalacao pronta em $minutos min." -ForegroundColor Green
Write-Host ''
if (Test-Path -LiteralPath (Join-Path $raiz 'backend\.env')) {
    Write-Host '  Para abrir o painel com os dados reais:'
    Write-Host '      .\abrir-semob' -ForegroundColor Cyan
} else {
    Write-Host '  Falta o arquivo de configuracao do banco:'
    Write-Host '      1. coloque o arquivo .env recebido do grupo dentro da pasta backend'
    Write-Host '      2. rode  .\abrir-semob' -ForegroundColor Cyan
}
Write-Host ''
Write-Host '  Sem o banco, com dados ficticios:  .\abrir-semob -demo'
Write-Host ''

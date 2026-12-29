# Gera o pacote de áudios, testa, instala no jogo e cria o zip para mandar à guilda.
# Uso: pwsh tools/build.ps1 -Audios "C:\Audios\Contrato" -Guilda "Contrato"
param(
  [Parameter(Mandatory)][string]$Audios,
  [Parameter(Mandatory)][string]$Guilda,
  [string]$AddOns = "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns"
)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot
$dist = Join-Path $root "dist"
if (-not (Test-Path $AddOns)) { throw "Pasta de addons não encontrada: $AddOns" }

$packed = node (Join-Path $PSScriptRoot "pack.mjs") $Audios $Guilda
if ($LASTEXITCODE) { throw "O pacote não foi gerado" }
$packed
$pack = ($packed -split ":")[0] # "Olegverso_guilda: 103 áudios"
$packDist = Join-Path $dist $pack
if (Test-Path $packDist) { Remove-Item $packDist -Recurse -Force }
New-Item -ItemType Directory $packDist | Out-Null
"$pack.toc", "Pack.lua", "Sounds" | ForEach-Object { Copy-Item (Join-Path $root ".." $pack $_) $packDist -Recurse }

$core = Join-Path $dist "Olegverso"
if (Test-Path $core) { Remove-Item $core -Recurse -Force }
New-Item -ItemType Directory $core | Out-Null
"Olegverso.toc", "Bindings.xml", "Core.lua", "Vitals.lua", "Fight.lua", "Art.lua", "News.lua", "Window.lua", "Art", "Libs" | ForEach-Object { Copy-Item (Join-Path $root $_) $core -Recurse }

Push-Location $root
try { luajit tools/test.lua } finally { Pop-Location }
if ($LASTEXITCODE) { throw "Os testes falharam: nada foi instalado" }

foreach ($name in "Olegverso", $pack) {
  $target = Join-Path $AddOns $name
  if (Test-Path $target) { Remove-Item $target -Recurse -Force }
  Copy-Item (Join-Path $dist $name) $target -Recurse
}
# Um zip de cada, para os releases do GitHub, e um com os dois, para mandar à guilda.
foreach ($name in "Olegverso", $pack) {
  $version = (Select-String "^## Version: (\S+)" (Join-Path $dist $name "$name.toc")).Matches[0].Groups[1].Value
  Compress-Archive (Join-Path $dist $name) (Join-Path $dist "$name-$version.zip") -Force
}
$zip = Join-Path $dist "$pack.zip"
Compress-Archive (Join-Path $dist "Olegverso"), (Join-Path $dist $pack) $zip -Force
"Instalado em $AddOns"
"Para a guilda: $zip"

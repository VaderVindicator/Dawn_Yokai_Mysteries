param(
    [Parameter(Mandatory=$true)][string]$Godot,
    [ValidateSet('Demo','QA')][string]$Modo = 'Demo',
    [string]$GodotCopyright = ''
)
$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Godot = (Resolve-Path -LiteralPath $Godot).Path
if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) { throw 'Informe o executavel do editor Godot.' }
# Prefer console companion of the Windows editor, if supplied with the editor.
if ($Godot -notmatch '_console\.exe$') {
    $console = [IO.Path]::Combine([IO.Path]::GetDirectoryName($Godot), [IO.Path]::GetFileNameWithoutExtension($Godot) + '_console.exe')
    if (Test-Path -LiteralPath $console -PathType Leaf) { $Godot = $console }
}
if ($GodotCopyright) { $GodotCopyright = (Resolve-Path -LiteralPath $GodotCopyright).Path }
$stamp = (Get-Date -Format 'yyyyMMdd_HHmmss') + '_' + ([Guid]::NewGuid().ToString('N').Substring(0,8))
$build = Join-Path $Root ('build\Windows_' + $Modo + '_' + $stamp)
$logs = Join-Path $Root ('build\logs_' + $stamp)
New-Item -ItemType Directory -Path $build,$logs -Force | Out-Null
function Run-Godot([string]$Name, [string]$Arguments) {
    $stdout = Join-Path $logs ($Name + '.stdout.txt')
    $stderr = Join-Path $logs ($Name + '.stderr.txt')
    $p = Start-Process -FilePath $Godot -ArgumentList $Arguments -WorkingDirectory $Root -Wait -PassThru -NoNewWindow -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    if ($p.ExitCode -ne 0) { throw "Godot falhou ($Name, codigo $($p.ExitCode)). Logs: $logs" }
    # Some editor/import errors do not propagate to the exit code.
    if (Select-String -Path $stdout,$stderr -Pattern '(?i)(SCRIPT ERROR:|\bERROR:|Parse Error:|Failed to export)' -Quiet) {
        throw "Erros encontrados em $Name. Revise os logs em $logs antes de distribuir."
    }
    return (Get-Content -LiteralPath $stdout -Raw)
}
$version = Run-Godot 'versao' '--version'
if ($version -notmatch '(?m)^4\.7\.2\.stable(?:\.|\s|$)') { throw "Use Godot 4.7.2 stable, a versao validada. Encontrada: $version" }
$null = Run-Godot 'importacao' ('--headless --path "' + $Root + '" --import')
if ($Modo -eq 'Demo') {
    $preset = 'Windows x64 - Demo'; $flag = '--export-release'; $base = 'Dawn_Yokai_Mysteries'
} else {
    $preset = 'Windows x64 - Teste interno'; $flag = '--export-debug'; $base = 'Dawn_Yokai_Mysteries_QA'
}
$exe = Join-Path $build ($base + '.exe')
$pck = Join-Path $build ($base + '.pck')
$null = Run-Godot 'exportacao' ('--headless --path "' + $Root + '" ' + $flag + ' "' + $preset + '" "' + $exe + '"')
foreach ($f in @($exe,$pck)) {
    if (-not (Test-Path -LiteralPath $f -PathType Leaf) -or (Get-Item -LiteralPath $f).Length -eq 0) { throw "Arquivo ausente ou vazio: $f" }
}
# Verify PE machine x64 and PCK magic, not just file extensions.
$stream = [IO.File]::OpenRead($exe)
try {
    $reader = New-Object IO.BinaryReader($stream)
    if ($reader.ReadUInt16() -ne 0x5A4D) { throw 'EXE sem assinatura MZ.' }
    $stream.Position = 0x3C; $pe = $reader.ReadUInt32(); $stream.Position = $pe
    if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne 0x8664) { throw 'EXE nao e PE x64.' }
} finally { $stream.Dispose() }
$stream = [IO.File]::OpenRead($pck)
try { $reader = New-Object IO.BinaryReader($stream); if ($reader.ReadUInt32() -ne 0x43504447) { throw 'PCK sem cabecalho GDPC.' } } finally { $stream.Dispose() }
$info = (Get-Item -LiteralPath $exe).VersionInfo
if ($info.FileVersion -notmatch '^1\.0\.0\.0(?:\s|$)' -or $info.ProductName -notlike 'Dawn: Yokai Mysteries*') {
    throw 'Metadados do EXE nao confirmados. Revise a configuracao de recursos Windows e os logs.'
}
foreach ($doc in @('LEIA-ME.txt','MANUAL.txt','NOTAS_DE_LANCAMENTO.txt','CREDITOS.txt','LICENCAS.txt')) { Copy-Item -LiteralPath (Join-Path $Root ('distribution\' + $doc)) -Destination $build }
if ($GodotCopyright) { Copy-Item -LiteralPath $GodotCopyright -Destination (Join-Path $build 'GODOT_COPYRIGHT.txt') }
else { Write-Warning 'COPYRIGHT.txt oficial do motor ainda nao anexado. Pacote apenas para teste local.' }
# Include any extra DLLs/subfolders emitted by the exporter, not just EXE/PCK.
$manifest = Get-ChildItem -LiteralPath $build -File -Recurse | Sort-Object FullName | ForEach-Object {
    $rel = $_.FullName.Substring($build.Length + 1).Replace('\','/')
    '{0}  {1}' -f (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant(),$rel
}
$manifest | Set-Content -LiteralPath (Join-Path $build 'SHA256SUMS.txt') -Encoding ASCII
$zip = $build + '_1.0.0_CANDIDATO.zip'
Compress-Archive -Path (Join-Path $build '*') -DestinationPath $zip -CompressionLevel Optimal
Write-Host "Candidato criado: $zip" -ForegroundColor Green
Write-Host "Logs: $logs"
Write-Host 'Teste o EXE antes de aprovar. Nao publicar sem validar estabilidade e direitos/licencas.'

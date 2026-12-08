<#
  版本号一致性检查

  同一份版本号要在三个地方出现，漏改任何一处都会跟着成品包发出去：

    AssemblyInfo.cs        AssemblyInformationalVersion —— 源头，编进 exe 属性
    README.md              dist 表里的「当前 x.y.z」
    dist\使用说明.txt      首行「DSH 启动器 vX.Y.Z」—— 直接随成品包发给用户

  实例：v1.0.7 发布后才发现 dist\使用说明.txt 首行还停在 v1.0.6。
  所以把这项检查放进 CI，改版本号时漏了哪一处都会立刻红。

  用法（在本目录执行）：
    pwsh -NoProfile -File check-version.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File check-version.ps1

  退出码：0 = 一致，1 = 不一致或读不到版本号。
#>
param(
  [string]$AssemblyInfoPath = 'AssemblyInfo.cs',
  [string]$ReadmePath = 'README.md',
  [string]$UsagePath = 'dist/使用说明.txt'
)

$ErrorActionPreference = 'Stop'

# 脚本可能从任意工作目录被调用，锚定到自身所在目录
$here = $PSScriptRoot
if (-not $here) { $here = Split-Path -Parent $MyInvocation.MyCommand.Path }
# 相对路径按脚本目录解析；绝对路径（自测时传临时副本）原样使用
function Resolve-Under($p) {
  if ([System.IO.Path]::IsPathRooted($p)) { return [System.IO.Path]::GetFullPath($p) }
  return (Join-Path $here $p)
}
$AssemblyInfoPath = Resolve-Under $AssemblyInfoPath
$ReadmePath = Resolve-Under $ReadmePath
$UsagePath = Resolve-Under $UsagePath

foreach ($f in @($AssemblyInfoPath, $ReadmePath, $UsagePath)) {
  if (-not (Test-Path $f)) {
    Write-Host ('[X] 找不到文件：' + $f) -ForegroundColor Red
    exit 1
  }
}

$ai = Get-Content $AssemblyInfoPath -Raw -Encoding UTF8
$m = [regex]::Match($ai, 'AssemblyInformationalVersion\("([^"]+)"\)')
if (-not $m.Success) {
  Write-Host '[X] AssemblyInfo.cs 里找不到 AssemblyInformationalVersion —— 版本号的源头没了' -ForegroundColor Red
  exit 1
}
$ver = $m.Groups[1].Value

$readme = Get-Content $ReadmePath -Raw -Encoding UTF8
if ($readme -notmatch [regex]::Escape("当前 $ver")) {
  Write-Host ('[X] README.md 的 dist 表版本号不是 ' + $ver) -ForegroundColor Red
  Write-Host '    改 AssemblyInfo.cs 后，README 里「当前 x.y.z」要一起改' -ForegroundColor Yellow
  exit 1
}

$usage = Get-Content $UsagePath -Raw -Encoding UTF8
if ($usage -notmatch ('(?m)^DSH 启动器 v' + [regex]::Escape($ver) + ' ')) {
  Write-Host ('[X] dist\使用说明.txt 首行版本号不是 v' + $ver) -ForegroundColor Red
  Write-Host '    这个文件会随成品包一起发给用户，版本号必须跟着改' -ForegroundColor Yellow
  exit 1
}

Write-Host ('[OK] 三处版本号一致：v' + $ver) -ForegroundColor Green
exit 0

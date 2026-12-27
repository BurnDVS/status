$ErrorActionPreference = 'Continue'
$env:GIT_TERMINAL_PROMPT = '0'
$auth = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("x-access-token:$env:READ_TOKEN"))
$list = @(Get-Content (Join-Path $PSScriptRoot 'repos.json') -Raw | ConvertFrom-Json | ForEach-Object { $_ })
$fail = 0
foreach ($r in $list) {
  $a = @(); if ($r.private) { $a = @('-c', "http.extraheader=AUTHORIZATION: basic $auth") }
  git @a clone -q --filter=blob:none --no-checkout "https://github.com/$($r.repo).git" (Join-Path $env:STATUS_ROOT $r.rel)
  if ($LASTEXITCODE) { $fail++; Write-Host "GAGAL: $($r.repo)" }
}
Write-Host "repo: $($list.Count), gagal: $fail"
if ($fail) { exit 1 }
exit 0
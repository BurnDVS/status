$ErrorActionPreference = 'Continue'
$root = $env:STATUS_ROOT
$env:GIT_TERMINAL_PROMPT = '0'
$env:GCM_INTERACTIVE = 'never'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
function Esc($s) { [System.Net.WebUtility]::HtmlEncode([string]$s) }
function Iso($d) { if ($d) { $d.ToString('yyyy-MM-ddTHH:mm:sszzz') } else { '' } }

$repos = Get-ChildItem -LiteralPath $root -Directory | Where-Object Name -notlike '_*' | ForEach-Object {
  if (Test-Path (Join-Path $_.FullName '.git')) { $_ } else { Get-ChildItem -LiteralPath $_.FullName -Directory | Where-Object { Test-Path (Join-Path $_.FullName '.git') } }
}

$pf = Join-Path $PSScriptRoot 'pages.json'
if (-not (Test-Path $pf) -or ((Get-Date) - (Get-Item $pf).LastWriteTime).TotalHours -gt 24) { & (Join-Path $PSScriptRoot 'pages.ps1') }
$pages = Get-Content $pf -Raw | ConvertFrom-Json
$descs = Get-Content (Join-Path $PSScriptRoot 'desc.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$feed = New-Object System.Collections.ArrayList
$abaikan = @(Get-Content (Join-Path $PSScriptRoot 'abaikan.txt') -ErrorAction SilentlyContinue)
$rows = foreach ($r in ($repos | Where-Object { $abaikan -notcontains $_.FullName.Substring($root.Length + 1) })) {
  $p = $r.FullName
  $fetchOk = $true
  $rel = $p.Substring($root.Length + 1)
  $group = if ($rel.Contains('\')) { $rel.Split('\')[0] } else { $rel }
  $last = git -C $p log -1 --all --format='%cI%x09%s' 2>$null
  $date = $null; $msg = ''
  if ($last) { $a = ([string]$last).Split("`t", 2); $date = [datetimeoffset]::Parse($a[0]).LocalDateTime; $msg = $a[1] }
  $month = 0; if ($last) { $month = [int](git -C $p rev-list --count --all --since='30 days ago' 2>$null) }
  if ($last) {
    foreach ($line in @(git -C $p log --all -10 --format='%cI%x09%s' 2>$null)) {
      $c = $line.Split("`t", 2)
      [void]$feed.Add([pscustomobject]@{ Date=[datetimeoffset]::Parse($c[0]).LocalDateTime; Msg=$c[1]; Where="$group / $($r.Name)"; Site=$pages.$rel })
    }
  }
  $behind = git -C $p rev-list --count 'HEAD..@{u}' 2>$null
  $ahead = git -C $p rev-list --count '@{u}..HEAD' 2>$null
  $dirty = 0
  $url = ([string](git -C $p remote get-url origin 2>$null)) -replace '\.git$', ''
  $age = if ($date) { [int]((Get-Date) - $date).TotalDays } else { $null }
  $state = if (-not $date) { 'Kosong' } elseif ($age -le 30) { 'Aktif' } elseif ($age -le 90) { 'Senyap' } else { 'Lama' }
  [pscustomobject]@{ Rel=$rel; Group=$group; Name=$r.Name; Date=$date; Msg=$msg; Month=$month; Behind=[int]$behind; Ahead=[int]$ahead; Dirty=$dirty; Url=$url; Site=$pages.$rel; State=$state; FetchOk=$fetchOk }
}
$max = [math]::Max(1, ($rows | Measure-Object Month -Maximum).Maximum)

$sb = New-Object Text.StringBuilder
[void]$sb.Append(@'
<!doctype html><html lang="ms"><head><meta charset="utf-8"><meta name="robots" content="noindex"><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="manifest" href="manifest.webmanifest"><meta name="theme-color" content="#6a3df0"><link rel="icon" type="image/png" href="icon-192.png"><link rel="apple-touch-icon" href="apple-touch-icon.png"><title>Status Projek Burn</title>
<style>
*{box-sizing:border-box}
body{font-family:"Segoe UI Variable Display","Segoe UI",sans-serif;color:#3b2f5c;margin:24px auto;max-width:1150px;padding:0 18px 40px;background:radial-gradient(420px 420px at 8% 12%,#ffc9de 0,transparent 70%),radial-gradient(520px 520px at 95% 30%,#bfe3ff 0,transparent 70%),radial-gradient(500px 500px at 30% 90%,#c8f7d8 0,transparent 70%),#efe9ff;background-attachment:fixed}
h1{margin:0 0 10px;font-size:34px;font-weight:800;color:#6a3df0;text-shadow:0 2px 0 #fff,0 5px 0 #cdbcff,0 9px 14px #6a3df044}
h2{display:inline-block;margin:28px 0 14px;font-size:17px;padding:8px 20px;border-radius:30px;background:#ffd166;box-shadow:inset 0 -5px 8px #c9871f55,inset 0 5px 8px #fff9,0 8px 16px #6a4b9933}
section:nth-of-type(6n+2) h2{background:#ff9fc4}section:nth-of-type(6n+3) h2{background:#9fd8ff}section:nth-of-type(6n+4) h2{background:#a8f0b8}section:nth-of-type(6n+5) h2{background:#cdb4ff}section:nth-of-type(6n) h2{background:#ffbe98}
small,.muted{color:#6f658c}a{color:#4a3fd6;text-decoration:none;font-weight:700}
#live{display:inline-block;padding:7px 18px;border-radius:30px;background:#fff;font-weight:600;box-shadow:inset 0 -4px 7px #8a7ab833,inset 0 4px 7px #fff,0 7px 14px #6a4b9930}
.cards{display:flex;gap:18px;flex-wrap:wrap;margin:22px 0}
.card{flex:1;min-width:135px;border-radius:30px;padding:18px 22px;background:#cdb4ff;box-shadow:inset 0 -10px 16px #5b3fa144,inset 0 10px 16px #ffffffaa,0 16px 24px #6a4b9940;transition:transform .25s cubic-bezier(.3,2,.5,1)}
.card:nth-child(2){background:#a8f0b8}.card:nth-child(3){background:#ffd166}.card:nth-child(4){background:#ff9fc4}.card:nth-child(5){background:#9fd8ff}
.card:hover{transform:translateY(-8px) scale(1.04) rotate(-1.5deg)}.card b{display:block;font-size:38px;font-weight:800;text-shadow:0 2px 0 #fff9}.card .muted{color:#3b2f5c;font-weight:600}
table{width:100%;border-collapse:separate;border-spacing:0;background:#fffffff0;border-radius:26px;overflow:hidden;box-shadow:inset 0 -8px 14px #8a7ab82e,inset 0 8px 14px #fff,0 16px 26px #6a4b9933}
td,th{padding:11px 12px;text-align:left;border-bottom:2px dashed #e6defa;font-size:14px;vertical-align:top}th{background:#f3eeff;color:#6a3df0}tr:last-child td{border-bottom:0}tr:hover td{background:#fff5d6}
td:nth-child(-n+4),th:nth-child(-n+4){white-space:nowrap}td:nth-child(5){overflow-wrap:anywhere}
.tag{display:inline-block;border-radius:30px;padding:3px 13px;font-size:12px;font-weight:700;white-space:nowrap;box-shadow:inset 0 -3px 5px #0002,inset 0 3px 5px #fff9,0 4px 8px #6a4b9930}
.Aktif{background:#8ee8a8;color:#14532d}.Senyap{background:#ffd166;color:#6b4400}.Lama,.Kosong{background:#d9d4e8;color:#4b4466}.warn{color:#c2410c;font-weight:600}
.bar{height:9px;border-radius:9px;background:linear-gradient(90deg,#ff7aa8,#8b6bff);box-shadow:inset 0 -2px 3px #0003,inset 0 2px 3px #fff8;margin-top:5px;animation:grow 1s ease-out;transform-origin:left}@keyframes grow{from{transform:scaleX(0)}}
.dot{display:inline-block;width:11px;height:11px;border-radius:50%;background:#22c55e;margin-right:9px;animation:pulse 1.6s infinite}.off .dot{background:#f59e0b;animation:none}@keyframes pulse{0%{box-shadow:0 0 0 0 #22c55eaa}100%{box-shadow:0 0 0 11px #22c55e00}}
#feed div{display:flex;gap:14px;border-radius:22px;padding:12px 18px;margin:11px 0;font-size:14px;background:#ffdbe9;box-shadow:inset 0 -6px 10px #7a4b8a2b,inset 0 6px 10px #fff,0 10px 16px #6a4b992b;animation:in .6s cubic-bezier(.3,1.6,.5,1) both}
#feed div:nth-child(4n+2){background:#d8efff}#feed div:nth-child(4n+3){background:#dcfbe4}#feed div:nth-child(4n){background:#fff0c2}
#feed span:first-child{min-width:105px;color:#6f658c}#feed b{min-width:150px;color:#6a3df0}@keyframes in{from{opacity:0;transform:translateY(18px) scale(.94)}}
input{width:100%;padding:14px 22px;margin-top:24px;border:0;outline:0;border-radius:30px;background:#fff;color:#3b2f5c;font-size:15px;box-shadow:inset 0 5px 10px #6a4b9933,inset 0 -3px 6px #fff,0 6px 12px #6a4b9922}
@media(max-width:700px){table{display:block;overflow-x:auto}td:nth-child(5){min-width:220px}#feed div{flex-direction:column;gap:2px}}
</style></head><body>
'@)
[void]$sb.Append("<h1><img src='icon-192.png' alt='' width='46' height='46' style='vertical-align:middle;margin-right:12px' onerror='this.remove()'>Status Projek Burn</h1><div id='live' data-gen='$(Iso (Get-Date))'><span class='dot'></span><span id='livetxt'></span></div>")
[void]$sb.Append('<div class="cards">')
foreach ($c in @(@('Jumlah projek', @($rows).Count), @('Aktif (30 hari)', @($rows | Where-Object State -eq 'Aktif').Count), @('Senyap (31-90 hari)', @($rows | Where-Object State -eq 'Senyap').Count), @('Lama / kosong', @($rows | Where-Object { $_.State -in 'Lama','Kosong' }).Count), @('Commit 30 hari', ($rows | Measure-Object Month -Sum).Sum))) { [void]$sb.Append("<div class='card'><b class='num'>$($c[1])</b><span class='muted'>$($c[0])</span></div>") }
[void]$sb.Append("</div><h2>Aktiviti terkini</h2><div id='feed'>")
$i = 0
foreach ($f in ($feed | Sort-Object Date -Descending | Select-Object -First 8)) { [void]$sb.Append("<div style='animation-delay:$($i * 90)ms'><span class='ago' data-t='$(Iso $f.Date)'></span><b>$(if ($f.Site) { "<a href='$(Esc $f.Site)' target='_blank'>$(Esc $f.Where)</a>" } else { Esc $f.Where })</b><span>$(Esc $f.Msg)</span></div>"); $i++ }
[void]$sb.Append('</div><input id="q" placeholder="Cari projek...">')

$groups = $rows | Group-Object Group | Sort-Object @{ Expression = { ($_.Group | Measure-Object Date -Maximum).Maximum }; Descending = $true }
foreach ($g in $groups) {
  [void]$sb.Append("<section><h2>$(Esc $g.Name) <small>($($g.Count))</small></h2><table><tr><th>Projek</th><th>Status</th><th>Akhir</th><th>30 hari</th><th>Penerangan</th><th>Perhatian</th></tr>")
  foreach ($x in ($g.Group | Sort-Object Date -Descending)) {
    $note = @()
    if ($x.Behind) { $note += "$($x.Behind) commit baru kat GitHub, belum pull" }
    if ($x.Ahead) { $note += "$($x.Ahead) commit belum push" }
    if ($x.Dirty) { $note += "$($x.Dirty) fail belum commit" }
    if (-not $x.FetchOk) { $note += 'tak dapat semak GitHub' }
    $d = if ($x.Date) { "<span class='ago' data-t='$(Iso $x.Date)' title='$($x.Date.ToString('dd/MM/yyyy HH:mm'))'></span>" } else { '-' }
    $bar = if ($x.Month) { "<div class='bar' style='width:$([math]::Max(4, [int](60 * $x.Month / $max)))px'></div>" } else { '' }
    [void]$sb.Append("<tr><td>$(if ($x.Site) { "<a href='$(Esc $x.Site)' target='_blank'>$(Esc $x.Name) &#8599;</a>" } else { "<b>$(Esc $x.Name)</b><br><small>tiada page</small>" })</td><td><span class='tag $($x.State)'>$($x.State)</span></td><td>$d</td><td>$($x.Month)$bar</td><td>$(Esc $descs.$($x.Rel))</td><td class='warn'>$(Esc ($note -join '; '))</td></tr>")
  }
  [void]$sb.Append('</table></section>')
}

$olds = @(Get-Content (Join-Path $PSScriptRoot 'oldwork.json') -Raw | ConvertFrom-Json | ForEach-Object { $_ })
if ($olds.Count) {
  [void]$sb.Append("<h2>Kerja lama yang belum naik GitHub</h2><p class='muted'>Rekod tetap dari PC rumah (27 Dis 2026). Semak dulu sebelum push.</p><table><tr><th>Folder</th><th>Commit</th></tr>")
  foreach ($o in ($olds | Sort-Object N -Descending)) { [void]$sb.Append("<tr><td>$(Esc $o.Name)</td><td>$($o.N)</td></tr>") }
  [void]$sb.Append('</table>')
}
[void]$sb.Append(@'
<script>
function ago(t){var s=(Date.now()-new Date(t))/1000;if(s<60)return Math.max(0,Math.floor(s))+' saat lepas';if(s<3600)return Math.floor(s/60)+' minit lepas';if(s<86400)return Math.floor(s/3600)+' jam lepas';return Math.floor(s/86400)+' hari lepas'}
function tick(){document.querySelectorAll('.ago').forEach(function(e){e.textContent=ago(e.dataset.t)});var g=live.dataset.gen,stale=Date.now()-new Date(g)>2700000;live.className=stale?'off':'';livetxt.textContent=(stale?'Kemas kini tertangguh. ':'LIVE. ')+'Data GitHub diambil '+ago(g)}
tick();setInterval(tick,1000);
if('serviceWorker' in navigator&&location.protocol==='https:')navigator.serviceWorker.register('sw.js');
document.querySelectorAll('.num').forEach(function(e){var n=+e.textContent,t0=performance.now();requestAnimationFrame(function f(t){var k=Math.min(1,(t-t0)/900);e.textContent=Math.round(n*k);if(k<1)requestAnimationFrame(f)})});
function filter(){var v=q.value.toLowerCase();document.querySelectorAll('section').forEach(function(s){var any=false;var h=s.querySelector('h2').textContent.toLowerCase().indexOf(v)>-1;s.querySelectorAll('tr').forEach(function(r,i){if(!i)return;var m=h||r.textContent.toLowerCase().indexOf(v)>-1;r.style.display=m?'':'none';any=any||m});s.style.display=any?'':'none'})}
q.oninput=filter;
setInterval(function(){if(!q.value&&document.activeElement!==q)location.reload()},60000);
</script></body></html>
'@)
[IO.File]::WriteAllText((Join-Path $root 'STATUS.html'), $sb.ToString(), (New-Object Text.UTF8Encoding($true)))
"projek: $(@($rows).Count)"

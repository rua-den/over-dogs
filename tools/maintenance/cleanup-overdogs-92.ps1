# OverDogs: exact 92 approved ancestor branches only.
# Windows PowerShell 5.1+ / PowerShell 7+ and Git only. GitHub REST reads are public; Git uses your usual push authentication.
# Default is DRY-RUN. Use -Execute only after checking the dry-run report.
[CmdletBinding()]
param(
    [switch]$Execute,
    [ValidateRange(1,10)][int]$BatchSize = 10
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$RepoName = 'rua-den/over-dogs'
$AuditMain = '9a173848545675b8cdd06aaf6a1ebdaf4ed58f08'
$ManifestText = @'
art/c13-buu-tram|6ded74b88b9eb11aa8d5521c83bcb7afed84a8fb
art/over-dogs-milo|9c5671c51994b79ee4f465a27f39a81467d01612
art/visual-lock-v002|48af5ffe0e355eb8279c163ddf53e2c32e76aca2
feat/team-formation-board|86fb47a21ae67ddc8419bd21de39d2c918aec15d
feature/oc005-dog-skill-icons|0d46f100bd0e42a767a2d48e482e2cdce3e6e7bd
feature/oc005-void-vfx|0c49c42e6345cc18b19f8fae7960f54b7d267e01
feature/oc005-yard-ux|f321570129e9624917f136dab53d0e6c18d03040
feature/oc006-art-quality|233d960c6deef5235011766c3d2e9bf7d6ff9620
feature/oc006-modern-theme|f010c2bb7b17fc7f4b7ff709df68a7f2feca07fc
feature/oc006-startup-theme|94bc51d9190929cc54a758d207c3224c24b4195d
feature/oc007-free-hud|50ddab5ecda8cd6d5e8798e0903de74f6280683b
feature/oc008-icon-art|20cfc5f31d5d424f300da939b023d182d8b85990
feature/oc009-roster-audit|adff78216d50dc21ac0fd5a240d1ef963f57abbc
fix/battle-icon-first-labels|913c96d705f295b7709c78eb552d1389b329fa46
fix/c13-dom-story-sampling|7b5f28f7a255ba2414d4eaa97c07eb4a389c7254
fix/c13-localized-fight-heading|791d0194ce3aec5d6cac3c3cd272b18bb461d248
fix/c13-map-hidden-rescue|0b41b704fe4de7cf699521e3c2c73e72acfaf2a8
fix/yard-arrival-facing|98544ec9a17ba0753f175c81ae524593fdb14d79
integration/c13-buu-tram-dom|5d5758c64f5292366b00e8aa8b0b572601499cd9
integration/c14-vuon-den|cc6b36dc38b6309c196b2d88d41e29e4d4263e51
integration/chau-chau-art-p021|67c80a8137f5374136e58d7698c827e0029f7a44
integration/cua-dong-art-p025|1bc6c13d9b22c757132a5bcdc6c860967a56ce59
integration/cua-san-ho-art-p027|e0672f51cce7d427f9084bdf901622d3bdf21eac
integration/overdogs-continuation-zs|6bec5fb22fa1d1070eae5a16458018b09ac9f27c
plan/c15-feasibility|a546cd2cc1cea6173317502441afe03e290ce9c2
plan/c16-gate-route-feasibility|92449268450be166c981de5d7f0345e157c5aa96
prototype-supper|c4ef6c4bace5a79a5173887abcb5ec3fe558183f
prototype/xom-nho|c384a03ad4b4bcfa1169ad2047989eff3672b5c8
qa/c13-recruit-ui-route|f3be27803eeb2a0972370a1e4b0b62dc0f75f0c7
review/p0a5-04-candidate|fe8f11d8590878de63956f53e6310d33236c5304
work/25.12.2026-patch001-milo|9084fc746ef659ae1c576a0dc0a37d0f747d3e1c
work/art-backlog-20261226|a04e9feff26135bad169bdfaa838be56e96a840b
work/art-recover-run-wear-20261226|1a7d953de7ebad7c755b36e168ac889346895720
work/battle-idle-pve-ui|b11a0887df4149a5ab2b61a69f1b9a3f18f139b5
work/c13-relay-ui|f7a43be0edd3d607be6377e9fe8dab3fe568fd52
work/c15-m87-supply-guard-pilot|e42d81cdadbe437afb8661aa93e74c3287000cb9
work/c16-m91-route-gates-pilot|73c2773339643356000dc7d085c8eb29ee0c0b6a
work/deep-space-ground-imagegen|69707bddd088f36228355b7b8272863d18ba4d37
work/do-thi-ground-imagegen|98d3e3491b9ca506164399899afb6a91adea4f72
work/doi-kho-idle-imagegen|7d87246b2064a255f2c15d4efc4187d05822a5b9
work/dong-nuoc-ground-imagegen|11656ec1e2806606e72abbb9dacd61bdce8b60ce
work/first-fight-guided-tutorial|b587566e683ee6eb23e3b88d1973b47100a51881
work/gameplay-loop-002|73a46670eae0cc2cf2c4a21840a24b02d807daf7
work/gameplay-recovery-003|df14715cb1c1fcf13f4a3e2abec21767b8fc2203
work/gieng-co-ground-imagegen|a50ed2f5a1541927a5c144bf301e4f0b0073ffd7
work/kho-thoc-ground-imagegen|0f72aee128eccc93c3b64811e93b6539f09457a8
work/lien-vung-ground-imagegen|c9160594d332b327d7c49eda54616d2bc525cb35
work/live-dog-intro-idle|3b5219d4ff03e6a0a14b4442d967ef78654fe39d
work/mang-tiep-suc-ground-imagegen|4c8b3bb1bd2cab08e1065673340a413b5f1234ef
work/milo-v002-run-red-collar-fit|7c684977e9efd0176b59b3f2c1d525b773fbed43
work/oc-buou-idle-imagegen-v001|c15aa4aa20e2891c8c4b4682695eea706926b495
work/oc-icon-first-integration|de730ce86b31ee35bfaf35de8bcf6e7a40a76e0b
work/oc-inventory-patch003|59a9206b7b330ccf3181b4d5bd7edc4e20ef29d0
work/oc-onboarding-icons-patch002|125d057c04663c3c2742d4485dfa62b92157e2f0
work/oc-overdogs-rounded-p009|de3630069a80b4d075f4b5606f2c6cc099361cdc
work/oc-soft-rounded-ui-p009|91e06ceb0358615d50ad7b96a849cd37ec0fc98d
work/oc-v4-onboarding-recovery|1905e72b2f0c9cb5f8fdd08fd53ff975d090ae59
work/oc010-core-loop-integration|2920f0bd79effedf550a71021b0207721e9f822c
work/oc010-core-loop-ux|94bb26242ff6aa7c7abdcb83bd876fd1d4e0458f
work/oc010-level-hint-focus|06b5da8360b920d8bc3ed73fd04a5d84262078a6
work/oc011-core-loop-integration|835b687a0e5bb9eec528ab1f5ade5931568fcdd4
work/oc011-core-loop-plan|0f99208497f5241367bd95982f3f4e2bf90b0b1f
work/oc011-engagement-core|f9eaa15b511f8c433765c8b86610bd7644798b2a
work/oc011-mobile-clarity|f78cfae0dd80d440b52fb728bcbe227f94aa15d6
work/oc012-tactical-learning|25f110701879726eb0af343a280b2706c07cf070
work/oc012-tactical-learning-integration|2b393b4c91add3515738896ac7be892a4709bb14
work/oc012-tactical-learning-plan|b845c258430f81bb86f6904e9a8e299c2aae4e5f
work/od-grid-photo-p004|8dbb6c8810661a0e5e0f27b34356bfa651a04f49
work/overdogs-free-hud-patch007|71cc41da1da944bdf104641339ad73e6338dafc5
work/overdogs-icon-art-patch008|ea2ca31057edf3423c1bbe5e6bf85cfd15c5c72e
work/overdogs-modern-visual-patch006|9db65013310d7ee91d68fd451a38f2d2f3564976
work/overdogs-run-visual-audit|584bf2a02d3145b6748200277b4819731ece250f
work/overdogs-v15-wardrobe-evidence|48c31129eb7fc1baaa8b11a0fc5c494db7954f97
work/overdogs-v16-wardrobe-evidence|ea60c5941e1edda121af7a309ea7d467d9f1326c
work/overdogs-v17-wardrobe-evidence|ffe3f4a8f47b4d19c8d80e8d0f14fb95963505b5
work/overdogs-v18-wardrobe-evidence|edc162a6f338e6563cb34cd23e5fe3b968939301
work/overdogs-void-art-patch005|97ad7762086d2217e025a044c949a9a90be8e0ba
work/p0-fresh-entry-tutorial-20261226|92efd3fda430e4271eaf8147a265c27bbd890e2f
work/p056-web-start-patch016|e81c23d33e319145a91cac8ac798ad8c3b23db45
work/p0b-compare-boards|5068298c1686f682e92aa28723a08750462081d0
work/patch023-ux-clarity|30a30de2c8f70fbfff625cba78fbdf1077578a21
work/patch024-selective-lossless-export|d9027250a12542eb79a6a561e27177916392847a
work/phong-tuyen-quy-dao-ground-imagegen|b7030ce0790af09244651f1bb003a495830896d9
work/ran-nuoc-idle-imagegen-v001|8e46edd8138244e449bf6c6b9a95409664c3c76c
work/ruong-ngo-ground-imagegen|02a98d86b2f72d562187c6764bc0238eeb123273
work/site-pck-size-guard|fe012e94ae6251d4c25490341a3f36c9b305a197
work/site-verification-continuation|9d8fc1658eb7a0d7e5a9033f4fd4f67be406d357
work/story-recruit-relay|6a270dcd9c78301f1ad3f8d1e5c2ade90fc0afe8
work/supper-motion-roster|05f3781f53b5dcae9e06677fd29a619f65b21508
work/tower-ground-imagegen|2fc3504ba9d45fb529f9974f886ab50d37d1364b
work/web-terrain-lossless-dedup|4b6f354580d36f33078c097c8fd72e1994caa25d
work/xom-nho-playable-assets|07397b285f2c07addd7c6ff0b702b8f65e1943bc
'@
$KnownProtected = @(
    'art/patch027-cua-san-ho',
    'integration/cua-san-ho-art-p028',
    'qa/cua-san-ho-p028-design',
    'qa/p027-coral-crab-independent',
    'qa/patch028-cua-san-ho-actual',
    'work/overdogs-restoration-map-and-13th-dog-plan',
    'work/p0-web-battle-checkpoints-20261226',
    'work/p0-web-battle-defer-20261226',
    'work/p0-web-battle-direct-card-20261226',
    'work/p0-web-battle-reparent-20261226',
    'work/p0-web-board-motion-type-20261226',
    'work/p0-web-late-progress-guard-20261226'
)
$Authorized = @()
$NameGuard = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
foreach ($line in ($ManifestText -split '\r?\n')) {
    $parts = $line.Split('|')
    if ($parts.Count -ne 2 -or $parts[0] -notmatch '^[A-Za-z0-9][A-Za-z0-9._/-]*$' -or
        $parts[1] -notmatch '^[0-9a-f]{40}$' -or $parts[0] -ceq 'main' -or
        -not $NameGuard.Add($parts[0])) { throw "Invalid embedded authorized manifest." }
    $Authorized += [pscustomobject]@{
        Branch = $parts[0]; ExpectedSha = $parts[1]; Status = 'PENDING'
    }
}
if ($Authorized.Count -ne 92) { throw 'Expected exactly 92 authorized branch names and SHA pairs.' }
$ProtectedSet = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
[void]$ProtectedSet.Add('main')
foreach ($p in $KnownProtected) { [void]$ProtectedSet.Add($p) }
if (@($Authorized | Where-Object { $ProtectedSet.Contains($_.Branch) }).Count -gt 0) {
    throw 'Embedded manifest overlaps a protected ref.'
}

function Invoke-Cli {
    param([string]$Program, [string[]]$Argv)
    $saved = $ErrorActionPreference
    try {
        # Native stderr is captured without making ordinary Git progress a PS error.
        $ErrorActionPreference = 'Continue'
        $captured = @(& $Program @Argv 2>&1)
        $exit = $LASTEXITCODE
    } finally { $ErrorActionPreference = $saved }
    $lines = @($captured | ForEach-Object { [string]$_ })
    return [pscustomobject]@{ ExitCode = $exit; Lines = $lines }
}
function Must-Cli {
    param([string]$Program, [string[]]$Argv)
    $r = Invoke-Cli -Program $Program -Argv $Argv
    if ($r.ExitCode -ne 0) {
        throw "$Program failed (exit $($r.ExitCode)): $($r.Lines -join ' ')"
    }
    return $r.Lines
}
function Get-Heads {
    $map = [System.Collections.Generic.Dictionary[string,string]]::new([System.StringComparer]::Ordinal)
    $lines = @(Must-Cli -Program git -Argv @('ls-remote','--heads','origin'))
    foreach ($line in $lines) {
        if ($line -notmatch '^([0-9a-f]{40})\trefs/heads/(.+)$') {
            throw "Unexpected remote ref response; refusing to continue."
        }
        $oid = $Matches[1]; $name = $Matches[2]
        $map.Add($name, $oid)
    }
    if (-not $map.ContainsKey('main')) { throw 'Remote main not found.' }
    return ,$map
}
# GitHub public reads only: hard-coded host/repo, no token or credential access.
# The default batch size 10 normally stays below the unauthenticated API quota
# (max 60 requests/hour). A rate limit, redirect, auth challenge or uncertain
# metadata stops the run rather than skipping protection checks.
$script:PublicHeaders = @{
    'Accept' = 'application/vnd.github+json'
    'X-GitHub-Api-Version' = '2022-11-28'
    'User-Agent' = 'OverDogs-Branch-Cleanup'
    'Cache-Control' = 'no-cache'
}
function Invoke-PublicRest {
    param([string]$Endpoint)
    if (-not ($Endpoint -ceq "repos/$RepoName" -or
              $Endpoint.StartsWith("repos/$RepoName/branches?per_page=100&page=", [System.StringComparison]::Ordinal) -or
              $Endpoint.StartsWith("repos/$RepoName/pulls?state=open&per_page=100&page=", [System.StringComparison]::Ordinal))) {
        throw 'Unexpected public REST endpoint; stop.'
    }
    try {
        $response = Invoke-RestMethod -Method Get -Uri ("https://api.github.com/" + $Endpoint) `
            -Headers $script:PublicHeaders -UseBasicParsing -TimeoutSec 30 -MaximumRedirection 0 -ErrorAction Stop
    } catch {
        throw ("Public GitHub REST verification unavailable (HTTP/rate limit/network). " +
            "No further deletion can be justified; wait and rerun. " + $_.Exception.Message)
    }
    if ($null -eq $response) { throw "Empty/ambiguous GitHub response for $Endpoint." }
    return ,$response
}
function Read-PublicPages {
    param([string]$Endpoint)
    $all = @()
    for ($page=1; $page -le 100; $page++) {
        $sep = if ($Endpoint.Contains('?')) { '&' } else { '?' }
        $path = "$Endpoint${sep}per_page=100&page=$page"
        $response = Invoke-PublicRest -Endpoint $path
        if ($response -isnot [System.Array]) {
            throw "Expected array response from GitHub for $Endpoint; stop."
        }
        $items = @()
        foreach ($item in $response) {
            if ($null -eq $item) { throw "Null row in GitHub response for $Endpoint." }
            $items += $item
        }
        if ($items.Count -gt 100) { throw "Invalid page size for $Endpoint." }
        $all += $items
        if ($items.Count -lt 100) { return $all }
    }
    throw "GitHub pagination incomplete for $Endpoint."
}
function Get-BranchMeta {
    $result = [System.Collections.Generic.Dictionary[string,object]]::new([System.StringComparer]::Ordinal)
    foreach ($item in @(Read-PublicPages -Endpoint "repos/$RepoName/branches")) {
        if ($null -eq $item.PSObject.Properties['protected'] -or
            $item.protected -isnot [bool] -or
            $item.commit.sha -notmatch '^[0-9a-f]{40}$') {
            throw 'GitHub branch protection/SHA metadata is incomplete.'
        }
        $result.Add([string]$item.name, [pscustomobject]@{
            Sha = [string]$item.commit.sha
            Protected = [bool]$item.protected
        })
    }
    return ,$result
}
function Get-PRProtected {
    $set = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
    $seen = [System.Collections.Generic.HashSet[int]]::new()
    foreach ($pr in @(Read-PublicPages -Endpoint "repos/$RepoName/pulls?state=open")) {
        if ($null -eq $pr.PSObject.Properties['number'] -or
            $null -eq $pr.PSObject.Properties['state'] -or
            $pr.state -cne 'open' -or
            -not $seen.Add([int]$pr.number)) {
            throw 'Invalid/duplicate open PR row; cannot safely rule out an active review.'
        }
        # Conservatively protect every open PR source and base name, including drafts.
        if ($null -eq $pr.head -or $null -eq $pr.base -or
            [string]::IsNullOrWhiteSpace([string]$pr.head.ref) -or
            [string]::IsNullOrWhiteSpace([string]$pr.base.ref)) {
            throw 'Open PR metadata incomplete; cannot safely rule out an active review.'
        }
        [void]$set.Add([string]$pr.head.ref)
        [void]$set.Add([string]$pr.base.ref)
    }
    return ,$set
}
function Compare-Heads {
    param($Before, $After, $Ignore = $null)
    $names = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
    foreach ($n in $Before.Keys) { [void]$names.Add($n) }
    foreach ($n in $After.Keys) { [void]$names.Add($n) }
    foreach ($n in $names) {
        if ($null -ne $Ignore -and $Ignore.Contains($n)) { continue }
        if ($Before.ContainsKey($n) -ne $After.ContainsKey($n)) { $n; continue }
        if ($Before.ContainsKey($n) -and $Before[$n] -cne $After[$n]) { $n }
    }
}
$script:LastFetchedMain = ''
function Get-Snapshot {
    # Verify Git and official GitHub branch metadata agree; fetch current main
    # into local Git objects/FETCH_HEAD only; never push main or checkout anything.
    $first = Get-Heads
    $meta = Get-BranchMeta
    $prs = Get-PRProtected
    $mainSha = $first['main']
    if ($meta.Count -ne $first.Count) {
        throw 'Git remote refs and GitHub branch list disagree. Stop and rerun.'
    }
    foreach ($name in $first.Keys) {
        if (-not $meta.ContainsKey($name) -or $meta[$name].Sha -cne $first[$name]) {
            throw "GitHub branch metadata race at $name. Stop and rerun."
        }
    }
    if ($script:LastFetchedMain -cne $mainSha) {
        $shallow = (@(Must-Cli -Program git -Argv @('rev-parse','--is-shallow-repository')) -join '').Trim()
        $fetchArgs = @('fetch','--no-tags')
        if ($shallow -eq 'true') { $fetchArgs += '--unshallow' }
        $fetchArgs += @('origin','refs/heads/main')
        [void](Must-Cli -Program git -Argv $fetchArgs)
        $fetchedSha = (@(Must-Cli -Program git -Argv @('rev-parse','FETCH_HEAD')) -join '').Trim()
        if ($fetchedSha -cne $mainSha) { throw 'Main moved during fetch. Stop and rerun.' }
        $script:LastFetchedMain = $mainSha
    }
    $baseCheck = Invoke-Cli -Program git -Argv @('merge-base','--is-ancestor',$AuditMain,$mainSha)
    if ($baseCheck.ExitCode -ne 0) {
        throw 'Latest main no longer proves descent from the audited main. Stop: no branch deletion is safe.'
    }
    $last = Get-Heads
    if (@(Compare-Heads -Before $first -After $last).Count -ne 0) {
        throw 'Remote refs changed while checking branch metadata. Stop and rerun.'
    }
    return [pscustomobject]@{ Heads = $last; BranchMeta = $meta; PrProtected = $prs; Main = $mainSha }
}
function Get-Decision {
    param($Entry, $Snapshot)
    $name = $Entry.Branch
    $sha = $Entry.ExpectedSha
    if (-not $Snapshot.Heads.ContainsKey($name)) { return 'SKIP_ABSENT' }
    if ($Snapshot.Heads[$name] -cne $sha) { return 'SKIP_CHANGED_SHA' }
    if ($ProtectedSet.Contains($name)) { return 'SKIP_KNOWN_ACTIVE' }
    if ($Snapshot.PrProtected.Contains($name)) { return 'SKIP_OPEN_PR' }
    if (-not $Snapshot.BranchMeta.ContainsKey($name) -or
        $Snapshot.BranchMeta[$name].Sha -cne $sha) { return 'SKIP_UNVERIFIED' }
    if ($Snapshot.BranchMeta[$name].Protected) { return 'SKIP_PROTECTED' }
    $a = Invoke-Cli -Program git -Argv @('merge-base','--is-ancestor',$sha,$Snapshot.Main)
    if ($a.ExitCode -eq 1) { return 'SKIP_NOT_ANCESTOR' }
    if ($a.ExitCode -ne 0) { return 'SKIP_UNVERIFIED_ANCESTRY' }
    return 'ELIGIBLE'
}
$report = [ordered]@{
    Repository = $RepoName
    AuditMain = $AuditMain
    Mode = $(if ($Execute) { 'EXECUTE' } else { 'DRY_RUN' })
    StartedUtc = [DateTime]::UtcNow.ToString('o')
    LastVerifiedMain = $null
    BranchCountBefore = $null
    BranchCountAfter = $null
    VerifiedDeleted = 0
    Status = 'STARTED'
    Error = $null
    Entries = $Authorized
}
$failure = $null
try {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'Install Git first.' }
    # Enable TLS 1.2 for Windows PowerShell 5.1's .NET HTTP client.
    if ($PSVersionTable.PSVersion.Major -le 5) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }
    [void](Must-Cli -Program git -Argv @('rev-parse','--show-toplevel'))
    # Refuse any clone/fetch/push endpoint other than the intended repository.
    $legalUrl = '^(https://github\.com/|git@github\.com:|ssh://git@github\.com/)rua-den/over-dogs(?:\.git)?/?$'
    $fetchUrls = @(Must-Cli -Program git -Argv @('remote','get-url','--all','origin'))
    $pushUrls = @(Must-Cli -Program git -Argv @('remote','get-url','--push','--all','origin'))
    if ($fetchUrls.Count -ne 1 -or $pushUrls.Count -ne 1 -or
        $fetchUrls[0] -notmatch $legalUrl -or $pushUrls[0] -notmatch $legalUrl) {
        throw 'Origin must resolve exactly to GitHub rua-den/over-dogs for fetch and push.'
    }
    # Public REST reads must actually describe the intended public repo. No
    # private-protection assumptions. Actual push access is decided by normal Git
    # authentication and atomically checked by the remote during -Execute.
    $repoMeta = Invoke-PublicRest -Endpoint "repos/$RepoName"
    foreach ($field in @('full_name','private','visibility','archived','disabled','default_branch')) {
        if ($null -eq $repoMeta.PSObject.Properties[$field]) {
            throw "Repository metadata incomplete: $field"
        }
    }
    if ($repoMeta.full_name -ine $RepoName -or $repoMeta.private -isnot [bool] -or
        $repoMeta.private -or $repoMeta.visibility -cne 'public' -or
        $repoMeta.archived -isnot [bool] -or $repoMeta.disabled -isnot [bool] -or
        $repoMeta.archived -or $repoMeta.disabled -or $repoMeta.default_branch -cne 'main') {
        throw 'Expected the exact active public rua-den/over-dogs repository with default main.'
    }
    $snap = Get-Snapshot
    $report.LastVerifiedMain = $snap.Main
    $report.BranchCountBefore = $snap.Heads.Count
    $report.BranchCountAfter = $snap.Heads.Count
    foreach ($entry in $Authorized) { $entry.Status = Get-Decision -Entry $entry -Snapshot $snap }
    $eligible = @($Authorized | Where-Object { $_.Status -ceq 'ELIGIBLE' })
    $skipped = $Authorized.Count - $eligible.Count
    Write-Host "Remote main: $($snap.Main)"
    Write-Host "Remote heads: $($snap.Heads.Count); approved 92, eligible $($eligible.Count), skipped $skipped"
    $Authorized | Select-Object Branch,ExpectedSha,Status | Format-Table -AutoSize
    if (-not $Execute) {
        $report.Status = 'DRY_RUN_COMPLETE'
        Write-Host 'DRY RUN: no GitHub refs changed. If correct, rerun with -Execute.'
    } else {
        $previousHeads = $snap.Heads
        for ($offset=0; $offset -lt $eligible.Count; $offset += $BatchSize) {
            $snap = Get-Snapshot
            $races = @(Compare-Heads -Before $previousHeads -After $snap.Heads)
            if ($races.Count -ne 0) {
                throw "Remote refs moved between batches ($($races -join ', ')); stop and rerun."
            }
            $report.LastVerifiedMain = $snap.Main
            $lastIndex = [Math]::Min($eligible.Count-1, $offset+$BatchSize-1)
            $batch = @($eligible[$offset..$lastIndex])
            $ready = @()
            foreach ($entry in $batch) {
                $entry.Status = Get-Decision -Entry $entry -Snapshot $snap
                if ($entry.Status -ceq 'ELIGIBLE') { $ready += $entry }
            }
            if ($ready.Count -eq 0) { $previousHeads = $snap.Heads; continue }

            # Last-moment race check; leases also enforce each expected SHA
            # atomically at GitHub. --delete supplies ONLY deletion refspecs.
            $prePush = Get-Heads
            if (@(Compare-Heads -Before $snap.Heads -After $prePush).Count -ne 0) {
                throw 'Remote refs changed immediately before push. No deletion attempted for this batch.'
            }
            $push = @('push','--atomic','--porcelain')
            foreach ($entry in $ready) {
                $ref = 'refs/heads/' + $entry.Branch
                $push += "--force-with-lease=${ref}:$($entry.ExpectedSha)"
            }
            $push += @('origin','--delete')
            foreach ($entry in $ready) { $push += $entry.Branch }
            Write-Host ("Deleting exact leased batch ({0})..." -f $ready.Count)
            $result = Invoke-Cli -Program git -Argv $push
            foreach ($line in $result.Lines) { Write-Host $line }

            # Verify actual remote state, even if Git rejects a lease or permission.
            $after = Get-Heads
            $report.BranchCountAfter = $after.Count
            $ignored = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
            foreach ($entry in $ready) {
                [void]$ignored.Add($entry.Branch)
                if (-not $after.ContainsKey($entry.Branch)) {
                    if ($result.ExitCode -eq 0) {
                        $entry.Status = 'DELETED_CONFIRMED'
                        $report.VerifiedDeleted++
                    } else {
                        $entry.Status = 'ABSENT_AFTER_FAILED_PUSH_UNATTRIBUTED'
                    }
                } elseif ($after[$entry.Branch] -cne $entry.ExpectedSha) {
                    $entry.Status = 'RACE_SHA_CHANGED'
                } else { $entry.Status = 'NOT_DELETED' }
            }
            $otherChanges = @(Compare-Heads -Before $prePush -After $after -Ignore $ignored)
            $allDeleted = @($ready | Where-Object { $_.Status -ceq 'DELETED_CONFIRMED' }).Count -eq $ready.Count
            if ($result.ExitCode -ne 0 -or -not $allDeleted -or $otherChanges.Count -ne 0 -or
                ($prePush.Count - $after.Count) -ne $ready.Count) {
                throw "Batch rejected, incomplete, or concurrent ref change. Stopping safely. Verified deletions so far: $($report.VerifiedDeleted)."
            }
            $previousHeads = $after
            Write-Host "Verified $($report.VerifiedDeleted) deleted; $($after.Count) remote branches remain."
        }
        $report.Status = 'EXECUTION_COMPLETE'
    }
} catch {
    $failure = $_.Exception.Message
    $report.Error = $failure
    $report.Status = 'STOPPED'
} finally {
    $report['FinishedUtc'] = [DateTime]::UtcNow.ToString('o')
    $receiptPath = Join-Path ([System.IO.Path]::GetTempPath()) ("overdogs-branch-cleanup-{0}.json" -f [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff'))
    ($report | ConvertTo-Json -Depth 6) | Set-Content -LiteralPath $receiptPath -Encoding UTF8
    Write-Host "Receipt: $receiptPath"
    Write-Host "Verified deleted: $($report.VerifiedDeleted)/92; remote count: $($report.BranchCountAfter); status: $($report.Status)"
}
if ($failure) { throw $failure }

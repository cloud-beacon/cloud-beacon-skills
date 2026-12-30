<#
  Create (and optionally license) user accounts in the Alta Beacon tenant.

  Dry run (default):  .\new-users.ps1 -InputCsv people.csv
  Create:             .\new-users.ps1 -InputCsv people.csv -Create
  Seat report:        .\new-users.ps1 -ShowLicenses
  Assign licenses:    .\new-users.ps1 -InputCsv people.csv -AssignOnly            (default SKU: Business Standard)
                      .\new-users.ps1 -InputCsv people.csv -AssignOnly -SkuPartNumber <other sku>

  CSV columns: FirstName, LastName, [Alias], [UsageLocation]   (save as UTF-8)
  Every mode also needs -TenantId <id> (from the GBrain page "Alta Beacon tenant admin reference").
  Requires: az login --tenant <id> --scope "https://graph.microsoft.com//.default"
  Keep this file ASCII-only: Windows PowerShell 5.1 misreads BOM-less UTF-8.
#>
param(
  [string] $InputCsv,
  [switch] $Create,
  [switch] $AssignOnly,
  [switch] $ShowLicenses,
  [string] $SkuPartNumber = 'O365_BUSINESS_PREMIUM',   # = Microsoft 365 Business Standard
  [string] $Domain = 'altabeacon.com',
  [Parameter(Mandatory)] [string] $TenantId,   # from the GBrain page "Alta Beacon tenant admin reference"
  [string] $PasswordFile = (Join-Path $HOME (".cloudbeacon\altabeacon-new-users-{0}.csv" -f (Get-Date -Format 'yyyy-MM-dd-HHmm')))
)
$ErrorActionPreference = 'Stop'
$graph = 'https://graph.microsoft.com/v1.0'

function ConvertTo-Alias([string] $first, [string] $last) {
  $raw = ($first.Trim().Substring(0,1) + $last.Trim()).ToLowerInvariant()
  $norm = $raw.Normalize([Text.NormalizationForm]::FormD)
  $sb = New-Object Text.StringBuilder
  foreach ($c in $norm.ToCharArray()) {
    if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne 'NonSpacingMark' -and $c -match '[a-z0-9]') { [void]$sb.Append($c) }
  }
  $sb.ToString()
}

function New-TempPassword {
  $upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ'; $lower = 'abcdefghijkmnpqrstuvwxyz'; $digit = '23456789'; $sym = '!@#$%*?'
  $all = $upper + $lower + $digit + $sym
  $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
  $pick = { param($set) $b = New-Object byte[] 4; $rng.GetBytes($b); $set[[BitConverter]::ToUInt32($b,0) % $set.Length] }
  $chars = @((& $pick $upper), (& $pick $lower), (& $pick $digit), (& $pick $sym))
  for ($i = 0; $i -lt 12; $i++) { $chars += (& $pick $all) }
  -join ($chars | Sort-Object { Get-Random })
}

function Invoke-Graph([string] $Method, [string] $Uri, $Body) {
  $p = @{ Method = $Method; Uri = $Uri; Headers = $script:h }
  if ($Body) { $p.ContentType = 'application/json; charset=utf-8'; $p.Body = [Text.Encoding]::UTF8.GetBytes(($Body | ConvertTo-Json -Depth 5)) }
  Invoke-RestMethod @p
}

$token = az account get-access-token --tenant $TenantId --resource-type ms-graph --query accessToken -o tsv
if (-not $token) { throw "No token for tenant $TenantId - run az login first (see header)." }
$script:h = @{ Authorization = "Bearer $token" }

if ($ShowLicenses) {
  (Invoke-Graph GET "$graph/subscribedSkus").value | Sort-Object skuPartNumber | ForEach-Object {
    "{0,-45} free {1,4}   (used {2} of {3})" -f $_.skuPartNumber, ($_.prepaidUnits.enabled - $_.consumedUnits), $_.consumedUnits, $_.prepaidUnits.enabled
  }
  return
}
if (-not $InputCsv) { throw '-InputCsv is required (except with -ShowLicenses).' }

# Every existing user, UPN and SMTP address, for collision checks
$existing = @(); $next = "$graph/users?`$select=id,userPrincipalName,mail,proxyAddresses,usageLocation,assignedLicenses&`$top=999"
while ($next) { $page = Invoke-Graph GET $next; $existing += $page.value; $next = $page.'@odata.nextLink' }
$taken = @{}
foreach ($u in $existing) {
  $taken[$u.userPrincipalName.ToLowerInvariant()] = $u
  if ($u.mail) { $taken[$u.mail.ToLowerInvariant()] = $u }
  foreach ($p in $u.proxyAddresses) { $taken[($p -replace '^smtp:', '').ToLowerInvariant()] = $u }
}

$people = Import-Csv -Path $InputCsv -Encoding UTF8 | ForEach-Object {
  $alias = if ($_.Alias) { $_.Alias.Trim().ToLowerInvariant() } else { ConvertTo-Alias $_.FirstName $_.LastName }
  $loc = if ($_.UsageLocation) { $_.UsageLocation.Trim().ToUpperInvariant() } else { 'US' }
  [pscustomobject]@{ First = $_.FirstName.Trim(); Last = $_.LastName.Trim(); Alias = $alias; Upn = "$alias@$Domain"; UsageLocation = $loc }
}
$dupes = $people | Group-Object Upn | Where-Object Count -gt 1
if ($dupes) { throw "Two people map to the same address: $($dupes.Name -join ', '). Ask Chad how to name them." }

# ---- License assignment ----
if ($AssignOnly) {
  $needSeat = @()
  $sku = (Invoke-Graph GET "$graph/subscribedSkus").value | Where-Object skuPartNumber -eq $SkuPartNumber
  if (-not $sku) { throw "SKU $SkuPartNumber not found in tenant." }
  $free = $sku.prepaidUnits.enabled - $sku.consumedUnits
  "SKU $SkuPartNumber : $free seat(s) free, $($people.Count) requested"
  foreach ($p in $people) {
    $u = $taken[$p.Upn]
    if (-not $u) { "SKIP     $($p.Upn) - account not found"; continue }
    if ($u.assignedLicenses.skuId -contains $sku.skuId) { "HAS      $($p.Upn)"; continue }
    if (-not $u.usageLocation) { "SKIP     $($p.Upn) - no usage location"; continue }
    if ($free -le 0) { "NO SEAT  $($p.Upn)"; $needSeat += $p.Upn; continue }
    try {
      Invoke-Graph POST "$graph/users/$($u.id)/assignLicense" @{ addLicenses = @(@{ skuId = $sku.skuId; disabledPlans = @() }); removeLicenses = @() } | Out-Null
      $free--; "LICENSED $($p.Upn)"
    } catch { "FAILED   $($p.Upn) $($_.ErrorDetails.Message)" }
  }
  if ($needSeat) { "NEEDS APPROVAL: buy $($needSeat.Count) more $SkuPartNumber seat(s) for: $($needSeat -join ', ')" }
  return
}

# ---- Plan / create ----
$rows = @()
foreach ($p in $people) {
  if ($taken.ContainsKey($p.Upn)) { "EXISTS   $($p.Upn)  ($($p.First) $($p.Last)) - already used by $($taken[$p.Upn].userPrincipalName)"; continue }
  if (-not $Create) { "WOULD    $($p.Upn)  $($p.First) $($p.Last)  [$($p.UsageLocation)]"; continue }
  $pw = New-TempPassword
  try {
    $res = Invoke-Graph POST "$graph/users" @{
      accountEnabled = $true; displayName = "$($p.First) $($p.Last)"; givenName = $p.First; surname = $p.Last
      mailNickname = $p.Alias; userPrincipalName = $p.Upn; usageLocation = $p.UsageLocation
      passwordProfile = @{ password = $pw; forceChangePasswordNextSignIn = $true }
    }
    $check = Invoke-Graph GET "$graph/users/$($res.id)?`$select=displayName,userPrincipalName,accountEnabled"
    $rows += [pscustomobject]@{ DisplayName = $check.displayName; UserPrincipalName = $check.userPrincipalName; TempPassword = $pw; Id = $res.id }
    "CREATED  $($check.userPrincipalName)  $($check.displayName)"
  } catch {
    $msg = $_.ErrorDetails.Message; if (-not $msg) { $msg = $_.Exception.Message }
    "FAILED   $($p.Upn)  $msg"
  }
}
if ($rows) {
  New-Item -ItemType Directory -Force (Split-Path $PasswordFile) | Out-Null
  $rows | Export-Csv -Path $PasswordFile -NoTypeInformation -Encoding UTF8
  "Temporary passwords saved to: $PasswordFile  (delete after distributing)"
}
if (-not $Create) { "Dry run only - re-run with -Create after Chad approves." }

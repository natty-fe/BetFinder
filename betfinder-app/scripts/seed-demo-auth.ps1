param(
  [string]$SupabaseUrl = $env:SUPABASE_URL,
  [string]$ServiceRoleKey = $env:SUPABASE_SERVICE_ROLE_KEY
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($SupabaseUrl)) {
  $SupabaseUrl = Read-Host "Supabase URL"
}

if ([string]::IsNullOrWhiteSpace($ServiceRoleKey)) {
  $ServiceRoleKey = Read-Host "Supabase service_role key"
}

$SupabaseUrl = $SupabaseUrl.TrimEnd("/")
$headers = @{
  "apikey" = $ServiceRoleKey
  "Authorization" = "Bearer $ServiceRoleKey"
  "Content-Type" = "application/json"
}

$accounts = @(
  @{
    email = "rent@gmail.com"
    password = "rent1234"
    name = "Demo Renter"
    phone = "+251911000001"
  }
)

for ($i = 1; $i -le 20; $i++) {
  $email = if ($i -eq 1) { "owner@gmail.com" } else { "owner$i@gmail.com" }
  $name = switch ($i) {
    1 { "Kidus Sintayehu" }
    2 { "Helen Tadesse" }
    3 { "Dawit Alemayehu" }
    default { "Demo Owner $i" }
  }

  $accounts += @{
    email = $email
    password = "owner1234"
    name = $name
    phone = "+251922000$($i.ToString('000'))"
  }
}

function Get-ExistingUsers {
  $all = @()
  $page = 1

  while ($true) {
    $uri = "$SupabaseUrl/auth/v1/admin/users?page=$page&per_page=1000"
    $response = Invoke-RestMethod -Method Get -Uri $uri -Headers $headers
    $users = @($response.users)
    if ($users.Count -eq 0) { break }
    $all += $users
    if ($users.Count -lt 1000) { break }
    $page++
  }

  return $all
}

$existingUsers = Get-ExistingUsers

foreach ($account in $accounts) {
  $existing = $existingUsers | Where-Object { $_.email -eq $account.email } | Select-Object -First 1
  $body = @{
    email = $account.email
    password = $account.password
    email_confirm = $true
    user_metadata = @{
      full_name = $account.name
      phone_number = $account.phone
    }
  } | ConvertTo-Json -Depth 4

  if ($existing) {
    $uri = "$SupabaseUrl/auth/v1/admin/users/$($existing.id)"
    Invoke-RestMethod -Method Put -Uri $uri -Headers $headers -Body $body | Out-Null
    Write-Host "Updated $($account.email)"
  } else {
    $uri = "$SupabaseUrl/auth/v1/admin/users"
    Invoke-RestMethod -Method Post -Uri $uri -Headers $headers -Body $body | Out-Null
    Write-Host "Created $($account.email)"
  }
}

Write-Host "Done. Created/updated rent@gmail.com and owner@gmail.com through owner20@gmail.com."

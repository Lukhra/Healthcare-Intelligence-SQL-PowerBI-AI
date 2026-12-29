param(
  [string]$Server = ".\SQLEXPRESS",
  [string]$Database = "LukhraHealthcareSynthetic"
)
$ErrorActionPreference = "Stop"
if ($Database -notmatch '^[A-Za-z][A-Za-z0-9_]{0,70}$') { throw "Choose a simple database name." }
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
# Uses Windows authentication. Requires an installed, running SQL Server instance and CREATE DATABASE permission.
$master = [System.Data.SqlClient.SqlConnection]::new("Server=$Server;Database=master;Integrated Security=True;TrustServerCertificate=True;")
$master.Open()
try {
  $cmd=$master.CreateCommand()
  $cmd.CommandText="SELECT DB_ID(N'$Database')"
  $existing=$cmd.ExecuteScalar()
  if ($existing -ne [DBNull]::Value -and $null -ne $existing) { throw "Database already exists. Choose a new name. Nothing was overwritten." }
  $cmd.CommandText="CREATE DATABASE [$Database]"
  [void]$cmd.ExecuteNonQuery()
} finally { $master.Close() }
$conn=[System.Data.SqlClient.SqlConnection]::new("Server=$Server;Database=$Database;Integrated Security=True;TrustServerCertificate=True;")
$conn.Open()
function Execute-Sql([string]$sql) {
  $cmd=$conn.CreateCommand(); $cmd.CommandText=$sql; $cmd.CommandTimeout=0
  try { [void]$cmd.ExecuteNonQuery() } finally { $cmd.Dispose() }
}
function Write-Batch($bulk,$dt) {
  if ($dt.Rows.Count -gt 0) { $bulk.WriteToServer($dt); $dt.Clear() }
}
try {
  Execute-Sql (Get-Content (Join-Path $root "01_schema_sqlserver.sql") -Raw)
  $dict=Import-Csv (Join-Path $root "data_dictionary.csv")
  $counts=Import-Csv (Join-Path $root "table_counts.csv")
  $culture=[System.Globalization.CultureInfo]::InvariantCulture
  foreach ($entry in $counts) {
    $name=$entry.table
    $cols=@($dict | Where-Object {$_.table -eq $name})
    $dt=New-Object System.Data.DataTable
    foreach ($c in $cols) {
      $type=switch($c.type) {'INTEGER' {[int]}; 'DATE' {[datetime]}; 'DATETIME' {[datetime]}; 'REAL' {[decimal]}; default {[string]}}
      [void]$dt.Columns.Add($c.column,$type)
    }
    $bulk=[System.Data.SqlClient.SqlBulkCopy]::new($conn,[System.Data.SqlClient.SqlBulkCopyOptions]::CheckConstraints,$null)
    try {
      $bulk.DestinationTableName="[dbo].[$name]"; $bulk.BatchSize=10000; $bulk.BulkCopyTimeout=0
      foreach($c in $cols) {[void]$bulk.ColumnMappings.Add($c.column,$c.column)}
      Import-Csv (Join-Path $root "csv\$name.csv") | ForEach-Object {
        $row=$dt.NewRow()
        foreach($c in $cols) {
          $v=$_.PSObject.Properties[$c.column].Value
          if ([string]::IsNullOrEmpty($v)) {$row[$c.column]=[DBNull]::Value}
          else {
            $row[$c.column]=switch($c.type) {
              'INTEGER' {[int]::Parse($v,$culture)}
              'DATE' {[datetime]::ParseExact($v,'yyyy-MM-dd',$culture)}
              'DATETIME' {[datetime]::ParseExact($v,'yyyy-MM-dd HH:mm:ss',$culture)}
              'REAL' {[decimal]::Parse($v,$culture)}
              default {$v}
            }
          }
        }
        [void]$dt.Rows.Add($row)
        if($dt.Rows.Count -ge 10000){Write-Batch $bulk $dt}
      }
      Write-Batch $bulk $dt
    } finally {$bulk.Close(); $dt.Dispose()}
    $cmd=$conn.CreateCommand();$cmd.CommandText="SELECT COUNT_BIG(*) FROM [dbo].[$name]"
    $actual=$cmd.ExecuteScalar()
    if ($actual -ne [long]$entry.rows) {throw "Count mismatch for ${name}: expected $($entry.rows), received $actual"}
    Write-Host "$name : $actual rows"
  }
  $views=Get-Content (Join-Path $root "03_views_sqlserver.sql") -Raw
  foreach($batch in [regex]::Split($views,'(?im)^\s*GO\s*$')) {if($batch.Trim()){Execute-Sql $batch}}
  Write-Host "Import and count checks complete: $Database"
} catch {
  Write-Warning "A new database may have been partially created. Review the error. Use a different new database name to retry after correcting the cause."
  throw
} finally {$conn.Close()}

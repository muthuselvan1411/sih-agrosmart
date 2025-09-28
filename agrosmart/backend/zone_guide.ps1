# PowerShell Zone Creation Test for AgroSmart Backend

Write-Host "=== Zone Creation Guide for AgroSmart Backend ===" -ForegroundColor Green
Write-Host ""

Write-Host "📋 ZONE CREATION REQUIREMENTS:" -ForegroundColor Yellow
Write-Host "   Required Fields (only 2!):"
Write-Host "   ├── name: Zone name (1-100 characters)"
Write-Host "   │   └── Examples: 'North Field', 'Greenhouse A', 'Irrigation Zone 1'"
Write-Host "   └── code: Short identifier (1-50 characters)"
Write-Host "       └── Examples: 'ZONE_N1', 'GH_A', 'IRR_01'"
Write-Host ""

Write-Host "   Optional Fields:"
Write-Host "   ├── location: GPS coordinates"
Write-Host "   │   └── Format: {\"lat\": 28.6139, \"lng\": 77.2090}"
Write-Host "   └── notes: Additional information"
Write-Host "       └── Example: 'Drip irrigation system installed'"
Write-Host ""

Write-Host "🔧 BACKEND AUTO-GENERATES:" -ForegroundColor Cyan
Write-Host "   ├── id: Unique identifier"
Write-Host "   ├── farmer_id: Links to authenticated farmer"
Write-Host "   ├── is_active: true (by default)"
Write-Host "   ├── created_at: Current timestamp"
Write-Host "   └── updated_at: Current timestamp"
Write-Host ""

Write-Host "📍 API ENDPOINTS:" -ForegroundColor Magenta
Write-Host "   POST /api/v1/zones/     - Create new zone"
Write-Host "   GET  /api/v1/zones/     - List farmer's zones"
Write-Host "   PUT  /api/v1/zones/{id} - Update zone"
Write-Host "   DELETE /api/v1/zones/{id} - Delete zone (soft delete)"
Write-Host ""

Write-Host "💡 MINIMAL ZONE CREATION EXAMPLES:" -ForegroundColor Green
Write-Host ""

Write-Host "Example 1 - Minimal (only required fields):" -ForegroundColor Yellow
$example1 = @"
{
  "name": "North Field",
  "code": "ZONE_N1"
}
"@
Write-Host $example1 -ForegroundColor White

Write-Host ""
Write-Host "Example 2 - With GPS location:" -ForegroundColor Yellow
$example2 = @"
{
  "name": "South Greenhouse", 
  "code": "ZONE_S1",
  "location": {"lat": 28.6139, "lng": 77.2090}
}
"@
Write-Host $example2 -ForegroundColor White

Write-Host ""
Write-Host "Example 3 - Complete with all fields:" -ForegroundColor Yellow
$example3 = @"
{
  "name": "East Irrigation Zone",
  "code": "ZONE_E1", 
  "location": {"lat": 28.6150, "lng": 77.2100},
  "notes": "Drip irrigation with automated scheduling"
}
"@
Write-Host $example3 -ForegroundColor White

Write-Host ""
Write-Host "🚀 QUICK START STEPS:" -ForegroundColor Green
Write-Host "1. Start backend server: uvicorn main:app --host 0.0.0.0 --port 8000"
Write-Host "2. Create/login farmer to get authentication token"
Write-Host "3. Send POST request to /api/v1/zones/ with name + code"
Write-Host "4. Backend creates zone and returns complete zone object"
Write-Host ""

Write-Host "✅ That's it! Zone creation is very simple - just name and code required!" -ForegroundColor Green
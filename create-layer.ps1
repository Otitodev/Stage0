# Configuration
$layerName = "fastapi-deps"
$pythonVersion = "python3.11"
$requirementsFile = "requirements.txt"
$outputZip = "layer.zip"

# Create python directory for the layer
$pythonDir = "python"
New-Item -ItemType Directory -Force -Path $pythonDir

try {
    Write-Host "Step 1/3: Installing dependencies..."
    pip install -r $requirementsFile -t "$pythonDir/lib/$pythonVersion/site-packages/" `
        --no-cache-dir `
        --platform manylinux2014_x86_64 `
        --only-binary=:all: `
        --python-version 3.11

    Write-Host "`nStep 2/3: Creating layer package..."
    Compress-Archive -Path $pythonDir -DestinationPath $outputZip -Force

    Write-Host "`nStep 3/3: Publishing layer..."
    $layerArn = aws lambda publish-layer-version `
        --layer-name $layerName `
        --description "FastAPI and Dependencies" `
        --license-info "MIT" `
        --zip-file "fileb://$outputZip" `
        --compatible-runtimes $pythonVersion `
        --query 'LayerVersionArn' `
        --output text

    Write-Host "`n✅ Layer created successfully!"
    Write-Host "Layer ARN: $layerArn"
    Write-Host "Don't forget to attach this layer to your Lambda function."
}
catch {
    Write-Host "`n❌ An error occurred:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
}
finally {
    # Clean up
    if (Test-Path $pythonDir) {
        Remove-Item -Recurse -Force $pythonDir
    }
    Write-Host "`nCleanup complete."
}

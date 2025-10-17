# Configuration
$functionName = "FastAPIHNGFunction"
$runtime = "python3.11"
$handler = "main.handler"
$region = "eu-north-1"
$roleArn = "arn:aws:iam::114498381496:role/hngfullaccess"
$sourceDir = "C:\Users\USER\Documents\hng-stage0\lambda"
$outputZip = "lambda_code.zip"
$bucketName = "hngstag0"
$s3Key = "lambda-code/$functionName-$(Get-Date -Format 'yyyyMMddHHmmss').zip"

# Change to source directory
Set-Location -Path $sourceDir

# Clean up previous deployment package if it exists
if (Test-Path $outputZip) {
    Remove-Item $outputZip
}

try {
    # Step 1: Create deployment package with just your code
    Write-Host "Step 1/3: Creating code package..."
    Compress-Archive -Path "main.py" -DestinationPath $outputZip

    # Step 2: Upload to S3
    Write-Host "`nStep 2/3: Uploading code package to S3..."
    aws s3 cp $outputZip "s3://$bucketName/$s3Key"
    
    # Wait for S3 upload to complete
    Start-Sleep -Seconds 2

    # Step 3: Deploy/Update Lambda function
    Write-Host "`nStep 3/3: Deploying Lambda function..."
    
    # Get the latest layer version ARN
    $layerArn = aws lambda list-layer-versions `
        --layer-name fastapi-deps `
        --query 'LayerVersions[0].LayerVersionArn' `
        --output text

    # Check if function exists
    $functionExists = aws lambda list-functions --query "Functions[?FunctionName=='$functionName']" --output json | ConvertFrom-Json
    
    if ($functionExists) {
        # Update existing function
        Write-Host "Updating existing Lambda function..."
        aws lambda update-function-code --function-name $functionName --s3-bucket $bucketName --s3-key $s3Key
        aws lambda update-function-configuration `
            --function-name $functionName `
            --runtime $runtime `
            --handler $handler `
            --role $roleArn `
            --timeout 30 `
            --memory-size 256 `
            --layers $layerArn
    } else {
        # Create new function
        Write-Host "Creating new Lambda function..."
        $createParams = @{
            FunctionName = $functionName
            Runtime = $runtime
            Handler = $handler
            Role = $roleArn
            Timeout = 30
            MemorySize = 256
            Code = @{
                S3Bucket = $bucketName
                S3Key = $s3Key
            }
            Layers = @($layerArn)
        }
        $createParams | ConvertTo-Json -Depth 5 | Out-File -FilePath "temp_config.json" -Encoding ascii
        
        aws lambda create-function --cli-input-json "file://temp_config.json"
        Remove-Item "temp_config.json" -ErrorAction SilentlyContinue
    }
    
    Write-Host "`n✅ Deployment successful! Your Lambda function '$functionName' is now live in $region."
    Write-Host "S3 Package: s3://$bucketName/$s3Key"
}
catch {
    Write-Host "`n❌ An error occurred during deployment:" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host "Stack Trace: $($_.ScriptStackTrace)" -ForegroundColor Red
}
finally {
    Write-Host "`nCleanup complete."
}
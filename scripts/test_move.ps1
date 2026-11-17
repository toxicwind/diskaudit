# Test script for move.py using Windows UI Automation (send-keys equivalent)
# This uses .NET to send keystrokes to the Python script

Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName System.Windows.Forms

# Start Python process
Write-Host "Starting move.py in DRY-RUN mode..."
$process = Start-Process -FilePath "python" -ArgumentList "move.py" -WorkingDirectory "C:\Users\Snacky" -PassThru -NoNewWindow

# Wait for process to start and stabilize
Start-Sleep -Milliseconds 500

# Send mode selection: "1" for DRY-RUN
Write-Host "Sending input: 1 (DRY-RUN mode)"
[System.Windows.Forms.SendKeys]::SendWait("1")
Start-Sleep -Milliseconds 200
[System.Windows.Forms.SendKeys]::SendWait("{ENTER}")

# Wait for process to complete
$process.WaitForExit()

Write-Host "Test complete. Exit code: $($process.ExitCode)"

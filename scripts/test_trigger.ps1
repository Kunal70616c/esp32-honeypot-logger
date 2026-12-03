$targetIP = "<ESP32_IP>"
$targetPort = 22
$payload = "admin"

$client = New-Object System.Net.Sockets.TcpClient($targetIP, $targetPort)
$stream = $client.GetStream()
$writer = New-Object System.IO.StreamWriter($stream)
$writer.WriteLine($payload)
$writer.Flush()
Start-Sleep -Milliseconds 300
$writer.Close()
$client.Close()

Write-Host "Sent '$payload' to ${targetIP}:${targetPort}"

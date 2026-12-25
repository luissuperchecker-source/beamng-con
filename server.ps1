# BeamNG Handy-Controller - PC-Server
# Startet einen Webserver im Heimnetz und gibt die Eingaben vom Handy als virtuellen Xbox-Controller aus.
# Benoetigt den Treiber ViGEmBus (Installer im Ordner "downloads").
param([int]$Port = 8765)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$htmlPath = Join-Path $here 'index.html'

Add-Type -AssemblyName System.Net
[Reflection.Assembly]::LoadFrom((Join-Path $here 'Nefarius.ViGEm.Client.dll')) | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading;

public static class PadServer {
    // Zustand vom Handy: Lenkung -1..1, Gas 0..1, Bremse 0..1, Buttons
    public static volatile float Steer, Gas, Brake;
    public static volatile bool Hb, Rst, Cam;
    static long lastUpdate;
    static string html = "";

    public static bool Alive { get { return Environment.TickCount - Interlocked.Read(ref lastUpdate) < 600; } }

    public static void Start(int port, string page) {
        html = page;
        var listener = new TcpListener(IPAddress.Any, port);
        listener.Start();
        new Thread(() => {
            while (true) {
                try {
                    var c = listener.AcceptTcpClient();
                    new Thread(() => Handle(c)) { IsBackground = true }.Start();
                } catch { }
            }
        }) { IsBackground = true }.Start();
    }

    static void Handle(TcpClient c) {
        try {
            c.NoDelay = true;
            using (c) using (var s = c.GetStream()) {
                var reader = new StreamReader(s, Encoding.ASCII);
                while (true) {
                    string line = reader.ReadLine();
                    if (line == null) return;
                    string path = "/";
                    var parts = line.Split(' ');
                    if (parts.Length > 1) path = parts[1];
                    string h;
                    while (!string.IsNullOrEmpty(h = reader.ReadLine())) { }
                    byte[] body; string type; string status = "200 OK";
                    if (path.StartsWith("/s?")) {
                        Parse(path.Substring(3));
                        body = Encoding.ASCII.GetBytes("ok"); type = "text/plain";
                    } else if (path == "/" || path.StartsWith("/index")) {
                        body = Encoding.UTF8.GetBytes(html); type = "text/html; charset=utf-8";
                    } else {
                        body = Encoding.ASCII.GetBytes("not found"); type = "text/plain"; status = "404 Not Found";
                    }
                    var head = Encoding.ASCII.GetBytes("HTTP/1.1 " + status + "\r\nContent-Type: " + type +
                        "\r\nCache-Control: no-store\r\nContent-Length: " + body.Length + "\r\nConnection: keep-alive\r\n\r\n");
                    s.Write(head, 0, head.Length);
                    s.Write(body, 0, body.Length);
                    s.Flush();
                }
            }
        } catch { }
    }

    static float F(string v, float min, float max) {
        float f;
        if (!float.TryParse(v, System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out f)) return 0;
        return Math.Max(min, Math.Min(max, f));
    }

    static void Parse(string q) {
        foreach (var kv in q.Split('&')) {
            var p = kv.Split('=');
            if (p.Length != 2) continue;
            switch (p[0]) {
                case "st": Steer = F(p[1], -1, 1); break;
                case "g": Gas = F(p[1], 0, 1); break;
                case "b": Brake = F(p[1], 0, 1); break;
                case "hb": Hb = p[1] == "1"; break;
                case "r": Rst = p[1] == "1"; break;
                case "c": Cam = p[1] == "1"; break;
            }
        }
        Interlocked.Exchange(ref lastUpdate, Environment.TickCount);
    }
}
'@

# Virtuellen Xbox-360-Controller anlegen
try {
    $client = New-Object Nefarius.ViGEm.Client.ViGEmClient
} catch {
    Write-Host ''
    Write-Host 'FEHLER: Der Treiber ViGEmBus ist nicht installiert.' -ForegroundColor Red
    Write-Host 'Bitte zuerst downloads\ViGEmBus_1.22.0_x64_x86_arm64.exe ausfuehren und den PC neu starten.'
    exit 1
}
$pad = $client.CreateXbox360Controller()
$pad.Connect()

$html = [IO.File]::ReadAllText($htmlPath, [Text.Encoding]::UTF8)
[PadServer]::Start($Port, $html)

$ips = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254*' }).IPAddress
Write-Host ''
Write-Host '=== BeamNG Handy-Controller laeuft (virtueller Xbox-Controller) ===' -ForegroundColor Green
Write-Host 'Oeffne auf dem Handy (gleiches WLAN) eine dieser Adressen:'
foreach ($ip in $ips) { Write-Host "   http://$($ip):$Port" -ForegroundColor Cyan }
Write-Host ''
Write-Host 'Beenden: dieses Fenster schliessen oder Strg+C.'

$axX  = [Nefarius.ViGEm.Client.Targets.Xbox360.Xbox360Axis]::LeftThumbX
$slLT = [Nefarius.ViGEm.Client.Targets.Xbox360.Xbox360Slider]::LeftTrigger
$slRT = [Nefarius.ViGEm.Client.Targets.Xbox360.Xbox360Slider]::RightTrigger
$btnA = [Nefarius.ViGEm.Client.Targets.Xbox360.Xbox360Button]::A
$btnY = [Nefarius.ViGEm.Client.Targets.Xbox360.Xbox360Button]::Y
$btnB = [Nefarius.ViGEm.Client.Targets.Xbox360.Xbox360Button]::B

$pad.AutoSubmitReport = $false
try {
    while ($true) {
        $alive = [PadServer]::Alive
        $st = if ($alive) { [PadServer]::Steer } else { 0 }
        $g  = if ($alive) { [PadServer]::Gas } else { 0 }
        $b  = if ($alive) { [PadServer]::Brake } else { 0 }
        $pad.SetAxisValue($axX, [int16][Math]::Round($st * 32767))
        $pad.SetSliderValue($slRT, [byte][Math]::Round($g * 255))
        $pad.SetSliderValue($slLT, [byte][Math]::Round($b * 255))
        $pad.SetButtonState($btnA, ($alive -and [PadServer]::Hb))
        $pad.SetButtonState($btnY, ($alive -and [PadServer]::Rst))
        $pad.SetButtonState($btnB, ($alive -and [PadServer]::Cam))
        $pad.SubmitReport()
        Start-Sleep -Milliseconds 8
    }
} finally {
    $pad.Disconnect()
    $client.Dispose()
}

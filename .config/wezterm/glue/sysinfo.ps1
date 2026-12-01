# WezTerm のステータスバー（mosaic）用に、Windows の CPU・メモリ・GPU・ネットワーク・ディスクを数秒ごとに
# JSON へ書き出す。WezTerm（glue/system.lua）が 1 つだけ裏で起動し、WezTerm が終われば自分も終わる。
# mosaic の cpu/ram/network/disk は Windows では「CIM の問い合わせが遅くて描画を止める」ので隠れる。
# ここで別のプロセスにすれば、描画はファイルを読むだけで済む。CIM のクラス名は言語によらない（性能カウンタの
# 名前は日本語の Windows では日本語になるので使わない）。
param(
    [Parameter(Mandatory)] [int] $ParentPid,
    [Parameter(Mandatory)] [string] $Out,
    [int] $Interval = 3
)
$ErrorActionPreference = 'SilentlyContinue'

# 二重起動を防ぐ: ロックファイルの PID がまだ生きていれば終わる
$lock = "$Out.pid"
if (Test-Path $lock) {
    $other = Get-Content $lock -Raw
    if ($other -and ($other -as [int]) -and ($other -as [int]) -ne $PID -and (Get-Process -Id ([int]$other) -ErrorAction SilentlyContinue)) {
        exit 0
    }
}
Set-Content -Path $lock -Value $PID -NoNewline

$nvsmi = (Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue).Source
$prevNet = $null
$prevAt = $null

try {
    while ($true) {
        if (-not (Get-Process -Id $ParentPid -ErrorAction SilentlyContinue)) { break }

        $info = [ordered]@{ at = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }

        $cpu = Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"
        if ($cpu) { $info.cpu = [int]$cpu.PercentProcessorTime }

        $os = Get-CimInstance Win32_OperatingSystem
        if ($os) {
            $total = [double]$os.TotalVisibleMemorySize
            $free = [double]$os.FreePhysicalMemory
            $info.ram = [int](100 * ($total - $free) / $total)
            $info.ram_used_gb = [math]::Round(($total - $free) / 1MB, 1)
            $info.ram_total_gb = [math]::Round($total / 1MB, 1)
        }

        # ネットワーク: 受信・送信のバイト数の差から 1 秒あたりを出す（仮想アダプタも含めた合計）
        $nics = Get-CimInstance Win32_PerfRawData_Tcpip_NetworkInterface
        if ($nics) {
            $rx = ($nics | Measure-Object -Property BytesReceivedPersec -Sum).Sum
            $tx = ($nics | Measure-Object -Property BytesSentPersec -Sum).Sum
            $now = [DateTime]::UtcNow
            if ($prevNet) {
                $dt = ($now - $prevAt).TotalSeconds
                if ($dt -gt 0) {
                    $info.net_rx = [int64](($rx - $prevNet.rx) / $dt)
                    $info.net_tx = [int64](($tx - $prevNet.tx) / $dt)
                }
            }
            $prevNet = @{ rx = $rx; tx = $tx }
            $prevAt = $now
        }

        $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'"
        if ($disk -and $disk.Size) {
            $info.disk = [int](100 * ($disk.Size - $disk.FreeSpace) / $disk.Size)
        }

        if ($nvsmi) {
            $line = & $nvsmi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu --format=csv,noheader,nounits 2>$null |
                Select-Object -First 1
            if ($line) {
                $v = $line -split ',\s*'
                $info.gpu = [int]$v[0]
                $info.vram_used_gb = [math]::Round([double]$v[1] / 1024, 1)
                $info.vram_total_gb = [math]::Round([double]$v[2] / 1024, 1)
                $info.gpu_temp = [int]$v[3]
            }
        }

        $battery = Get-CimInstance Win32_Battery | Select-Object -First 1
        if ($battery) {
            $info.battery = [int]$battery.EstimatedChargeRemaining
            # 2 = AC 電源
            $info.charging = ($battery.BatteryStatus -eq 2)
        }

        $json = $info | ConvertTo-Json -Compress
        $tmp = "$Out.tmp"
        [IO.File]::WriteAllText($tmp, $json)
        Move-Item -Force -Path $tmp -Destination $Out
        Start-Sleep -Seconds $Interval
    }
} finally {
    if ((Get-Content $lock -Raw -ErrorAction SilentlyContinue) -eq "$PID") { Remove-Item $lock -ErrorAction SilentlyContinue }
}

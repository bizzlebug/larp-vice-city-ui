## Route 1, 2026-12-17

Ryzen 7 9800X3D, RX 9070 XT, 1728×720 to 3440×1440, FSR FG 4.0.2 2x, Anti-Lag 2. Rendered frames only. Both second passes ran 56.6 s with camera_off_most=0. First passes excluded for camera drift. One measured pass each. Windows process dedicated usage sampled about once per second during the measured interval.

| Backend | Avg FPS | 1% low | P99 ms | Worst ms | Mean / peak MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| FSR 4.1.2 | 44.27 | 24.32 | 37.372 | 47.26 | 10563 / 10732 |
| OtterRR | 41.05 | 24.87 | 37.601 | 48.92 | 10967 / 11234 |

Both exited normally. The OtterRR log records D3D12 network timings around 5.4 ms median in the second drive. The runtime log reports 5280/5280 successful dispatches at the last periodic checkpoint. The two street views during warm-up differed by about two route seconds. No obvious gross corruption, but no reliable evidence for less noise or better motion. Several optional guides including reflection motion vectors were absent. This tests reconstruction on the existing upscaler input, not a bypass of the game's upstream denoisers. Keep experimental.


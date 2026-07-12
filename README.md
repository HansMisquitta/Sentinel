# SENTINEL — Tactical Air Defense Management System

> 4-channel FPGA-based threat classification and missile engagement controller  
> Extended from a single-target midterm design (v1.0) to a multi-sector real-time system (v3.0)  
> VHDL 2008 · 50 MHz · 44 flip-flops · Verified with GHDL

---

## Live Demo

Open `sentinel_v3.1.html` in any browser — no installation required.  
Runs the full VHDL Boolean logic and FSM as a real-time interactive simulation.

---

## What It Does

SENTINEL monitors up to 4 simultaneous aerial targets across compass sectors (N/E/S/W).  
For each channel it evaluates three sensor conditions against an IFF (Identification: Friend or Foe) gate,  
computes a weighted threat score, and routes the highest-priority threat through a 5-state engagement FSM.  
When missile stock depletes, the system automatically falls back to electronic jamming.

---

## Architecture

```
Sensor Inputs (16-bit bus — 4 channels × 4 bits: A, B, C, D)
        │
        ▼
┌─────────────────────────┐
│   Combinational Logic   │  TL1 = D·(AB + BC + AC)   [majority gate]
│   (per channel ×4)      │  TL0 = D·(A ⊕ B ⊕ C)     [XOR / odd parity]
│   Weighted Score Engine │  SCORE = D·(pairs×3 + singles×1)   range 0–12
└────────────┬────────────┘
             │
             ▼
┌────────────────────────┐
│   Priority Encoder     │  Selects highest-score channel (CH3 > CH2 > CH1 > CH0)
└────────────┬───────────┘
             │
             ▼
┌────────────────────────┐     ┌──────────────────────────┐
│   5-State FSM          │────▶│  UART Transmitter        │  115200 baud
│   (per channel)        │     │  T=TRACKING W=WARNING    │
│   50 MHz · 44 FFs      │     │  E=ENGAGE   I=INTERCEPT  │
└────────────┬───────────┘     └──────────────────────────┘
             │
     ┌───────┴────────┐
     ▼                ▼
 ENGAGE           JAMMER
(stock > 0)      (stock = 0)
     │
     ▼
Missile Stock Register (0–5)
RELOAD_REQ · ALARM_SECTOR[N,E,S,W]
```

---

## FSM States

| State | Code | Description |
|---|---|---|
| IDLE | 0x01 | No threat — system ready |
| TRACKING | 0x02 | Target acquired — monitoring |
| WARNING | 0x03 | Alarm confirmed — engagement timer counting |
| ENGAGE | 0x04 | Timer expired — missile fired (or jammer if stock = 0) |
| INTERCEPT | 0x05 | Recovering — returns to IDLE next cycle |

---

## v1.0 vs v3.0 Comparison

| Feature | v1.0 — Midterm | v3.0 — SENTINEL |
|---|---|---|
| Input width | 4 bits (A, B, C, D) | 16-bit bus — 4 sectors × 4 bits |
| Targets monitored | 1 | 4 simultaneously |
| Threat classification | Majority gate | Weighted score engine (0–12) |
| FSM states | 4 (IDLE, TRACK, WARN, ENGAGE) | 5 (+ INTERCEPT cooldown) |
| Warning timer | 5 cycles | 10 cycles |
| Resource management | None | Missile stock 0–5 + jammer fallback |
| Alarm output | Global single bit | 4-bit ALARM_SECTOR [N, E, S, W] |
| Fault recovery | None | `when others => IDLE` in 1 cycle |
| Telemetry | None | event_code + stock_out via UART |
| Response time | 7 cycles = 140 ns | 12 cycles = 240 ns (safer pipeline) |

---

## Output Signals

| Signal | Width | Description |
|---|---|---|
| `TL1` | 1-bit | Threat level MSB — HIGH when majority pairs active |
| `TL0` | 1-bit | Threat level LSB — HIGH on odd XOR of A/B/C |
| `ENGAGE` | 1-bit | Missile fire command — 1-cycle pulse |
| `JAMMER` | 1-bit | Electronic countermeasure — active when stock = 0 |
| `ALARM_SECTOR` | 4-bit | Active threat sector: bit[3]=N, [2]=E, [1]=S, [0]=W |
| `RELOAD_REQ` | 1-bit | HIGH when missile_stock = 0 |
| `stock_out` | 4-bit | Current missile count (0–5) |
| `uptime` | 32-bit | Clock cycles since reset |
| `event_code` | 8-bit | FSM state for UART serial output |

---

## Files

| File | Description |
|---|---|
| `Sentinel_v3.vhd` | Main design entity — combinational logic, FSM, UART trigger, stock management |
| `tb_sentinel_v3.vhd` | 7-scenario testbench — verified clean with GHDL (0 errors, 0 warnings) |
| `sentinel_v3.1.html` | Browser-based virtual radar console — open locally, no server needed |

---

## Simulation — GHDL

```bash
# Compile
ghdl -a --std=08 Sentinel_v3.vhd
ghdl -a --std=08 tb_sentinel_v3.vhd

# Elaborate
ghdl -e --std=08 tb_sentinel_v3

# Run (6000 ns covers all 7 scenarios)
ghdl -r --std=08 tb_sentinel_v3 --stop-time=6000ns
```

**Expected output:**
```
SCN1: Cold reset            → PASS
SCN2: Friendly fly-by       → PASS  (IFF=0 suppresses all outputs)
SCN3: Full engagement       → PASS  (IDLE→TRACKING→WARNING→ENGAGE→INTERCEPT)
SCN4: Pause mid-WARNING     → PASS  (FSM frozen while paused)
SCN5: Multi-target          → PASS  (CH3 wins priority over CH2)
SCN6: Foe retreat           → PASS  (ENGAGE never fires)
SCN7: Reset under threat    → PASS  (clean return to IDLE)
```

---

## Simulation — EDA Playground

1. Paste `Sentinel_v3.vhd` into the **Design** panel
2. Paste `tb_sentinel_v3.vhd` into the **Testbench** panel
3. Set simulator to **GHDL**
4. Set run options to `--std=08`
5. Set stop time to `6000 ns`
6. Click **Run**

---

## Virtual Radar Console

Open `sentinel_v3.1.html` in any modern browser.

**Features:**
- Live Boolean logic evaluation (TL1, TL0, ALARM) per input toggle
- 5-state FSM visualiser with active state highlighted
- 4-channel multi-target tracking with independent FSM per channel
- Weighted threat score bars and priority queue
- Missile stock pip display — depletes per engagement, triggers JAMMER at zero
- ALARM_SECTOR compass panel (N/E/S/W) — active only when RELOAD_REQ=1
- Animated radar sweep with colour-coded threat blips
- UART-style scrolling event log with cycle timestamps
- 6 scenario presets matching the testbench
- Clock speed control (5 levels: 300 ms → 22 ms per cycle)
- Pause/resume and log export to `.txt`

**Scenario to try first:**  
Select *Stock depletion + Jammer* → set clock to FAST → watch 5 missiles fire then JAMMER activate and ALARM_SECTOR light up.

---

## Synthesis Target

| Parameter | Value |
|---|---|
| Clock frequency | 50 MHz |
| Flip-flops | 44 |
| Estimated LUTs | ~90–110 |
| Target family | Xilinx 7-series / Intel Cyclone IV |
| Timer (simulation) | 10 cycles |
| Timer (hardware 50MHz) | Extend `timer_counter` to 28-bit for 5-second delay |

---

## Weighted Threat Score

Each channel computes a score used by the priority encoder for arbitration:

| Condition | Points |
|---|---|
| Any pair active (AB, BC, or AC) | +3 per pair |
| Any single condition (A, B, or C) | +1 each |
| IFF = 0 (Friendly) | Score forced to 0 |
| Maximum score (A=B=C=D=1) | 12 |

---

## UART Event Codes

| FSM State | ASCII | Hex |
|---|---|---|
| TRACKING | T | 0x54 |
| WARNING | W | 0x57 |
| ENGAGE | E | 0x45 |
| INTERCEPT | I | 0x49 |

Connect TX pin to a USB-serial adapter at **115200 baud, 8N1** to monitor live.

---

## Course Context

3rd-year Digital Logic Design module.  
v1.0 was the midterm submission (single-target controller).  
v3.0 (SENTINEL) is an independent extension built on top of that foundation.

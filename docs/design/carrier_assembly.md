# Driver carrier: soldering plan for 2026-11-17 (rev 5)

Builds the 4 × 6 cm carrier from **layout rev 5**: `3d prints/telescope/renders/driver_carrier_layout_rev5.html`.
Keep that page (or the printed bench sheet) beside this one. It has the component-side view and the mirrored
solder-side view, with every run and jumper drawn.

Rev 5 puts the **5 V buck flat on the board** (bottom right) with D1 beside it, and moves the driver left to columns
4 and 9. The motor rows (E–H) cut the board in two, so three **insulated jumpers on the component side, under the
driver module** carry VBAT, 3V3 and a GND link across.
- No battery, motor or 5 V conductor sits within one hole of a logic pad, except the module's own B2/VDD pin pair.
- R1 stays in the TX pigtail. D1 is now on the board.
- Checked by script (`code/cad/tools/check_carrier_rev5.py`): no hole on two nets, every part pin on its intended net,
  each net one connected piece, part outlines clear of each other and of the corner screws.
- Rev 4 (buck off board) is kept in `driver_carrier_layout_rev4.html` for reference.

**Hole names.** Component side up, J1/J2 on the right edge. Columns 1–20 run left → right along the 60 mm edge; rows A–N
run top → bottom. A1 is top-left. Before you start, mark "A1" and "N20" on both faces.

**Goal for tonight:** a carrier that passes every gate, with the display harness built and labelled.
**Update 20:30 (board metered):** the header check is done. P4 from pin 1 = GND, 3V3, IO17, IO18; P1 = VIN, TXD,
RXD, GND; P2/P3 as the harness table. So the harness **may be plugged into the display once Gate 3 passes.** USB
5 V does reach P1-1 (5.05 V measured), which D1 blocks; with D1 fitted, USB and the buck can be connected together.

**Wire rule:** jumpers W1–W3 are **insulated** solid wire on the component side, soldered only at their two end holes.
Every run on the solder side is bare tinned wire or a solder bridge.

---

## Materials
| Qty | Part | Where |
|---|---|---|
| 1 | 4 × 6 cm double-sided perf, 20 × 14 holes | |
| 1 | BTT TMC2209 V1.3 | U1, logic side col 4 (EN at C4), power side col 9 |
| 2 | 1 × 8 female header, 2.54 mm | Driver socket |
| 1 | Fixed 5 V buck ("5V", EY9), 22 × 17 | U2, flat, IN end left: IN+ M12, IN− J12, OUT+ M17, OUT− J17 |
| 1 | D1 Schottky 1N5817 / 1N5819 / SS34 (**not 1N400x**) | Standing, body over K20, band at K20, anode K19 |
| 1 | C1 100 µF 35 V electrolytic, 6.3 mm | + B11, − C11 |
| 1 | R2 10 kΩ ¼ W | Standing, B3 / C3 |
| 1 | R3 100 kΩ 1 % ¼ W | M2–M6 (flat) |
| 1 | R4 33 kΩ 1 % ¼ W | K2–K6 (flat) |
| 0–1 | C2 100 nF ceramic | Across R4's leads on the solder side, only if the battery reading is noisy later |
| 1 + mate | JST-XH 2-pin (J1) + plug lead | + B18, − C18, opening right |
| 1 + mate | JST-XH 4-pin (J2) + plug lead | E20–H20, opening right |
| 1 | R1 1 kΩ ¼ W | Inline in the TX (IO17) pigtail |
| 3–4 | 4-pin 1.25 mm pigtails (HC1.25 / MX1.25), ~10 cm | P1, P2, P3, P4 |
| — | Insulated solid wire 24–26 AWG (or 30 AWG Kynar) | Jumpers W1–W3 |
| — | Bare tinned wire 22–24 AWG | Solder-side runs, buck legs |
| — | Kapton tape | Under the buck |
| — | Heat-shrink, small + medium; label tape | R1, every harness joint |
| — | Fuse holder + 1 A fuse, or a 1.1 A PTC | Pack lead, between the pack and the XA007 switch (box build) |

**Tools:** iron, flux, solder, flush cutters, tweezers, magnifier, meter, bench supply with a current limit, IPA and a
brush.

---

## Order of operations

### 0. Before soldering
- [ ] Buck alone: 7.4 V in from the bench supply (0.3 A limit) → **5.0 V out**. Note it (STATUS U13).
- [ ] **Read the buck's lug labels.** The layout assumes: with IN at the top and component side up, both + lugs are on
  the left. Lying with IN to the left, the + lugs then sit in row M. If yours differs, stop and re-plan before step 5.
- [ ] Motor coils: BLK–GRN ≈ 3.7 Ω, RED–BLU ≈ 3.7 Ω, the two coils open to each other (U4).
- [ ] Mark A1 / N20. Keep A1, A20, N1, N20 empty: they sit beside the corner holes, where the case standoffs press.

### 1. Driver socket
- [ ] Headers on the module, module into **columns 4 and 9, rows C–J, EN at C4**. Tack one pin of each header, pull the
  module, finish.

### 2. Jumpers (component side, insulated), while the space under the module is open
- [ ] W1 3V3: **B6 → I6**.
- [ ] W2 GND: **D7 → K7**.
- [ ] W3 VBAT: **B8 → L8**.
- [ ] Lay them flat in columns 6, 7, 8, between the two header rows. Solder only at the six end holes.

### 3. GND (bare, solder side)
- [ ] Row D: D2 → D11, then D11 – C11. Row C: C11 → C18.
- [ ] MS2: E4 – D4. CLK: H4 – H5, then column 5 H5 → D5.
- [ ] Row K: K6 → K9, then K9 – J9. Row J: J9 → J20.
- [ ] **G4 stays unwired** (pin 5, the second PDN).

**Gate 1, meter:** D2, D4, E4, H4, D9, J9, C11, C18, K6, J12, J17 and J20 all read GND to each other.

### 4. Power, motor and logic runs
- [ ] VBAT (bare, solder side): row B B8 → B18; B9 – C9 (VM); L8 – M8; row M M6 → M12.
- [ ] 3V3: row B B2 → B6; row I I6 → I9 (VDD).
- [ ] Logic bridges: EN C2 → C4, PDN F2 → F4, STEP I2 → I4, DIR J2 → J4. Sense: K2 → M2 (column 2).
- [ ] Motor: E9 → E20 (A2 · GRN), F9 → F20 (A1 · BLK), G9 → G20 (B1 · RED), H9 → H20 (B2 · BLU).
- [ ] 5 V: M17 → M19 → K19; K20 – L20.
- [ ] Check row B: B6 (3V3) and B8 (VBAT) are separate, and **B7 stays empty**.

### 5. Parts
- [ ] C1 standing at **B11 (+) / C11 (−)**; stripe on C11.
- [ ] J1 at **B18 (+) / C18 (−)** and J2 at **E20–H20**, both opening to the right edge.
- [ ] R2 standing at **B3 / C3**. R3 flat **M2–M6**. R4 flat **K2–K6**.
- [ ] Buck: Kapton on its underside. Bend four bare legs, ~3 mm stand-off, each bent ~0.6 mm to land on the grid:
  **IN+ M12, IN− J12, OUT+ M17, OUT− J17.**
- [ ] D1 standing, body over K20, **band (cathode) at K20**, anode lead bent down into K19.

**Gate 2,** after cleaning the flux with IPA and checking every joint by magnifier:
- [ ] Meter: B18 to C18 open. J1+ reaches C9, B11, M6 and M12.
- [ ] B2 reaches I9. Nothing reaches G4.
- [ ] Pads B2, C2, F2, I2, J2, L2: **open to J1+ (VBAT), to each J2 pin, and to M17 (5 V).**
- [ ] I9 open to GND (J9). Neighbouring motor rows aren't shorted to each other.
- [ ] Bench supply 7.4 V / 0.3 A into J1:
  - C9 – D9 reads the supply, near-zero draw except the buck's idle current.
  - M17 – J17 reads **5.0 V**. L20 – J20 reads **≈ 4.6–4.7 V** (after D1).
  - L2 reads **0.248 × V_in** (1.84 V at 7.4 V). Note the pair: ADC calibration point 1 (U7).
- [ ] Supply off, 5 V (USB) onto L20: M17 reads ≈ 0 V. If it reads ~4.5 V, D1 is backwards.

### 6. Harness
| Pad | Signal | Pigtail wire |
|---|---|---|
| 1 C2 | EN | P3-3 (IO15) |
| 2 F2 | PDN | **P4-3 (IO17, TX) through R1 1k, joined to P4-4 (IO18, RX)**, one wire to the pad |
| 3 B2 | 3V3 | P4-2 |
| 4 I2 | STEP | P3-1 (IO6) |
| 5 J2 | DIR | P3-2 (IO7) |
| 6 D2 | GND | P4-1 |
| 7 L2 | Battery sense | P2-2 (IO9) |
| 8 L20 | 5 V after D1 | P1-1 (VIN) |
| 9 J20 | GND | P1-4 |
- [ ] R1 inline in the TX wire, near the carrier end; the TX/RX join just past it. Heat-shrink both.
- [ ] Each lead about 10 cm, flag-labelled with pad number and signal. Trim and insulate unused pigtail wires: P1-2,
  P1-3, P2-1 (IO46), P2-3 (IO14), P2-4 (IO5), P3-4 (IO16). Mark P1 pin 1 against the board's silkscreen, not the wire
  colour.

**Gate 3:** bench supply on J1: P1 plug pin 1 → pin 4 reads **≈ 4.6–4.7 V**.

### 7. Module in
- [ ] Supply **off**. Fit the TMC2209 with EN at C4; the pot ends up by C9.
- [ ] Supply on with no motor: draw stays near the buck's idle current. With the display unplugged, the driver's VDD is
  dead, so it stays in reset.
- [ ] Motor rule: plug and unplug it only with VM off.

### 8. Phase 2 tonight (needs a flash go-ahead for `tmc_bench`)
- [ ] Supply off. Plug the harness into P1–P4, motor into J2. USB can stay connected (D1 fitted).
- [ ] Claude flashes `tmc_bench` (go-ahead), then supply on at 7.4 V, 0.5 A limit.
- [ ] Driver link (`s`): expect `version 0x21 OK`, IFCNT incrementing, `stealth 1`, `ihold 0`, `mstep 16`.
- [ ] Tape flag on the shaft; `f` / `b` one rev each way; `F` 10 revs (count). Then the shaft turns freely by hand (EN off).
- [ ] Runbook Phase 2 has the full list and what to do if the link fails.

---

## Results to bring back
- Buck output at 7.4 V in (U13), and its lug labels as read.
- Coil resistances (U4).
- L2 reading at a metered supply voltage (U7 point 1).
- P1 voltage after D1.
- Anything that didn't match the layout.

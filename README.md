# Duckopoly - CPE 487 Final Project

Andy Lian, Jeffrey Ober, Jerson Yang

We pledge our honor that we have abided by the Stevens Honor System.

## Project Overview
When you think of a board game, what is the first one that comes to mind? Monopoly, of course. Now, what if Monopoly existed on a Digilent Nexys A7-100T FPGA board? Introducing Duckopoly, a 16-space miniature Monopoly game themed around Hoboken's Stevens Institute of Technology built for 2 players with 10 ownable campus properties, Chance cards, and classic corner spaces.

Implemented in SystemVerilog on a single 100 MHz clock domain, Duckopoly runs a complete 2-player game engine, 20 state Moore Machine, and a real time 640x480 @ 60 Hz VGA graphics pipeline. Player 1 plays as **Attila** and Player 2 plays as **Tillie**.
<img width="3256" height="2319" alt="CPE 487 Final Presentation - Duckopoly" src="https://github.com/user-attachments/assets/40a22195-93b1-45d8-80d7-aa89b02cf61b" />


## Expected Behavior Description
- **Players & Economy:**  2 Players (Attila and Tillie) start on **GO** with **$750**. The bank tracks a limited supply of **8 houses** and **3 hotels**.
- **Movement:**  `BTNC` rolls two independent 2-faced dice with a 100MHz free-running counter (Moving 2-4 Spaces). Passing **GO** results in **+$50** to the player's balance. Rolling doubles earns extra rolls until the third double, after which the player is sent to **Campus Police** and pays a **$50** fine.
- **Properties & Building:**  The board has 8 campus properties (4 color sets), 2 forms of transportation (Ferry and Lackawanna/Train). Landing on an unowned property would prompt the player with **Buy(`BTNL`)** or **Pass(`BTNR`)**. Landing on their own property would prompt the active player to **Build(`BTNL`)** or **Pass(`BTNR`)** for houses or hotel upgrades.
- **Chance Cards:**  10 Stevens-themed Chance cards handle bank payout, fines, all-player fees, tile relocation, and collecting $10 from an opponent.
- **Live Display:**  Left **480x480** region displays the Duckopoly board, player sprites (Attila/Tillie), color-coded ownership bars, and House/Hotel marker. Right **160x480** HUD (Heads-Up Display) holds the active turn banner, cash balance, dice values, remaining house/hotels, chance card text, and button prompts.
- **Win Condition:**  If the active player cannot afford rent or a fine, their cash is set to 0 (to prevent unsigned underflow) and the game enters **Game Over (`S19`)**, displaying the winner until `BTND` restarts the match.


### 16-Space Board Map (Clockwise from GO)
| Index | Space | Type | 
| :---: | :--- | :--- | 
| **0** | GO - Collect $50 | Corner |
| **1** | Palmer Hall | Brown |
| **2** | Chance Space | Event |
| **3** | Jonas Hall | Brown |
| **4** | Campus Police/ Just Visiting | Corner |
| **5** | Edwin A. Stevens | Light Blue |
| **6** | Ferry | Transit |
| **7** | Babbio | Light  Blue |
| **8** | Free Parking | Corner |
| **9** | Pierce Dining Hall | Orange |
| **10** | Chance | Event |
| **11** | Samuel C. Williams Library | Orange |
| **12** | Go to Campus Police | Corner |
| **13** | North Tower | Dark Blue |
| **14** | Lackawanna | Transit |
| **15** | South Tower | Dark Blue |

## Necessary Attachments
- **FPGA Board:** Digilent Nexys A7-100T
- **Programming/ Power Cable:** Micro- USB cable connected to `J6` (PROG/UART)
- **Display:** Monitor/TV supporting 640x480 @ 60 Hz VGA input
- **Video Cable:** Standard 15-pin VGA cable (or USB-powered VGA to HDMI adapter)



## Related Images/Diagrams
**Top-Level Block Diagram:** 

<img width="520" height="321" alt="image" src="https://github.com/user-attachments/assets/9619a530-3c24-4c6b-93fe-f85f1ff70977" />

## FSM Diagram

<p align="center">
   <img width="4778" height="3458" alt="FSM drawio" src="https://github.com/user-attachments/assets/75e3a24a-f1d4-48c2-a61e-995a905fdd13" />
</p>


## S0 – S1: System Initialization

- **S0 (Game Setup):** Resets both players to GO with $750, 8 houses, 3 hotels, and all properties unowned. Remains in S0 until the Start button is pressed, then connects to S1.

- **S1 (Next Turn):** Determines the active player, defaulted to start with Player 1. If the previous player rolled doubles, they roll again; otherwise, the FSM changes player and advances. It connects to S2 for Player 1 or S3 for Player 2.

## S2 – S5: P1/P2 Roll Input and Doubles 

- **S2 / S3 (P1 / P2 Dice Roll):** Acts as the player's first roll and moves the active player. Connects to S4 if the player rolls their first double; otherwise, jumps to S6 after the double counters.

- **S4 / S5 (Double Counter):** S4 counts as a bonus roll and checks for a second double. If there is one, it advances to S5 instead of jumping to S6. When at S5, triple doubles are assessed. If they have occurred, it connects to S8 to initiate the Go to Jail state; otherwise, it advances to S6 and continues.

## S6 – S9, S12 – S14: Special Tiles

- **S6 (GO):** Checks whether the active player has landed on GO. If true, connects to S10 to award money from the bank; otherwise, continues through the FSM to S7.

- **S7 (Free Parking / Just Visiting):** Checks whether the player has landed on a square requiring no additional action. If true, connects to S1 to advance the turn; otherwise, continues through the FSM to S8.

- **S8 (Go to Jail):** Checks whether the player must go to jail. If true, reroutes the player to jail and connects to S11 to immediately pay $50. If not, advances to S9.

- **S9 (Chance):** Checks whether the player has landed on a Chance square. If true, the type of Chance card must be evaluated at S12. If not, it can be concluded that the square requires property management, so it connects to S15.

- **S12 (Chance – Earn Money):** Determines whether the Chance card awards money to the player. If true, utilizes the payment state at S10; otherwise, continues to S13.

- **S13 (Chance – Pay Money):** Determines whether the Chance card requires the player to pay money to the bank. If true, utilizes the payment state, S11; otherwise, connects to S14.

- **S14 (Chance – Relocation):** Moves the player to the destination specified by the Chance card. If the destination is jail, redirects to S8; otherwise, connects to S6 because the card must be Advance to GO.

## S10 – S11, S19: Financial Mechanics

- **S10 (Receive Money from Bank):** Increases the active player's balance by the specified amount received from the bank. Once completed, advances the turn to S1 regardless of the input.

- **S11 (Pay Money to Bank):** Checks whether the active player has sufficient funds to complete a mandatory bank payment. If there is enough, the required amount is deducted, and the game continues with S1. If not, the player is bankrupt and connects to S19.

- **S19 (Bankruptcy):** Declares the active player bankrupt and the other player the winner. Remains in S19 until the restart input is activated, when it connects to S0 to initialize a new game.

## S15 – S18: Property and House Management

- **S15 (Property Ownership Check):** Determines whether the property on which the active player has landed is already owned. If unowned, connects to S16; otherwise, connects to S17 to handle rent.

- **S16 (Purchase Property / Ownership):** Verifies the purchase of an available property by deducting its cost and updating ownership. If the player proceeds to house purchasing, connects to S18. If not, reconnects to S1.

- **S17 (Pay Rent):** Transfers the required rent directly from the active player's balance to the opposing property's owner, rather than to the bank. If the player has sufficient funds, connects to S1; otherwise, connects to S19 and declares bankruptcy.

- **S18 (Purchase Houses):** Allows the player to purchase houses, checking their balance and house inventory. Remains in S18 while additional houses are being purchased, until the player finishes purchasing and connects back to S1 for the next turn.

**Gameplay Photos/Video Demo:**   (((((Reminder to upload)))))
[![Duckopoly Demo Video](https://img.youtube.com/vi/VIDEO_ID/0.jpg)](https://www.youtube.com/watch?v=VIDEO_ID)  

## Steps to get the Project to Work
1. Download the seven source files (.sv), the constraint file (.xdc), and the three memory files (.mem) from this repository.
2. Create a new Vivado RTL project
3. Add the source and memory files
   * `board.sv`
   * `btn_debounce.sv`
   * `duckopoly.sv`
   * `gamefsm.sv`
   * `gamelogic.sv`
   * `tile_rom.sv`
   * `vga_controller.sv`
   * `attila.mem`
   * `duckopoly_bg.mem`
   * `tillie.mem`
5. Add the constraint file
   * `duckopoly.xdc`
7. Select the Nexys A7-100T board and click 'Finish'
8. Run Synthesis
9. Run Implementation
10. Generate Bitstream
12. Program the Hardware
    * Connect the Nexys A7 100T board with the micro-usb cable
    * Click 'Open Hardware Manager' and click 'Open Target' then 'Auto Connect'
    * Click 'Program Device'
13. Connect VGA to HDMI adapter
    * Plug the VGA port of the adapter to the Nexys A7 100T board
    * Plug the USB cable to a available port on your laptop
    * Plug in the HDMI port of the adapter with a HDMI cable to your screen of choice (monitor or TV)
    * You should see the Duckopoly board display if setup correctly
15. Verify Operation
    * Click the buttons to see if the game operates as it should.

**What are .mem files and why are they necessary for our project?**  
When displaying graphics on an FPGA, the circuit can't read standard image files directly. By converting to .mem, it contains hexadecimal or binary color values for every pixel, one address after another.  

**How did we make .mem files?**   
We first created our designs for the Duckopoly board, Tillie character, and Attila character using Canva, making sure to keep the design files is 480 by 480 pixels for the [board](https://canva.link/8jsbvm318giov4x) and 40 by 40 pixels for [Tillie and Atilla](https://canva.link/njidiz8pfcy7656) with the background being #FF00FF (vivid neon pink) to ensure the background is transparent when we place the characters on the board. Then, we converted .png to .mem using [sprite_strip_to_mem created by Michael Gansler](https://github.com/ganz125/sprite_strip_to_mem/blob/main/sprite_strip_to_mem.m). 

**What is button debouncing and why is it necessary for our project?**   
When you press a physical pushbutton on an FPGA board, the metal contacts inside bounce for several milliseconds before settling. Since our Nexys A7 runs at 100 MHz, the circuit would misread a single press as dozens of separate presses, causing dice to roll multiple times or states to skip. Debouncing filters out that noise so every button press registers as exactly one clean action.  

**How did we make our debouncer?**   
We based `btn_debounce.sv` on the counter-based debouncer from [ChipVerify's Verilog Debounce Circuit](https://chipverify.com/verilog/verilog-debounce-circuit), adapting it to SystemVerilog for our 100 MHz clock. Each button input (`BTNC`, `BTNL`, `BTNR`, and `BTND`) passes through a 2-flip-flop synchronizer and a 20 ms stability counter (2,000,000 clock cycles), followed by a rising-edge detector that sends a single-cycle pulse to the game engine.

## Inputs and Outputs of Nexys Board  
Every pin we use on the Nexys A7-100T is mapped in `duckopoly.xdc`:

| Port | In/Out | Pin(s) | Function |
| :--- | :---: | :--- | :--- |
| `clk_100m` | In | `E3` | Board's 100 MHz clock |
| `cpu_resetn` | In | `C12` | Reset button (back to Start, `S0`) |
| `btnc` | In | `N17` | Center button — roll dice |
| `btnl` | In | `P17` | Left button — buy property or build house/hotel |
| `btnr` | In | `M17` | Right button — pass or stop building |
| `btnd` | In | `P18` | Down button — start or restart after Game Over |
| `led[4:0]` | Out | `H17`, `K15`, `J13`, `N14`, `R18` | Current FSM state (`S0`–`S19`) in binary |
| `led[5]` | Out | `V17` | Current turn (off = P1 Attila, on = P2 Tillie) |
| `led[6]` | Out | `U17` | Lights up when cash can change (`Z = 1`) |
| `vga_r[3:0]` | Out | `A3`, `B4`, `C5`, `A4` | 4-bit VGA Red |
| `vga_g[3:0]` | Out | `C6`, `A5`, `B6`, `A6` | 4-bit VGA Green |
| `vga_b[3:0]` | Out | `B7`, `C7`, `D7`, `D8` | 4-bit VGA Blue |
| `vga_hs` / `vga_vs` | Out | `B11` / `B12` | VGA horizontal and vertical sync |

> Note: `btnd` is labeled `D:RST` on the screen, though it's just for starting at `S0` and restarting after Game Over (`S19`), while `cpu_resetn` (`C12`) is the actual mid-game reset.  

<img width="787" height="476" alt="image" src="https://github.com/user-attachments/assets/fef65d87-d798-4e1d-93c6-a15bcc14f1a7" />

## Modifications (Starter Code vs. Built from Scratch)

We built the Duckopoly game engine, board logic, and VGA display from scratch for the Nexys A7-100T (`duckopoly.sv`, `gamefsm.sv`, `gamelogic.sv`, `tile_rom.sv`, `vga_controller.sv`, `board.sv`, and `duckopoly.xdc`).

External tools and starter code we adapted:
* **`btn_debounce.sv` (adapted from [ChipVerify's Verilog Debounce Circuit](https://chipverify.com/verilog/verilog-debounce-circuit)):** Converted their counter-based debouncer from Verilog to SystemVerilog, tuned the counter to 20 ms at 100 MHz (`2,000,000` cycles) with a 2-flip-flop synchronizer and single-cycle edge detector, and instantiated it for all four game buttons (`btnc`, `btnl`, `btnr`, `btnd`).
* **`.mem` graphics workflow (using [`sprite_strip_to_mem.m`](https://github.com/ganz125/sprite_strip_to_mem/blob/main/sprite_strip_to_mem.m) by Michael Gansler):** Used this MATLAB tool to turn our custom Canva PNGs into 6-bit (64-color) binary `.mem` files that load with `$readmemb()` in `board.sv`.
* **Board I/O additions:** Set up all custom pin mappings in `duckopoly.xdc`: adding four action buttons plus reset (`btnc`, `btnl`, `btnr`, `btnd`, `cpu_resetn`), 7 debug LEDs (`led[6:0]`), and the 12-bit VGA output.  


## The Code  
* `duckopoly.sv`: The top-level file that connects all the other modules together. It lines up the VGA sync signals with the board graphics and routes the current state, active player, and Z output to the board's LEDs (led[6:0]) for easy debugging.
* `btn_debounce.sv`: Cleans up each of the four pushbuttons (btnc, btnl, btnr, btnd) with a 20 ms wait so every physical press sends just one clean pulse into the game instead of triggering multiple times.
* `gamefsm.sv`: Runs the 20-state game flow (S0–S19). It uses a step_en signal to pause whenever the game is waiting on a player to press a button, and sets Z = 1 only during states where someone's cash changes (S10, S11, S16, S17, S18).
* `gamelogic.sv`: Does the math and tracks game data—player positions, cash, property owners, houses, and hotels. It also rolls the dice and picks Chance cards with fast-running counters, makes sure landing on GO doesn't pay you twice, puts 2 houses back in the bank when upgrading to a hotel, and caps balances at $0.
* `tile_rom.sv`: Works like a lookup sheet for the board. Given a tile or Chance card ID, it outputs whether the space is a property/corner/Chance tile, its matching color partner, prices and rents, or what a Chance card does (earn, pay, go to jail, charge both players, take from the opponent, or move).
* `vga_controller.sv`: Handles the timing for the 640×480 screen (~60 Hz) and keeps track of which (x, y) pixel is currently being drawn. It steps pixels every 4 clock cycles (25 MHz) so the whole project stays on the single 100 MHz clock.
* `board.sv`: Creates the visual graphics for the game. On the left 480×480 side, it loads the board and Attila/Tillie .mem images from memory, strips out the pink background around the sprites, and layers on player owner bars and house/hotel markers. On the right 160×480 side, it builds the HUD (turn banner, prompts, cash totals, dice, house/hotel supply, Chance card readout, and controls legend) using a built-in pixel font.

## Process Summary  
* **Split the project into modules on one clock:** We broke the FSM, game logic, board/Chance data, button debouncing, and VGA graphics into separate .sv files and wired them together in duckopoly.sv on the board's single 100 MHz clock. Instead of creating extra clocks, the FSM uses step_en to pause while waiting on a button, and the VGA controller ticks once every 4 cycles (pix_en).
* **Lined up the graphics and sprites:** board.sv reads the board and duck .mem images pixel by pixel from memory. Because that read takes one clock cycle, we delayed hsync and vsync by a cycle in duckopoly.sv so the picture wouldn't shift, and filtered out the pink background so Attila and Tillie didn't have outlines around them.
* **Matched the overlays and built the HUD:** We lined up the coordinates so player sprites, owner bars, and house/hotel markers sit in the right spots on duckopoly_bg.mem, then built the right-hand HUD with a built-in pixel font for cash, dice, bank supply, Chance cards, and button prompts.
* ** Handled gameplay edge cases:** In gamelogic.sv, we made sure landing on GO doesn't pay $50 twice, returned 2 houses to the bank when upgrading to a hotel, and capped balances at $0 when a player runs out of cash so numbers never wrap around.
* **Debugged live with the LEDs:** We wired the current state, active player, and Z output to led[6:0] so we could watch the FSM update right on the Nexys A7 while testing on the monitor.

## Process Summary

* **Split into modules on one clock:** We separated the FSM, game logic, board/Chance data, button debouncing, and VGA rendering into their own `.sv` files and connected them in `duckopoly.sv` on the single 100 MHz clock.
* **Timeline:**
  * Week 1: Planned board rules, 16-space map, and FSM diagram (`S0`–`S19`)
  * Week 2: Built `gamefsm.sv`, `tile_rom.sv`, `gamelogic.sv`, and `btn_debounce.sv`
  * Week 3: Designed the Canva board and Attila/Tillie sprites, converted them to `.mem`, and built `vga_controller.sv` + `board.sv`
  * Week 4: Hooked everything up on the Nexys A7-100T, tested gameplay, and finished the demo/README
* **Difficulties & Fixes:**
  * **Screen shift from memory read timing:** Reading the board `.mem` image takes one clock cycle, which threw off alignment—we fixed it by delaying `hsync` and `vsync` by one cycle in `duckopoly.sv`.
  * **Pink outlines around sprites:** Exporting the sprites from Canva left slightly off-magenta edge pixels around Attila and Tillie, so we expanded the transparency check in `board.sv` to ignore those extra pink halo values too.
  * **Cash & GO edge cases:** Made sure landing directly on GO didn't pay `$50` twice, returned 2 houses to the bank when upgrading to a hotel, and capped balances at `$0` so unsigned numbers couldn't wrap around.
* **Debugging with LEDs:** Wired the current state, turn, and `Z` output to `led[6:0]` so we could check FSM transitions directly on the board while playing.

## Contributions
* **Andy Lian:** FSMD structure, HUD (`board.sv`), and `gamefsm.sv`
* **Jeffrey Ober:** Full 20-state FSM diagram and game logic (`gamelogic.sv` / `tile_rom.sv`)
* **Jerson Yang:** Board and sprite artwork (`.mem` assets) and `board.sv`

## GenAI Disclosure
We used generative AI to help review our code structure, troubleshoot issues during development, and format/simplify sections of this `README.md`. All code integration, hardware testing, artwork, and final write-up edits were done and verified by our team.

# Duckopoly - CPE 487 Final Project

Andy Lian, Jeffrey Ober, Jerson Yang

We pledge our honor that we have abided by the Stevens Honor System.

## Project Overview
When you think of a board game, what is the first one that comes to mind? Monopoly, of course. Now, what if Monopoly existed on a Digilent Nexys A7-100T FPGA board? Introducing Duckopoly, a 16-space miniature Monopoly game themed around Hoboken's Stevens Institute of Technology built for 2 players with 10 ownable campus properties, Chance cards, and classic corner spaces.

Implemented in SystemVerilog on a single 100 MHz clock domain, Duckopoly runs a complete 2-player game engine, 20 state Moore Machine, and a real time 640x480 @ 60 Hz VGA graphics pipeline. Player 1 plays as **Attila** and Player 2 plays as **Tillie**.

## Expected Behavior Description
- **Players & Economy:** 2 Players( Attila and Tillie) start on **GO** with **$750**. The bank tracks a limited supply of **8 houses** and **3 hotels**
- **Movement:** `BTNC` rolls two independent 2-faced dice with a 100MHz free-running counter (Moving 2-4 Spaces). Passing **GO** results in **+$50** to the player's balance. Rolling doubles earns extra rolls until the third double, after which the player is sent to **Campus Police**and pays a **$50** fine.
- **Properties & Building:** The board has 8 campus properties (4 color sets), 2 forms of transportation (Ferry and Lackawanna/Train). Landing on an unowned property would prompt the player with **Buy(`BTNL`)** or **Pass(`BTNR`)**. Landing on their own property would prompt the active player to **Build(`BTNL`)** or **Pass(`BTNR`)** for houses or hotel upgrades.
- **Chance Cards:** 10 Stevens-themed Chance cards handle bank payout, fines, all-player fees, tile relocation, and paying an opponent.
- **Live Display:** Left **480x480** region displays the Duckopoly board, player sprites (Attil/Tillie), color-coded ownership bars, and House/Hotel marker. Right **160x480** HUD holds the active turn banner, cash balance, dice values, remaining house/hotels, chance card text, and button prompts.
- **Win Condition:**  If the active player cannot afford rent or a fine, their cash is set to 0 (To prevent unsigned underflow) and the game enters **Game Over (`S19`)**, displaying the winner until `BTND` restarts the match.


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
| **8** | Free Barking | Corner |
| **9** | Pierce Dining Hall | Orange |
| **10** | Chance | Event |
| **11** | Samuel C. Williams Library | Orange |
| **12** | Go to Campus Police | Corner |
| **13** | North Tower | Dark Blue |
| **14** | Lackawana | Transit |
| **15** | Sotuh Tower | Dark Blue |

## Necessary Attachments
- **FPGA Board:** Diligent Nexys A7-100T
- **Programming/ Power Cable:** Micro- USB cable connected to `J6` (PROG/UART)
- **Display:** Monitor/TV supporting 640x480 @ 60 Hz VGA input
- **Video Cable:** Standard 15-pin VGA cable (or USB-powered VGA to HDMI adapter)



## Related Images/Diagrams
**Top-Level Block Diagram:** 

<img width="520" height="321" alt="image" src="https://github.com/user-attachments/assets/9619a530-3c24-4c6b-93fe-f85f1ff70977" />

**FSM:** <img width="4778" height="3458" alt="FSM drawio" src="https://github.com/user-attachments/assets/75e3a24a-f1d4-48c2-a61e-995a905fdd13" />
**Gameplay Photos/Video Demo:**   (((((Reminder to upload)))))
## Steps to get the Project to Work
**What are .mem files and why are they necessary for our project?**  
When displaying graphics on an FPGA, the circuit can't read standard image files directly. By converting to .mem, it contains hexadecimal or binary color values for every pixel, one address after another.  

**How did we make .mem files?**   
We first created our designs for the Duckopoly board, Tillie character, and Atilla character using Canva, making sure to keep the design files 480 by 480 pixels for the board and 40 by 40 pixels for Tillie and Atilla with the background being ##ff00ff (vivid neon pink) to ensure the background is transparent when we place the characters on the board. Then, we converted .png to .mem using [sprite_strip_to_mem created by Michael Gansler](https://github.com/ganz125/sprite_strip_to_mem/blob/main/sprite_strip_to_mem.m). 


**What is button debouncing and why is it necessary for our project?**   
When you press a physical pushbutton on an FPGA board, the metal contacts inside bounce for several milliseconds before settling. Since our Nexys A7 runs at 100 MHz, the circuit would misread a single press as dozens of separate presses, causing dice to roll multiple times or states to skip. Debouncing filters out that noise so every button press registers as exactly one clean action.  

**How did we make our debouncer?**   
We based `btn_debounce.sv` on the counter-based debouncer from [ChipVerify's Verilog Debounce Circuit](https://chipverify.com/verilog/verilog-debounce-circuit), adapting it to SystemVerilog for our 100 MHz clock. Each button input (`BTNC`, `BTNL`, `BTNR`, and `BTND`) passes through a 2-flip-flop synchronizer and a 20 ms stability counter (2,000,000 clock cycles), followed by a rising-edge detector that sends a single-cycle pulse to the game engine.

## Inputs and Outputs of Nexys Board

## The Code

## Process Summary

## Contributions
Andy Lian: FSMD code
Jeffrey Ober: Full State Machine & Logic
Jerson Yang: Board & Sprite & Code


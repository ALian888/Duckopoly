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



## Necessary Attachments

**FSM:**<img width="4778" height="3458" alt="FSM drawio" src="https://github.com/user-attachments/assets/75e3a24a-f1d4-48c2-a61e-995a905fdd13" />




## Related Images/Diagrams

## Steps to get the Project to Work
What are .mem files and why are they necessary for our project?  
When displaying graphics in FPGA, standard image files cannot be read directly by the circuit. By converting to .mem, it contains hexadecimal or binary color values for every pixel, one address after another.  

How we made .mem files?  
We first created our designs for the Duckopoly board, Tillie character, and Atilla character using Canva, making sure to keep the design files 480 by 480 pixels for the board and 40 by 40 pixels for Tillie and Atilla with the background being ##ff00ff (vivid neon pink) to ensure the background is transparent when we place the characters on the board. Then, we converted .png to .mem using [sprite_strip_to_mem created by Michael Gansler](https://github.com/ganz125/sprite_strip_to_mem/blob/main/sprite_strip_to_mem.m). 

## Inputs and Outputs of Nexys Board

## The Code

## Process Summary

## Contributions
Andy Lian:  
Jeffrey Ober:  
Jerson Yang:  


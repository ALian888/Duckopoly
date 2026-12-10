# Duckopoly - CPE 487 Final Project

Andy Lian, Jeffrey Ober, Jerson Yang

We pledge our honor that we have abided by the Stevens Honor System.

## Project Overview
When you think of a board game, what is the first one that comes to mind? Monopoly, of course. Now, what if Monopoly existed on a Digilent Nexys A7-100T FPGA board? Introducing Duckopoly, a 16-space miniature Monopoly game themed around Hoboken's Stevens Institute of Technology built for 2 players with 10 ownable campus properties, Chance cards, and classic corner spaces.

## Expected Behavior Description

## Necessary Attachments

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


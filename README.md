# yaga-engine-no-cd
A patch to fix this empty disc drive the affects games like Putt-Putt: Pep's Birthday Surprise and Pajama Sam 4:  Life is Rough When You Lose Your Stuff

Steam users reported that these games fail to boot if your computer does not have an Optical Drive (CD / DVD / Blu-Ray). Something as simple as mounting an ISO or using a program like Virtual CloneDrive to add an empty drive is sufficient to fix it. 

I wanted to see if I can find the root cause - because that's such a bizarre check for a game to be doing.

# Running the Patch
I have a PowerShell script that you can give a path to your yagasound.dll and run the script.

1. Download and extract the patch files.
2. Open the extracted folder.
3. Double-click Run-Fix.cmd.
4. When prompted, enter your game's installation directory, or press Enter if you launched the patcher from the game folder.
5. Wait for the success message.
6. Launch your game normally through Steam.


# Technical Background
Inside of Yagasound.dll I found a function that returns true when a CD drive is present, and false when one is not. 
I patched the function to always return True which appeared to fix the issue. 

More specifically at offset 0x37B5 I replaced 

Original: 0F 95 C0 (setnz al)
Modified: B0 01 90 (mov al, 1; nop)

right before the return forcing EAX to be 1. 

My hypothesis is that the engine in the retail release originally read sound files from the CD during gameplay. For the steam release, the game no longer reads from the CD, but the engine still assumes a drive will be present. 


# Testing
I've tested this with the Steam releases of Putt Putt: Pep's Birthday Surprise.

The theory of this works with Pajama Sam 4, it accepted my modified yagasound.dll from Putt-Putt and booted. 

I found the function in Pajama Sam 4 and did the same patch - it appears to boot but I haven't done further testing. 

I suspect this will work with other Yaga Engine games like Backyard Football 2004 but haven't tested it. 



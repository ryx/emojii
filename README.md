# emojii
A cli tool to convert emojis to ASCII art, built with Swift, made for MacOS

## Intro
A little nonsense project that is just fun to play with. I hope it will produce a little glimpse of happiness in these crazy times. Based on 100% human creativity and 100% vibe-coding. Do with it what you like, preferably make someone happy 😅

```
           :-=======-:
         :++=-------==+-
        =+=-----------=+=.
.--.   -+====----=*##*==+=    --.
++++   ++=*%#====@@@@@%==+.  =+++
-+===::*==#%%+==+@%%%@%==+-:===+=
 ++====*=========+###*===++===++.
  ++===*==+************==++==++.
   -*+++===+#%%%%%%%#*===+*+*=.
     -*+====+#******+====+*-.
     .*+=++++*+++++*++++=++:
    .++++++++*******++++++++.
   .+++++***+++++++++***++++*:
  :++++***#***++++++**##**+++*-
  =***+=-::-=++***++=-::-=++**+.
```

Enough said, let's start with the fun part ...

## Build
Install the XCode developer tools first (might be installed already)

    xcode-select --install 

Then build the app with

    swiftc emojii.swift -o emojii

Then run like this

    ./emojii 🐷


## Usage

### The basics

A single emojii ... oink, oink

    ./emojii 🐷

```
 .::---:::.                   .:::---::
 -*##***+===-              :===++**##*+
  =*+***#+====:---=====--:-+==+****+++.
   =++++*+++++=============++++*+++++:
    -+++*+++================++++*++=.
     :=*+++==================+++++-
      =+++====================++++.
     =+++++++===============++=++++
    :*+++*%#%*============+%#%#++++=
    =++++#@@@#+===========+@@@@=+++*.
    +++++*%%%++++++++++++++#%%#=+++*:
    **+++==+++++++++++++++++++=++++*-
    +**++++++**#%*++++*%#**+++++++**:
    -***+++++**#%*++++*%%**++++++**+
     +***++++*#**********#*++++****.
      -****+++***#######***+++***+.
       .=*#******************#*+:
          .-=++***#####**++=-:
```

Or maybe invert it?

    ./emojii 🐷 --invert

```
@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
@%##***###%@@@@@@@@@@@@@@@@@@@%###***##@
@*-::---=+++*@@@@@@@@@@@@@@#+++==--::-=@
@@+-=---:=++++#***+++++**#*=++=----===%@
@@@+====-=====+++++++++++++====-=====#@@
@@@@*===-===++++++++++++++++====-==+%@@@
@@@@@#+-===++++++++++++++++++=====*@@@@@
@@@@@@+===++++++++++++++++++++====%@@@@@
@@@@@+=======+++++++++++++++==+====@@@@@
@@@@#-===-.:.-++++++++++++=.:.:====+@@@@
@@@@+====:   :=+++++++++++=    +===-%@@@
@@@@=====-...==============:..:+===-#@@@
@@@@--===++===================+====-*@@@
@@@@=--======--:.-====-.:--=======--#@@@
@@@@*---=====--:.-====-..--======--=@@@@
@@@@@=---====-:----------:-====----%@@@@
@@@@@@*----===---:::::::---===---=%@@@@@
@@@@@@@%+-:------------------:-=#@@@@@@@
@@@@@@@@@@%*+==---:::::--==+*#@@@@@@@@@@
@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
```

### Getting serious

We can also make reallllllly big pigs, actually

    ./emojii 🐷 --width=79

```

     ...........                                                ..........
  .-==============--:.                                    .:--==============-.
  :******++++++========-.                              .-========++++++*****+:
   :*##########*++=======-.                          .-=======+**##########*.
    =*********###*+======+=:   ..:::-------:::...   :=======++*###*********-
    .+++++++++++**++======++========================++======++**++++++++++=
     :+++==++++++*++++++++============================++++++++*++++++==+++:
      :++===+++++*++++++================================++++++*+++++==+++:
       .=+==++++*+++++====================================+++++*+++===+=.
        .=+++++*+++++======================================++++**+++++-
          :=++*+++++========================================+++++**+=:
            :++++++=========================================++++++=.
            :++++++==========================================+++++=.
           .++++++============================================+++++=.
           =++++++============================================++++++=
          -++++++====+**+==============================+**+===+++++++-
         :+++++++==+%***%#+==========================+##**##===+++++++.
         ++++++++==%@%%%%@#+========================+#@%%%%@%==+++++++-
        :+++++++==*@@%%%@@%+========================+%@%%%%@@+==+++++++.
        -+++++++==*@%%%%%@%+========================+%@%%%%%@+==+++++++:
        =+++++++==+@%%%%%%*+========++++++++========+*%%%%%%%===+++++++=
       .++++++++===+%%%%%+++==++++++++++++++++++++==++*%%%%#===+++++++++
       .+++++++++====+++===++++++++++++++++++++++++++===++=====+++++++*+.
       .+*+++++++=========++++++++++++++++++++++++*+++========++++++++*+.
        +**+++++++=======+++*++*#*++++++++++++##*++*+++=======+++++++**=
        =***+++++++====++++*++#%%%#++++++++++#%%%*++*++++====+++++++***-
        :****+++++++++++++**++%%%%#++++++++++#%%%#++**+++++++++++++****.
         +****++++++++++++***+*##*+++++++++++*###*+***++++++++++++****-
         .+*****+++++++++++**************************+++++++++++*****+
          .+*****+++++++++++*#********************#*+++++++++++*****+.
           .+******++++++++++**##################**++++++++++******=.
             -*******++++++*#*+++**************+++*#*++++++*******:
              .-*#*******++++**###***+++++****###**++++********+-.
                 :=*##*********++***########**+++*********##*=:
                    :=+*###**************************###*+-.
                        .::-==++****########****++=--::.
                                     ......

```

Or maybe use your own ramp characters? (you got me - this is not a pig in the classic sense)

    /emojii 😎 --width=69 --ramp="   .ryX"

```

                          .................
                     ..........        .........
                 .......                      ......
               ......                            ......
             r....                                 ....r.
           r.....                                   .....r.
         .r.......                                 .......rr
        rr...............                    ...............r
       rr...................................................rr.
      rryyyyyyyyyyyyyrrrr...................rrrrryyyyyyyyyyyyrr.
     rrrXXXXXyyyyrrrrryyyyyyyyyrrrrrrrryyyyyyyyyyyyyyyyXXXXXXrrr
     rrrrXXXyyrrrrrrrrrrrrrrryXXXXXXXXXyrrrrrrrrryyyyyyyyXXXyrrr.
    rrrrryXXXyyyyyyyyyyyyyyyyXXXXXyXXXXXXXXXXXXXXXXXXXXXXXXyrrrrr
    rrrrrrXXXXXXXXXXXXXXXXXXXXXXXr.rXXXXXXXXXXXyXXXXXXXXXXXrrrrrr.
   .rrrrrrrXXXXXXXXXXXXXXXXXXXXXr...rXXXXXyyyyyyyyyyyXXXXXyrrrrrrr
   .rrrr.rrrXXXXXXXXXXXXXXXXXXXr.....rXXXXXXXXXXXXXXXXXXXyrrrrrrrr
   .rrrr..rrrXXXXXXXXXXXXXXXXy.........yXXXXXXXXXXXXXXXXyrrr.rrrrr
    rrrr.....rryyXXXXXXXXyyr.............ryyXXXXXXXXyyrrr....rrrrr
    rrrrr...........r..........................rrr..........rrrrr
    .rrrrr..................................................rrrrr
     rrrrrr........ryrr.......................rryr.........rrrrr
      rrrrrr........ryyyyrr...............rryyyyr........rrrrrr.
       rrrrrr.........ryyyyyyyrrrrrrrrryyyyyyyr.........rrrrrrr
        rrrrrrr..........rryyyyyyyyyyyyyyyrr..........rrrrrrr.
         rrrrrrrrr............rrrrrrrrr.............rrrrrrrr.
          .rrrrrrrrr.............................rrrrrrrrrr
            .rrrrrrrrrrr......................rrrrrrrrrrr
              .rrrrrrrrrrrrrrr.........rrrrrrrrrrrrrrrr
                .rrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrrr.
                    .rrrrrrrrrrrrrrrrrrrrrrrrrrrr.
                        ..rrrrrrrrrrrrrrrrrr.

```

Now, let's have a party!!!

    ./emojii 🐷👻😅 --width=99

```
                                                                                ......
 ==+===-:.            .:-===+==                ..::..                      .:-===========-. ..
 :*****+==-..::::::..-==+*****:            .-=+======+=:                 :=+==----------===+==:
  -++++++++==========++++++++-            =+=---------=+=.             .=+=================*==+:
   :+++++==============+++++:            ++=-------===-==+.           :++=================*====*.
    .+++================+++.      +++:  -+==++=--=#@@@%+=+=  .+++.   :++======**+=====+*++*++++*+
    -++==================++-      +===. =+=#@@*==+@%%%@%=++ .===+.   ++++====####+===*###********:
   .++++##*==========*##++++.     :+====++==++====#%%%%+=+*====+=   .*+++++=+*+=**===#+=+*++++++*=
   =+++#%%%==========#%%#+++-      -+===++==+========++==+*===+=    .*++++++==============++++++*=
   +++++##++++++++++++##+++++       :++=*+==*%@%%%%%%%*===*++*-      +*++*******************#+++*:
   +*+++==+***++++***+==+++*+         -+*+====*******+====+*=.       :**++*+==============+**++*+
   -**++++**##++++##**++++**-          =+==+++*+++++*+++==++          :**+*####********####*++*+.
    =**++++**********++++**=          -+++++++*******+++++++=          .+**+**##########**++**=
     -***++**********++***:          -+++++**++++*++++***++++-           :+***+********++***=.
       :=+*****##*****+=:           -+++*******++=+++******+++=            .-=+*********+-:
            ...::...               .+**+=-::-=++***+=-:::-=+**+-                ..:::..
```

### This is where it starts getting mainstream ;) ...

Everybody likes ANSI-color output, don't they? So we of course have ASCII ramp characters, each coloured with ANSI 24-bit codes — the best of both worlds

    ./emojii 🐷 --color
![Example](media/piig-color.png)

And for those old people around there (or the young ones who simply like those oldschool graphics from their boomer parents), we _of course_ have **8 bit visuals**

    ./emojii 🐷 --8bit
![Example](media/piig-8bit.png)

Thanks for staying with me until down here. Now go and get piggy!

    ./emojii ❤ --width 25 --color
![Example](media/awwwsooocute.png)

## Now, how on earth did this happen?
I was playing around with Qwen4 and built a little chat UI based on SwiftUI. As any sane developer would do, I first built a Markdown renderer and a Syntax Highlighter to allow my brain to identify the sourcecode in those walls of text. During lots of random prompts to generate sourcecode output to test my highlighting, it just occured that I asked Qwen to build a swift cli app that converts emojis to asciii art. Et voilà .. saved my day.


## Version History

### 1.0
Initial release with everything needed to have fun. And quite a bit more, like custom ramps.

### 1.1
Surprise: `--color` is now `--8bit`!!! Wat? Yeah, because therealcolormode `--color` said so. SO AWESOME!!!!!

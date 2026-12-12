# emojii
A cli tool to convert emojis (and everything else) to ASCII art, built with Swift, made for MacOS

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

## Install via Homebrew
For the lazy among us, there is a _super convenient_ way of installing via homebrew. This is 100% secure and trusted and you can check the whole build setup in the repo. The binary is built on github runners. If you are unsure, you can always build from source (see below)

    brew tap ryx/emojii https://github.com/ryx/homebrew-emojii
    brew install emojii

Then just run

    emojii 🐷


## Build from Source
For the paranoid among us, there is of course the option to install from source. Install the XCode developer tools first (might be installed already)

    xcode-select --install 

Then build (and optionally install system-wide) with

    ./build.sh              # builds and installs to /usr/local/bin (asks for sudo)
    ./build.sh --no-install # builds only, into the repo directory

Or build manually with

    swiftc emojii.swift -o emojii

Then run like this

    ./emojii 🐷             # or just `emojii 🐷` after ./build.sh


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

## Advanced Usage (This is where it starts getting mainstream ;) ...)

### Let there be colors

Everybody likes ANSI-color output, don't they? So we of course have ASCII ramp characters, each coloured with ANSI 24-bit codes — the best of both worlds

    ./emojii 🐷 --color
![Example](media/piig-color.png)

### Let there be pixels (but not so many)

And for those old people around there (or the young ones who simply like those oldschool graphics from their boomer parents), we _of course_ have **8 bit visuals**

    ./emojii 🐷 --8bit
![Example](media/piig-8bit.png)

### Thank you!

Thanks for staying with me until down here. Now go and get piggy!

    ./emojii ❤ --width 25 --color
![Example](media/awwwsooocute.png)

## One More Thing ...

### In the history of Steve Jobs, there is of course the big reveal at the end.

We all knew this would happen, right? Emoji are great, but what about your own images? With `--input` you can just provide any image file (PNG, JPEG, ...) and have it treated exactly like an emoji. It goes through the _same_ pipelines, and all other options (`--width`, `--ramp`, `--color`, `--8bit`, `--invert`, `--flip`, ...) apply _exactly the same_. What should I say - everybody saw this coming 😅

    ./emojii --input media/image-test.png --width 79 --color --ramp=" .:-=#o0O*"
![Example](media/image-example.png)


## Now, how on earth did this happen?
I was playing around with Qwen4 and built a little chat UI based on SwiftUI. As any sane developer would do, I first built a Markdown renderer and a Syntax Highlighter to allow my brain to identify the sourcecode in those walls of text. During lots of random prompts to generate sourcecode output to test my highlighting, it just occured that I asked Qwen to build a swift cli app that converts emojis to asciii art. Et voilà .. saved my day.


## Version History

### 1.0
Initial release with everything needed to have fun. And quite a bit more, like custom ramps.

### 1.1
Surprise: `--color` is now `--8bit`!!! Wat? Yeah, because therealcolormode `--color` said so. SO AWESOME!!!!!

### 1.2
Some polishing, tests, versioning - all those _not-so-shiny-and-not-so-much-fun_ things that still make the world a better place.

### 1.3
It was so obvious that this would happen, so use `--input` to use _any_ image file (PNG, JPEG, ...) instead of an emoji. Yes, now go and have fun!!

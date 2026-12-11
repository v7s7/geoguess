# Store assets

## Naming

Numbered so the filesystem order is the order App Store Connect shows them in.
The first three carry the listing — most people never scroll past them.

    01-hook.png             Can you name every flag on Earth?   (Japan quiz)
    02-daily.png            A fresh flag every single day       (streak + grid)
    03-speed.png            Sixty seconds                       (Brazil timer)
    04-continents.png       Take on the world                   (six continents)
    05-leaderboard.png      Rise up the ranks                   (King of Asia)
    06-arabic.png           Plays beautifully in Arabic         (Morocco, RTL)

## Required sizes

    iphone-6.9/   1290 x 2796   portrait, PNG, sRGB, no alpha
    ipad-13/      2064 x 2752   portrait, PNG, sRGB, no alpha

iPad is only required while ios/Runner.xcodeproj declares
TARGETED_DEVICE_FAMILY = "1,2". Dropping iPad support removes the requirement.

## Checking a batch before upload

    ./store/verify.sh

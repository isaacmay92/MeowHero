# Meow Hero: build and install from Windows

You need: a free GitHub account, an iPhone (iOS 16 or later), a USB cable, and a free Apple ID.

## 1. Build in the cloud
1. Unzip this folder.
2. Create a new repository on github.com (private is fine).
3. Choose "uploading an existing file" and drag in everything, including the `.github` folder.
4. Open the Actions tab and wait for "Build iPhone app".
   If nothing is listed, the `.github` folder did not upload: use Add file > Create new file,
   name it `.github/workflows/build.yml`, and paste in the contents.
5. Open the finished run and download `MeowHero-ipa`. Unzip it to get `MeowHero.ipa`.

A red X means the build failed. Copy the error lines from the log and send them to Claude.

## 2. Install on your iPhone
1. Install iTunes and iCloud from Apple's website (not the Microsoft Store), then Sideloadly (sideloadly.io).
2. Plug in the iPhone, drag in `MeowHero.ipa`, enter your Apple ID and press Start.
3. On the phone: Settings > Privacy & Security > Developer Mode (turn on, restart).
   Then Settings > General > VPN & Device Management: trust your Apple ID.

With a free Apple ID the app expires after 7 days; run step 2 again. A paid Apple developer
account lasts a year. Sideloadly is a third-party tool that asks for your Apple ID, so you may
prefer a separate Apple ID for it.

## 3. Play
Hold the phone sideways, near the keyboard's speaker, in a quiet room. Play in the same
octaves as the tutorial (the panel's keys run from C2 to C6, middle C = C4).
The backing track plays at 55%. Wear headphones (wired or Bluetooth): through the speaker,
the mic hears the track and scores notes you did not play.
Gray bonus notes never break your streak. If notes are missed, raise Mic sensitivity.

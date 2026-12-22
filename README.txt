Skin Me Maybe  |  WoW Forever  |  1.5.0-beta.3

Your 1.3.x and 1.4.0 preferences carry over.
Animated Misa and all seven custom tones in Random start enabled.

BETA OPTIONS

Open /mskin > Beta options and choose Use My Character. Try a full
body or portrait, size, rotation and a speech bubble. Preview character, portrait and bubble controls
leave the selected mascot alone. Use My Character selects the player for
live alerts. Restore mascot returns to your last 2D companion.
If the character model fails to load, the reminder keeps its text and
retries three times. It never substitutes another mascot.
Gear and form changes refresh the visible model. Some forms or races
may not support every emote. The Expressive character preview lasts 12 seconds so you can see sleep.

Corpse ownership filters have been removed. Reminders now wait for a
skinnable corpse that is empty or has loot you can take. If the game
reports someone else's loot or no status, the addon retries during
the existing watch. If status stays unknown, you may miss a reminder.
Other players' emptied corpses can still trigger reminders.

INSTALL

Close WoW. Extract the SkinMeMaybe folder into
World of Warcraft\_forever_\Interface\AddOns\

Check that the folder contains the files directly, like this
AddOns\SkinMeMaybe\SkinMeMaybe.toc

Start Forever and enable Skin Me Maybe on the AddOns screen.
It has no dependencies. Settings are saved per character by default.

DISPLAY & SOUNDS

Open /mskin and choose Display & sounds. Classic keeps the original
banner. Text removes the background. Icon uses a small X to dismiss.
Misa points at floating text. Click the small X to dismiss. Choose Basic for a still mascot.
Choose Drag to move or type /mskin move outside combat. Hold the left
mouse button on Misa or the text and release to save.
Hold Alt and left-drag a visible reminder to move it. Release the mouse
to save. Enable Lock position in Display & sounds to prevent movement.
Mascot and Text styles support optional Text background, Text outline and
Text shadow. The background starts off. Outline and shadow start on.
Reset position restores the original anchor. Size and opacity apply to
all styles. Defaults resets all preferences in the current profile.

Choose a sound, Off, or Random. While Random is selected, click tones
to include or exclude them. At least one stays selected. Click Random
again to return to Classic WoW. Play sound previews the selection.
The channel button cycles through SFX, Master and Dialog. Sound gap
limits how often live alerts make sound. Previews bypass the cooldown.

THINGS TO TRY

The welcome box appears once per account for this update, outside combat.
Open /mskin > Things to try any time to try 14 suggestions. Check off
items manually. Reset list clears only progress. Nothing is sent anywhere.

MORE OPTIONS


Open /mskin > More options. Choose Misa, Fox, Dragon or Wolf.
Basic holds a pointing pose. Animated points, blinks and celebrates.
Expressive adds random idle gestures, a sleepy pose after 10 seconds
and a short pout when dismissed. Picking a companion activates Mascot.
Enter short custom headings separated by semicolons and click Save.
Save a blank box to use built-in headings again.

Font changes the lettering within the scaled banner. Backdrop controls
the dark plate opacity when Text background is enabled in Display & sounds.
Duration runs from 3 to 30 seconds (default 5). Alert gap spaces out new
notifications. Sound gap applies separately. Keep visible overrides Duration.
Persistent alerts return silently after combat and combine new reminders.
Click X, use /mskin clear, or skin the matched creature to clear it.
Two readable tooltip checks without a skinning line can also clear it.
If the game loses sight of the corpse you may have to dismiss it yourself.

Show distance uses the nearest recorded loot position. Max distance sets a
distance cutoff in steps of 50 yards up to 500. Zero disables the cutoff.
These estimates and the cutoff require map coordinates. Icon hides text.

Use shared settings copies the first participant's preferences to an account
profile. Other characters who opt in use the existing shared profile.
Turn it off to restore personal settings. Defaults affects the active profile.
Session counts track alert groups, successful skinning casts while enabled
and dismissed groups since login, reload or Reset counts. Try /mskin stats.

TRY IT

Type /mskin test out of combat to preview the banner and chime.
Click Ignore on the right to dismiss the current reminder with one click.
For a group, this dismisses every corpse in that alert. Other pending
reminders stay active. The rest of the banner lets clicks pass through.
Type /mskin or open Settings > AddOns > Skin Me Maybe outside combat.
Check for Active on your skinner. Choose a mode, adjust the distance
and toggle the chime. Preview shows a sample alert. Defaults restores
Auto mode, 10 yards, animated Misa and Random sound. Changes apply immediately.
Loot a skinnable mob and leave it targeted or under the pointer until
the Skinnable line appears. Walk away without skinning. The default
distance is 10 yards from where you looted or first noticed the corpse.
If you are fighting, the reminder waits until combat ends. Moving back
inside the threshold before combat ends avoids the outdoor reminder.

COMMANDS

You can also use /skinmemaybe in place of /mskin.

/mskin         Open settings
/mskin status  Show character status, distance and sound in chat
/mskin help    List commands
/mskin test    Preview the banner and sound outside combat
/mskin move    Reposition the reminder outside combat
/mskin 15      Set the reminder distance to 15 yards (range 5 to 40)
/mskin sound   Toggle the chime, on the selected channel
/mskin clear   Dismiss the banner and forget current corpses
/mskin auto    Enable only on characters with Skinning (default)
/mskin on      Enable even if the profession check fails
/mskin off     Disable tracking and clear reminders

MINIMAP

Click the pelt button for settings or drag it around the minimap rim.
Uncheck Show minimap settings button to hide it. Type /mskin to
show the settings again. This is separate from the loot markers.

Open /mskin and enable Mark loot spots on minimap (30 sec). This is
off by default for each character. Real alerts add private pink marks
at your recorded position when looting or detecting a corpse. Nearby
corpses may share a spot. Distant marks stay at the minimap edge.
Marks hide during combat and when coordinates are unavailable.
They expire after 30 seconds or clear when you dismiss the alert,
skin the matching corpse, clear reminders, change worlds or disable
tracking. A preview never adds a mark.

WHAT THE ADDON CAN SEE

It checks loot sources and nearby targeted, hovered or interactable
corpses. It uses the game's own Skinnable line and skips red skill
warnings. It cannot verify that you have a knife. If WoW stops exposing
a corpse before its tooltip confirms skinning, you may miss a reminder.
If someone else skins it after you lose sight of it, you may still
get one. A pack of corpses can produce one combined reminder.

The addon uses your position at loot or detection time, so the distance
is approximate. Where WoW hides coordinates, such as in dungeons, it
estimates movement from speed. Circling or turning back may count as
walking away. Untriggered watches expire two minutes after confirmation. All alerts reset on
death, or when leaving the world. Nothing is clicked or skinned for you.


# Round 41 captures

Silent simulator captures of build 31 at Round 41, `_pro` (393×852) and `_se` (375×667). Seeded demo data, `-mute YES`. No call was placed.

- **library_entry-menu, library_entry-list:** the two ways into the library on page 70. The first needs no scrolling.
- **library_list, library_detail, library_steps, library_no-result, library_name-only:** the view-only library.
- **76_consent, consent_several, 95_live, 72_family_empty, invite_accepted, invite_declined, 70_family, family_trains:** changed privacy wording.
- **05_voice_offer, 90_window, 21c_watch:** other changed words, and the retimed wall-push preview.
- **71_family_one:** unchanged with records. The empty-month line has a test, not a capture.

Library pictures are attachments of LibraryUITests. Pages with a number come from `OUT=validation/round41 bash tools/v26/tour.sh 05_voice,21c_watch,70_family,71_family_one,72_family_empty,76_consent,90_window,95_live`. The others are direct launches with `-demo consent`, `-demo familyTrains` and `-demo familyInvite -demoAnswer accepted` or `declined`.

# Submission

## Review notes

Apple gives 4,000 characters in App Review Information → Notes. On Google Play
the equivalent is App content → App access. Write in English, use the exact
button names on screen, and answer what a reviewer would have to ask.

```text
[App] is [what it does] for [who]. Available in [countries], in [languages].
[No sign-in is needed. / Demo account: see the sign-in fields.]

HOW TO REVIEW
1. On first launch, [first step].
2. [Main screen]. Allow [permission] or decline: the app still works.
3. [Main feature, with the exact button name].

NEW IN [version]
- [Each change, where it is and how to see it.]

PURCHASES
[Plans, group and what they unlock.] The paywall opens from [where].

PERMISSIONS
[Each one: why, when it is asked, what happens if denied. Say when background
use starts and stops.]

TESTING FROM ANOTHER COUNTRY
[What to type or tap to see real content from anywhere.]

ACCOUNT
[When sign-in is needed.] Account deletion is in [path].

USER CONTENT
[Moderation, where the report button is, contact.]

EXTERNAL SERVICES
[Payments, maps, analytics, AI, your server.]
```

Do not describe a feature that is not in the build. If something is switched
off or needs hardware, say so.

## Screen recording

Have the owner record the app **on their own physical phone, really using it**,
with the build being submitted, and attach it with the first submission instead
of waiting to be asked. App Review can request one, and the review waits
meanwhile. Write the owner a short script:

1. Fresh install and first launch.
2. The main feature from start to finish.
3. Permission prompts as they appear.
4. The paywall with prices, and a sandbox purchase.
5. Sign-in and account deletion, if there are accounts.
6. Anything the reviewer cannot reproduce at a desk: movement, background use,
   hardware, another country.

No real personal data on screen. The owner types any demo account password
straight into the store's console: never ask for it or write it down. On Google Play, some permission declarations
ask for a video link of the feature: see `rules/google-play.md`.

## Before pressing submit

- The final build was audited, and the signed file was inspected.
- It was tried on a real device from TestFlight or a Play testing track:
  sign-in, push, deep links, purchase, restore, account deletion.
- Privacy, terms and support pages open without a login.
- The backend is live and will stay up during the review.
- Purchases are attached to the version. **Apple:** the first subscription goes
  with an app version. If App Store Connect asks for a price that is already
  set, check that there is a price for every territory, not only yours.
- Agreements, tax and banking are active.
- Contact details are right, and someone answers the same day.
- Release is set as the owner wants: automatic or manual.
- The owner said yes.

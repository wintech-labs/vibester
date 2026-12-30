# App Store Review Guidelines

A check for every numbered guideline, in our own words. Source: <https://developer.apple.com/app-store/review/guidelines/>, read on 2026-12-29 (the page says "Last Updated: October 16, 2026").

`When` holds the profile tags that make a rule apply. `all` always applies. The summary is not the rule: read the live text before you quote it or decide a close case. `scripts/check_apple_rules.py` shows what changed since.

## 1. Safety

| Rule | When | Check |
|---|---|---|
| 1.1 | all | Nothing offensive, disturbing or meant to shock |
| 1.1.1 | all | No demeaning or discriminatory content about a group or person |
| 1.1.2 | all | No realistic killing, torture or abuse; game enemies are not a real group or entity |
| 1.1.3 | all | No encouragement of illegal or reckless weapon use, no help buying firearms or ammunition |
| 1.1.4 | all | No pornography, hookup or exploitation content |
| 1.1.5 | all | No inflammatory religious commentary or misquoted religious texts |
| 1.1.6 | all | No fake features or false device data; "for entertainment" is no excuse; no prank calls or messages |
| 1.1.7 | all | Does not profit from a recent war, attack or epidemic |
| 1.2 | ugc, chat, ai | User content has a filter, a report action with timely response, blocking and a published contact |
| 1.2.1 | creators | Content above the app's age rating is identified and age-gated |
| 1.3 | kids | No external links, purchases or distractions outside a parental gate; no personal or device data to third parties; analytics and ads only within the narrow exceptions |
| 1.4 | all | No feature risks physical harm |
| 1.4.1 | health | Accuracy claims show data and method; no sensor-only vitals; tells users to see a doctor; clearance documents linked |
| 1.4.2 | health | Drug dose calculators come from an approved entity or have regulator approval |
| 1.4.3 | all | No encouragement of tobacco, vaping, illegal drugs or excess alcohol; no unlicensed sale |
| 1.4.4 | location | Only police-published DUI checkpoints; nothing encourages reckless driving |
| 1.4.5 | all | No dares, bets or uses of the device that risk injury |
| 1.5 | all | The app and the Support URL give an easy way to reach you; Wallet passes carry the issuer's contact |
| 1.6 | all | User data is protected from unauthorized use or access |
| 1.7 | ugc | Crime-reporting apps involve local police and ship only where they do |

## 2. Performance

| Rule | When | Check |
|---|---|---|
| 2.1 | all | (a) Final build, tested on a device, no placeholders, working URLs, backend on, demo account if there is a login. (b) Purchases complete, visible and working, or explained in the notes |
| 2.2 | all | Not a beta or demo; TestFlight testers are not paid |
| 2.3 | all | Description, screenshots, previews and privacy details match the app |
| 2.3.1 | all | (a) Every new feature is described specifically in the review notes and can be reviewed; nothing advertised that the app does not do |
| 2.3.2 | iap, subs | The listing says which featured items need a purchase |
| 2.3.3 | all | Screenshots show the app in use, not only a title, login or splash screen |
| 2.3.4 | all | Previews use only screen captures of the app |
| 2.3.5 | all | The category fits |
| 2.3.6 | all | Age rating answers are honest |
| 2.3.7 | all | Unique name, 30 characters at most; no trademarks, other apps' names or prices stuffed in metadata |
| 2.3.8 | all | Icon, screenshots and previews suit a 4+ audience; "for kids" only in the Kids Category |
| 2.3.9 | all | You hold the rights to everything in the listing; the accounts shown are fictional |
| 2.3.10 | all | No other mobile platforms' names or images in the app or listing |
| 2.3.11 | preorder | The pre-order app is complete and will not change materially |
| 2.3.12 | all | What's New names significant changes |
| 2.3.13 | events | In-app event metadata is accurate and the deep link opens the right place |
| 2.3.14 | all | Creative assets are about the app; no unverifiable claims, prices or misleading references to other apps |
| 2.4 | all | Runs well on the supported hardware (see the items below) |
| 2.4.1 | all | The iPhone app works on iPad |
| 2.4.2 | all | Does not drain battery, overheat or run unrelated background work such as mining |
| 2.4.3 | tv | Usable with the Siri Remote; a required controller is stated in the listing |
| 2.4.4 | all | Never asks for a restart or for unrelated system settings to be changed |
| 2.4.5 | mac | Sandboxed, self-contained, no installers, auto-start without consent, extra code, root, license screens or own updater |
| 2.5 | all | Meets the software requirements below |
| 2.5.1 | all | Public APIs only, used for their purpose, on the current OS |
| 2.5.2 | all | Does not download or run code that changes features |
| 2.5.3 | all | Nothing that harms the system, push or Game Center |
| 2.5.4 | background | Background modes used only for their purpose |
| 2.5.5 | all | Works on IPv6-only networks |
| 2.5.6 | browser | Uses WebKit, unless an alternative engine entitlement applies |
| 2.5.7 | none | Intentionally omitted by Apple |
| 2.5.8 | all | Not an alternate home screen |
| 2.5.9 | all | Does not change standard switches or native behaviors, or block links users expect |
| 2.5.10 | none | Intentionally omitted by Apple |
| 2.5.11 | siri | Only intents the app can handle; accurate phrases; no ads on the way |
| 2.5.12 | callkit | Blocks only confirmed spam, explains its criteria, does not reuse the data |
| 2.5.13 | account | Face login uses LocalAuthentication, with another method for under 13s |
| 2.5.14 | all | Asks consent and shows an indicator when recording camera, microphone, screen or input |
| 2.5.15 | media | File pickers include the Files app and iCloud |
| 2.5.16 | widgets, extensions, push | Widgets, extensions and notifications relate to the app; App Clip features are in the main app and carry no ads |
| 2.5.17 | smarthome | Matter pairing uses Apple's framework; other components are certified |
| 2.5.18 | ads | Ads only in the main app, fit for its age rating, with targeting shown and no sensitive data |
| 2.5.19 | all | No hidden, dormant or undocumented features |

## 3. Business

| Rule | When | Check |
|---|---|---|
| 3.1 | iap, subs | Payments follow the items below |
| 3.1.1 | iap, subs | Digital features are unlocked with in-app purchase only, never with your own keys or codes; credits do not expire; restore exists; loot box odds shown. (a) External links only where allowed or entitled |
| 3.1.2 | subs | (a) Ongoing value, at least 7 days, works on all the user's devices. (b) No accidental double subscription. (c) What the user gets for the price is clear before subscribing |
| 3.1.3 | iap, subs, physical-goods, person-to-person | Another payment method only in the listed cases: reader, multiplatform, enterprise, one-to-one services, physical goods, stand-alone companions, ad management |
| 3.1.4 | iap | Hardware-dependent features may unlock without a purchase; no forced unrelated purchase |
| 3.1.5 | crypto | Wallets from an organization; no on-device mining; licensed exchanges only; no currency for tasks |
| 3.2 | all | The business model fits the lists below |
| 3.2.1 | finance, contests, ads | Acceptable models and their conditions: insurance, nonprofits, gifts, and trading apps from the licensed institution |
| 3.2.2 | all | No app-store look-alike, ad farming, arbitrary restrictions, rank manipulation, binary options, loans above 36% APR or due in 60 days, or forced ratings |

## 4. Design

| Rule | When | Check |
|---|---|---|
| 4.1 | all | Not a copy or an impersonation; no other developer's icon, brand or name without approval |
| 4.2 | all | More than a repackaged website; lasting use |
| 4.2.1 | media | AR is rich and integrated, not one model dropped in |
| 4.2.2 | all | Not mainly marketing, clippings or links |
| 4.2.3 | all | (i) Works without another app installed. (ii) Large first downloads are disclosed and confirmed |
| 4.2.4 | none | Intentionally omitted by Apple |
| 4.2.5 | none | Intentionally omitted by Apple |
| 4.2.6 | all | Template apps are submitted by the content's owner |
| 4.2.7 | browser | Remote desktop mirrors a device the user owns on the local network, without a store-like interface |
| 4.3 | all | (a) One app, not many bundle IDs of the same. (b) Clearly different or better in crowded categories |
| 4.4 | extensions | Extensions are disclosed, functional and free of ads and purchases |
| 4.4.1 | extensions | Keyboards type, switch to the next keyboard and work without full access |
| 4.4.2 | extensions | Safari extensions ask for the fewest sites and do not interfere with the system |
| 4.4.3 | none | Intentionally omitted by Apple |
| 4.5 | all | Apple services used as the items below allow |
| 4.5.1 | third-party-content | No scraping of Apple sites or rankings made from them |
| 4.5.2 | music | Apple Music playback starts with the user, is not monetized, and its data is not shared for ads |
| 4.5.3 | push | No spam through push, Live Activities or Game Center |
| 4.5.4 | push | Push is optional, holds no sensitive data, and marketing needs opt-in and an opt-out in the app |
| 4.5.5 | all | Game Center player IDs are not displayed or shared |
| 4.5.6 | all | Apple emoji are not embedded in the binary or used on other platforms |
| 4.6 | none | Intentionally omitted by Apple |
| 4.7 | miniapps, ai | You answer for mini apps, streamed games, chatbots, plug-ins and emulated games |
| 4.7.1 | miniapps, ai | That software follows the privacy, moderation and purchase rules |
| 4.7.2 | miniapps | No native APIs exposed to it without Apple's permission |
| 4.7.3 | miniapps | No data or permissions shared with it without consent each time |
| 4.7.4 | miniapps | An index with universal links to all of it |
| 4.7.5 | miniapps, ai | Content above the age rating is identified and age-gated |
| 4.8 | social-login | An equivalent login that limits data, can hide the email and does not track for ads, unless an exception applies |
| 4.9 | applepay | Full purchase details before the sale, correct branding, recurring terms shown |
| 4.10 | iap, subs | Does not charge for built-in capabilities such as push, camera or iCloud |

## 5. Legal

| Rule | When | Check |
|---|---|---|
| 5.1 | all | Privacy follows the items below and local law |
| 5.1.1 | all | (i) Policy linked in the store and in the app, naming data, uses, third parties, retention and deletion. (ii) Consent and clear purpose strings. (iii) Minimum data. (iv) Works when access is refused. (v) No needless login; account deletion in the app. (viii) No profiles compiled from other sources. (ix) Regulated services come from the legal entity |
| 5.1.2 | all | (i) Permission before sharing personal data, third-party AI included; ATT for tracking. (ii) No new purpose without consent. (iii) No hidden profiling. (iv, v) Contacts and photos are not harvested. (vi) Health, home and face data are never used for marketing |
| 5.1.3 | health | Health data is not used for ads, not falsified and not kept in iCloud; research needs consent and ethics approval |
| 5.1.4 | kids | Follows children's privacy law; no third-party analytics or ads outside the exceptions; nothing implies a child audience outside the Kids Category |
| 5.1.5 | location | Location is relevant to the feature, explained and consented; not for emergency services or vehicle control |
| 5.2 | all | Only content you made or licensed |
| 5.2.1 | all | No protected material without permission; submitted by the rights owner |
| 5.2.2 | third-party-content | The service's terms allow your use, and you can prove it |
| 5.2.3 | media | No saving or converting media from other services without authorization |
| 5.2.4 | all | Does not suggest Apple endorses the app |
| 5.2.5 | all | Not confusingly similar to an Apple product or interface |
| 5.3 | gambling, contests | Legal duties checked in every country |
| 5.3.1 | contests | You sponsor the contest |
| 5.3.2 | contests | Official rules in the app, saying Apple is not involved |
| 5.3.3 | gambling | No in-app purchase of credit for real-money gaming |
| 5.3.4 | gambling | Licensed, geo-restricted and free on the store |
| 5.4 | vpn | Uses NEVPNManager, comes from an organization, declares data use before use, never sells data |
| 5.5 | mdm | Capability requested from Apple, eligible organization, declares data use |
| 5.6 | all | Honest and respectful dealings with users and Apple; no tricks |
| 5.6.1 | all | The system review prompt only |
| 5.6.2 | all | Developer identity is true and current |
| 5.6.3 | all | No manipulation of charts, search, reviews or referrals |
| 5.6.4 | all | Quality holds: few complaints and refunds |

# Google Play policies

A check for every policy area, in our own words. Main source: the full
[Developer Program Policy](https://support.google.com/googleplay/android-developer/answer/18977446), read on 2026-12-29 (the page says
"effective December 9, 2026"). Rows marked with another date were read on the
linked page that day. Upcoming changes are on the
[deadlines page](https://support.google.com/googleplay/android-developer/table/12921780).

`When` holds the profile tags that make a rule apply. `all` always applies. The
summary is not the rule: read the live text before you quote it or decide a
close case.

## Restricted content

| Policy | When | Check | Page |
|---|---|---|---|
| Child endangerment | all | Nothing that sexualizes, grooms or endangers minors; no adult themes in apps that appeal to children | [9878809](https://support.google.com/googleplay/android-developer/answer/9878809) |
| Child safety standards | chat, ugc | Social, dating, anonymous and random chat apps publish standards against child abuse, offer in-app reporting, act on it and name a contact | [9878809](https://support.google.com/googleplay/android-developer/answer/9878809) |
| Inappropriate content | all | No sexual content or services, hate, gratuitous violence, or profiting from tragedies | [9878810](https://support.google.com/googleplay/android-developer/answer/9878810) |
| Age-restricted features | gambling, chat | Real-money gambling, dating, random or anonymous chat block minors with the Console tools | [16302250](https://support.google.com/googleplay/android-developer/answer/16302250) |
| Financial services | finance | Local law and disclosures; Financial features declaration; no binary options | [9876821](https://support.google.com/googleplay/android-developer/answer/9876821) |
| Loans | loans | Finance category; repayment period, maximum APR, total cost example; not due in full in 60 days or less; no access to photos, contacts, precise location and similar data | [9876821](https://support.google.com/googleplay/android-developer/answer/9876821) |
| Gambling and contests | gambling, contests | Approved by Google and licensed in each country; free app, no Play billing, minors blocked | [9877032](https://support.google.com/googleplay/android-developer/answer/9877032) |
| Illegal activities | all | Does not help sell drugs or other illegal acts | [9878877](https://support.google.com/googleplay/android-developer/answer/9878877) |
| User content | ugc, chat | Terms accepted before posting; objectionable content defined; ongoing moderation; in-app report and block, also for one-to-one contact | [9876937](https://support.google.com/googleplay/android-developer/answer/9876937) |
| Health | health | No misleading or harmful claims; device needs stated; tells users to see a professional; only needed permissions | [16679511](https://support.google.com/googleplay/android-developer/answer/16679511) |
| Blockchain | crypto | Licensed exchanges and wallets; no on-device mining; tokenized assets declared; no promoted earnings | [13607354](https://support.google.com/googleplay/android-developer/answer/13607354) |
| AI-generated content | ai | Prevents restricted content and lets users report output inside the app | [13985936](https://support.google.com/googleplay/android-developer/answer/13985936) |

## Identity, honesty and property

| Policy | When | Check | Page |
|---|---|---|---|
| Intellectual property | all | You own or license every brand, image, text and sound, and can prove it | [9888072](https://support.google.com/googleplay/android-developer/answer/9888072) |
| Impersonation | all | Does not pretend to be or be linked to someone else | [9888374](https://support.google.com/googleplay/android-developer/answer/9888374) |
| Misleading claims | all | Title, icon, text and screenshots describe what the app really does; no impossible features | [17006354](https://support.google.com/googleplay/android-developer/answer/17006354) |
| Behavior transparency | all | No hidden, dormant or undocumented features; nothing that behaves differently during review | [17006354](https://support.google.com/googleplay/android-developer/answer/17006354) |
| Device settings | all | Never changed without knowledge and consent, and easy to undo | [17006354](https://support.google.com/googleplay/android-developer/answer/17006354) |
| Manipulated media | ai, media | No deceptive imagery, audio or video of people or events | [17006354](https://support.google.com/googleplay/android-developer/answer/17006354) |
| Misrepresentation | all | Developer identity, country and purpose are not concealed | [9888689](https://support.google.com/googleplay/android-developer/answer/9888689) |

## User data

| Policy | When | Check | Page |
|---|---|---|---|
| Handling | all | Access limited to what users expect; encrypted in transit; never sold; you answer for SDKs | [10144311](https://support.google.com/googleplay/android-developer/answer/10144311) |
| Prominent disclosure | all | Data use the user would not expect is explained in the app, in normal use, right before an affirmative consent | [10144311](https://support.google.com/googleplay/android-developer/answer/10144311) |
| Privacy policy | all | Linked in the Console and in the app; public page, not a PDF or geofenced; names the developer or app, contact, data, sharing, retention and deletion | [10144311](https://support.google.com/googleplay/android-developer/answer/10144311) |
| Data safety | all | Complete, accurate, covers SDKs and matches the policy; needed on every track but internal testing (read 2026-12-29) | [10787469](https://support.google.com/googleplay/android-developer/answer/10787469) |
| Account deletion | account | Request inside the app and on the web; the data goes too; what is kept is disclosed; freezing is not deleting | [13327111](https://support.google.com/googleplay/android-developer/answer/13327111) |

## Permissions and system features

| Policy | When | Check | Page |
|---|---|---|---|
| Minimum need | all | Only for features that shipped and appear in the listing, asked in context; refusal is respected | [16558241](https://support.google.com/googleplay/android-developer/answer/16558241) |
| Location | location | Smallest scope; never only for ads or analytics; foreground service use continues a user action and stops with it | [9799150](https://support.google.com/googleplay/android-developer/answer/9799150) |
| Background location | background | Core, beneficial feature; disclosure before the prompt; Console declaration with a video (read 2026-11-30) | [9799150](https://support.google.com/googleplay/android-developer/answer/9799150) |
| Foreground services | background | Valid type for Android 14+, user-started or perceptible, stoppable, only as long as needed; Console declaration with a video link (read 2026-11-30) | [13392821](https://support.google.com/googleplay/android-developer/answer/13392821) |
| Photos and videos | media | Broad access only if the system picker is not enough for the core feature | [14115180](https://support.google.com/googleplay/android-developer/answer/14115180) |
| All files access | media | Only if platform pickers are not enough for the core feature | [16558241](https://support.google.com/googleplay/android-developer/answer/16558241) |
| SMS and call log | callkit | Only for the default SMS, phone or assistant app, or an approved use | [10208820](https://support.google.com/googleplay/android-developer/answer/10208820) |
| Installed apps | all | No QUERY_ALL_PACKAGES if narrower queries work; the list is never sold or used for ads | [16558241](https://support.google.com/googleplay/android-developer/answer/16558241) |
| Accessibility API | all | Never to bypass controls, deceive or act autonomously; use stated in the listing and disclosed | [16558241](https://support.google.com/googleplay/android-developer/answer/16558241) |
| Exact alarms, full-screen intents | all | USE_EXACT_ALARM for alarm, timer and calendar apps; full-screen intents for alarms and calls | [16558241](https://support.google.com/googleplay/android-developer/answer/16558241) |
| Install packages | all | Only to send, receive or install packages at the user's request, not to self-update | [16558241](https://support.google.com/googleplay/android-developer/answer/16558241) |
| VPN | vpn | VPN is the core feature or a listed exception; stated in the listing; encrypted; no traffic manipulation for money | [16558241](https://support.google.com/googleplay/android-developer/answer/16558241) |
| Health data | health | Health Connect and body sensors only for approved uses, never for ads, credit or resale | [16558241](https://support.google.com/googleplay/android-developer/answer/16558241) |
| Age signals | kids, account | Used only for legal duties, never for ads, analytics or resale | [16558241](https://support.google.com/googleplay/android-developer/answer/16558241) |

## Safety and technical

| Policy | When | Check | Page |
|---|---|---|---|
| Device and network abuse | all | No interference with other apps or services; no self-update or executable code from outside Play; no unsafe WebViews | [16559646](https://support.google.com/googleplay/android-developer/answer/16559646) |
| Malware and unwanted software | all | No harmful code; no asking to turn off device protection | [9888380](https://support.google.com/googleplay/android-developer/answer/9888380) |
| SDKs | all | You answer for what each SDK does and collects | [13323374](https://support.google.com/googleplay/android-developer/answer/13323374) |
| Target API | all | New apps and updates target API 36 since 2026-08-31; existing apps need 35 to stay visible on newer Android; Wear, TV and others differ (read 2026-12-29) | [11926878](https://support.google.com/googleplay/android-developer/answer/11926878) |
| 16 KB pages | all | Apps targeting API 35+ support it on 64-bit devices; from 2027-02-01 updates without it are blocked (read 2026-12-29) | https://developer.android.com/guide/practices/page-sizes |
| Working app | all | Installs, opens, responds and does not crash | [9898783](https://support.google.com/googleplay/android-developer/answer/9898783) |
| Real functionality | all | More than static text or a single wallpaper | [9898783](https://support.google.com/googleplay/android-developer/answer/9898783) |
| Spam | all | No messages without confirmation, no webview of a site you do not own, no clones of your own or other apps | [9899034](https://support.google.com/googleplay/android-developer/answer/9899034) |

## Money and ads

| Policy | When | Check | Page |
|---|---|---|---|
| Payments | iap, subs | Digital goods use Play billing unless an exception or an alternative billing program applies; no steering elsewhere; loot box odds shown; prices match | [9858738](https://support.google.com/googleplay/android-developer/answer/9858738) |
| Billing library | iap, subs | Version 8 or newer for new apps and updates since 2026-08-31, last extension 2026-11-01 (read 2026-12-29) | https://developer.android.com/google/play/billing/deprecation-faq |
| Subscriptions | subs | Price, cycle, renewal and whether paying is needed are clear and localized; no yearly plan sold by its monthly price; lasting value; visible way to dismiss | [9900533](https://support.google.com/googleplay/android-developer/answer/9900533) |
| Trials and offers | subs | Length, price after it, automatic charge and how to cancel, before enrolling | [9900533](https://support.google.com/googleplay/android-developer/answer/9900533) |
| Manage and cancel | subs | A link to manage or cancel in the account settings | [9900533](https://support.google.com/googleplay/android-developer/answer/9900533) |
| Ads | ads | Fit the app rating, are not disguised as system or app UI, close easily, do not appear unexpectedly or outside the app | [9857753](https://support.google.com/googleplay/android-developer/answer/9857753) |
| Advertising ID | ads, tracking | Only for ads and analytics, respecting reset and opt-out, disclosed | [9857753](https://support.google.com/googleplay/android-developer/answer/9857753) |

## Listing and families

| Policy | When | Check | Page |
|---|---|---|---|
| Metadata | all | Clear and accurate; no testimonials without a source, word lists or brand comparisons; no emoji, ALL CAPS, ranking, price or promotion in title, icon or developer name | [9898842](https://support.google.com/googleplay/android-developer/answer/9898842) |
| Promotion | all | No deceptive ads, unsolicited SMS or forced installs, by you or your partners | [9899004](https://support.google.com/googleplay/android-developer/answer/9899004) |
| Ratings and installs | all | No rewards, fake reviews or bought installs | [9898684](https://support.google.com/googleplay/android-developer/answer/9898684) |
| Content rating | all | Questionnaire answered truthfully and redone when content changes | [9898843](https://support.google.com/googleplay/android-developer/answer/9898843) |
| News | news | Self-declaration, sources, contact and fresh content | [9935326](https://support.google.com/googleplay/android-developer/answer/9935326) |
| Families | kids | If children are an audience: suitable content, accurate Console answers, no device identifiers from children-only apps, approved ad SDKs and formats | [9893335](https://support.google.com/googleplay/android-developer/answer/9893335) |

## Play Console and account

| Policy | When | Check | Page |
|---|---|---|---|
| App access | all | Working credentials and steps in English, reusable, valid from anywhere, no one-time codes; paid and gated areas included (read 2026-12-29) | [15748846](https://support.google.com/googleplay/android-developer/answer/15748846) |
| Health declaration | all | Answered by every app, even without health features | [16679511](https://support.google.com/googleplay/android-developer/answer/16679511) |
| Other declarations | all | Ads, target audience, financial features, news and sensitive permissions match the build | [10788890](https://support.google.com/googleplay/android-developer/answer/10788890) |
| Closed testing | all | Personal accounts created after 2023-11-13: 12 testers opted in for 14 days in a row before production (read 2026-12-29) | [14151465](https://support.google.com/googleplay/android-developer/answer/14151465) |
| Account verification | all | Identity or organization documents accepted; public contact details are right (read 2026-11-30) | [10841920](https://support.google.com/googleplay/android-developer/answer/10841920) |
| Trader status | all | Declared by 2027-02-01, wherever the app is sold (read 2026-11-30) | [17594752](https://support.google.com/googleplay/android-developer/answer/17594752) |

## Coming up

From the deadlines page, read on 2026-12-29. Drop a line once it is in force
and moved to its table.

| Date | Change |
|---|---|
| 2027-01-27 | Broad contacts access restricted: use the Android Contact Picker |
| 2027-01-27 | Location button becomes the recommended minimum scope for precise location |
| 2027-01-27 | Geofencing is no longer an approved foreground service use |
| 2027-01-27 | Account verification by phone call no longer justifies READ_CALL_LOG |
| 2027-08-25 | Local network permission needs a declaration for apps targeting API 37+ |
| 2027-08-25 | Manage contacts permission needs a declaration |

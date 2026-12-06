# Steadfast — Research and resources

Outside evidence behind the product case. Cite these carefully: they're other people's work, and
most of what they report is a **correlation, not a cause**. Read the caveats before any number
from here goes on a website, a store listing, or a church pitch.

---

## Bible engagement and "The Power of 4" (Center for Bible Engagement, Our Daily Bread)

<https://www.odbm.org/en/center-for-bible-engagement/blog/bible-engagement-and-the-power-of-4-a-key-to-spiritual-growth>

_Added 2026-09-22._

**The claim:** engaging the Bible **four or more times a week** is the single most reliable
predictor of spiritual growth — more so than church attendance, prayer, small groups, fasting,
Christian music or Christian schooling, all of which CBE also measured.

**Why it matters to Steadfast.** This is the closest thing we have to evidence for why Scripture
belongs in the app rather than being decoration. The relevant finding, for an app built for people
fighting pornography:

> Odds of giving in to the temptation, for those engaging Scripture 4+ times a week:
> **viewing pornography −59%**, sex outside marriage −59%, drinking to excess −62%,
> gambling −45%, lashing out in anger −31%, gossiping −28%, lying −28%.

Also relevant to the partner and shame side of the product:
feeling like they have to hide what they do or feel **−32%**, feeling bitter −40%, thinking
destructively about self or others −32%, difficulty forgiving oneself −26%, discouragement −31%,
loneliness −30%.

**What was done.** Internet surveys of **108,196 people**, ages 8 to 80+, over eight years, in the
US and 20 other countries. Logistic regression controlling for age, gender, church attendance and
prayer practices. Summarized in CBE's 2012 white paper, with earlier reports in 2006, 2009 and
2012. The article says Willow Creek Association (Hawkins & Parkinson, 2007) and Lifeway Research
(Geiger, Lekkey & Nation, 2012) reached similar conclusions independently.

**CBE's definition of Bible engagement** — worth borrowing, because it's broader than "read":
receiving, reflecting on, and responding to God's Word. Hearing it counts.

### Caveats — read before quoting any of this

- **It is not causal, and CBE says so plainly.** The article states the research doesn't allow the
  conclusion that Bible engagement *causes* the decreases. People already growing may simply read
  more. Never write "reading the Bible 4x a week cuts porn use by 59%" — that's a claim the study
  doesn't support.
- **Self-reported behavior**, on sensitive topics where under-reporting is expected.
- **Mixed sampling.** Some random general-population samples, some non-random samples of
  self-identified Christ-followers recruited through churches and ministries.
- **Not a neutral party.** CBE is the research arm of Our Daily Bread Ministries, which exists to
  promote Bible engagement.
- "−59%" is a **reduction in odds** from a regression, not "59% of people stopped."
- Per `README.md` rule 2, these stay unverified planning numbers until someone reads the
  underlying white paper rather than this summary of it.

### What we might do with it

- **A product idea, not yet decided:** Steadfast already shows a verse a day. This research argues
  for tracking and gently encouraging a **4-days-a-week** rhythm, and for counting *listening* as
  engagement. It would be the one feature in the app aimed at building something rather than
  blocking something. Not on the action plan yet — raise it when Phase 2 content is settled.
- Possible framing for the site and for church conversations, stated as correlation.
- The "hide what they do or feel −32%" figure speaks directly to why a partner who leads with
  grace matters, which is already the tone rule in `inspiration-content.md`.

**Related CBE work** the article links, not yet read: "Scientific Evidence for the Power of 4",
"Children: Bible Engagement among Young Believers", "Teens: Bible Engagement & Social Behavior".
The teen one is likely relevant to child and teen mode.

---

## Covenant Eyes: how its screenshots actually work (researched 2026-09-22)

From Covenant Eyes' own pages, read 2026-09-22. Use this section before saying anything about
them in public. **Quote them, link them, and don't go further than they do.**

Sources:
- Privacy policy: <https://www.covenanteyes.com/legal/privacy-policy/> (last updated
  August 28, 2021, which predates the current Victory product; it may not describe it exactly)
- Victory product page: <https://www.covenanteyes.com/victory/>
- FAQ: <https://www.covenanteyes.com/victory/how-it-works/>

### What they say

**The pipeline (privacy policy, "Screen Accountability").** In order:
1. The system "randomly captures a screenshot and related metadata from the user's screen."
2. The screenshot "is rated on the device for explicit content, reduced in size and blurred,
   making the text illegible in many, but not all cases."
3. "Blurred screenshots are sent to our servers using 256-bit encryption where they are used for
   reporting."
4. "Non-blurred images are not transmitted to Covenant Eyes unless specifically agreed to by the
   user."
5. Reports "which contain the highest rated images" go to the user's allies, by email and on
   their website.

**Retention (product page):** "Screenshots are blurred, distorted, and encrypted with AES
256-bit security, then deleted after 30 days."

**Other uses (privacy policy):** images and domains may be used internally "for the purposes of
database management or systems operations or improvement of the performance of our artificial
intelligence algorithms," and data kept for those purposes isn't associated with the user's name
or account. They also collect metadata on "scores, timing of scores, applications generating
images which are scored."

**By platform (FAQ):**
- **iPhone and iPad:** screenshots are taken "within the Safari browser only." For other browsers
  and apps it "detects and can block likely explicit domain names." It doesn't screenshot text
  messages, but reports likely explicit domains that appear in them.
- **Android:** runs in the background and "takes screenshots of the device activity," including
  text messages, which "are blurred to obscure the text."
- **Incognito and private browsing:** it "cannot take screenshots," but notifies allies when
  they're used.
- **Mac and Windows:** background screenshots of device activity.

### What this changes for us

**The coverage gap is smaller than the plan assumed.** Section 2 of `steadfast-plan.md` said their
strength was catching "content in any app or incognito." Their own FAQ says otherwise:
- **On iPhone, outside Safari, Covenant Eyes works the way Steadfast does:** by domain name. The
  screenshot advantage exists only inside Safari.
- **In incognito,** neither product sees the screen. Both can only tell the partner it happened.
- **The real gap is Android, Mac and Windows,** where they do screenshot other apps. Steadfast
  doesn't cover computers at all, except through the home Wi-Fi guide.

**The privacy contrast is real, and it's in their own words.** On Android and computers, what's on
the screen when a capture fires goes to their servers, blurred, "making the text illegible in
many, but not all cases." Banking, email and messages aren't singled out; they're simply whatever
was on screen. Steadfast never captures the screen at all.

### Claims that are safe, and claims that aren't

Safe (true of Steadfast, or quoted and linked from them):
- "Steadfast never takes screenshots."
- "Steadfast never sees your screen, your messages, your email or your banking."
- "Covenant Eyes' privacy policy says its screenshots are blurred on your device and sent to its
  servers, and that blurring makes text illegible 'in many, but not all cases.'" (with a link)
- "Covenant Eyes says it deletes screenshots after 30 days." (with a link)

Not safe:
- "Covenant Eyes sends your banking information to its servers." They blur screenshots and don't
  target banking. That wording implies something they don't say.
- "Covenant Eyes reads your texts." On iPhone they explicitly don't screenshot texts; on Android
  the screenshots are blurred to hide the text.
- "Covenant Eyes sells your data" or "keeps your screenshots." Nothing supports either; they say
  30 days and internal use only.
- Any claim that Steadfast catches *more*. On Android and computers it catches less.

**Re-check before publishing.** Their privacy policy is from 2021 and the product has changed
since. Re-read all three pages right before any comparison goes live, and keep a dated copy.

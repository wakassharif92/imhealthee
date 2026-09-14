# Marketing Plan — Ad Spend and Pricing Analysis

Written 8 September 2026, before the first Google Ads campaign.

---

# PART 1 — ENGLISH

## Three terms, in plain language

**CPI — Cost Per Install**
How much you pay Google for one person to install the app. Spend $100, get 50
installs, and your CPI is $2.

**Conversion rate**
Out of 100 people who install, how many actually become paying customers. In
most freemium apps this is 1 to 5 people, so 1–5%.

**LTV — Lifetime Value**
How much money one paying customer gives you in total before they stop. If
they pay $2.54 a month and leave after 6 months, their LTV is $15.24.

---

## What the app currently costs to run

Qwen charges **$0.03 per million input tokens** and **$0.13 per million output
tokens**. Measured against real calls (average roughly 1,500 input + 3,000
output tokens), one AI call costs about **$0.00044**.

| | Credits/month | Approx. calls | AI cost per month |
|---|---|---|---|
| Free user | 30 | ~18 | **$0.008** |
| Monthly subscriber | 600 | ~350 | **$0.15** |
| Yearly subscriber | 800 | ~470 | **$0.21** |

**A free user costs less than one cent a month.** AI spend is not the problem
and should not drive any pricing decision.

---

## Current prices

| Plan | Price | Credits/month |
|---|---|---|
| Free | PKR 0 | 30 |
| Monthly | PKR 299 / $2.99 | 600 |
| Yearly | PKR 2,999 / $24.99 | 800 |

Note that **PKR 299 and $2.99 are not the same amount.** PKR 299 is roughly
$1.07, so a Pakistani subscriber nets about $0.91 after Google's 15% cut,
while a US subscriber nets $2.54.

---

## Following the $500 through, step by step

Assume $500 spent on ads in the US, and one install costs $3.

**Step 1 — How many people arrive?**
$500 ÷ $3 = **166 installs**.

**Step 2 — How many of them pay?**
At 2% conversion: 166 × 2% = **3 subscribers**.
The other 163 either use it free or leave.

**Step 3 — What do those 3 bring in?**
Each pays $2.99/month. Google takes 15%, leaving **$2.54**.
If all three stay 6 months: 3 × $2.54 × 6 = **$45.72**.

**Step 4 — The result**

- Spent: **$500**
- Earned: **$45.72**
- **Loss: $454**

And that $45.72 arrives slowly across six months, not at once.

---

## Where the problem actually is

You spent $500 to buy 166 people, and 3 of them paid. So the real cost of
acquiring one paying customer was:

$500 ÷ 3 = **$166 per paying customer**

That customer will give you about **$15** over six months.

**Spending $166 to earn $15 is the problem.** Not the AI cost, not the server
cost.

---

## Break-even, by market

| | Pakistan (PKR 299) | US/UK ($2.99) |
|---|---|---|
| Net per subscriber per month | $0.91 | $2.54 |
| LTV at 6 months | $5.46 | $15.24 |
| Subscribers needed to recover $500 | 92 | 33 |
| Installs needed at 2% conversion | 4,600 | 1,650 |
| Therefore maximum viable CPI | **$0.11** | **$0.30** |

Typical CPI for health and fitness apps is **$2–$5 in the US and UK**, and
roughly **$0.15–$0.40 in Pakistan**.

So the ceiling is $0.30 and the market rate is $3. That gap is why US/UK ads
lose money at the current price. Pakistan has a lower CPI but also lower
revenue, so it is tight there too.

**The problem is the price, not the country.**

---

## What actually changes the outcome

Only three things can move this, and only one is fully in your control.

**1. Cheaper installs.** At $0.30 CPI, $500 buys 1,666 installs, 33 subscribe,
and you break even. But $0.30 in the US is close to impossible.

**2. Higher conversion.** At 10% instead of 2%, 166 installs give 16
subscribers = $243. Better, still short of $500 — and 10% is very hard.

**3. Higher price per customer.** This is the one you control.

| Monthly price | Net | LTV at 6 months | Break-even CPI at 2% |
|---|---|---|---|
| $2.99 (current) | $2.54 | $15.24 | **$0.30** |
| $5.99 | $5.09 | $30.54 | **$0.61** |
| $9.99 | $8.49 | $50.94 | **$1.02** |

Yearly is better still, because the money arrives immediately instead of over
six months:

| Yearly price | Net (immediate) | Break-even CPI at 2% |
|---|---|---|
| $24.99 (current) | $21.24 | **$0.42** |
| $49.99 | $42.49 | **$0.85** |

For context, health apps in the US typically sell at $9.99/month or $30–50/year.
At $2.99 the app does not read as cheap — it reads as unserious, and it caps
LTV below what any paid acquisition costs.

---

## Recommendation

**Do not spend the $500 at once.** Spend **$100–150** first, purely to measure
two numbers:

1. What one install actually costs you
2. How many of those installs subscribe

Both figures above are my estimates, not your data. You now have the means to
measure both — Google Ads reports CPI, and the `subscription_started` and
`profile_created` analytics events give conversion.

**Reconsider the price before scaling ads.** Running US ads at $2.99/month is
close to a guaranteed loss regardless of how good the app is.

**Make the yearly plan prominent.** The offer modal currently gives both plans
equal weight. In ad-driven growth, money received upfront is what matters.

**Raising the free tier is safe.** Thirty credits costs you under a cent. If
giving more improves conversion, that is a cheap experiment. You are currently
rationing something that costs you nothing, while the real cost is acquisition.

---

## Honest limits of this analysis

The CPI and conversion figures are typical industry ranges, not measurements
of your app. Your targeting may perform better than average. But $0.30 CPI in
the US is not near the range at all, which is why the small test comes first.

Exchange rate assumed at roughly 280 PKR to the dollar — correct this if it
has moved.


---

## Where every number comes from

Four sources, each giving something the others cannot.

**Google Ads** — ad spend, installs, CPI, and which country / campaign /
creative performed. The only source for what advertising actually cost.

**Play Console** — installs, uninstalls, and above all **subscriptions**:
active subscribers, cancellations (churn), and real revenue after the store
cut. A better source for subscription data than Firebase, because it is
Google's own record of every transaction, whereas `subscription_started` only
fires if the app happened to report it correctly. Also reports install
retention.

**Firebase Analytics** — the intermediate funnel steps, which nothing else can
see: `login_completed` (signups), `food_logged` (activated), `paywall_viewed`,
`out_of_credits`, `screen_view`. Explore → Funnel exploration shows
step-by-step drop-off; Path exploration shows what people did just before
leaving. Google Ads and Play Console say *how many* left; this says *where*.

**Supabase** (`supabase/user_funnel_queries.sql`) — real usage rather than
sampled events: the activation funnel, `days_active` per user, cohort
retention, which features anyone touches, and the AI cost queries.

| Tracker column | Source |
|---|---|
| Ad spend, Installs, CPI | Google Ads |
| Signups | Firebase — `login_completed` |
| Activated | Firebase — `food_logged`, or the Supabase funnel query |
| Monthly / Yearly subs | Play Console (preferred), or Firebase |
| Prices, Store cut | Set by you in Play Console |
| Churn, Retention | Play Console, and Supabase funnel query 4 |
| AI cost | Supabase — the `ai_usage` queries |

**Two things must be done or this system stays empty:**

1. **Link Firebase to Google Ads** — without it there is no campaign-level
   attribution, so "which campaign brought users who stayed" cannot be
   answered.
2. **Get the analytics build onto Play production** — ad-acquired users
   install whatever is on production, and the build there has no analytics in
   it at all.

Both are tracked in `pending.md`.

## The spreadsheets

In `marketing/`, all importable into Google Sheets with formulas intact:

- `campaign_tracker.csv` — one row per month per country
- `campaign_tracker_EXAMPLE.csv` — the same, filled with three months of
  sample data
- `breakeven_calculator.csv` — change inputs, see if a campaign can pay for
  itself
- `country_comparison.csv` — every market side by side, with a verdict
- `marketing_terms.csv` — every term defined, with worked examples


---
---


---

## Action plan — dated

Written 8 September 2026.

### Phase 0 — Before any ads (9–14 Sep). Budget: $0

All of this must be done before a single ad runs, or the money buys nothing
measurable.

- Run the pending migrations: `medicine_as_needed`, `health_appointment_status`,
  `health_reminders`, `ai_usage_tracking`
- **Get the analytics build onto the Play production track.** Longest lead
  time — Play review takes days. Start this first.
- Link Firebase to Google Ads
- Mark conversion events in GA4: `profile_created`, `food_logged`,
  `subscription_started`
- Make one real purchase from a license-tester account and confirm
  `subscription_started` fires and a row appears in `subscription_memberships`

### Phase 1 — Organic baseline (15–28 Sep). Budget: $0

App live, no ads. The point is to find out whether the app works at all before
paying to send people to it. Get 30–50 real users any way you can.

**Check on 28 Sep:** Supabase funnel queries 1, 3 and 4; Firebase
`food_logged` and `screen_view`.

**Decision gate: if Day-7 retention is below 20%, do not advertise.** Ads
cannot fix an app people do not come back to; they only spend money faster.

### Phase 2 — Small test (29 Sep – 12 Oct). Budget: $150

Only if Phase 1 passed. US and UK only, about $10 a day, optimising for
`profile_created` (higher volume, so the algorithm can actually learn).

The goal is not profit. It is to measure two numbers: real CPI and real
conversion.

**Check on 5 Oct:** spend, installs, CPI from Google Ads; signups and
`food_logged` from Firebase. CPI will look bad in week one — that is the
algorithm learning. Do not stop early.

**Check on 12 Oct:** a full row in the campaign tracker, subscribers from Play
Console, retention from Supabase.

### Phase 3 — Decide (13 Oct). Budget: $0

One comparison: **CAC against LTV.**

| Result | Action |
|---|---|
| CAC below $50 | Scale to $300–500/month |
| CAC $50–100 | Pause, improve conversion, retest |
| CAC above $100 | Stop. The problem is price or product, not ads |

If nobody subscribes at all, the problem is the paywall or the app. More ad
spend will not change that.

### Phase 4 — Scale (from 15 Oct). Budget: $500/month

Only if CAC came in below LTV. Fill the tracker monthly, and watch the
`ai_usage` queries for cost creeping up.

---

## Which countries to target

**Start: United States, United Kingdom, Canada, Australia.**

English-speaking, high willingness to pay, and Play billing works smoothly.
These are the only markets where $9.99 is a normal price for a health app, so
they are the only ones where the LTV can cover a Western CPI.

**Add once something is working: UAE, Saudi Arabia, Qatar.**

Strong purchasing power, large South Asian expatriate populations who may
respond to a family health app, and materially cheaper CPI than the US. Worth
testing second, not first — one variable at a time.

**Do not advertise in: Pakistan, India, Indonesia, Egypt** — at least not yet.
Installs are cheap there, but revenue per subscriber is far lower, and the
country comparison sheet shows they still lose money. Keep them open for
organic growth, price them locally, but do not spend ad budget there.

**Start narrow.** One or two countries, not ten. A $150 budget spread across
ten countries gives ten meaningless samples instead of one usable answer.
US and UK first; everything else after they have taught you your real numbers.


---
---


---

## The four products

Play carries four subscription products: an offer pair that is sold while a
promotion is running, and a full-price pair shown crossed out beside it.

| Product ID | Plan | Price | What the user sees |
|---|---|---|---|
| `imh_monthly_offer` | Monthly (selling now) | $9.99 | ~~$14.99~~ **$9.99** /month |
| `imh_annual_offer` | Annual (selling now) | $49.99 | ~~$79.99~~ **$49.99** /year |
| `imh_monthly_original` | Monthly (full price) | $14.99 | $14.99 /month |
| `imh_annual_original` | Annual (full price) | $79.99 | $79.99 /year |

What those numbers actually mean:

| | Monthly $9.99 | Annual $49.99 |
|---|---|---|
| After the 15% store cut | $8.49 | $42.49 |
| Per month | $9.99 | **$4.17** |
| **Per person per month** (4 profiles) | $2.50 | **$1.04** |
| When the money arrives | monthly | **day one, in full** |

**$1.04 per person per month** is the number worth putting on the store
listing. At that price it does not read as expensive.

The discount is consistent across both pairs — 58% on the offer pair, 56% on
the full-price pair — so it does not look invented.

**Why $14.99 and not $18 as the crossed-out price.** At $18 the discount
becomes 50%, which is a large claim for an app with no price history, and Play
takes a dim view of permanent "discounts". A 33% reduction is believable and
still leaves room to raise the list price later if it is ever justified.

**The annual plan is worth roughly five monthly subscribers, immediately.**
That is the single most important fact for ad-funded growth, and the reason
the annual plan should be the prominent one.

## Paywall positioning

The paywall previously opened with "Upgrade for more AI credits and up to 4
family profiles", and the only description of what the app does was a credits
table below the plan cards.

Credits are an internal unit. They mean nothing to someone deciding whether to
pay. The paywall now opens with:

> **One app for the whole family**
> Meals, medicines, vitals, doctor visits and reports — all in one place, for
> up to 4 people on a single subscription.

and lists what is included **above** the prices, not below them: meals and AI
nutrition insights, medicines and reminders, vitals and doctor visits and
records, meal plans with a weekly AI review, steps and water and mood, a
shareable health report, and up to 4 profiles.

Naming medicines, vitals and doctor visits is what separates this from the
calorie counters it will be compared against. That distinction, not the price,
is what justifies $9.99 to someone who has heard of Cal AI.


---
---

# حصہ ۲ — ROMAN URDU

## Teen lafz, asaan zubaan mein

**CPI — Cost Per Install**
Aap Google ko kitne paise dete hain ek banday ke app install karne par. $100
kharch karein, 50 log install karein, to CPI = $2.

**Conversion rate**
100 log app install karte hain — un mein se kitne paise dene wale customer
bante hain. Aksar apps mein ye 1 se 5 log hote hain, yani 1–5%.

**LTV — Lifetime Value**
Ek paying customer aap ko jane se pehle kul kitne paise deta hai. Agar wo
$2.54 mahina deta hai aur 6 mahine baad chhor deta hai, to us ki LTV =
$2.54 × 6 = $15.24.

---

## App chalane ki asal lagat

Qwen ki qeemat **$0.03 per million input tokens** aur **$0.13 per million
output tokens** hai. Asal calls naap kar (औsatan ~1,500 input + 3,000 output
tokens), ek AI call takreeban **$0.00044** ki parti hai.

| | Credits/mahina | Takreeban calls | AI lagat/mahina |
|---|---|---|---|
| Free user | 30 | ~18 | **$0.008** |
| Monthly subscriber | 600 | ~350 | **$0.15** |
| Yearly subscriber | 800 | ~470 | **$0.21** |

**Ek free user aap ko mahine mein ek cent se bhi kam parta hai.** AI ka kharch
masla nahi hai, aur qeemat ka faisla us ki buniyad par nahi hona chahiye.

---

## Maujooda qeematein

| Plan | Qeemat | Credits/mahina |
|---|---|---|
| Free | PKR 0 | 30 |
| Monthly | PKR 299 / $2.99 | 600 |
| Yearly | PKR 2,999 / $24.99 | 800 |

Yaad rahe ke **PKR 299 aur $2.99 ek jaise nahi hain.** 299 rupay takreeban
$1.07 hain, to Pakistani subscriber se Google ke 15% ke baad aap ko ~$0.91
milte hain, jabke US subscriber se $2.54.

---

## Aap ke $500 ka safar, qadam ba qadam

Farz karein $500 ki ad US mein chalti hai, aur ek install $3 ka parta hai.

**Qadam 1 — Kitne log aayenge?**
$500 ÷ $3 = **166 log** app install karenge.

**Qadam 2 — Un mein se kitne paise denge?**
2% conversion par: 166 × 2% = **sirf 3 log** subscribe karenge.
Baaqi 163 log muft istemal karte rahenge ya chhor denge.

**Qadam 3 — Un 3 se kitne paise aayenge?**
Har ek $2.99 mahina deta hai. Google 15% le leta hai, to aap ko milte hain
**$2.54**. Agar teenon 6 mahine tikay: 3 × $2.54 × 6 = **$45.72**.

**Qadam 4 — Hisab**

- Kharch: **$500**
- Aamdani: **$45.72**
- **Nuqsan: $454**

Aur ye $45.72 bhi 6 mahine mein thori thori kar ke aayegi, ek sath nahi.

---

## Masla kahan hai

Aap ne $500 de kar 166 log kharide, magar un mein se sirf 3 ne paise diye.
Yani asal mein har paying customer par:

$500 ÷ 3 = **$166 kharch hue**

Aur wo customer aap ko 6 mahine mein takreeban **$15** dega.

**$166 kharch kar ke $15 kamana — yahi masla hai.** Na AI ka kharch, na server
ka.

---

## Break-even, mulk ke hisab se

| | Pakistan (PKR 299) | US/UK ($2.99) |
|---|---|---|
| Net per subscriber/mahina | $0.91 | $2.54 |
| 6 mahine ki LTV | $5.46 | $15.24 |
| $500 wapas karne ko subscribers | 92 | 33 |
| 2% conversion par installs chahiye | 4,600 | 1,650 |
| Yani zyada se zyada CPI | **$0.11** | **$0.30** |

Health aur fitness apps ka aam CPI **US/UK mein $2–$5** hai, aur **Pakistan
mein takreeban $0.15–$0.40**.

Yani hadd $0.30 hai aur bazaar ka bhao $3. Yehi farq wajah hai ke maujooda
qeemat par US/UK ki ads nuqsan deti hain. Pakistan mein CPI kam hai magar
aamdani bhi kam, to wahan bhi hisab tang hai.

**Masla mulk nahi, qeemat hai.**

---

## Nateeja kaunsi cheez badal sakti hai

Sirf teen cheezein, aur un mein se ek hi poori tarah aap ke qabu mein hai.

**1. Install sasta ho.** $0.30 CPI par $500 mein 1,666 installs aayenge, 33
subscribe karenge, aur $500 wapas aa jayega. Magar US mein $0.30 takreeban
namumkin hai.

**2. Zyada log subscribe karein.** 2% ke bajaye 10% par 166 mein se 16
subscribe karenge = $243. Behtar, magar phir bhi $500 se kam — aur 10%
conversion bohot mushkil hai.

**3. Har customer zyada paise de.** Yehi aap ke qabu mein hai.

| Monthly qeemat | Net | 6-mahina LTV | Break-even CPI (2%) |
|---|---|---|---|
| $2.99 (abhi) | $2.54 | $15.24 | **$0.30** |
| $5.99 | $5.09 | $30.54 | **$0.61** |
| $9.99 | $8.49 | $50.94 | **$1.02** |

Yearly is se bhi behtar hai, kyunke paisa foran milta hai, 6 mahine mein nahi:

| Yearly qeemat | Net (foran) | Break-even CPI (2%) |
|---|---|---|
| $24.99 (abhi) | $21.24 | **$0.42** |
| $49.99 | $42.49 | **$0.85** |

Muqable ke liye: US mein health apps aam tor par $9.99/mahina ya $30–50/saal
par bikti hain. $2.99 par app sasti nahi lagti — **ghair sanjeeda** lagti hai,
aur sath hi LTV itni neeche rakh deti hai ke koi bhi paid acquisition kaam
nahi kar sakti.

---

## Mashwara

**$500 ek sath na lagayen.** Pehle **$100–150** lagayein, sirf do numbers
naapne ke liye:

1. Ek install asal mein kitne ka parta hai
2. 100 installs mein se kitne subscribe karte hain

Upar ke dono numbers mere andaze hain, aap ka data nahi. Ab aap ke paas dono
naapne ka zariya mojood hai — Google Ads CPI batayega, aur
`subscription_started` aur `profile_created` events conversion.

**Ads barhane se pehle qeemat par sanjeedgi se ghaur karein.** $2.99/mahina
par US mein ad chalana takreeban yaqeeni nuqsan hai, chahe app kitni hi achi
ho.

**Yearly plan ko namayan karein.** Abhi offer modal dono ko barabar dikhata
hai. Ad-driven growth mein foran milne wala paisa hi sab kuch hai.

**Free tier barhana mehfooz hai.** 30 credits aap ko ek cent se kam ke parte
hain. Agar zyada dene se conversion behtar hoti hai to ye sasta tajurba hai.
Abhi aap us cheez mein kanjoosi kar rahe hain jo aap ko kuch nahi parti,
jabke asal lagat **acquisition** hai.

---

## Is tajziye ki hudood — imandari se

CPI aur conversion ke numbers industry ki aam range hain, aap ki app ki
paimaish nahi. Mumkin hai aap ki targeting औsat se behtar nikle. Magar US mein
$0.30 CPI us range ke qareeb bhi nahi — isi liye pehle chhota test.

Exchange rate takreeban 280 PKR fi dollar farz kiya gaya hai; agar badal gaya
ho to durust kar lein.

---

## Har number kahan se milega

Char jagahon se — har ek wo cheez deti hai jo baaqi nahi de sakteen.

**Google Ads** — ad spend, installs, CPI, aur ye ke kaunsa mulk / campaign /
creative behtar chala. Ad ka asal kharch sirf yahan milta hai.

**Play Console** — installs, uninstalls, aur sab se ahem **subscriptions**:
kitne active hain, kitne cancel kar rahe hain (churn), aur store cut ke baad
asal revenue. Subscription data ke liye ye Firebase se **behtar** hai, kyunke
ye Google ka apna record hai; `subscription_started` sirf tab chalta hai jab
app us lamhe theek report kare. Install retention bhi yahin milti hai.

**Firebase Analytics** — funnel ke darmiyani qadam, jo aur kahin nahi milte:
`login_completed` (signups), `food_logged` (activated), `paywall_viewed`,
`out_of_credits`, `screen_view`. Explore → Funnel exploration qadam ba qadam
girawat dikhati hai; Path exploration batati hai ke jane se pehle log kya kar
rahe thay. Google Ads aur Play Console batate hain ke **kitne** gire — ye
batata hai ke **kahan** gire.

**Supabase** (`supabase/user_funnel_queries.sql`) — asal istemal: activation
funnel, har user ka `days_active`, cohort retention, kaunse features koi
istemal karta bhi hai, aur AI cost ki queries.

| Tracker ka column | Kahan se |
|---|---|
| Ad spend, Installs, CPI | Google Ads |
| Signups | Firebase — `login_completed` |
| Activated | Firebase — `food_logged`, ya Supabase funnel query |
| Monthly / Yearly subs | Play Console (behtar), ya Firebase |
| Prices, Store cut | Aap khud (Play Console mein) |
| Churn, Retention | Play Console, aur Supabase funnel query 4 |
| AI cost | Supabase — `ai_usage` queries |

**Do cheezein zaroori hain, warna ye nizam khali rahega:**

1. **Firebase ko Google Ads se link karein** — us ke baghair ye jawab nahi
   milega ke *kaunsi campaign* se aane wale log tikay.
2. **Analytics wali build Play production par pohanchayein** — ad se aane wale
   log wohi install karte hain jo production par hai, aur us mein analytics
   hai hi nahi.

Dono `pending.md` mein darj hain.

## Sheets

`marketing/` mein, sab Google Sheets mein seedha import ho jati hain:

- `campaign_tracker.csv` — har mahine aur har mulk ki ek row
- `campaign_tracker_EXAMPLE.csv` — wohi sheet, teen mahine ke farzi data ke sath
- `breakeven_calculator.csv` — inputs badlein, foran nateeja
- `country_comparison.csv` — har mulk saath saath, faisle ke sath
- `marketing_terms.csv` — har istilah, misalon ke sath

---

## Action plan — tareekhon ke sath

8 September 2026 ko likha gaya.

### Marhala 0 — Ads se pehle (9–14 Sep). Kharch: $0

Ye sab ek bhi ad chalne se pehle hona lazmi hai, warna paisa lagega aur naapne
ko kuch nahi hoga.

- Baaqi migrations chalayein: `medicine_as_needed`,
  `health_appointment_status`, `health_reminders`, `ai_usage_tracking`
- **Analytics wali build Play production par bhejein.** Sab se lamba kaam —
  Play ke review mein din lagte hain. Ye pehle shuru karein.
- Firebase ko Google Ads se link karein
- GA4 mein conversion events mark karein: `profile_created`, `food_logged`,
  `subscription_started`
- Ek asal kharidari license-tester account se karein, aur tasdeeq karein ke
  `subscription_started` chalta hai aur `subscription_memberships` mein row
  banti hai

### Marhala 1 — Organic baseline (15–28 Sep). Kharch: $0

App live, magar koi ad nahi. Maqsad ye janna hai ke app khud kaam karti hai ya
nahi — us se pehle ke us par paisa lagaya jaye. Kisi bhi tareeqe se 30–50 asal
users laayein.

**28 Sep ko dekhein:** Supabase funnel queries 1, 3 aur 4; Firebase mein
`food_logged` aur `screen_view`.

**Faisla: agar Day-7 retention 20% se kam ho, ads bilkul na chalayein.** Jis
app par log wapas nahi aate, use ad theek nahi kar sakti — sirf paisa tezi se
jalati hai.

### Marhala 2 — Chhota test (29 Sep – 12 Oct). Kharch: $150

Sirf agar Marhala 1 theek nikla. Sirf USA aur UK, takreeban $10 rozana,
optimization `profile_created` par (volume zyada, to algorithm seekh sake).

Maqsad paisa kamana nahi. Do numbers naapna hai: asal CPI aur asal conversion.

**5 Oct ko dekhein:** Google Ads se spend, installs, CPI; Firebase se signups
aur `food_logged`. Pehle hafte CPI mehnga lagega — wo algorithm ka seekhna
hai. Ghabra kar band na karein.

**12 Oct ko dekhein:** campaign tracker ki poori row, Play Console se
subscribers, Supabase se retention.

### Marhala 3 — Faisla (13 Oct). Kharch: $0

Ek hi muqabla: **CAC banaam LTV.**

| Nateeja | Kya karein |
|---|---|
| CAC $50 se kam | $300–500 mahina tak barhayein |
| CAC $50–100 | Rukein, conversion behtar karein, dobara test |
| CAC $100 se zyada | Band karein. Masla qeemat ya app ka hai, ad ka nahi |

Agar koi bhi subscribe na kare, to masla paywall ya app ka hai. Aur paisa
lagane se wo nahi badlega.

### Marhala 4 — Barhana (15 Oct se). Kharch: $500/mahina

Sirf agar CAC, LTV se kam nikla. Har mahine tracker bharein, aur `ai_usage`
queries dekhte rahein ke kharch chupke se barh to nahi raha.

---

## Kaunse mulk target karein

**Shuru mein: United States, United Kingdom, Canada, Australia.**

English bolne wale, paisa dene ki achi salahiyat, aur Play billing bilkul theek
chalti hai. Sirf yahi wo bazaar hain jahan ek health app ke liye $9.99 aam
qeemat hai — yani sirf yahin LTV itni ban sakti hai ke maghribi CPI ka bojh
utha sake.

**Kuch chalne ke baad: UAE, Saudi Arabia, Qatar.**

Achi purchasing power, bari South Asian aabadi jo family health app se juri
mehsoos kar sakti hai, aur US se kaafi sasta CPI. Ye doosre number par test
karein, pehle nahi — ek waqt mein ek cheez badlein.

**Ads yahan na chalayein: Pakistan, India, Indonesia, Egypt** — kam az kam abhi
nahi. Wahan install sasta hai, magar fi subscriber aamdani bohot kam hai, aur
country comparison sheet dikhati hai ke phir bhi nuqsan hota hai. Inhein
organic growth ke liye khula rakhein, qeemat maqami rakhein, magar ad ka paisa
yahan na lagayein.

**Shuru mein daira tang rakhein.** Ek ya do mulk, das nahi. $150 das mulkon
mein baant dein to das be-maani namoone milte hain, ek kaam ka jawab nahi.
Pehle US aur UK; baaqi sab tab, jab ye aap ko aap ke asal numbers sikha den.

---

## Char products

Play par char subscription products hain: ek offer wala jorra jo abhi bikta
hai, aur ek full-price wala jorra jo us ke saath kata hua dikhaya jata hai.

| Product ID | Plan | Qeemat | User kya dekhega |
|---|---|---|---|
| `imh_monthly_offer` | Monthly (abhi biknay wala) | $9.99 | ~~$14.99~~ **$9.99** /month |
| `imh_annual_offer` | Annual (abhi biknay wala) | $49.99 | ~~$79.99~~ **$49.99** /year |
| `imh_monthly_original` | Monthly (full price) | $14.99 | $14.99 /month |
| `imh_annual_original` | Annual (full price) | $79.99 | $79.99 /year |

Ye numbers asal mein kya banate hain:

| | Monthly $9.99 | Annual $49.99 |
|---|---|---|
| 15% store cut ke baad | $8.49 | $42.49 |
| Mahine ke hisab se | $9.99 | **$4.17** |
| **Fi banda, fi mahina** (4 profiles) | $2.50 | **$1.04** |
| Paisa kab milta hai | har mahine | **pehle din, poora** |

**Fi banda $1.04 mahina** — yehi wo number hai jo store listing par likhna
chahiye. Us qeemat par ye mehnga nahi lagta.

Discount dono jorron mein barabar hai — offer par 58%, full price par 56% — to
banaya hua nahi lagta.

**$18 ke bajaye $14.99 kyun.** $18 par discount 50% ban jata hai, jo aise app
ke liye bara daawa hai jis ki koi purani qeemat hi nahi — aur Play daimi
"discount" par sakhti karta hai. 33% qabil-e-yaqeen hai, aur baad mein list
price barhane ki gunjaish bhi chhorta hai.

**Ek annual subscriber takreeban paanch monthly subscribers ke barabar hai,
aur wo bhi foran.** Ad se chalne wali growth mein yehi sab se ahem baat hai,
aur isi liye annual plan ko namayan hona chahiye.

## Paywall ki peshkash

Paywall pehle is jumle se shuru hota tha: "Upgrade for more AI credits and up
to 4 family profiles" — aur app kya karti hai, ye batane wali waahid cheez plan
cards ke neeche credits ka table thi.

Credits hamari apni ijaad ki hui unit hain. Jo banda ye faisla kar raha ho ke
paise dun ya nahi, us ke liye un ka koi matlab nahi. Ab paywall yun shuru hota
hai:

> **One app for the whole family**
> Meals, medicines, vitals, doctor visits and reports — all in one place, for
> up to 4 people on a single subscription.

Aur jo kuch shamil hai wo **qeemat se upar** likha hai, neeche nahi: meals aur
AI nutrition insights, dawaiyan aur reminders, vitals aur doctor visits aur
records, meal plans hafte ke AI review ke sath, steps aur water aur mood, doctor
ko dikhaya jane wala health report, aur 4 profiles tak.

**Medicines, vitals aur doctor visits ka naam saaf likhna** wo cheez hai jo is
app ko un calorie counters se alag karti hai jin se us ka muqabla hoga. Yehi
farq $9.99 ko jaiz banata hai — qeemat khud nahi — us shakhs ke liye jis ne Cal
AI ka naam suna hua ho.

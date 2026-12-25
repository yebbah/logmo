# logmo: Change log by build

Each push to `main` gets a new build number (`CURRENT_PROJECT_VERSION` in `project.yml`); the version (`MARKETING_VERSION`) stays 1.0.0 until a release is named. The build shows in Settings → About as "Version 1.0.0 (36)". The PRD version each build was made to is given next to it.

## Build 36 (version 1.0.0), PRD v21.31, 25 December 2026

**Documentation and checks** (no change to what the app does)
- The PRD's requirements now describe everything the app does: two-decimal weight, Track weight, Count runs as workouts, View the week and Day by day, the weekly review's notes, Ask an AI about this week and its preview, and Simulate the week. Before, five of these existed only as rows in the decision log.
- PRD housekeeping: the version at the top is current, requirements and decisions are in order.
- The user guide now says a weigh-in is not required in a campaign with Track weight off.
- New tests fail if the PRD, the change log, `project.yml` and the guides name different versions or builds.
- The Dashboard's Body composition chart now has a dot for each weigh-in, grey like the weigh-ins chart, red on period days and yellow on sick days (while those are tracked). The Streaks chart has no dots.
- PRD v21.31 (decisions D194, D196).

## Build 35 (version 1.0.0), PRD v21.30, 25 December 2026

**Added**
- **Body composition chart on the Dashboard.** The Body composition card now has a chart of your weight, lean mass and fat mass, each as the change since its first reading in the period, so you can see whether a cut is fat or muscle. Lean mass stands in for muscle (Apple Health has no muscle mass); fat mass is body fat % times your weight.
- **Lean and fat mass on Streaks.** The Overall weight journey has a **Show lean and fat mass** switch (off by default) that adds the same lines. The switch is in the backup.
- **Simulate the week starts from what you logged.** Days of that week before today are pre-filled with their logged calories and steps; today, later days and unlogged days start from the week's goals.
- PRD v21.30 (decisions D194, D195).

## Build 34 (version 1.0.0), PRD v21.29, 21 December 2026

**Added**
- **iCloud Drive backup.** Settings → iCloud Drive backup: choose a folder in Files (in iCloud Drive) once, then **Back up now**, or switch on **Back up automatically** to save `logmo-backup.json` there about once a day when you leave the app. The last backup time and any problem show in the section. Restore with **Restore from a backup** and pick the file.

**Fixed**
- The Ask an AI choices (tone, weeks, what to include) are now in the full backup.
- A garbled sentence at the bottom of the weekly review now reads properly.
- PRD v21.29 (decision D193); the PRD's front matter version is current again.

## Build 33 (version 1.0.0), PRD v21.28, 21 December 2026

**Changed**
- **A readable preview for "Ask an AI about this week".** **Preview** now opens a full-screen page instead of a block of raw text: sections with headings, lists in cards, and the tables laid out with rows you can read and scroll sideways. **Copy** and **Share** are at the top of it. What gets pasted is unchanged. The campaign line no longer says "Cut (Cut)".

## Build 32 (version 1.0.0), PRD v21.28, 21 December 2026

**New**
- **Ask an AI about this week.** A new card at the bottom of the weekly review turns your week (or this week plus the three before it) into plain text, with a short instruction on top, ready to paste into Claude, ChatGPT or any assistant. Tap **Copy** or **Share**, or open **Preview** to read exactly what will be pasted. It holds your campaign and goals, the weeks side by side, weekly check-in averages, every day (food, steps, water, weight, workouts, check-ins, and why a day missed), measurements, and your notes. Pick a style (Coach, Blunt, Supportive or Numbers only). Sleep hours, resting heart rate and HRV, your notes and daily remarks, and period days can each be left out; period days are off unless you switch them on. logmo sends nothing itself.

**Documentation**
- PRD v21.28 (decision D192).

## Build 31 (version 1.0.0), PRD v21.27, 14 December 2026

**New**
- **Track weight, per campaign.** A new **Track weight** switch (on by default) when you make a campaign and in **Edit campaign** while it runs or before it starts (locked once it has ended). Switch it off for a campaign where weight isn't the point: a weigh-in is then not required for a day to comply, is not a daily goal, and is not asked for in Still to log or the daily reminder. Weight you do enter still shows in your charts. The starting weight, the target, the trend and the weekly suggestion work as before.

**Documentation**
- PRD v21.27 (decision D191).

## Build 30 (version 1.0.0), PRD v21.26, 13 December 2026

**New**
- **Weight on the Steps and calories chart.** The Dashboard card (now **Steps, calories and weight**) draws your weight trend as a line and your weigh-ins as dots over the bars, so you can see how weight moves with steps and calories. A **Show weight** switch turns it off, and a new tile shows how far the trend moved in the past 7 days. The weight has its own scale (the card says the range it covers), so read how it moves against the bars, not how high it sits. It is in the full-screen view too.

**Documentation**
- PRD v21.26 (decision D190).

## Build 29 (version 1.0.0), PRD v21.25, 7 December 2026

**New**
- **Open any past week in the Weekly plan.** Past weeks are still locked, but each has a **View the week** button that opens its weekly review, read-only for the goals, the way the campaign history does.
- **Day by day.** The weekly review now lists each day of the week with a tick or a cross and, for a cross, why: nothing logged, a required tracker not fully logged, a daily goal missed (weigh-in, protein, steps, water), or the week's calorie, steps or workout goal missed. The week's own goals (calories, steps as a weekly average, workout days) are shown as their own line under the days.

**Changed**
- **A day is judged on its own.** A missed weekly goal (calories, steps average or workout days) no longer turns every day of that week red. The day strip, the compliance share and the "n of 7 days" count use only what you require logged and the daily goals; the weekly goals count at week level only.

**Documentation**
- PRD v21.25 (decision D189).

## Build 28 (version 1.0.0), PRD v21.24, 6 December 2026

**New**
- **Count runs as workouts, per campaign.** A new switch in a campaign's settings (when you make it, in **Edit campaign** while it runs, and in an upcoming campaign's **Edit campaign**; not once it has ended). When it is on, runs Apple Health recorded (indoors or out) are treated like a strength workout: the Log screen offers to rate that day ("Health recorded a run"), and the weekly review adds the running minutes to Training. Leave it off for a lifting-only campaign. It changes no goal and no streak. It is off for every existing campaign.

**Documentation**
- PRD v21.24 (decision D188).

## Build 27 (version 1.0.0), PRD v21.23, 5 December 2026

**Changed**
- **Simulate the week has its own section.** It moved out from under Calories into **Plan the week**, below Calories and Steps, because it uses both.

## Build 26 (version 1.0.0), PRD v21.23, 5 December 2026

**New**
- **Simulate the week.** When you set a week's goals there is now a **Plan the week** section, below Calories and Steps, with **Simulate the week**. Type calories and steps for each day (for example more calories on the day you'll walk a lot) and it shows the week's average calories and steps, what you're estimated to burn, the week's balance and the weight change a week, and whether that suits a cut, a bulk or maintenance. **Use these averages** puts the averages into the calories goal and the steps goal. Nothing is saved until you use them. It needs a maintenance estimate (from about four weeks of logs, or your details in Settings).

**Documentation**
- PRD v21.23 (decision D187).

## Build 25 (version 1.0.0), PRD v21.22, 4 December 2026

**Changed**
- **Typing in the weekly review is quicker.** The two note boxes used to save after every character, and each save made the whole review work out its figures again. They now keep what you type to themselves and save about a second after you stop, when you switch week, when you close the review and when you leave the app.

**Documentation**
- PRD v21.22 (decision D186).

## Build 24 (version 1.0.0), PRD v21.21, 2 December 2026

**Changed**
- **The Log tab's weight shows two decimal places** (for example 82.35 kg or 181.55 lb). A weight you didn't change is no longer marked as typed by hand.

**Documentation**
- PRD v21.21 (decision D185).

## Build 23 (version 1.0.0), PRD v21.20, 1 December 2026

**Changed**
- **One Edit campaign button.** A running campaign's card had separate buttons for Rename, Target, Start weight and Measurements and photos. They are now one **Edit campaign** button that opens a single sheet with the name, starting weight, target weight and the measurement and photo frequency. An upcoming campaign's **Edit campaign** also holds its start date and length. What's left on the card: Edit campaign, Weekly plan, Extend and End campaign.

**Documentation**
- PRD v21.20 (decision D184).

## Build 22 (version 1.0.0), PRD v21.19, 1 December 2026

**Changed**
- **The icon no longer has a white background.** The app icon, the launch logo and the logo on the landing and About screens are now the ring and wave on a navy-to-blue gradient (no wordmark on the icon).

**Documentation**
- PRD v21.19 (decision D183).

## Build 21 (version 1.0.0), PRD v21.18, 1 December 2026

**New**
- **Hips** are now a measurement site (at the widest point), beside the waist ones, in the chart and table and in the CSV (`measure_hips_cm`).
- **Change how often measurements and progress photos are asked for** on a running campaign (a new **Measurements and photos** button on its card) or an upcoming one. What you've already measured stays; what is due follows the new setting.
- **Another new logo,** from the artwork you supplied: the same icon, launch and in-app logo, regenerated from it.

**Changed**
- **The Log screen is quicker while you type.** It used to work out the goals, the measurement history and more for every keystroke, and saved (and replanned reminders) after every half-second pause. It now works those out only when the data or the day changes, saves after a pause of a second and a half (and always when you leave the tab or the app), and replans reminders at most every 20 seconds.

**Documentation**
- PRD v21.18 (decisions D179 to D182).

## Build 20 (version 1.0.0), PRD v21.17, 30 November 2026

**New**
- **A new logo.** The app icon, the launch screen, the landing screen and Settings → About now use the new mark: a ring around a wave with three readings, with the "logmo" wordmark on the icon. The source artwork is kept in the repository (`assets/brand/`) and the assets are generated from it.

**Fixed**
- **Days left follows the campaign shown.** The top line of the Dashboard (week, dates, days left) used the campaign running today whatever **Showing** was set to. It now follows the campaign shown: a finished campaign says when it ended, an upcoming one when it starts, and Overall shows just this week.

**Documentation**
- PRD v21.17 (decisions D177 and D178).

## Build 19 (version 1.0.0), PRD v21.16, 30 November 2026

**Changed**
- **A priority stays inside its campaign.** It no longer carries from one campaign into the next (build 17 did). On a campaign's last week the review no longer asks "What matters most next week?", because there is no next week in the campaign, and the Goals card shows no next-week priority. The carry-over to this week and next within the campaign (build 18) stays.

**Documentation**
- PRD v21.16 (decision D175 reworded).

## Build 18 (version 1.0.0), PRD v21.15, 30 November 2026

**Changed**
- **The carried-over priority stops after next week.** When nothing is written for a week, the previous week's priority is carried over only to this week and the next one. Weeks further ahead in the Weekly plan stay empty until you set them (build 17 carried it to every later week).

**Documentation**
- PRD v21.15 (decision D175 reworded).

## Build 17 (version 1.0.0), PRD v21.14, 30 November 2026

**Changed**
- **A week's priority carries over.** What you write under "What matters most next week?" is now the next week's priority even when the next week belongs to the next campaign (before, it was tied to the campaign of the review, so a new campaign's first week showed nothing). If nothing is written for a week, the earlier priority is carried over and marked "carried over"; change it in Edit goals → Set a week. The Weekly plan's week cards show it.
- **The Dashboard always opens on the current campaign.** Opening the app, or bringing it forward, resets Showing to Current, so a campaign you looked at earlier no longer stays selected.

**Documentation**
- PRD v21.14 (decisions D175 and D176).

## Build 16 (version 1.0.0), PRD v21.13, 30 November 2026

**New**
- **A place to write the week's priority when you edit a week.** Edit goals → Set a week now starts with a **Priority for this week** box, saved with the week's goals. It is the same priority as the review's "What matters most next week?" box.
- **A Weekly review button on the Goals card.** A proper button on the Goals card, instead of a small link. After a campaign's last day, the card stays for two weeks with its summary and a **Review its last week** button.
- **Daily goals day by day.** The Goals card shows a mark for each day of the week for the daily goals (weigh-in, protein, steps, water), and a finished campaign shows its last seven days, so you can see which days counted behind a figure like "2 of 7".

**Fixed**
- **Today wasn't labelled on the weigh-in chart.** The chart's last mark now says "Today" (or the date), with room after it so today's point isn't on the edge.

**Documentation**
- PRD v21.13 (decisions D173 and D174).

## Build 15 (version 1.0.0), PRD v21.12, 30 November 2026

**Fixed**
- **Today's entries missing from the Dashboard.** If the app stayed open past midnight with the Log screen left on the previous day, what you logged afterwards was filed under yesterday, so today's weigh-in (and steps, water and the rest) never reached the charts. When the app comes forward on a new day, the Log now moves to today, the Dashboard and Streaks work out "today" again, and leaving the Log tab saves what you typed at once.

**Documentation**
- PRD v21.12 (decision D172).

## Build 14 (version 1.0.0), PRD v21.11, 30 November 2026

**New**
- **The week's priority is visible.** What you wrote under "What matters most next week?" is shown as the priority for the week that follows: on the Dashboard's Goals card (**Priority this week**, and **Priority for next week** once you've written it), at the top of the weekly review, and on each week in a campaign's detailed view and in the Weekly plan, beside your note on that week.

**Fixed**
- **The Goals card's links no longer squeeze.** With Edit goals, Weekly plan, Suggest and Review, the last two now wrap to a second row on a narrow phone instead of "Suggest" breaking into two lines.
- **Streaks tab: today no longer shows a red cross while it's open.** The "Daily goals, last 7 days" strip showed today as failed as soon as something was logged, while the Daily goals streak still counted to yesterday, which looked like a broken streak still being shown. Today is now hollow until its goals are met, and a streak that ends yesterday says "to yesterday; today is open".

**Documentation**
- PRD v21.11 (decisions D170 and D171).

## Build 13 (version 1.0.0), PRD v21.10, 30 November 2026

**New**
- **The steps goal can go up.** On a cut that is behind its pace, or wouldn't reach your target weight before the campaign ends, the weekly suggestion can raise your steps goal when calories can't come down any further (or hunger is high), or when you pick the faster pace. It adds 500 a day (1,000 at the faster pace), up to 15,000, only when you've been meeting your current goal and your check-ins, sleep and illness say recovery allows it. The Why says why, the pace tiles show each pace's steps, and held-back raises are listed under the safety limits. Apple Intelligence is given your remarks and priority and may keep the current steps goal (for example if you mention an injury or travel) but can't go past the raise. With the limits off, the raise is bigger and the ceiling is 25,000. Lifting days are still never raised automatically.

**Documentation**
- PRD v21.10 (FR-24 updated, decision D169).

## Build 12 (version 1.0.0), PRD v21.9, 30 November 2026

**New**
- **Limits are visible.** When a safety limit shaped the weekly suggestion (the calorie floor, the low-target rule, the cap on a week's change, lowering held back because of illness, strain or hunger, and the limits on the faster pace) the result lists it under **Where a safety limit applied**, for the pace you're looking at.
- **Ignore the safety limits.** Settings → Weekly suggestion has an explicit switch (off by default, with a confirmation). With it on, the suggestion can go past those limits; each place it does is marked in red, the result carries a warning banner, and Apple Intelligence is told the limits are off. Nothing is ever suggested below 800 kcal a day, and steps and lifting days still aren't raised automatically.

**Documentation**
- PRD v21.9 (FR-24 updated, decisions D167 and D168).

## Build 11 (version 1.0.0), PRD v21.8, 30 November 2026

**New**
- **"What matters most next week?"** The weekly review has a second box for your priority. The suggestion for next week reads it with your note on the week: both are in the Why, in what the assistant sees, and given to Apple Intelligence on your iPhone, which is asked to say in its note how its choice takes them into account, or why it can't. They guide the wording and which way to lean; they never move a goal past the safe limits.

**Fixed**
- **Your notes weren't visible in the suggestion.** The "What the assistant sees" list left them out (and its footer said "no notes"), and nothing on the result said whether they were used. The list now shows the priority, the note on the week and your day remarks, and the result has a **What you told logmo** section saying whether Apple Intelligence received them. A review written on "this week" on the Monday after now also reaches a plan assessed on last week, and its priority wins.

**Documentation**
- PRD v21.8 (FR-30 updated, decisions D165 and D166).

## Build 10 (version 1.0.0), PRD v21.7, 30 November 2026

**New**
- **A note on the week.** The weekly review has a "Your notes on the week" box (500 characters), saved as you type and editable later. The next week's suggestion reads it as context (it appears in the Why and goes to Apple Intelligence on your iPhone), and the campaign summary quotes it. It never changes a goal. It is in the backup.
- **Weekly reviews in the campaign history.** In a campaign's detailed view, each week that has begun has a **Weekly review** link (**Review so far** for the current week) and shows your note under it.
- **Campaign summary.** A Summary card in the campaign's detailed view: the result against the target weight, weekly goals met, daily compliance, the strongest and hardest weeks, the biggest weekly move, and **In your words** (your week notes and day remarks). The campaign's card in Look back shows the first sentence.

**Documentation**
- PRD v21.7 (FR-30, decisions D162 to D164).

## Build 9 (version 1.0.0), PRD v21.6, 29 November 2026

**Changed**
- **A target weight is required when you set up a cut or a bulk** (below your starting weight for a cut, above it for a bulk; still optional for maintenance). You can change it on an upcoming campaign's edit screen, and set or change it on a running campaign with the new **Target** button (or **Set target** for a campaign that has none).
- **The weekly suggestion and review use it more.** Besides the distance from the target, they now say whether your current weekly trend reaches it before the campaign ends ("in about 9 weeks, before the campaign ends", or "still about 2.1 kg away when it ends"), and the assistant is given the same facts. It is context only and never moves a goal.

**Documentation**
- PRD v21.6 (decision D161).

## Build 8 (version 1.0.0), PRD v21.5, 29 November 2026

**Changed**
- **Health notes sit under their metric.** In the Check-in, what Health recorded for sleep, and where stress and fatigue came from (with **Use Health's** when you changed one), now appear directly under each of those ratings instead of in a block above the list.

**Documentation**
- PRD v21.5 (decision D160).

## Build 7 (version 1.0.0), PRD v21.4, 29 November 2026

**New**
- **Stress and fatigue from Apple Health.** With "Resting heart rate and HRV" on, your Stress and Fatigue ratings are estimated from your HRV and resting heart rate against your own last four weeks (fatigue also counts last night's sleep) and filled in as Health values. If you change one, it stays yours: automatic updates won't replace it. Only **Use Health's** under that rating, or **Sync** on the Log screen, brings Health's estimate back. It needs about five days of readings first.

- **Remarks.** A note for each day at the bottom of the Log screen (280 characters). When steps, water, food or weight stand out from your usual, it asks "Anything worth noting?" and says why. Your remarks go, on your iPhone, to the weekly suggestion's and review's Apple Intelligence as context, appear in the suggestion's Why and the review's Worth knowing, and are in the backup and the CSV. They never change a goal.

**Changed**
- **Sleep is scored at any time of day.** The wait until 11:00 is gone.
- **The Log tab opens on today** every time you switch to it, even if you had been looking at an earlier day.

**Documentation**
- PRD v21.4 (FR-25 updated, FR-29 Remarks, decisions D154 to D159); user guide, release notes and production guide updated.

## Build 6 (version 1.0.0), PRD v21.2, 27 November 2026

**New**
- **Weekly review.** On the week's last day (Sunday) the Dashboard offers "Week 4 ends today" with **Review my week** and **Later**. Any other day, the live Goals card has a **Review** link and the Weekly plan screen a review button, showing the week so far; the sheet can also show last week. It compares the week with the one before: weight trend (and distance to your target), calories, protein days, steps, water, training (lifting days, performance rating, Apple Health strength minutes), how you felt, and measurements, each marked green, amber or blue, plus the seven biofeedback ratings with their change, a verdict (on track, mostly on track, needs attention, not enough logged) and a plain summary. With Apple Intelligence on, the summary is reworded on your iPhone from the calculated numbers. **Plan next week** opens the suggestion. Nothing is stored and no goal changes.

**Out of scope for now**
- Workout progression from other apps such as Hevy (its API needs Pro and an API key, and people use different apps).

**Documentation**
- PRD v21.2 (FR-28 Weekly review, decisions D150 to D153); user guide, release notes and production guide updated.

## Build 5 (version 1.0.0), PRD v21.1, 27 November 2026

**Changed**
- **Campaign setup:** the "Ask about progress photos" switch now sits apart from the frequency choice, below a divider with more space, so the two don't read as one control.

## Build 4 (version 1.0.0), PRD v21.1, 27 November 2026

**Changed**
- **Measurements are always taken at the start and the end.** With measurements on, one is due on the campaign's first day (the baseline) and one in its last week (the end state), whatever the cadence (Weekly, Biweekly or Monthly) in between.
- **Progress photos.** The campaign setting is now "Measurements and photos". Turn on "Ask about progress photos on those days" and the Log screen asks "Have you taken your progress photos?" on the same days; Still to log says Progress photos due until you answer yes. Only the yes is recorded (in the backup and the CSV's `progress_photos` column); the photos stay in your Photos app.
- **Still to log** no longer shows the colour legend.

**Documentation**
- PRD v21.1 (FR-27 updated, decisions D147 to D149); user guide, release notes and production guide updated.

## Build 3 (version 1.0.0), PRD v21.0, 27 November 2026

**New**
- **Body measurements.** Waist at the navel, 2 in below and 2 in above it, chest, thighs, calves and biceps, typed in cm. Each campaign sets how often (Off, Weekly, Biweekly, Monthly = every four weeks) at setup. On a due day the Log screen opens a Measurements section and Still to log shows "Measurements due"; any other day you can add one from "Add measurements". The Dashboard and a campaign's detailed view chart a line per site (as change from the first reading) with switches per line and a table of the latest reading and change. Included in the CSV export (`measure_<site>_cm`) and the full backup.
- **Two paces in the weekly suggestion.** A Conservative and an Aggressive option side by side, each with its calories and the weight change it points to. Settings → Weekly suggestion → Preferred pace decides which is selected first and which Apple Intelligence writes about. Aggressive is offered only with a maintenance estimate and reliable data, and not when illness, strained recovery or high hunger argue against it; it moves up to 250 kcal a day from the current goal inside the existing safety floor.
- **A plain-language Why** for every suggestion (progress for the campaign, distance to the target weight, whether you followed the plan, what the chosen pace means, what the measurements say, recovery), with the calculated numbers one tap away. Measurements inform the Why and the model's facts but never move a goal.

**Changed**
- **Still to log** has three colours for daily trackers: green (done, goal reached), amber (started, not complete or goal not reached yet), grey (nothing).
- **Dashboard order and content.** The campaign card under Showing is removed for running and finished campaigns (the week line and the days-left badge already say it) and the target weight, with the trend now and the distance from it, is in Recent performance. Estimated maintenance follows Recent performance. The Weekly rate of change is a bar graph (one bar per week, the current week paler, N/A gaps) straight after the weigh-ins chart.

**Documentation**
- PRD v21.0 (FR-27 Body measurements, decisions D141 to D146); user guide, release notes and production guide updated.

## Build 2 (version 1.0.0), PRD v20.9, 25 November 2026

**Changed**
- **One rate-of-change view.** The Dashboard keeps the Weekly rate of change table; the daily "Rate of change per week" bar chart is removed.
- **The weekly plan keeps each week's history.** Every week that has begun shows its weight trend at the end of the week and its change from the week before (kg and %, "N/A" when there is nothing earlier or the trend restarted, "so far" for the current week). This appears in the Weekly plan screen and in a campaign's detailed view.
- **Protein goal days moved.** The protein ring is gone from the Dashboard's weigh-ins card. Each plan week shows "Protein goal reached 4 of 6 days" instead (today is left out until the goal is reached).
- **Days-left badge** sits at the right end of the Dashboard's week line, so it adds no empty space above the title.
- **Maintenance card** shows the goal against maintenance as one line; the duplicated Goal and Eaten tiles are gone (the weekly table keeps them).

**Fixed**
- **Rate of change after a campaign starts or restarts the trend.** A change measured across a restart of the trend (a campaign's starting weight more than 0.3 kg from the old trend) is shown as "N/A" instead of a false jump, in the weekly table, the 7/14/21-day changes and the campaign look-back.
- **"Repeat for the weeks after"** now replaces weeks you had already set or confirmed (before, they were skipped without a word), and the editor says how many weeks it will replace.

**Documentation**
- PRD v20.2 to v20.9; user guide, release notes and production guide updated; this change log added.

## Build 1 (version 1.0.0), PRD up to v20.1, November 2026

The first build, installed on the owner's iPhone. It includes everything in the release notes up to PRD v20.1: logging, campaigns with weekly goals and the weekly plan, streaks, weight trend, Apple Health import (read only), Apple Intelligence weekly suggestions, estimated maintenance, reminders, backup and export, and explicit campaigns with a start and an end (no automatic or open-ended campaign).

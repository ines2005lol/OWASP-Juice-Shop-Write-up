# Meta Geo Stalking

- **Difficulty:** ⭐⭐
- **Category:** Sensitive Data Exposure
- **Date solved:** 2026-11-29

## The goal

Work out the answer to **John's security question** by looking at a photo he
uploaded to the **Photo Wall**, then use that answer to reset his password
through the **Forgot Password** page.

## Background

Photos carry hidden **EXIF metadata**: the camera model, the date, and often the
**GPS coordinates** where the picture was taken. If a site shows uploaded photos
without stripping that metadata, anyone can download the image and read exactly
where the photographer was. That's the "geo stalking" in the challenge name.

John's security question turns out to be about where he likes to hike, so a
hiking photo he posted is enough to answer it.

## What I did

### Step 1: Find John's photo on the Photo Wall

On the **Photo Wall** there's a hiking photo captioned *"I love going hiking
here... (© j0hNny)"*. The `j0hNny` tag points to **John**.

![Photo Wall hiking picture captioned by j0hNny](../screenshots/23-meta-geo-stalking/photo-wall-hiking.png)

### Step 2: Confirm John's email

I checked the **administration** page's Registered Users list and found John's
account: **`john@juice-sh.op`**.

![Admin Registered Users list with john@juice-sh.op](../screenshots/23-meta-geo-stalking/admin-users-john.png)

### Step 3: Read the photo's GPS metadata

I downloaded the hiking photo and inspected its **EXIF** data. It still contained
the GPS coordinates where it was taken:

```
GPS latitude:  36 deg 57' 31.38" N
GPS longitude: 84 deg 20' 53.58" W
```

![EXIF GPS latitude/longitude of the hiking photo](../screenshots/23-meta-geo-stalking/exif-gps-metadata.png)

### Step 4: Turn the coordinates into a place name

I pasted the coordinates into Google. They resolve to the **Daniel Boone
National Forest** in Kentucky, USA.

![Google resolving the coordinates to Daniel Boone National Forest](../screenshots/23-meta-geo-stalking/google-coordinates.png)

### Step 5: Reset John's password

I went to the **Forgot Password** page (`/#/forgot-password`), entered
`john@juice-sh.op`, and his security question appeared (his favourite place to
hike). I answered:

```
Daniel Boone National Forest
```

The answer was accepted, so I set a new password (`john123`) and took over his
account, which solved the challenge.

## Why it works

Two things combine:

1. **The app leaks EXIF metadata.** The uploaded photo is served with its GPS
   coordinates intact, so a private detail (where John was) is exposed to
   everyone.
2. **The security question is weak.** "Favourite place to hike" can be answered
   from public information, here, a photo John posted himself. Security
   questions are only as strong as how hard the answer is to find.

Together they let an attacker reset someone's password without ever knowing the
old one.

## What I learned

- Photos are not just pixels: EXIF metadata can reveal location, time and
  device. Always strip it before publishing user uploads.
- Security questions are a weak recovery method, because answers are often
  guessable or discoverable online.
- OSINT + metadata is a powerful combo: one innocent-looking holiday photo can
  hand over an account.

## Remediation

**Vulnerability:** sensitive location data exposed via image metadata, feeding a
weak security-question password reset. OWASP Top 10 **A07: Identification and
Authentication Failures** (and related to **A01 / Sensitive Data Exposure**).

How a developer should fix it:

1. **Strip EXIF metadata** from all uploaded images on the server before storing
   or serving them.
2. **Drop security questions** in favour of stronger recovery (email/SMS reset
   links, MFA).
3. **If security questions are kept**, don't let users choose questions whose
   answers are public or guessable, and treat the answer like a password
   (hashed, rate-limited).
4. **Rate-limit the reset flow** so answers can't be brute-forced.

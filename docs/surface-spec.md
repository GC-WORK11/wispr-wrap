# wispr wrap — honest surface spec

Design oracle, 2026-12-04. Executable verbatim. wispr wrap's grammar is the
fleet's opposite pole and that is correct: black void, silver monochrome, mono
type, ASCII life. Do NOT fleet-ify it (no cream, no serif). The spec below
sharpens what exists and fixes the honest gaps — the places where the surface
currently makes a stranger guess.

The product truth: **the phone is the mic, the laptop is the hand.** Every
surface either carries typing to the cursor, or explains why it can't right now.

---

## 0. The honesty audit — what a stranger experiences today

1. Scans the QR → lands on a black screen, a glowing pill, ASCII sparks.
   Beautiful. Also silent: nothing says what this is, whether it worked, or
   what happens when they type. The flower KNOWS the truth (it dims when the
   link dies) but the user can't read flower yet — they haven't learned the
   language. The surface must teach its own language in the first 30 seconds.
2. Types a message, presses the arrow → `→ text into laptop`. Into WHAT on
   the laptop? The honest answer exists (`j.into` — the focused window name).
   Surface it every time, not just in the toast.
3. `pair.html` is a form with no warmth and no why. Pairing is the moment of
   trust — the user is typing a code that lets their phone type on their
   computer. That is a big permission. The surface treats it like a login.
4. The terminal output of `wrap start` is the real first surface. It is a
   surface. Design it like one.

---

## 1. The composer's first-run teaching layer (web/index.html)

The flower language, taught once, then never again:

### 1.1 The welcome whisper
On first ever load (no `wf-seen` in localStorage), a single centered line
fades in 300ms after the flower's first bloom frame, mono 11px, `#8c8c8c`,
letter-spacing .06em, positioned where the status toast lives:

```
this page types on your laptop — whatever you send here lands
wherever the cursor is blinking there.
```

It holds 6 seconds, fades, and sets `wf-seen`. Never shown again — the flower
takes over the explaining from then on. Reduced-motion: no fade, just appears
and disappears.

### 1.2 The link state, in words, until learned
The `.status` line gains a persistent idle mode (not just toast flashes).
Rule: whenever the pill is `.off` (link down), the status line shows
permanently — no fade-out:

```
laptop not reachable — is wrap running? the flower dims while it's away
```

When the link returns, one flash: `reconnected — the flower noticed first`.
After the user has seen 5 successful sends (`wf-sends` count in localStorage),
the persistent offline message shortens to `laptop not reachable` — the user
has learned the language by then, so the words get out of the way. This is the
core honest pattern: **the surface teaches, then trusts.**

### 1.3 The placeholder stops saying the product's name
`placeholder="Wispr Wrap"` tells the user nothing. It rotates on each focus
(never mid-typing), cycling:

1. `say it — it'll type over there`
2. `dictate with wispr, or type — both land on the laptop`
3. `paste an image — it copies over too`

Mono, `#5a5a5a` as now. The rotation is the manual. When text is present the
placeholder is gone anyway — zero cost to the learned user, everything for
the new one.

---

## 2. The send truth — into WHAT, always (web/index.html)

The daemon already returns `j.into` (the focused window). Make it persistent:

### 2.1 The target line
Above the pill, mirroring `.pairnote` position but right-aligned, mono 10.5px,
`#4a4a4a`, letter-spacing .05em — a permanent one-line readout:

```
→ typing into: firefox — inbox
```

Updated on every send and every `/health` poll that carries focus info
[daemon: extend /health to include the current focused window title when
cheap — xdotool getactivewindow getwindowname, cached 2s]. When the link is
down or the window unknown: the line hides entirely (never shows a lie like
"unknown"). This one line converts the composer from a messaging black box
into a glass pipe — you always know where your words will land BEFORE you
send them, which is the whole honesty of the product.

### 2.2 The burst stays tied to success
Keep the exact current behavior — pollen ring + aura burst only fire when at
least one leg succeeded. Never fire on partial failure without the toast
saying which leg failed. Current code already does this; the spec is: DON'T
regress it, and add a test hook (`window.WF_LAST_SEND` = {imgOk, txtOk, into})
so it stays testable.

---

## 3. The pairing surface — the moment of trust (web/pair.html)

Pairing is the only door. Rewrite the card copy, keep every layout token:

### 3.1 The why, in one line
Replace `.sub` text `pair with laptop` with:

```
one code, both devices — then this page can type over there
```

Same size/color. The sub stops being a label and becomes the explanation.

### 3.2 The code input gets dignity
`.code` input: keep letterspacing, but the placeholder becomes the shape of
the answer: `· · · ·` (four middots, matching the daemon's 4-word or
alphanumeric code length — check server/pair implementation; match exactly).
Under it, `.hint` gains one prepended line, same style:

```
the code is on your laptop screen right now — wrap start printed it
```

### 3.3 The error voices
Current errors are good (`wrong code — see wrap start output`). Three fixes:

- `not a wrap daemon (403/xxx)` → `that address answered, but it isn't wrap —
  check the numbers against what wrap start printed`
- `cannot reach …` → `nothing answers there — same wifi? or usb: wrap bridge`
- On success, before redirect: `paired — from now on, this page types over
  there` held 900ms. The success sentence is the product's thesis; don't
  waste the moment on the word "paired" alone.

### 3.4 The QR path is the primary path
The hint block reorders: QR first (`scan the qr with your camera — fastest`),
then code, then usb. Reality: nobody types an IP if they can scan.

---

## 4. The terminal surface — `wrap start` output (bin/server side)

The terminal IS a user-facing surface — it is where first contact happens.
Spec for its layout (exact box drawing, monospace-safe):

```
  ✳ wispr wrap — listening

  scan this with your phone:

  [QR CODE — unchanged rendering]

  or open  http://10.0.0.2:8741  and enter the code:  K7X2

  ── while this runs ──────────────────────────────
  every send from the phone types wherever your cursor is.
  stop with ctrl-c. nothing leaves these two devices.
```

The last line is the honest-security promise and it must be TRUE — verify the
daemon binds LAN-only by default and say so. If a tunnel mode exists
(cloudflared/wan), the line changes IN THAT MODE ONLY to:

```
  tunnel mode: sends cross the internet through cloudflared.
  the pairing code is the only lock on that door — keep it unshared.
```

Never print the honest line in a mode where it is false.

---

## 5. Motion and state invariants (web/index.html)

- The flower is the state machine made visible: bloom = linked, dim =
  unlinked, charge = input flowing, burst = send landed. Any future state
  (recording audio, transcribing) MUST get a flower expression, not a spinner.
  Spinners are forbidden everywhere in wispr wrap — waiting is always drawn
  as something alive.
- The ring sweep (4.2s) is calm-time; when the link drops (`.pill.off`) it
  already slows to 14s — keep, this is correct: the instrument sleeps.
- 12fps idle / 25fps active ascii timing is sacred — it is what makes the
  field feel analogue rather than digital. Do not raise the ceiling; battery
  honesty matters more than smoothness on a phone page that stays open.
- `prefers-reduced-motion`: the flower renders ONE static fully-bloomed frame
  when linked, dimmed when not; the ring stops sweeping (static silver); all
  state is then carried ONLY by the status line words. Verify this path —
  currently RM is read but the static frame path needs the explicit draw.

---

## 6. What this surface never does

- No accounts, no cloud, no settings page on the phone surface. Pairing IS
  the account.
- No notifications permission request, no install prompt nagging. If the user
  adds it to their home screen, that was their idea.
- No emoji in any copy. The ✳ in the terminal is the one exception — it is
  the wordmark, not decoration.
- No color. If a state seems to demand red or green, it is two states
  pretending to be one — split it into words.

---

## 7. Execution order

1. §2.1 target line (needs the small daemon /health extension) — highest
   honesty-per-line in the spec.
2. §1.3 placeholder rotation + §1.2 offline persistence — pure client, ships
   in one pass.
3. §3 pair.html copy rewrite — pure copy, one file.
4. §4 terminal output — one print block.
5. §1.1 welcome whisper — last, because it depends on the language the other
   four establish.

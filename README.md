# Leso: hospital appointment booking

Leso is a Flutter app for a hospital's outpatient desks. Patients pick a
department and a day, get a queue token, and watch the queue move. Staff call
patients in order, put no-shows on hold, post delays, and set how many patients
each department sees per day.

It runs on the web, Android and iOS from one codebase.

## What it does

| Who | What they can do |
|-----|------------------|
| **Patient** | Create an account, add their details, book a department and day, see the token and estimated time, watch "now serving" and how many people are ahead, add the visit to Google Calendar, move it to another day, cancel it |
| **Hospital staff** | Run today's queue for any department (call next, put on hold, return to queue), post a delay that patients see at once, see every booking for the next 30 days, set the daily patient limit per department and day |

Rules the app enforces:

- One booking per patient, per department, per day.
- Bookings open for today and the next 29 days. Desks are closed on Sundays.
- Each department takes 20 patients a day unless staff change the limit.
- Tokens are given in order and never reused, even after a cancellation.
- A patient who was on hold and comes back is called before everyone else.
- Patients cannot open the staff side, and staff cannot open the patient side.

## Run it

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install)
(3.50 or newer). On a Mac with Homebrew:

```bash
brew install --cask flutter
```

Then, from this folder:

```bash
flutter pub get
```

```bash
flutter run -d web-server --web-port 8377
```

Wait for the line that says the app is being served, then open
<http://localhost:8377> in any browser. Press `q` in the terminal to stop it.

If you have Chrome installed, `flutter run -d chrome` opens it for you. With
an Android phone or emulator, or an iOS simulator, connected, plain
`flutter run` installs it there.

### Try it without signing up

The sign-in screen has two demo buttons:

- **Demo patient** opens an account that already has two bookings.
- **Demo staff** opens the desk with a queue already in progress.

Every department starts with made-up sample patients so the queues are not
empty. None of them are real people.

### Run the tests

```bash
flutter test
```

29 tests: 23 for the booking and queue rules, and 6 that click through the
whole app (sign up, book, move, cancel, run the desk, change a limit) at phone
and desktop sizes.

## Where the data lives

Everything is saved **on the device** (browser storage on the web, app storage
on a phone). There is no server.

This is a change from the first version, which used Firebase. That Firebase
project no longer answers (the booking function returns errors and the
database refuses every request), and the server code was never in this
repository, so the original app could not book anything. The booking and queue
rules that used to live on the server are now in
[`lib/data/store.dart`](lib/data/store.dart).

What that means in practice:

- A patient on one phone and staff on another do **not** see each other's
  changes. Sign in as both on the same device to see the queue move.
- Passwords are stored salted and hashed, never as typed, but there is no
  email check. "Forgot password" sets a new password on the spot.
- Clearing the browser's site data erases every account and booking.

To connect a real backend later, write one class that implements
`KeyValueStorage` in [`lib/data/storage.dart`](lib/data/storage.dart), or
replace the calls in `HospitalStore`. No screen talks to storage directly.

## What was removed from the first version

- **Firebase** (Auth, Firestore, Realtime Database, Cloud Functions): the
  project is unreachable, see above.
- **Cashfree payments**: the screen was never linked from anywhere, and its
  secret key was committed to the repository.
- **Google sign-in** and the **Contact us** link: the buttons did nothing.
- **Google Calendar sign-in**: it used a desktop-only login that cannot work on
  a phone. "Add to Google Calendar" now opens a pre-filled event instead, which
  needs no permission.

> The old Firebase and Cashfree keys are still in this repository's history.
> If those accounts are yours, revoke the keys.

## Project layout

```
lib/
  main.dart                 start-up, loading and "could not load" screens
  app.dart                  picks sign-in, patient or staff side
  data/
    models.dart             departments, accounts, bookings
    store.dart              every rule: accounts, booking, queue, limits
    storage.dart            where data is saved (one small interface)
    dates.dart              date helpers and wording
    sample_data.dart        made-up patients for the demo queues
  theme/theme.dart          colours, type, spacing
  widgets/                  queue slip, serving board, calendar, app frame
  screens/
    auth/                   sign in, create account, reset password
    patient/                home, booking steps, appointment, details
    staff/                  desk, bookings, limits
test/
  store_test.dart           booking and queue rules
  app_test.dart             click-through of every flow, phone and desktop
assets/fonts/               Bricolage Grotesque and Atkinson Hyperlegible
```

## Tech

| | |
|---|---|
| Framework | Flutter 3.50, Dart 3.14 |
| Storage | `shared_preferences` |
| Password hashing | `crypto` (salted SHA-256) |
| Dates | `intl` |
| Calendar link | `url_launcher` |

The fonts are bundled with the app:
[Bricolage Grotesque](https://github.com/ateliertriay/bricolage) and
[Atkinson Hyperlegible](https://www.brailleinstitute.org/freefont/), both under
the SIL Open Font License. The licence texts are in `assets/fonts/`.

## Author

**Guzzarlapudi Stephen Sugun**
[github.com/steve-alex999](https://github.com/steve-alex999)

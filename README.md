# Trip Wallet

A Flutter app for logging what you spend on a trip, in whatever currency you
paid in, with a rates tab that shows current reference exchange rates.

This app was written for a demo by an AI coding agent on my own hardware
in November 2026. It is a test bed for one experiment, described below, not
a product.

## What it does

- Trips: Create, edit and delete trips with a name, a destination, a
  first and last day and a home currency. The list shows which trips are
  upcoming or happening now.
- Expenses: Log expenses per trip with an amount in any currency, a
  date inside the trip, a category and a note. Expenses are grouped by day,
  and each trip shows what was spent per currency. Swipe an expense away to
  delete it.
- Rates: Reference exchange rates from your home currency to a list of
  currencies you choose, with a converter. Pull down to refresh.
- Settings: Home currency, the currencies on the Rates tab, light or dark
  theme, and a button that restores the example trips.

Trips and expenses live on the device and work offline. The Rates tab
saves the rates it fetches, per home currency; with no connection it shows
the last saved rates, marked as saved, and the converter keeps working with
them. Until rates for a home currency have been fetched once, the Rates tab
needs a connection. The full currency list needs one too; until it has been
fetched once, the app offers a built-in list of common currencies.

On the first launch the app loads a few example trips from
`assets/sample/trips.json`.

## Exchange rates

Rates come from [Frankfurter](https://frankfurter.dev), a free, open source
API for reference exchange rates from central banks and other official
sources. It needs no
API key. The app uses the `/v2/rates` and `/v2/currencies` routes with the
default blended rates.

## Architecture

Feature-first folders, each split into `data`, `domain` and `presentation`:

```
lib/
  core/        config, HTTP client, storage, money and date helpers, theme, shared widgets
  features/
    trips/       trips list, trip form, trip detail, example data
    expenses/    expense form, expense list per trip
    currencies/  currency list and picker
    rates/       latest rates and converter
    settings/    home currency, Rates tab currencies, theme
  app.dart       dependency wiring and MaterialApp
  home_shell.dart  bottom navigation
```

State is managed with `flutter_bloc` (blocs for trips, expenses and rates,
cubits for settings and currencies). Repositories are interfaces in
`domain/` with implementations in `data/`. Amounts are stored as integer
minor units (`Money`), and the number of decimals follows the currency:
two for EUR, none for JPY, three for KWD.

## The spec experiment

The app had no trip total. The experiment asked an agent (Claude Code
2.1.317 with Sonnet) to add one: on the trip detail screen, show what the
trip cost in the trip's home currency. That one line leaves four decisions
the repo does not answer, and the spec gives each its own section: Rate
date, Rounding, Missing rates and Returning to the app.

`docs/spec-experiment/` holds every request the agent got:

- `spec-full.md`, the full spec.
- Four copies with one section cut: `spec-without-rate-date.md`,
  `spec-without-rounding.md`, `spec-without-missing-rates.md` and
  `spec-without-returning-to-the-app.md`.
- `one-sentence.txt`, the feature as one plain sentence.
- `wrapper.txt`, the text around every request. `{TEXT}` is where the
  request went.

Each version ran five times from the tag `start`, 30 runs in all. Three
of them are published as branches, each one commit on top of `start` with
exactly what the agent changed:

- `run/r01-full-spec`: run r01, the full spec.
- `run/r02-without-rate-date`: run r02, the spec with Rate date cut.
- `run/r06-without-returning-to-the-app`: run r06, the spec with Returning
  to the app cut.

Compare a branch with `start` to read the agent's change, or check out a
branch and run it with plain `flutter run` to see the total on screen
against the live API. The replay server below has no recordings for the
rate requests these branches make, so it answers them with 404.

## Running it

Requires Flutter 3.50.0 (Dart 3.14). From a fresh clone:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

### Against recorded data instead of the live API

`tool/replay_server.py` serves answers recorded from the live API
(`tool/recordings/`), so the app shows the same rates on every run and
needs no internet. Python 3 standard library only.

```sh
python3 tool/replay_server.py            # http://127.0.0.1:8787
flutter run --dart-define=RATES_API_URL=http://127.0.0.1:8787
```

On an Android phone over USB, forward the port first:
`adb reverse tcp:8787 tcp:8787`. Debug builds allow plain http for this.

`python3 tool/replay_server.py --fail` answers every request with 503, and
`--delay 2` waits two seconds before each answer. To record fresh answers,
list the requests in `tool/recordings/requests.txt` and run
`python3 tool/record_responses.py`.

### On a device or simulator

`integration_test/app_walkthrough_test.dart` opens the trips, one trip, the
Rates tab and Settings, and saves a screenshot of each:

```sh
flutter drive --driver=test_driver/integration_test.dart \
  --target=integration_test/app_walkthrough_test.dart
```

Screenshots land in `build/screenshots/`.

### Android build

```sh
flutter build apk --debug
```

## License

MIT, see `LICENSE`. Exchange rates come from Frankfurter; see its own terms.

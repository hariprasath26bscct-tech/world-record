# fair auto

fair auto is a Flutter mobile app that helps passengers compare an auto-rickshaw quote with an estimated meter fare.

## Run the app

From `Source-Code`, run:

```sh
flutter pub get
flutter run
```

## Fare estimate

Enter the trip distance and quoted fare, then adjust the sample base fare, included distance, and per-kilometre charge for local rates. The estimate uses the base fare plus any distance beyond the included kilometres. The optional night-ride switch adds a sample 20% surcharge. The app compares the quote with a range of 90%–110% of its estimate.

Rates and surcharges vary by city. The defaults are examples only and are not official fare guidance. Recent checks stay in memory while the app is open.

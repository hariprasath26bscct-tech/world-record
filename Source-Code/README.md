# fair auto

The Flutter app helps passengers compare an auto-rickshaw fare quote with an estimated meter fare.

## Run the app

```powershell
flutter pub get
flutter run
```

The home screen links to fare calculation, tariff settings, recent checks, and ride guidance. Enter the driver’s price and trip details to see whether it is **Fair**, **Slightly high**, or **Overcharged**, along with the price difference from the estimate in rupees and percent. Share a completed fare estimate through WhatsApp using the prefilled message. Update the sample minimum fare, included distance, per-kilometre charge, night surcharge, night-charge switch and hours, and per-minute waiting charge to match local rates. Use the waiting timer to add elapsed waiting time to the fare; its charge uses the configured per-minute rate. Fare results show base, distance, night, and waiting charges separately, followed by the total; use **Reset trip details** to clear the current inputs and result. The night-charge switch defaults on or off from the phone's local time and configured hours, and can be changed for the current ride. The estimate is the minimum fare plus charges for distance beyond the included kilometres, plus waiting charges; the configured night surcharge is applied to that subtotal when enabled for the ride. Tariff settings and trip history are saved locally. Each history record includes date, distance, estimate, and amount paid; search and delete saved trips there, and review the six-month spending chart.

All rates are examples and are not official fare guidance.

Manual fare calculation and saved trip history work offline because tariff and trip data are stored on-device. Map tiles and OSRM road routing, as well as WhatsApp sharing, need an internet connection.

The calculator can use pickup and drop points to request a road distance from the public OSRM routing service; the selected coordinates are sent to that service. OpenStreetMap provides map tiles. Starting a live trip requests device location access and estimates distance locally while the trip is active. The calculator also supports English and Tamil voice entry for distance and the driver's price, subject to speech languages installed on the device. Choose 1, 2, or 3 passengers to show the estimated and quoted amount per person. The live fare screen can open an SOS text draft for a locally saved trusted contact, including the current location; the user reviews and sends it from their messaging app.

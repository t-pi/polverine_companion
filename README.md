# Polverine Companion

Android companion app for the `POLVERINE_FULL_BLE_DEMO` firmware.

The app discovers Polverine BLE devices, connects to the custom serial service,
decodes newline-delimited JSON from the BMV080 and BME690 sensors, and displays
the readings with a chart and location map. Readings and their current location
are stored locally in SQLite.

## BLE protocol

- Device name prefix: `POLVERINE`
- Serial service UUID: `0xABF0`
- Serial notify characteristic UUID: `0xABF2`
- Messages: newline-delimited JSON with `topic` and `data`
- Topics: `bmv080` and `bme690`

## Data storage and export

Every received reading is stored in `polverine_companion.db` in the
`environmental_readings` table. Each row includes the sensor timestamp, topic,
sensor ID, sensor values, latitude, longitude, and location timestamp.

The side menu contains **Export full database (JSON)**. This opens the platform
share dialog with the complete database contents in JSON format. It is intended
for analysis with external tools.

## Development

Install Flutter and Android Studio with a Java 17 JDK. From this directory:

```text
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```

Enable Bluetooth and location permissions on the Android device. The app
expects the Polverine firmware's BLE serial profile.

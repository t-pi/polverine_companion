# Polverine Companion

Android companion app for the [`POLVERINE_FULL_BLE_DEMO`](https://github.com/BlackIoT/Polverine/tree/main/POLVERINE_FULL_BLE_DEMO) firmware of the [Polverine board from Blackiot](https://www.blackiot.swiss/products/polverine/index.html)

<table>
    <tr>
        <td><img src="assets\polverine_companion_screenshot.png" alt="Screenshot of app with latest Polverine readings and a map extract showing different air quality values along a track" width="200"></td>
        <td><img src="assets\polverine_in_action.jpg" alt="Polverine development board on a USB cable with a table and a cup in the background" width="300">
        </td>
    </tr>
</table>

The app discovers Polverine BLE devices, connects to the custom BLE serial
profile, decodes newline-delimited JSON from the BMV080 and BME690 sensors,
and displays the readings with charts, sensor values, and a location map.

## Current features

- BLE scan and connection for devices with the `POLVERINE` name prefix
- Custom serial profile using service `0xABF0`
- Reads from notify/indicate characteristic `0xABF2`
- Decoding of `bmv080` particulate-matter and `bme690` environmental JSON
- Live PM2.5 and IAQ chart with separate scales and a legend
- 5-minute averages with the current incomplete interval shown in the chart
- PM2.5 and IAQ status colors
- Location map, location marker, and manual recenter control
- Last received sensor timestamp
- SQLite storage of raw readings and the latest available location
- Full database JSON export through the Android share dialog
- Android foreground collection for data capture while the app is minimized
- Side-menu foreground-service status and last receive timestamp

## BLE serial profile

- Device name prefix: `POLVERINE`
- Serial service: `0xABF0`
- Notify/indicate characteristic: `0xABF2`
- Write characteristic: `0xABF3`
- Command/status characteristic: `0xABF4`
- Messages: newline-delimited JSON containing `topic` and `data`
- Topics: `bmv080` and `bme690`

The firmware is based on the ESP32 SPP/GATT serial profile. The app subscribes
to `0xABF2` for incoming sensor messages.

The firmware duty-cycle configuration is approximately 60 seconds. Actual
transmission timing may vary by sensor and firmware state.

## Chart and aggregation

The chart plots PM2.5 and IAQ on separate axes. Completed 5-minute windows are
averaged by sensor topic. The current incomplete 5-minute interval is included
as live chart data.

Up to 100 aggregate readings are retained in the in-memory chart/session
window. This is separate from SQLite, which stores raw readings.

## Data storage

Every received reading is stored in `polverine_companion.db`, in the
`environmental_readings` table. Rows include:

- Receive/sensor timestamp
- Topic and sensor ID
- Sensor values
- Latitude and longitude
- Location timestamp

Existing databases are migrated automatically when new location columns are
added.

Location is attached from the latest available position. A reading may still be
stored if no position is available; in that case latitude, longitude, and
location timestamp can be null.

Disconnecting or reopening the app does not clear SQLite. Clearing app storage
or uninstalling the app removes the database.

## JSON export

The side menu contains **Export full database (JSON)**. It exports all SQLite
rows, not only the rows loaded into the live session, and opens the platform
share dialog.

The export contains:

- Export timestamp
- Database and table names
- Row count
- Complete readings array

## Android foreground collection

After a BLE connection, the app can ask whether to start Android foreground
collection. The foreground service:

- Uses the saved Polverine remote ID
- Reconnects in a background isolate
- Receives BLE serial messages
- Writes raw readings and the latest available location to SQLite
- Displays an ongoing foreground notification
- Reports status and last receive time in the side menu

Android 13+ notification permission and location permissions are requested.
Background location should be set to **Allow all the time** for reliable
background positioning. Manufacturer battery/background-process restrictions
can still stop or delay Android services.

The foreground notification channel is `polverine_collection`.

## iOS status

iOS does not provide Android-style continuous foreground Dart execution.
Background BLE/location behavior requires native iOS background modes/state
restoration and platform-specific verification. Equivalent iOS foreground
collection is not currently implemented.

## Development

Install Flutter and Android Studio with a Java 17 JDK. Android API 37 is
currently required to compile the installed plugin set.

From this directory:

```text
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

Enable Bluetooth, notification, foreground location, and where supported
background location permissions on the Android device. The app expects the
Polverine firmware's BLE serial profile.

## Verification

With the foreground service active, Android should show an ongoing Polverine
notification. The side menu should show running/stopped state, service status,
and last receive time.

Android may be inspected from a connected development host:

```powershell
adb.exe shell dumpsys activity services eu.pirks.polverinecompanion
adb.exe shell dumpsys notification
```

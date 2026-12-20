# Changelog

## 0.13.0

- Add Android foreground collection for Polverine BLE and location while the app is minimized.
- Persist notification, foreground-service, and location-related Android permissions.
- Create and configure the `polverine_collection` notification channel.
- Add foreground-service running/stopped state, status, heartbeat, and last receive timestamp to the side menu.
- Safely format stored service timestamps without fixed-length substring assumptions.
- Update Android compile SDK to 37 for the installed plugin set.
- Document Android and iOS foreground/background limitations.

## 0.12.0

- Store latitude, longitude, and location timestamp with SQLite readings.
- Add full SQLite database JSON export through the Android share dialog.
- Add PM2.5 and IAQ 5-minute aggregation and chart time scaling.
- Add PM2.5 and IAQ status colors.
- Add last received sensor timestamp.

## 0.11.0

- Expand the map below the readings and chart.
- Keep the map centered on GPS updates and add manual recentering.
- Require Android API 31 or newer.

package eu.pirks.polverinecompanion;

import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.os.Build;

import io.flutter.embedding.android.FlutterActivity;

public class MainActivity extends FlutterActivity {
    @Override
    public void onCreate(android.os.Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        createPolverineNotificationChannel();
    }

    private void createPolverineNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return;
        }

        NotificationManager notificationManager =
                getSystemService(NotificationManager.class);
        if (notificationManager == null) {
            return;
        }

        NotificationChannel channel = notificationManager.getNotificationChannel(
                "polverine_collection");
        if (channel == null) {
            channel = new NotificationChannel(
                    "polverine_collection",
                    "Polverine collection",
                    NotificationManager.IMPORTANCE_LOW);
            channel.setDescription(
                    "Keeps Polverine BLE and location collection active");
            channel.setShowBadge(false);
            notificationManager.createNotificationChannel(channel);
        }
    }
}

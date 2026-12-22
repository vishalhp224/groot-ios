package com.mehul.grootapp;

import android.os.Build;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "groot/device_info";
    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(),
                CHANNEL
        ).setMethodCallHandler((call, result) -> {
            if ("getDeviceModel".equals(call.method)) {
                String manufacturer = Build.MANUFACTURER != null ? Build.MANUFACTURER.trim() : "";
                String model = Build.MODEL != null ? Build.MODEL.trim() : "";
                String name;
                if (!manufacturer.isEmpty()
                        && model.toLowerCase().startsWith(manufacturer.toLowerCase())) {
                    name = model;
                } else if (!manufacturer.isEmpty()) {
                    String cap = manufacturer.substring(0, 1).toUpperCase()
                            + manufacturer.substring(1);
                    name = cap + " " + model;
                } else {
                    name = model;
                }
                result.success(name.trim());
            } else {
                result.notImplemented();
            }
        });
    }
}

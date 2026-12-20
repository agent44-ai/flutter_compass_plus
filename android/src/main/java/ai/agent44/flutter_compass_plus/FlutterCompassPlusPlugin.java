package ai.agent44.flutter_compass_plus;

import android.content.Context;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.hardware.display.DisplayManager;
import android.os.SystemClock;
import android.view.Display;
import android.view.Surface;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Streams compass headings to Flutter.
 *
 * <p>Sensors are looked up and registered only while Dart listens to the event channel, so
 * the plugin reads nothing at app launch, and stops when the last listener cancels or the
 * engine detaches.
 */
public final class FlutterCompassPlusPlugin
        implements FlutterPlugin, EventChannel.StreamHandler, MethodChannel.MethodCallHandler,
        SensorEventListener {

    static final String EVENT_CHANNEL = "agent44.ai/flutter_compass_plus/events";
    static final String METHOD_CHANNEL = "agent44.ai/flutter_compass_plus/methods";

    private static final int DEFAULT_UPDATE_INTERVAL_MS = 32;

    @Nullable private EventChannel eventChannel;
    @Nullable private MethodChannel methodChannel;
    @Nullable private Context context;

    @Nullable private SensorManager sensorManager;
    @Nullable private Display display;
    @Nullable private Sensor rotationVectorSensor;
    @Nullable private Sensor accelerometer;
    @Nullable private Sensor magnetometer;

    @Nullable private EventChannel.EventSink eventSink;
    private int updateIntervalMs = DEFAULT_UPDATE_INTERVAL_MS;
    private long nextUpdateAtMs;

    private final float[] rotationVector = new float[4];
    private boolean hasRotationVector;
    private float rotationVectorAccuracyRad = -1f;
    @Nullable private float[] gravity;
    @Nullable private float[] geomagnetic;
    private int magnetometerStatus = CompassMath.STATUS_UNKNOWN;
    private int rotationVectorStatus = CompassMath.STATUS_UNKNOWN;

    private final float[] rotationMatrix = new float[9];
    private final float[] remapped = new float[9];
    private final float[] orientation = new float[3];

    // FlutterPlugin

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        // Only keep the context here. Looking up sensors at this point would read the
        // sensor list at app launch, before the user has agreed to anything (some app
        // stores reject that), so it waits until Dart asks for it.
        context = binding.getApplicationContext();
        eventChannel = new EventChannel(binding.getBinaryMessenger(), EVENT_CHANNEL);
        eventChannel.setStreamHandler(this);
        methodChannel = new MethodChannel(binding.getBinaryMessenger(), METHOD_CHANNEL);
        methodChannel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        stopListening();
        if (eventChannel != null) eventChannel.setStreamHandler(null);
        if (methodChannel != null) methodChannel.setMethodCallHandler(null);
        eventChannel = null;
        methodChannel = null;
        sensorManager = null;
        display = null;
        context = null;
    }

    // MethodChannel

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "isAvailable":
                lookUpSensors();
                result.success(hasCompass());
                break;
            case "setUpdateInterval":
                Object arg = call.arguments;
                if (!(arg instanceof Number) || ((Number) arg).intValue() < 0) {
                    result.error("INVALID_ARGUMENT", "Interval must be a non-negative number of ms", null);
                    return;
                }
                updateIntervalMs = ((Number) arg).intValue();
                if (eventSink != null) {
                    // Re-register so the new sampling rate reaches the sensors.
                    unregisterSensors();
                    registerSensors();
                }
                result.success(null);
                break;
            default:
                result.notImplemented();
        }
    }

    // EventChannel

    @Override
    public void onListen(Object arguments, EventChannel.EventSink events) {
        // A second listen without a cancel replaces the first.
        stopListening();
        eventSink = events;
        lookUpSensors();
        if (!hasCompass()) {
            // No compass on this device: send one null reading, which Dart turns into a
            // heading of null.
            events.success(null);
            return;
        }
        registerSensors();
    }

    @Override
    public void onCancel(Object arguments) {
        stopListening();
    }

    private void stopListening() {
        unregisterSensors();
        eventSink = null;
        hasRotationVector = false;
        gravity = null;
        geomagnetic = null;
        nextUpdateAtMs = 0;
    }

    // Sensors

    private void lookUpSensors() {
        if (sensorManager != null || context == null) return;
        sensorManager = (SensorManager) context.getSystemService(Context.SENSOR_SERVICE);
        DisplayManager displayManager =
                (DisplayManager) context.getSystemService(Context.DISPLAY_SERVICE);
        if (displayManager != null) display = displayManager.getDisplay(Display.DEFAULT_DISPLAY);
        if (sensorManager == null) return;
        rotationVectorSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR);
        accelerometer = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER);
        magnetometer = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD);
    }

    private boolean hasCompass() {
        // The rotation vector is fused from the magnetometer, so a magnetometer is needed
        // either way; without one the rotation vector cannot know where north is.
        return magnetometer != null && (rotationVectorSensor != null || accelerometer != null);
    }

    private void registerSensors() {
        if (sensorManager == null) return;
        int periodUs = CompassMath.samplingPeriodUs(updateIntervalMs);
        if (rotationVectorSensor != null) {
            sensorManager.registerListener(this, rotationVectorSensor, periodUs);
        } else if (accelerometer != null) {
            sensorManager.registerListener(this, accelerometer, periodUs);
        }
        // The magnetometer is registered in both cases: in the fallback for its values, and
        // with the rotation vector for its accuracy status, which says when to calibrate.
        if (magnetometer != null) {
            sensorManager.registerListener(this, magnetometer, periodUs);
        }
    }

    private void unregisterSensors() {
        if (sensorManager != null) sensorManager.unregisterListener(this);
    }

    @Override
    public void onAccuracyChanged(Sensor sensor, int accuracy) {
        if (sensor.getType() == Sensor.TYPE_MAGNETIC_FIELD) {
            magnetometerStatus = accuracy;
        } else if (sensor.getType() == Sensor.TYPE_ROTATION_VECTOR) {
            rotationVectorStatus = accuracy;
        }
    }

    @Override
    public void onSensorChanged(SensorEvent event) {
        if (eventSink == null) return;
        switch (event.sensor.getType()) {
            case Sensor.TYPE_ROTATION_VECTOR:
                // Some devices send 5 values (the 5th is the heading accuracy in radians) and
                // some Samsung devices fail on more than 4, so copy the first 4 only.
                if (!CompassMath.allFinite(event.values)) return;
                System.arraycopy(event.values, 0, rotationVector, 0,
                        Math.min(4, event.values.length));
                if (event.values.length < 4) rotationVector[3] = 0f;
                rotationVectorAccuracyRad = event.values.length > 4 ? event.values[4] : -1f;
                hasRotationVector = true;
                break;
            case Sensor.TYPE_ACCELEROMETER:
                gravity = CompassMath.lowPass(event.values, gravity);
                break;
            case Sensor.TYPE_MAGNETIC_FIELD:
                if (rotationVectorSensor != null) {
                    // Only here for its accuracy status.
                    magnetometerStatus = event.accuracy;
                    return;
                }
                geomagnetic = CompassMath.lowPass(event.values, geomagnetic);
                break;
            default:
                return;
        }
        update();
    }

    private void update() {
        long now = SystemClock.elapsedRealtime();
        if (now < nextUpdateAtMs) return;

        if (hasRotationVector) {
            SensorManager.getRotationMatrixFromVector(rotationMatrix, rotationVector);
        } else if (gravity != null && geomagnetic != null) {
            if (!SensorManager.getRotationMatrix(rotationMatrix, null, gravity, geomagnetic)) {
                // Free fall or a magnetic field too weak to use.
                return;
            }
        } else {
            return;
        }

        int rotation = display != null ? display.getRotation() : Surface.ROTATION_0;
        Double heading = headingOfTop(rotation);
        Double cameraHeading = headingOfBack(rotation);
        if (heading == null) return;

        double[] data = new double[] {
                heading,
                cameraHeading != null ? cameraHeading : heading,
                accuracyDegrees(),
                needsCalibration() ? 1.0 : 0.0,
        };
        EventChannel.EventSink sink = eventSink;
        if (sink != null) sink.success(data);
        nextUpdateAtMs = now + updateIntervalMs;
    }

    /**
     * Heading of the top of the device. Works out how the device is held from its pitch and
     * roll, so that holding it upright or face down still gives a sensible heading.
     */
    @Nullable
    private Double headingOfTop(int rotation) {
        int[] axes = CompassMath.flatAxes(rotation);
        SensorManager.remapCoordinateSystem(rotationMatrix, axes[0], axes[1], remapped);
        SensorManager.getOrientation(remapped, orientation);

        float pitch = orientation[1];
        float roll = orientation[2];
        if (pitch < -Math.PI / 4) {
            axes = CompassMath.uprightAxes(rotation);
        } else if (pitch > Math.PI / 4) {
            axes = CompassMath.upsideDownAxes(rotation);
        } else if (Math.abs(roll) > Math.PI / 2) {
            axes = CompassMath.faceDownAxes(rotation);
        }
        SensorManager.remapCoordinateSystem(rotationMatrix, axes[0], axes[1], remapped);
        SensorManager.getOrientation(remapped, orientation);
        return CompassMath.azimuthToHeading(orientation[0]);
    }

    /** Heading of the back of the device, where the camera points. */
    @Nullable
    private Double headingOfBack(int rotation) {
        int[] axes = CompassMath.uprightAxes(rotation);
        SensorManager.remapCoordinateSystem(rotationMatrix, axes[0], axes[1], remapped);
        SensorManager.getOrientation(remapped, orientation);
        return CompassMath.azimuthToHeading(orientation[0]);
    }

    private double accuracyDegrees() {
        if (hasRotationVector && rotationVectorAccuracyRad > 0
                && !Float.isNaN(rotationVectorAccuracyRad)) {
            return Math.toDegrees(rotationVectorAccuracyRad);
        }
        int status = magnetometerStatus != CompassMath.STATUS_UNKNOWN
                ? magnetometerStatus : rotationVectorStatus;
        return CompassMath.accuracyForStatus(status);
    }

    private boolean needsCalibration() {
        return magnetometerStatus == SensorManager.SENSOR_STATUS_UNRELIABLE;
    }
}

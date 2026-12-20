package ai.agent44.flutter_compass_plus;

import androidx.annotation.Nullable;

/** Pure helpers for the compass, kept apart from Android classes so they can be unit tested. */
final class CompassMath {
    private CompassMath() {}

    /** No accuracy status received yet. Android's own statuses are 0 to 3. */
    static final int STATUS_UNKNOWN = -1;

    // Values of SensorManager.SENSOR_STATUS_*.
    static final int STATUS_ACCURACY_LOW = 1;
    static final int STATUS_ACCURACY_MEDIUM = 2;
    static final int STATUS_ACCURACY_HIGH = 3;

    // Values of SensorManager.AXIS_*.
    static final int AXIS_X = 1;
    static final int AXIS_Y = 2;
    static final int AXIS_Z = 3;
    static final int AXIS_MINUS_X = AXIS_X | 0x80;
    static final int AXIS_MINUS_Y = AXIS_Y | 0x80;
    static final int AXIS_MINUS_Z = AXIS_Z | 0x80;

    // Values of Surface.ROTATION_*.
    static final int ROTATION_90 = 1;
    static final int ROTATION_180 = 2;
    static final int ROTATION_270 = 3;

    /** Smoothing factor for the accelerometer and magnetometer fallback, 0 to 1. */
    static final float ALPHA = 0.45f;

    /**
     * Low-pass filters the first three values of {@code input} into {@code previous}.
     *
     * <p>Some devices report more than three values for these sensors, which used to make
     * the filter read past the end of its array. Only x, y and z are used here.
     */
    static float[] lowPass(float[] input, @Nullable float[] previous) {
        int n = Math.min(3, input.length);
        if (previous == null || previous.length != 3) {
            float[] first = new float[3];
            System.arraycopy(input, 0, first, 0, n);
            return allFinite(first) ? first : null;
        }
        for (int i = 0; i < n; i++) {
            if (!Float.isFinite(input[i])) return previous;
        }
        for (int i = 0; i < n; i++) {
            previous[i] = previous[i] + ALPHA * (input[i] - previous[i]);
        }
        return previous;
    }

    static boolean allFinite(float[] values) {
        for (float v : values) {
            if (!Float.isFinite(v)) return false;
        }
        return true;
    }

    /**
     * Turns an azimuth in radians, from -pi to pi, into a heading in degrees from 0 to 360.
     * Returns null for NaN or infinite input instead of passing it to Flutter.
     */
    @Nullable
    static Double azimuthToHeading(float azimuthRadians) {
        if (!Float.isFinite(azimuthRadians)) return null;
        return normalizeDegrees(Math.toDegrees(azimuthRadians));
    }

    static double normalizeDegrees(double degrees) {
        double wrapped = degrees % 360.0;
        if (wrapped < 0) wrapped += 360.0;
        return wrapped >= 360.0 ? 0.0 : wrapped;
    }

    /** Rough heading error in degrees for an Android accuracy status, or -1 if unknown. */
    static double accuracyForStatus(int status) {
        switch (status) {
            case STATUS_ACCURACY_HIGH:
                return 15;
            case STATUS_ACCURACY_MEDIUM:
                return 30;
            case STATUS_ACCURACY_LOW:
                return 45;
            default:
                return -1;
        }
    }

    /** The sensor sampling period for an update interval: at least 10 ms, at most 200 ms. */
    static int samplingPeriodUs(int updateIntervalMs) {
        int clamped = Math.max(10, Math.min(200, updateIntervalMs));
        return clamped * 1000;
    }

    /** Axes for a device lying flat, screen up, for each display rotation. */
    static int[] flatAxes(int rotation) {
        switch (rotation) {
            case ROTATION_90:
                return new int[] {AXIS_Y, AXIS_MINUS_X};
            case ROTATION_180:
                return new int[] {AXIS_MINUS_X, AXIS_MINUS_Y};
            case ROTATION_270:
                return new int[] {AXIS_MINUS_Y, AXIS_X};
            default:
                return new int[] {AXIS_X, AXIS_Y};
        }
    }

    /**
     * Axes for a device held upright, screen facing the user, so that the azimuth is the
     * direction the back camera points.
     */
    static int[] uprightAxes(int rotation) {
        switch (rotation) {
            case ROTATION_90:
                return new int[] {AXIS_Z, AXIS_MINUS_X};
            case ROTATION_180:
                return new int[] {AXIS_MINUS_X, AXIS_MINUS_Z};
            case ROTATION_270:
                return new int[] {AXIS_MINUS_Z, AXIS_X};
            default:
                return new int[] {AXIS_X, AXIS_Z};
        }
    }

    /** Axes for a device tipped past upright, screen facing up and away. */
    static int[] upsideDownAxes(int rotation) {
        switch (rotation) {
            case ROTATION_90:
                return new int[] {AXIS_MINUS_Z, AXIS_MINUS_X};
            case ROTATION_180:
                return new int[] {AXIS_MINUS_X, AXIS_Z};
            case ROTATION_270:
                return new int[] {AXIS_Z, AXIS_X};
            default:
                return new int[] {AXIS_X, AXIS_MINUS_Z};
        }
    }

    /** Axes for a device lying face down. */
    static int[] faceDownAxes(int rotation) {
        switch (rotation) {
            case ROTATION_90:
                return new int[] {AXIS_MINUS_Y, AXIS_MINUS_X};
            case ROTATION_180:
                return new int[] {AXIS_MINUS_X, AXIS_Y};
            case ROTATION_270:
                return new int[] {AXIS_Y, AXIS_X};
            default:
                return new int[] {AXIS_X, AXIS_MINUS_Y};
        }
    }
}

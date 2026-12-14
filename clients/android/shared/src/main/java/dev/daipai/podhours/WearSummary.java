package dev.daipai.podhours;

import java.nio.charset.StandardCharsets;
import java.text.SimpleDateFormat;
import java.util.Locale;
import java.util.TimeZone;
import org.json.JSONException;
import org.json.JSONObject;

public final class WearSummary {
    public static final String CAPABILITY = "podhours_listening_summary";
    public static final String PATH = "/podhours/summary/v1";
    public static final byte ACK = 1;
    private static final int MAX_BYTES = 512;

    public final String start;
    public final String end;
    public final long seconds;
    public final int activeDays;
    public final int sessions;
    public final Integer averageDb;

    private WearSummary(String start, String end, long seconds, int activeDays, int sessions, Integer averageDb) {
        this.start = start;
        this.end = end;
        this.seconds = seconds;
        this.activeDays = activeDays;
        this.sessions = sessions;
        this.averageDb = averageDb;
    }

    public static WearSummary read(byte[] data) {
        if (data == null || data.length == 0 || data.length > MAX_BYTES) return null;
        return read(new String(data, StandardCharsets.UTF_8));
    }

    public static WearSummary read(String data) {
        if (data == null || data.length() > MAX_BYTES) return null;
        try {
            JSONObject object = new JSONObject(data);
            String start = object.getString("start");
            String end = object.getString("end");
            long seconds = integer(object, "seconds", 1, 315_537_897_600L);
            int days = (int) integer(object, "activeDays", 1, 3_652_425);
            int sessions = (int) integer(object, "sessions", 1, Integer.MAX_VALUE);
            Integer average = object.isNull("averageDb") ? null : (int) integer(object, "averageDb", 0, 200);
            if (!day(start) || !day(end) || start.compareTo(end) > 0) return null;
            return new WearSummary(start, end, seconds, days, sessions, average);
        } catch (JSONException error) {
            return null;
        }
    }

    private static long integer(JSONObject object, String key, long minimum, long maximum) throws JSONException {
        Object raw = object.get(key);
        if (raw instanceof Number number) {
            double value = number.doubleValue();
            if (value >= minimum && value <= maximum && value == Math.rint(value)) return number.longValue();
        }
        throw new JSONException(key);
    }

    private static boolean day(String value) {
        if (!value.matches("[0-9]{4}-[0-9]{2}-[0-9]{2}")) return false;
        SimpleDateFormat format = new SimpleDateFormat("yyyy-MM-dd", Locale.ROOT);
        format.setTimeZone(TimeZone.getTimeZone("UTC"));
        format.setLenient(false);
        return format.parse(value, new java.text.ParsePosition(0)) != null;
    }

    public String toJson() {
        JSONObject object = new JSONObject();
        try {
            object.put("start", start);
            object.put("end", end);
            object.put("seconds", seconds);
            object.put("activeDays", activeDays);
            object.put("sessions", sessions);
            object.put("averageDb", averageDb == null ? JSONObject.NULL : averageDb);
        } catch (JSONException error) {
            throw new IllegalStateException(error);
        }
        return object.toString();
    }
}

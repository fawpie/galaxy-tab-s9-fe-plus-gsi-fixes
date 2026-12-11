import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.os.Looper;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

public class AppListHelper {
    static class Entry {
        String pkg;
        String label;
        boolean game;
    }

    private static String esc(String s) {
        if (s == null) return "";
        StringBuilder sb = new StringBuilder(s.length() + 8);
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c == '\\') sb.append("\\\\");
            else if (c == '"') sb.append("\\\"");
            else if (c == '\n' || c == '\r' || c == '\t') sb.append(' ');
            else if (c >= 32) sb.append(c);
        }
        return sb.toString();
    }

    public static void main(String[] args) {
        try {
            Looper.prepareMainLooper();
            Class<?> atClass = Class.forName("android.app.ActivityThread");
            Method sysMain = atClass.getMethod("systemMain");
            Object at = sysMain.invoke(null);
            Method getSysCtx = atClass.getMethod("getSystemContext");
            Context ctx = (Context) getSysCtx.invoke(at);
            PackageManager pm = ctx.getPackageManager();

            List<ApplicationInfo> apps = pm.getInstalledApplications(0);
            List<Entry> out = new ArrayList<Entry>();
            for (ApplicationInfo ai : apps) {
                boolean isSys = (ai.flags & ApplicationInfo.FLAG_SYSTEM) != 0;
                boolean isGame = (ai.category == ApplicationInfo.CATEGORY_GAME)
                        || ((ai.flags & ApplicationInfo.FLAG_IS_GAME) != 0);
                if (isSys && !isGame) continue;
                CharSequence lbl = pm.getApplicationLabel(ai);
                Entry e = new Entry();
                e.pkg = ai.packageName;
                e.label = (lbl != null && lbl.length() > 0) ? lbl.toString() : ai.packageName;
                e.game = isGame;
                out.add(e);
            }

            Collections.sort(out, new Comparator<Entry>() {
                @Override
                public int compare(Entry a, Entry b) {
                    if (a.game != b.game) return a.game ? -1 : 1;
                    return a.label.compareToIgnoreCase(b.label);
                }
            });

            StringBuilder json = new StringBuilder(4096);
            json.append('[');
            for (int i = 0; i < out.size(); i++) {
                Entry e = out.get(i);
                if (i > 0) json.append(',');
                json.append("{\"pkg\":\"").append(esc(e.pkg))
                    .append("\",\"label\":\"").append(esc(e.label))
                    .append("\",\"game\":").append(e.game ? 1 : 0).append('}');
            }
            json.append(']');
            System.out.println(json.toString());
            System.exit(0);
        } catch (Throwable t) {
            System.err.println("AppList error: " + t);
            System.exit(1);
        }
    }
}

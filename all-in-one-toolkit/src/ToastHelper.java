import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.widget.Toast;
import java.lang.reflect.Method;

public class ToastHelper {
    public static void main(String[] args) {
        if (args.length == 0) return;
        final String msg = args[0];
        try {
            Looper.prepareMainLooper();
            Class<?> atClass = Class.forName("android.app.ActivityThread");
            Method sysMain = atClass.getMethod("systemMain");
            Object at = sysMain.invoke(null);
            Method getSysCtx = atClass.getMethod("getSystemContext");
            Context ctx = (Context) getSysCtx.invoke(at);
            Toast.makeText(ctx, msg, Toast.LENGTH_SHORT).show();
            new Handler(Looper.getMainLooper()).postDelayed(new Runnable() {
                @Override
                public void run() {
                    System.exit(0);
                }
            }, 2500);
            Looper.loop();
        } catch (Throwable t) {
            System.err.println("Toast error: " + t);
            System.exit(1);
        }
    }
}

import android.media.audiofx.AudioEffect;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileReader;
import java.lang.reflect.Constructor;
import java.lang.reflect.Method;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.UUID;

public class DolbyDaemon {
    private static final UUID TYPE_DAP = UUID.fromString("46d279d9-9be7-453d-9d7c-ef937f675587");
    private static final UUID UUID_DAP = UUID.fromString("9d4921da-8225-4f29-aefa-39537a04bcaa");
    private static final byte[] PARAM_PROFILE = ByteBuffer.allocate(4).order(ByteOrder.LITTLE_ENDIAN).putInt(0).array();

    private static Constructor<AudioEffect> sCtor;
    private static Method sSetParam;

    private static AudioEffect createDap() throws Exception {
        if (sCtor == null) {
            sCtor = AudioEffect.class.getDeclaredConstructor(UUID.class, UUID.class, int.class, int.class);
            sCtor.setAccessible(true);
            sSetParam = AudioEffect.class.getDeclaredMethod("setParameter", byte[].class, byte[].class);
            sSetParam.setAccessible(true);
        }
        return sCtor.newInstance(TYPE_DAP, UUID_DAP, 0, 0);
    }

    private static int[] readState(File f) {
        int enabled = 1;
        int profile = 0;
        if (f.exists()) {
            try (BufferedReader br = new BufferedReader(new FileReader(f))) {
                String line;
                while ((line = br.readLine()) != null) {
                    line = line.trim();
                    if (line.startsWith("enabled=")) {
                        enabled = Integer.parseInt(line.substring(8).trim());
                    } else if (line.startsWith("profile=")) {
                        profile = Integer.parseInt(line.substring(8).trim());
                    }
                }
            } catch (Exception ignored) {}
        }
        if (profile < 0 || profile > 4) profile = 0;
        return new int[]{enabled, profile};
    }

    public static void main(String[] args) {
        File stateFile = new File(args.length > 0 ? args[0] : "/data/adb/modules/fawpie_smx610_toolkit/dolby.state");
        AudioEffect fx = null;
        int curProfile = -1;
        long lastMod = -1;

        try {
            while (true) {
                long mod = stateFile.exists() ? stateFile.lastModified() : -1;
                if (mod != lastMod || fx == null) {
                    int[] st = readState(stateFile);
                    int wantEnabled = st[0];
                    int wantProfile = st[1];
                    lastMod = mod;

                    if (wantEnabled == 0) {
                        if (fx != null) {
                            try { fx.setEnabled(false); } catch (Exception ignored) {}
                            try { fx.release(); } catch (Exception ignored) {}
                            fx = null;
                        }
                        return;
                    }

                    try {
                        if (fx == null) {
                            fx = createDap();
                            fx.setEnabled(true);
                            curProfile = -1;
                        }
                        if (!fx.getEnabled()) {
                            fx.setEnabled(true);
                        }
                        if (wantProfile != curProfile) {
                            byte[] val = ByteBuffer.allocate(4).order(ByteOrder.LITTLE_ENDIAN).putInt(wantProfile).array();
                            int rc = (Integer) sSetParam.invoke(fx, PARAM_PROFILE, val);
                            if (rc == 0) {
                                curProfile = wantProfile;
                            }
                        }
                    } catch (Throwable t) {
                        if (fx != null) {
                            try { fx.release(); } catch (Exception ignored) {}
                            fx = null;
                        }
                        curProfile = -1;
                        Thread.sleep(2000);
                        continue;
                    }
                }
                Thread.sleep(500);
            }
        } catch (InterruptedException ignored) {
        } finally {
            if (fx != null) {
                try { fx.setEnabled(false); } catch (Exception ignored) {}
                try { fx.release(); } catch (Exception ignored) {}
            }
        }
    }
}

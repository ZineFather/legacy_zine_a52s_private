package com.zinerom.settings;

import android.content.SharedPreferences;
import android.content.res.Resources;
import android.os.Bundle;
import android.os.SemSystemProperties;
import androidx.fragment.app.FragmentActivity;
import androidx.preference.Preference;
import com.android.settings.SettingsPreferenceFragment;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.security.MessageDigest;
import java.util.concurrent.TimeUnit;
import org.json.JSONArray;
import org.json.JSONObject;

public class ZineRomOtaFragment extends SettingsPreferenceFragment {

    private static final String PREFS_NAME = "zinerom_ota";
    private static final String PREF_MANIFEST = "manifest";

    private static final String KEY_CURRENT = "zinerom_ota_current";
    private static final String KEY_CHECK = "zinerom_ota_check";
    private static final String KEY_STATUS = "zinerom_ota_status";
    private static final String KEY_DOWNLOAD = "zinerom_ota_download";
    private static final String KEY_INSTALL = "zinerom_ota_install";

    private volatile boolean busy = false;
    private JSONObject manifest = null;
    private File updateFile = null;

    public int getMetricsCategory() {
        return 0;
    }

    public int getPreferenceScreenResId() {
        return resId(getActivity(), "zinerom_ota_settings", "xml");
    }

    private static int resId(FragmentActivity act, String name, String type) {
        if (act == null) return 0;
        return act.getResources().getIdentifier(name, type, act.getPackageName());
    }

    private static String resString(FragmentActivity act, String name) {
        if (act == null) return "";
        Resources r = act.getResources();
        int id = r.getIdentifier(name, "string", act.getPackageName());
        if (id == 0) return "";
        return act.getString(id);
    }

    private void setPrefSummary(String key, String value) {
        Preference p = findPreference(key);
        if (p != null) p.setSummary(value);
    }

    private void setPrefEnabled(String key, boolean enabled) {
        Preference p = findPreference(key);
        if (p != null) p.setEnabled(enabled);
    }

    private String currentBuild() {
        String b = SemSystemProperties.get("ro.zinerom.build", "");
        if (b == null || b.trim().length() == 0) {
            b = SemSystemProperties.get("ro.zinerom.version", "");
        }
        if (b == null) b = "";
        return b.trim();
    }

    private static boolean isNewer(String latest, String current) {
        if (latest == null || latest.trim().length() == 0) return false;
        try {
            long l = Long.parseLong(latest.trim());
            long c = Long.parseLong(current.trim());
            return l > c;
        } catch (Throwable t) {
            return !latest.trim().equals(current == null ? "" : current.trim());
        }
    }

    private File otaDir(FragmentActivity act) {
        File base = null;
        if (act != null) base = act.getExternalFilesDir("ota");
        if (base == null && act != null) base = new File(act.getFilesDir(), "ota");
        if (base != null && !base.isDirectory()) base.mkdirs();
        return base;
    }

    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        FragmentActivity act = getActivity();
        if (act != null) act.setTitle(resString(act, "zinerom_ota_title"));
    }

    public void onResume() {
        super.onResume();
        FragmentActivity act = getActivity();
        if (act == null) return;
        try {
            String saved = act.getSharedPreferences(PREFS_NAME, 0).getString(PREF_MANIFEST, null);
            if (saved != null && saved.length() > 0) {
                manifest = new JSONObject(saved);
            }
        } catch (Throwable ignored) {
            manifest = null;
        }
        refreshState();
    }

    private void refreshState() {
        FragmentActivity act = getActivity();
        if (act == null) return;
        String cur = currentBuild();
        setPrefSummary(KEY_CURRENT, cur.length() > 0 ? cur : resString(act, "zinerom_unknown"));
        JSONObject m = manifest;
        if (m == null) {
            setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_status_idle"));
            setPrefEnabled(KEY_CHECK, !busy);
            setPrefEnabled(KEY_DOWNLOAD, false);
            setPrefEnabled(KEY_INSTALL, false);
            return;
        }
        String latest = m.optString("version", "");
        if (!isNewer(latest, cur)) {
            updateFile = null;
            setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_status_latest"));
            setPrefEnabled(KEY_CHECK, !busy);
            setPrefEnabled(KEY_DOWNLOAD, false);
            setPrefEnabled(KEY_INSTALL, false);
            return;
        }
        File dir = otaDir(act);
        File f = dir == null ? null : new File(dir, "ZineROM_OneUI7_A52s_build_" + latest + ".zip");
        if (f != null && f.isFile() && f.length() > 0) {
            updateFile = f;
            setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_status_ready"));
            setPrefSummary(KEY_DOWNLOAD, resString(act, "zinerom_ota_download_re"));
            setPrefEnabled(KEY_CHECK, !busy);
            setPrefEnabled(KEY_DOWNLOAD, !busy);
            setPrefEnabled(KEY_INSTALL, !busy);
        } else {
            updateFile = null;
            setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_status_available") + " " + latest);
            setPrefSummary(KEY_DOWNLOAD, resString(act, "zinerom_ota_download_summary"));
            setPrefEnabled(KEY_CHECK, !busy);
            setPrefEnabled(KEY_DOWNLOAD, !busy);
            setPrefEnabled(KEY_INSTALL, false);
        }
    }

    public boolean onPreferenceTreeClick(Preference preference) {
        if (preference != null) {
            String key = preference.getKey();
            if (KEY_CHECK.equals(key)) {
                startCheck();
                return true;
            }
            if (KEY_DOWNLOAD.equals(key)) {
                startDownload();
                return true;
            }
            if (KEY_INSTALL.equals(key)) {
                startInstall();
                return true;
            }
        }
        return super.onPreferenceTreeClick(preference);
    }

    // ---------- Check for updates ----------

    private void startCheck() {
        if (busy) return;
        final FragmentActivity act = getActivity();
        if (act == null) return;
        busy = true;
        setPrefEnabled(KEY_CHECK, false);
        setPrefEnabled(KEY_DOWNLOAD, false);
        setPrefEnabled(KEY_INSTALL, false);
        setPrefSummary(KEY_CHECK, resString(act, "zinerom_ota_checking"));
        setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_checking"));
        new Thread(new Runnable() {
            public void run() {
                doCheck(act);
            }
        }).start();
    }

    private void doCheck(final FragmentActivity act) {
        try {
            String url = resString(act, "zinerom_ota_manifest_url");
            if (url == null || url.length() == 0) throw new IOException("Missing manifest URL");
            String body = httpGet(url);
            JSONObject obj = new JSONObject(body);
            String version = obj.optString("version", "");
            JSONArray parts = obj.optJSONArray("parts");
            if (version.length() == 0 || parts == null || parts.length() == 0) {
                throw new IOException("No update published yet");
            }
            manifest = obj;
            SharedPreferences sp = act.getSharedPreferences(PREFS_NAME, 0);
            sp.edit().putString(PREF_MANIFEST, obj.toString()).apply();
            act.runOnUiThread(new Runnable() {
                public void run() {
                    busy = false;
                    setPrefSummary(KEY_CHECK, resString(act, "zinerom_ota_check_action"));
                    refreshState();
                }
            });
        } catch (final Throwable t) {
            final String msg = t.getMessage() == null ? t.toString() : t.getMessage();
            act.runOnUiThread(new Runnable() {
                public void run() {
                    busy = false;
                    setPrefSummary(KEY_CHECK, resString(act, "zinerom_ota_check_action"));
                    refreshState();
                    setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_status_error") + " " + msg);
                }
            });
        }
    }

    private String httpGet(String url) throws Exception {
        HttpURLConnection conn = null;
        try {
            conn = (HttpURLConnection) new URL(url).openConnection();
            conn.setConnectTimeout(20000);
            conn.setReadTimeout(30000);
            conn.setInstanceFollowRedirects(true);
            conn.setRequestProperty("User-Agent", "ZineROM-Updater/1.0");
            conn.setRequestProperty("Accept", "application/json");
            int code = conn.getResponseCode();
            if (code != 200) throw new IOException("HTTP " + code);
            InputStream in = conn.getInputStream();
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[4096];
            int n;
            while ((n = in.read(buf)) != -1) out.write(buf, 0, n);
            in.close();
            return new String(out.toByteArray(), "UTF-8");
        } finally {
            if (conn != null) conn.disconnect();
        }
    }

    // ---------- Download ----------

    private void startDownload() {
        if (busy || manifest == null) return;
        final String version = manifest.optString("version", "");
        final JSONArray parts = manifest.optJSONArray("parts");
        if (version.length() == 0 || parts == null || parts.length() == 0) return;
        final long total = manifest.optLong("size", 0);
        final FragmentActivity act = getActivity();
        if (act == null) return;
        busy = true;
        setPrefEnabled(KEY_CHECK, false);
        setPrefEnabled(KEY_DOWNLOAD, false);
        setPrefEnabled(KEY_INSTALL, false);
        setPrefSummary(KEY_DOWNLOAD, resString(act, "zinerom_ota_downloading"));
        setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_downloading"));
        new Thread(new Runnable() {
            public void run() {
                doDownload(act, version, parts, total);
            }
        }).start();
    }

    private void doDownload(final FragmentActivity act, String version, JSONArray parts, long total) {
        File dir = otaDir(act);
        String name = "ZineROM_OneUI7_A52s_build_" + version + ".zip";
        if (dir == null) {
            finishDownloadError(act, resString(act, "zinerom_ota_status_error") + " storage unavailable");
            return;
        }
        File finalFile = new File(dir, name);
        File tmpFile = new File(dir, name + ".tmp");
        try {
            if (total > 0 && dir.getUsableSpace() > 0 && dir.getUsableSpace() < total + 104857600L) {
                finishDownloadError(act, resString(act, "zinerom_ota_need_space"));
                return;
            }
            if (tmpFile.exists()) tmpFile.delete();
            long baseBytes = 0;
            for (int i = 0; i < parts.length(); i++) {
                JSONObject part = parts.getJSONObject(i);
                String url = part.getString("url");
                long psize = part.optLong("size", 0);
                File pf = new File(dir, name + ".part" + i);
                downloadWithResume(act, url, pf, psize, baseBytes, total);
                baseBytes += pf.length();
            }
            FileOutputStream out = new FileOutputStream(tmpFile);
            byte[] buf = new byte[65536];
            for (int i = 0; i < parts.length(); i++) {
                File pf = new File(dir, name + ".part" + i);
                FileInputStream in = new FileInputStream(pf);
                int n;
                while ((n = in.read(buf)) != -1) out.write(buf, 0, n);
                in.close();
                pf.delete();
            }
            out.close();
            String expected = manifest.optString("sha256", "");
            if (expected != null && expected.length() > 0) {
                postStatus(act, resString(act, "zinerom_ota_verifying"));
                String actual = sha256(tmpFile);
                if (!actual.equalsIgnoreCase(expected)) {
                    tmpFile.delete();
                    finishDownloadError(act, resString(act, "zinerom_ota_checksum_failed"));
                    return;
                }
            }
            if (finalFile.exists()) finalFile.delete();
            if (!tmpFile.renameTo(finalFile)) throw new IOException("Cannot move update file");
            updateFile = finalFile;
            act.runOnUiThread(new Runnable() {
                public void run() {
                    busy = false;
                    setPrefSummary(KEY_DOWNLOAD, resString(act, "zinerom_ota_download_done"));
                    setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_status_ready"));
                    setPrefEnabled(KEY_CHECK, true);
                    setPrefEnabled(KEY_DOWNLOAD, true);
                    setPrefEnabled(KEY_INSTALL, true);
                }
            });
        } catch (final Throwable t) {
            try {
                if (tmpFile.exists()) tmpFile.delete();
            } catch (Throwable ignored) {
            }
            String msg = t.getMessage() == null ? t.toString() : t.getMessage();
            finishDownloadError(act, resString(act, "zinerom_ota_status_error") + " " + msg);
        }
    }

    private void finishDownloadError(final FragmentActivity act, final String msg) {
        act.runOnUiThread(new Runnable() {
            public void run() {
                busy = false;
                refreshState();
                setPrefSummary(KEY_STATUS, msg);
            }
        });
    }

    private void downloadWithResume(final FragmentActivity act, String url, File file, long expectedSize, long baseBytes, long total) throws Exception {
        long existing = file.isFile() ? file.length() : 0;
        if (expectedSize > 0 && existing > expectedSize) {
            file.delete();
            existing = 0;
        }
        Exception last = null;
        for (int attempt = 0; attempt < 3; attempt++) {
            if (attempt > 0) {
                try {
                    Thread.sleep(3000);
                } catch (InterruptedException ignored) {
                }
            }
            if (expectedSize > 0 && existing == expectedSize) return;
            HttpURLConnection conn = null;
            try {
                conn = (HttpURLConnection) new URL(url).openConnection();
                conn.setConnectTimeout(20000);
                conn.setReadTimeout(60000);
                conn.setInstanceFollowRedirects(true);
                conn.setRequestProperty("User-Agent", "ZineROM-Updater/1.0");
                conn.setRequestProperty("Accept", "*/*");
                if (existing > 0) conn.setRequestProperty("Range", "bytes=" + existing + "-");
                int code = conn.getResponseCode();
                if (code != 200 && code != 206) throw new IOException("HTTP " + code);
                if (code == 200) existing = 0;
                InputStream in = conn.getInputStream();
                FileOutputStream out = new FileOutputStream(file, existing > 0);
                byte[] buf = new byte[131072];
                long lastPct = -1;
                int n;
                try {
                    while ((n = in.read(buf)) != -1) {
                        out.write(buf, 0, n);
                        existing += n;
                        if (total > 0) {
                            long done = baseBytes + existing;
                            int pct = (int) ((done * 100L) / total);
                            if (pct != lastPct) {
                                lastPct = pct;
                                postProgress(act, done, total, pct);
                            }
                        }
                    }
                } finally {
                    try {
                        out.close();
                    } catch (Throwable ignored) {
                    }
                    try {
                        in.close();
                    } catch (Throwable ignored) {
                    }
                }
                if (expectedSize > 0 && existing < expectedSize) throw new IOException("Incomplete download");
                return;
            } catch (Exception e) {
                last = e;
                existing = file.isFile() ? file.length() : 0;
                if (expectedSize > 0 && existing > expectedSize) {
                    file.delete();
                    existing = 0;
                }
            } finally {
                if (conn != null) conn.disconnect();
            }
        }
        throw (last != null ? last : new IOException("Download failed"));
    }

    private void postProgress(final FragmentActivity act, final long done, final long total, final int pct) {
        final String prefix = resString(act, "zinerom_ota_downloading");
        act.runOnUiThread(new Runnable() {
            public void run() {
                String msg = prefix + " " + pct + "% (" + (done / 1048576L) + " / " + (total / 1048576L) + " MB)";
                setPrefSummary(KEY_DOWNLOAD, msg);
                setPrefSummary(KEY_STATUS, msg);
            }
        });
    }

    private void postStatus(final FragmentActivity act, final String msg) {
        act.runOnUiThread(new Runnable() {
            public void run() {
                setPrefSummary(KEY_STATUS, msg);
            }
        });
    }

    private String sha256(File file) throws Exception {
        MessageDigest md = MessageDigest.getInstance("SHA-256");
        FileInputStream in = new FileInputStream(file);
        byte[] buf = new byte[131072];
        int n;
        try {
            while ((n = in.read(buf)) != -1) md.update(buf, 0, n);
        } finally {
            in.close();
        }
        byte[] d = md.digest();
        StringBuilder sb = new StringBuilder(d.length * 2);
        for (int i = 0; i < d.length; i++) {
            int v = d[i] & 0xff;
            if (v < 16) sb.append('0');
            sb.append(Integer.toHexString(v));
        }
        return sb.toString();
    }

    // ---------- Install ----------

    private void startInstall() {
        if (busy) return;
        final File f = updateFile;
        if (f == null || !f.isFile()) return;
        final FragmentActivity act = getActivity();
        if (act == null) return;
        busy = true;
        setPrefEnabled(KEY_CHECK, false);
        setPrefEnabled(KEY_DOWNLOAD, false);
        setPrefEnabled(KEY_INSTALL, false);
        setPrefSummary(KEY_INSTALL, resString(act, "zinerom_ota_installing"));
        setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_installing"));
        String pkg = act.getPackageName();
        final String twrpPath = "/sdcard/Android/data/" + pkg + "/files/ota/" + f.getName();
        new Thread(new Runnable() {
            public void run() {
                doInstall(act, twrpPath);
            }
        }).start();
    }

    private boolean hasRoot() {
        try {
            Process p = Runtime.getRuntime().exec(new String[] {"su", "-c", "id"});
            boolean ok = p.waitFor(20, TimeUnit.SECONDS);
            int rc = ok ? p.exitValue() : -1;
            if (!ok) p.destroy();
            return ok && rc == 0;
        } catch (Throwable t) {
            return false;
        }
    }

    private void doInstall(final FragmentActivity act, final String twrpPath) {
        try {
            if (!hasRoot()) {
                act.runOnUiThread(new Runnable() {
                    public void run() {
                        busy = false;
                        setPrefEnabled(KEY_CHECK, true);
                        setPrefEnabled(KEY_DOWNLOAD, true);
                        setPrefEnabled(KEY_INSTALL, true);
                        setPrefSummary(KEY_INSTALL, resString(act, "zinerom_ota_install_title"));
                        setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_no_root") + "\n" + twrpPath);
                    }
                });
                return;
            }
            String cmd = "mkdir -p /cache/recovery && echo 'install " + twrpPath
                    + "' > /cache/recovery/openrecoveryscript && chmod 600 /cache/recovery/openrecoveryscript"
                    + " && sync && reboot recovery";
            Process p = Runtime.getRuntime().exec(new String[] {"su", "-c", cmd});
            p.waitFor(20, TimeUnit.SECONDS);
            act.runOnUiThread(new Runnable() {
                public void run() {
                    busy = false;
                    setPrefSummary(KEY_INSTALL, resString(act, "zinerom_ota_install_title"));
                    setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_rebooting"));
                    setPrefEnabled(KEY_CHECK, true);
                    setPrefEnabled(KEY_DOWNLOAD, true);
                    setPrefEnabled(KEY_INSTALL, true);
                }
            });
        } catch (final Throwable t) {
            act.runOnUiThread(new Runnable() {
                public void run() {
                    busy = false;
                    setPrefSummary(KEY_INSTALL, resString(act, "zinerom_ota_install_title"));
                    setPrefSummary(KEY_STATUS, resString(act, "zinerom_ota_status_error") + " " + t.toString());
                    setPrefEnabled(KEY_CHECK, true);
                    setPrefEnabled(KEY_DOWNLOAD, true);
                    setPrefEnabled(KEY_INSTALL, true);
                }
            });
        }
    }
}

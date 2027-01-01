package io.github.ccch1mneyyy.dsh.seccomptest;

import android.app.Activity;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;

/**
 * Runs the SIGSYS runner check inside an Android app process (API 28) so it
 * inherits the real app seccomp filter and SELinux domain.
 */
public class MainActivity extends Activity {
    private static final String TAG = "DSH_SECCOMP";

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        Thread thread = new Thread(new Runnable() {
            @Override
            public void run() {
                runTests();
            }
        });
        thread.start();
    }

    private static String readAll(InputStream in) throws IOException {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        byte[] buffer = new byte[4096];
        int count;
        while ((count = in.read(buffer)) > 0) out.write(buffer, 0, count);
        return new String(out.toByteArray(), "UTF-8");
    }

    private static String readText(String path) {
        InputStream in = null;
        try {
            in = new FileInputStream(path);
            return readAll(in).trim();
        } catch (Throwable t) {
            return "unreadable(" + t + ")";
        } finally {
            if (in != null) {
                try { in.close(); } catch (IOException ignored) { }
            }
        }
    }

    /** Copy an APK native file into app files (exec allowed for targetSdk 28). */
    private String stage(String lib, String name) throws IOException {
        File source = new File(lib, name);
        File target = new File(getFilesDir(), name);
        InputStream in = new FileInputStream(source);
        try {
            OutputStream out = new FileOutputStream(target);
            try {
                byte[] buffer = new byte[4096];
                int count;
                while ((count = in.read(buffer)) > 0) out.write(buffer, 0, count);
            } finally {
                out.close();
            }
        } finally {
            in.close();
        }
        if (!target.setExecutable(true, false)) Log.w(TAG, "setExecutable failed for " + target);
        return target.getAbsolutePath();
    }

    private void runTests() {
        String lib = getApplicationInfo().nativeLibraryDir;
        try {
            Log.i(TAG, "sdk=" + Build.VERSION.SDK_INT);
            Log.i(TAG, "selinux_enforce=" + readText("/sys/fs/selinux/enforce"));
            Log.i(TAG, "domain=" + readText("/proc/self/attr/current"));
            Log.i(TAG, "lib=" + lib);
            String runner = stage(lib, "libdsh-sigsys-runner.so");
            String test = stage(lib, "libdsh-seccomp-trap.so");
            Log.i(TAG, "staged=" + runner);
            runTool("control", test);
            runTool("runner", runner, test);
            runTool("exec", runner, "/system/bin/sh", "-c", "exec \"$1\"", "sh", test);
            String prootTest = stage(lib, "libproot.so");
            runTool("ptrace", runner, "/system/bin/sh", "-c", "exec \"$1\"", "sh", prootTest);
        } catch (Throwable t) {
            Log.e(TAG, "error: " + t, t);
        }
        Log.i(TAG, "DONE");
    }

    private void runTool(String name, String... command) {
        Process process = null;
        try {
            ProcessBuilder builder = new ProcessBuilder(command);
            builder.redirectErrorStream(true);
            process = builder.start();
            String output = readAll(process.getInputStream());
            int code = process.waitFor();
            Log.i(TAG, name + " exit=" + code);
            for (String line : output.split("\n")) {
                if (!line.isEmpty()) Log.i(TAG, name + "> " + line);
            }
        } catch (Throwable t) {
            Log.e(TAG, name + " error: " + t, t);
            if (process != null) process.destroy();
        }
    }
}

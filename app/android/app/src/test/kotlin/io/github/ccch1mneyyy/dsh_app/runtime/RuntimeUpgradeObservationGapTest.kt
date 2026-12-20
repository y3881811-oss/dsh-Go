package io.github.ccch1mneyyy.dsh_app.runtime

import org.junit.Assert.*
import org.junit.Test

/**
 * Android 9 (and similar ROMs) can hide most /proc entries from the app: the runtime
 * cleanup sweep reports "0 owned process(es) remain; N process observation(s)
 * unavailable", i.e. complete=false but ownedRemaining=false. The runtime upgrade
 * must not treat that as "still running" — the start path already proceeds in that
 * situation. Only a confirmed owned leftover (ownedRemaining=true) may block install.
 */
class RuntimeUpgradeObservationGapTest {
    @Test fun idleRuntimeWithObservationGapIsSafeToOverwrite() {
        // The real-world signature from the field diagnostics: 521 unreadable PIDs,
        // zero owned processes, sweep not "complete".
        val cleanup = DshProcess.CleanupResult(complete = false, ownedRemaining = false)
        assertTrue(cleanup.safeToOverwriteRootfs())
    }

    @Test fun completeAndIdleIsSafeToOverwrite() {
        assertTrue(DshProcess.CleanupResult(complete = true, ownedRemaining = false).safeToOverwriteRootfs())
    }

    @Test fun confirmedOwnedProcessBlocksOverwriteEvenWhenObservationIsComplete() {
        assertFalse(DshProcess.CleanupResult(complete = true, ownedRemaining = true).safeToOverwriteRootfs())
    }

    @Test fun confirmedOwnedProcessBlocksOverwriteWhenObservationIsIncomplete() {
        assertFalse(DshProcess.CleanupResult(complete = false, ownedRemaining = true).safeToOverwriteRootfs())
    }
}
